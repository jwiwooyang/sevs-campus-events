import { prisma } from "./db.js";
import { ApiError, toId } from "./errors.js";

type Line = { ticketTypeId: number; quantity: number };

const METHODS = ["card", "gcash", "cash"] as const;
type Method = (typeof METHODS)[number];

const MAX_PER_TYPE = 10;
export const HOLD_HOURS = 24;

// Cancels unpaid bookings older than the hold time, which puts their seats back on sale.
// Runs before seats or bookings are read, so no scheduled job is needed.
export async function releaseExpiredHolds() {
  const cutoff = new Date(Date.now() - HOLD_HOURS * 36e5);
  await prisma.$executeRaw`
    UPDATE bookings SET status = 'cancelled'
    WHERE status = 'pending' AND booked_at < ${cutoff}
      AND EXISTS (SELECT 1 FROM booking_items i
                  JOIN ticket_types t ON t.ticket_type_id = i.ticket_type_id
                  JOIN events e ON e.event_id = t.event_id
                  WHERE i.booking_id = bookings.booking_id AND e.end_time > now())`;
}

// Checks the request and adds up repeated ticket types, so each type appears once.
function readLines(input: unknown): Line[] {
  if (!Array.isArray(input) || input.length === 0) throw new ApiError(400, "Choose at least one ticket");
  const totals = new Map<number, number>();
  for (const line of input) {
    const id = toId(line?.ticketTypeId, "ticket type");
    const quantity = toId(line?.quantity, "ticket quantity");
    totals.set(id, (totals.get(id) ?? 0) + quantity);
  }
  if (Math.max(...totals.values()) > MAX_PER_TYPE) throw new ApiError(400, `Book up to ${MAX_PER_TYPE} tickets of each type`);
  return [...totals].map(([ticketTypeId, quantity]) => ({ ticketTypeId, quantity }));
}

// Creates a booking for one event, never overselling (BR4) and copying the price (BR8).
export async function createBooking(userId: number, linesInput: unknown) {
  const lines = readLines(linesInput);
  await releaseExpiredHolds();

  return prisma.$transaction(async (tx) => {
    const ids = lines.map((l) => l.ticketTypeId);

    // Lock the ticket type rows so two checkouts cannot sell the same last seat.
    // Always in id order, so two checkouts for the same types cannot deadlock.
    await tx.$queryRaw`SELECT ticket_type_id FROM ticket_types
                       WHERE ticket_type_id = ANY(${ids}) ORDER BY ticket_type_id FOR UPDATE`;

    const types = await tx.ticketType.findMany({ where: { id: { in: ids } }, include: { event: true } });
    if (types.length !== ids.length) throw new ApiError(400, "Unknown ticket type");
    if (new Set(types.map((t) => t.eventId)).size !== 1)
      throw new ApiError(400, "A booking covers one event only");

    const now = new Date();
    const { event } = types[0];
    if (event.status !== "published" || event.endTime <= now)
      throw new ApiError(409, "This event is not open for booking");

    for (const line of lines) {
      const type = types.find((t) => t.id === line.ticketTypeId)!;
      if (now < type.salesStart || now > type.salesEnd)
        throw new ApiError(409, `${type.name} tickets are not on sale`);

      const sold = await tx.bookingItem.aggregate({
        _sum: { quantity: true },
        where: { ticketTypeId: type.id, booking: { status: { not: "cancelled" } } },
      });
      if ((sold._sum.quantity ?? 0) + line.quantity > type.quantity)
        throw new ApiError(409, `Not enough ${type.name} tickets left`);
    }

    return tx.booking.create({
      data: {
        userId,
        items: {
          create: lines.map((l) => ({
            ticketTypeId: l.ticketTypeId,
            quantity: l.quantity,
            unitPrice: types.find((t) => t.id === l.ticketTypeId)!.price,
          })),
        },
      },
      include: { items: true },
    });
  });
}

// Records a successful payment and confirms the booking in one step (FR6).
export async function payBooking(userId: number, bookingId: number, method: unknown, transactionRef: unknown) {
  if (!METHODS.includes(method as Method)) throw new ApiError(400, "Choose GCash, card or cash");
  if (typeof transactionRef !== "string" || !transactionRef.trim() || transactionRef.length > 100)
    throw new ApiError(400, "Invalid transaction reference");
  await releaseExpiredHolds();

  return prisma.$transaction(async (tx) => {
    // Lock the booking so it cannot be paid twice, or cancelled, while this payment is recorded.
    await tx.$queryRaw`SELECT booking_id FROM bookings WHERE booking_id = ${bookingId} FOR UPDATE`;
    const booking = await tx.booking.findUnique({
      where: { id: bookingId },
      include: { payment: true, items: { include: { ticketType: { include: { event: true } } } } },
    });
    if (!booking || booking.userId !== userId) throw new ApiError(404, "Booking not found");
    // A cancelled booking gave its seats back: paying for it would oversell the event.
    if (booking.status === "cancelled") throw new ApiError(409, "This booking was cancelled, or its hold ran out");
    if (booking.status === "confirmed" || booking.payment) throw new ApiError(409, "This booking is already paid");
    const event = booking.items[0]?.ticketType.event;
    if (!event || event.status !== "published" || event.endTime <= new Date())
      throw new ApiError(409, "This event is no longer open for payment");

    const amount = booking.items.reduce((sum, i) => sum + Number(i.unitPrice) * i.quantity, 0);
    const payment = await tx.payment.create({
      data: { bookingId, amount, method: method as Method, status: "paid", transactionRef, paidAt: new Date() },
    });
    await tx.booking.update({ where: { id: bookingId }, data: { status: "confirmed" } });
    return payment;
  });
}

// Lets someone give back an unpaid booking. The status check is part of the update, so a payment
// that lands at the same moment wins or loses cleanly.
export async function cancelBooking(userId: number, bookingId: number) {
  const { count } = await prisma.booking.updateMany({ where: { id: bookingId, userId, status: "pending" }, data: { status: "cancelled" } });
  if (count) return;
  const booking = await prisma.booking.findUnique({ where: { id: bookingId } });
  if (!booking || booking.userId !== userId) throw new ApiError(404, "Booking not found");
  throw new ApiError(409, booking.status === "cancelled" ? "This booking is already cancelled" : "Paid or confirmed bookings can't be cancelled here");
}
