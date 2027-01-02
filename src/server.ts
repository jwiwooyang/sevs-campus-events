import path from "node:path";
import express, { type ErrorRequestHandler } from "express";
import type { Prisma } from "../generated/prisma/client.js";
import { prisma } from "./db.js";
import { currentUser, requireOrganizer, requireUser, signIn, signOut, signUp } from "./auth.js";
import { createBooking, payBooking, releaseExpiredHolds } from "./bookings.js";
import { ApiError, toId } from "./errors.js";

const app = express();
app.use(express.json());
app.use(express.static("public")); // SEVS front-end (public/*.html)

// On Vercel, public/ is served by the CDN and "/" can reach this function: send the home page.
app.get("/", (_req, res) => {
  res.sendFile(path.join(process.cwd(), "public", "index.html"), (err) => {
    if (err) res.redirect("/index.html");
  });
});

const bookingInclude = {
  items: { include: { ticketType: { include: { event: { include: { venue: true, category: true, organization: true } } } } } },
  payment: true,
  user: { select: { id: true, firstName: true, lastName: true } },
} as const;

// Accounts
app.get("/api/me", async (req, res) => {
  res.json(await currentUser(req));
});
app.post("/api/signup", async (req, res) => {
  res.status(201).json(await signUp(res, req.body));
});
app.post("/api/login", async (req, res) => {
  res.json(await signIn(res, req.body));
});
app.post("/api/logout", async (req, res) => {
  await signOut(req, res);
  res.status(204).end();
});

app.get("/api/organizations", async (_req, res) => {
  res.json(await prisma.organization.findMany({ orderBy: { name: "asc" } }));
});

app.get("/api/categories", async (_req, res) => {
  res.json(await prisma.category.findMany({ orderBy: { name: "asc" } }));
});

// The signed-in user's bookings, newest first, with everything a ticket needs
app.get("/api/me/bookings", async (req, res) => {
  const user = await requireUser(req);
  await releaseExpiredHolds();
  res.json(await prisma.booking.findMany({
    where: { userId: user.id },
    include: bookingInclude,
    orderBy: { bookedAt: "desc" },
  }));
});

app.get("/api/bookings/:id", async (req, res) => {
  const user = await requireUser(req);
  await releaseExpiredHolds();
  const booking = await prisma.booking.findUnique({ where: { id: toId(req.params.id) }, include: bookingInclude });
  // Someone else's booking looks the same as a missing one.
  if (!booking || booking.userId !== user.id) throw new ApiError(404, "Booking not found");
  res.json(booking);
});

const canManage = (user: Awaited<ReturnType<typeof currentUser>>, event: { organizerId: number }) =>
  user?.role === "admin" || (user?.role === "organizer" && user.id === event.organizerId);

// READ: list published events, optional ?category=Workshop
app.get("/api/events", async (req, res) => {
  const category = req.query.category as string | undefined;
  const events = await prisma.event.findMany({
    where: { status: "published", ...(category && { category: { name: category } }) },
    include: { venue: true, category: true, organization: true, ticketTypes: true },
    orderBy: { startTime: "asc" },
  });
  res.json(events);
});

// READ one
app.get("/api/events/:id", async (req, res) => {
  await releaseExpiredHolds();
  const event = await prisma.event.findUnique({
    where: { id: toId(req.params.id) },
    include: {
      venue: true,
      category: true,
      organizer: { select: { firstName: true, lastName: true } },
      organization: true,
      ticketTypes: { orderBy: { price: "asc" } },
      reviews: { include: { user: { select: { firstName: true } } } },
    },
  });
  const hidden = event?.status === "draft" && !canManage(await currentUser(req), event);
  if (!event || hidden) throw new ApiError(404, "Event not found");
  // Tickets left per type = quantity minus seats held by pending or confirmed bookings
  const sold = await prisma.bookingItem.groupBy({
    by: ["ticketTypeId"],
    _sum: { quantity: true },
    where: { ticketTypeId: { in: event.ticketTypes.map((t) => t.id) }, booking: { status: { not: "cancelled" } } },
  });
  const ticketTypes = event.ticketTypes.map((t) => ({
    ...t,
    remaining: t.quantity - (sold.find((s) => s.ticketTypeId === t.id)?._sum.quantity ?? 0),
  }));
  res.json({ ...event, ticketTypes });
});

// Reads only the event fields a request may set, so a client can't change the id or related records.
function readEvent(body: unknown) {
  const input = (body ?? {}) as Record<string, unknown>;
  const data: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(input)) {
    if (["organizationId", "venueId", "categoryId"].includes(key)) {
      data[key] = toId(value, key);
    } else if (key === "startTime" || key === "endTime") {
      const date = new Date(typeof value === "string" ? value : NaN);
      if (Number.isNaN(date.getTime())) throw new ApiError(400, `Invalid ${key}`);
      data[key] = date;
    } else if (key === "title") {
      if (typeof value !== "string" || !value.trim() || value.length > 150) throw new ApiError(400, "Title must be 1 to 150 characters");
      data[key] = value.trim();
    } else if (key === "description") {
      if (value !== null && typeof value !== "string") throw new ApiError(400, "Invalid description");
      data[key] = value;
    } else if (key === "status") {
      if (!["draft", "published", "cancelled", "completed"].includes(value as string)) throw new ApiError(400, "Invalid status");
      data[key] = value;
    } else {
      throw new ApiError(400, `Unknown or read-only field: ${key}`);
    }
  }
  return data;
}

const checkTimes = (startTime: Date, endTime: Date) => {
  if (endTime <= startTime) throw new ApiError(400, "The event must end after it starts");
};

// CREATE (organizer): always starts as a draft
app.post("/api/events", async (req, res) => {
  const user = await requireOrganizer(req);
  const { status: _status, ...data } = readEvent(req.body);
  for (const key of ["organizationId", "venueId", "categoryId", "title", "startTime", "endTime"])
    if (!(key in data)) throw new ApiError(400, `Missing ${key}`);
  checkTimes(data.startTime as Date, data.endTime as Date);
  const event = await prisma.event.create({ data: { ...data, organizerId: user.id } as Prisma.EventUncheckedCreateInput });
  res.status(201).json(event);
});

// UPDATE
app.patch("/api/events/:id", async (req, res) => {
  const user = await requireOrganizer(req);
  const id = toId(req.params.id);
  const data = readEvent(req.body) as Prisma.EventUncheckedUpdateInput & { startTime?: Date; endTime?: Date };
  const current = await prisma.event.findUnique({ where: { id } });
  if (!current) throw new ApiError(404, "Event not found");
  if (!canManage(user, current)) throw new ApiError(403, "You can only manage your own events");
  checkTimes(data.startTime ?? current.startTime, data.endTime ?? current.endTime);
  res.json(await prisma.event.update({ where: { id }, data }));
});

// DELETE (only drafts; published events are cancelled instead)
app.delete("/api/events/:id", async (req, res) => {
  const user = await requireOrganizer(req);
  const id = toId(req.params.id);
  const current = await prisma.event.findUnique({ where: { id } });
  if (!current) throw new ApiError(404, "Event not found");
  if (!canManage(user, current)) throw new ApiError(403, "You can only manage your own events");
  const { count } = await prisma.event.deleteMany({ where: { id, status: "draft" } });
  if (count === 0) throw new ApiError(409, "Only drafts can be deleted");
  res.status(204).end();
});

// Booking + payment
app.post("/api/bookings", async (req, res) => {
  res.status(201).json(await createBooking((await requireUser(req)).id, req.body?.lines));
});

app.post("/api/bookings/:id/pay", async (req, res) => {
  res.status(201).json(await payBooking((await requireUser(req)).id, toId(req.params.id), req.body?.method, req.body?.transactionRef));
});

app.use("/api", (_req, res) => {
  res.status(404).json({ error: "Not found" });
});

// Every error leaves as JSON, and database details stay in the server log.
const onError: ErrorRequestHandler = (err, _req, res, next) => {
  if (res.headersSent) return next(err);
  if (err instanceof ApiError) return void res.status(err.status).json({ error: err.message });
  if (err?.type === "entity.parse.failed") return void res.status(400).json({ error: "Invalid JSON" });
  if (err?.code === "P2003") return void res.status(400).json({ error: "A linked record does not exist" });
  if (err?.code === "P2002") return void res.status(409).json({ error: "That value is already in use" });
  console.error(err);
  res.status(500).json({ error: "Something went wrong. Please try again." });
};
app.use(onError);

// Locally: start a server. On Vercel the exported app runs as a function and public/ is served by the CDN.
if (!process.env.VERCEL) {
  const port = Number(process.env.PORT ?? 3000);
  app.listen(port, () => console.log(`API on http://localhost:${port}`));
}

export default app;
