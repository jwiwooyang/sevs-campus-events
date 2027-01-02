import { Prisma } from "../generated/prisma/client.js";
import { releaseExpiredHolds } from "./bookings.js";
import { prisma } from "./db.js";
import { ApiError, toId } from "./errors.js";

type User = { id: number; role: string } | null;
type Ticket = { name: string; price: number; quantity: number };

const include = { venue: true, category: true, organization: true, ticketTypes: { orderBy: { price: "asc" } } } as const;

export const canManage = (user: User, event: { organizerId: number }) =>
  user?.role === "admin" || (user?.role === "organizer" && user.id === event.organizerId);

// Reads only the event fields a request may set, so a client can't change the id or related records.
function readFields(body: unknown) {
  const data: Record<string, unknown> = {};
  for (const [key, value] of Object.entries((body ?? {}) as Record<string, unknown>)) {
    if (["organizationId", "venueId", "categoryId"].includes(key)) {
      data[key] = toId(value, key);
    } else if (key === "startTime" || key === "endTime") {
      const date = new Date(typeof value === "string" ? value : NaN);
      if (Number.isNaN(date.getTime())) throw new ApiError(400, `Invalid ${key}`);
      data[key] = date;
    } else if (key === "title") {
      if (typeof value !== "string" || value.trim().length < 3 || value.length > 150) throw new ApiError(400, "Use a title of 3 to 150 characters");
      data[key] = value.trim();
    } else if (key === "description") {
      if (value !== null && (typeof value !== "string" || value.length > 2000)) throw new ApiError(400, "Keep the description under 2,000 characters");
      data[key] = value;
    } else {
      throw new ApiError(400, `Unknown or read-only field: ${key}`);
    }
  }
  return data as { title?: string; description?: string | null; organizationId?: number; venueId?: number; categoryId?: number; startTime?: Date; endTime?: Date };
}

function readTickets(input: unknown): Ticket[] {
  if (!Array.isArray(input) || input.length < 1 || input.length > 5) throw new ApiError(400, "Add 1 to 5 ticket types");
  const tickets = input.map((t) => {
    const name = typeof t?.name === "string" ? t.name.trim() : "";
    if (!name || name.length > 50) throw new ApiError(400, "Name each ticket, using up to 50 characters");
    if (typeof t.price !== "number" || !(t.price >= 0 && t.price <= 100000)) throw new ApiError(400, "Use a price from 0 to 100,000");
    if (!Number.isInteger(t.quantity) || t.quantity < 1 || t.quantity > 100000) throw new ApiError(400, "Offer at least 1 seat of each ticket");
    return { name, price: Math.round(t.price * 100) / 100, quantity: t.quantity };
  });
  if (new Set(tickets.map((t) => t.name.toLowerCase())).size < tickets.length) throw new ApiError(400, "Each ticket type needs its own name");
  return tickets;
}

async function checkPlan(startTime: Date, endTime: Date, venueId: number, seats: number) {
  if (startTime <= new Date()) throw new ApiError(400, "The start must be in the future");
  if (endTime <= startTime) throw new ApiError(400, "The event must end after it starts");
  const venue = await prisma.venue.findUnique({ where: { id: venueId } });
  if (!venue) throw new ApiError(400, "Choose a venue");
  if (seats > venue.capacity) throw new ApiError(400, `${venue.name} holds ${venue.capacity} people, but this event has ${seats} seats`);
}

async function findOwn(user: User, id: number) {
  const event = await prisma.event.findUnique({ where: { id }, include });
  if (!event) throw new ApiError(404, "Event not found");
  if (!canManage(user, event)) throw new ApiError(403, "You can only manage your own events");
  return event;
}

// The events this account manages (an admin sees all), drafts included, with sales from confirmed bookings.
export async function listManaged(user: NonNullable<User>) {
  const events = await prisma.event.findMany({
    where: user.role === "admin" ? {} : { organizerId: user.id },
    include,
    orderBy: { startTime: "desc" },
  });
  const sales = await prisma.$queryRaw<{ eventId: number; sold: number; revenue: number }[]>`
    SELECT t.event_id AS "eventId", SUM(i.quantity)::int AS sold, SUM(i.quantity * i.unit_price)::float AS revenue
    FROM booking_items i
    JOIN bookings b ON b.booking_id = i.booking_id AND b.status = 'confirmed'
    JOIN ticket_types t ON t.ticket_type_id = i.ticket_type_id
    WHERE t.event_id = ANY(${events.map((e) => e.id)})
    GROUP BY t.event_id`;
  return events.map((event) => {
    const s = sales.find((x) => x.eventId === event.id);
    return { event, ticketsSold: s?.sold ?? 0, revenue: s?.revenue ?? 0 };
  });
}

// Always starts as a draft. Ticket sales open now and close when the event starts.
export async function createEvent(user: NonNullable<User>, body: any) {
  const { ticketTypes, ...rest } = body ?? {};
  const data = readFields(rest);
  for (const key of ["title", "organizationId", "categoryId", "venueId", "startTime", "endTime"] as const)
    if (data[key] === undefined) throw new ApiError(400, `Missing ${key}`);
  const tickets = readTickets(ticketTypes);
  await checkPlan(data.startTime!, data.endTime!, data.venueId!, tickets.reduce((s, t) => s + t.quantity, 0));
  return prisma.event.create({
    data: {
      ...(data as Prisma.EventUncheckedCreateInput),
      organizerId: user.id,
      ticketTypes: { create: tickets.map((t) => ({ ...t, salesStart: new Date(), salesEnd: data.startTime! })) },
    },
    include,
  });
}

// Saves the event's details and, when ticketTypes is sent, its full list of ticket types:
// entries with an id are changed, entries without one are added, and missing ones are removed.
export async function updateEvent(user: User, id: number, body: any) {
  const { ticketTypes, ...rest } = body ?? {};
  const data = readFields(rest);
  const wanted = ticketTypes === undefined ? null
    : readTickets(ticketTypes).map((t, i) => ({ ...t, id: ticketTypes[i].id == null ? null : toId(ticketTypes[i].id, "ticket type") }));
  await findOwn(user, id);
  await releaseExpiredHolds();

  return prisma.$transaction(async (tx) => {
    // Same lock as a booking, so seats can't be sold while their number changes.
    await tx.$queryRaw`SELECT ticket_type_id FROM ticket_types WHERE event_id = ${id} ORDER BY ticket_type_id FOR UPDATE`;
    const event = await tx.event.findUniqueOrThrow({ where: { id }, include });
    if (!["draft", "published"].includes(event.status) || event.endTime <= new Date())
      throw new ApiError(409, "Past or cancelled events can't be edited");
    const startTime = data.startTime ?? event.startTime;
    const seats = (wanted ?? event.ticketTypes).reduce((s, t) => s + t.quantity, 0);
    await checkPlan(startTime, data.endTime ?? event.endTime, data.venueId ?? event.venueId, seats);

    const ids = wanted?.flatMap((t) => t.id ?? []) ?? [];
    if (new Set(ids).size < ids.length || ids.some((x) => !event.ticketTypes.some((t) => t.id === x))) throw new ApiError(400, "Unknown ticket type");
    const removed = wanted ? event.ticketTypes.filter((t) => !ids.includes(t.id)) : [];
    for (const t of removed)
      if (await tx.bookingItem.count({ where: { ticketTypeId: t.id } })) throw new ApiError(409, `${t.name} has bookings, so it can't be removed`);
    await tx.ticketType.deleteMany({ where: { id: { in: removed.map((t) => t.id) } } });

    // Sales that closed at the old start follow the new one, and none may run past it.
    const kept = event.ticketTypes.filter((t) => !removed.includes(t));
    const moved = kept.filter((t) => t.salesEnd.getTime() === event.startTime.getTime() || t.salesEnd > startTime);
    const late = moved.find((t) => t.salesStart >= startTime);
    if (late) throw new ApiError(400, `${late.name} tickets only go on sale after this start time`);
    await tx.ticketType.updateMany({ where: { id: { in: moved.map((t) => t.id) } }, data: { salesEnd: startTime } });

    for (const { id: ticketTypeId, ...fields } of wanted ?? []) {
      if (ticketTypeId === null) {
        await tx.ticketType.create({ data: { ...fields, eventId: id, salesStart: new Date(), salesEnd: startTime } });
        continue;
      }
      const held = await tx.bookingItem.aggregate({ _sum: { quantity: true }, where: { ticketTypeId, booking: { status: { not: "cancelled" } } } });
      const taken = held._sum.quantity ?? 0;
      if (fields.quantity < taken) throw new ApiError(409, `${taken} ${fields.name} seats are already booked, so keep at least that many`);
      // Existing bookings keep the price they were made at (BR8).
      await tx.ticketType.update({ where: { id: ticketTypeId }, data: fields });
    }
    return tx.event.update({ where: { id }, data, include });
  });
}

export async function changeStatus(user: User, id: number, status: unknown) {
  if (status !== "published" && status !== "cancelled") throw new ApiError(400, "Status must be published or cancelled");
  const event = await findOwn(user, id);

  if (status === "published") {
    if (event.startTime <= new Date()) throw new ApiError(409, "Move the start to a future date before publishing");
    if (!event.ticketTypes.length) throw new ApiError(409, "Add tickets before publishing");
    const { count } = await prisma.event.updateMany({ where: { id, status: "draft" }, data: { status } });
    if (!count) throw new ApiError(409, "Only drafts can be published");
  } else {
    if (event.endTime <= new Date()) throw new ApiError(409, "This event has already ended");
    await prisma.$transaction(async (tx) => {
      // Same lock as a booking, so nobody can book while the event is being cancelled.
      await tx.$queryRaw`SELECT ticket_type_id FROM ticket_types WHERE event_id = ${id} ORDER BY ticket_type_id FOR UPDATE`;
      const { count } = await tx.event.updateMany({ where: { id, status: "published" }, data: { status } });
      if (!count) throw new ApiError(409, "Only published events can be cancelled");
      const bookings = Prisma.sql`SELECT i.booking_id FROM booking_items i JOIN ticket_types t ON t.ticket_type_id = i.ticket_type_id WHERE t.event_id = ${id}`;
      await tx.$executeRaw`UPDATE bookings SET status = 'cancelled' WHERE status <> 'cancelled' AND booking_id IN (${bookings})`;
      await tx.$executeRaw`UPDATE payments SET status = 'refunded' WHERE status = 'paid' AND booking_id IN (${bookings})`;
    });
  }
  return prisma.event.findUniqueOrThrow({ where: { id }, include });
}

export async function deleteEvent(user: User, id: number) {
  await findOwn(user, id);
  const { count } = await prisma.event.deleteMany({ where: { id, status: "draft" } });
  if (!count) throw new ApiError(409, "Only drafts can be deleted. Cancel a published event instead.");
}
