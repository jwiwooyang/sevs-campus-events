import path from "node:path";
import express from "express";
import { prisma } from "./db.js";
import { createBooking, payBooking } from "./bookings.js";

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

// Demo account switcher (replace with real login later)
app.get("/api/users", async (_req, res) => {
  res.json(await prisma.user.findMany({ select: { id: true, firstName: true, lastName: true, role: true }, orderBy: { id: "asc" } }));
});

app.get("/api/organizations", async (_req, res) => {
  res.json(await prisma.organization.findMany({ orderBy: { name: "asc" } }));
});

app.get("/api/categories", async (_req, res) => {
  res.json(await prisma.category.findMany({ orderBy: { name: "asc" } }));
});

// A user's bookings, newest first, with everything a ticket needs
app.get("/api/users/:id/bookings", async (req, res) => {
  res.json(await prisma.booking.findMany({
    where: { userId: Number(req.params.id) },
    include: bookingInclude,
    orderBy: { bookedAt: "desc" },
  }));
});

app.get("/api/bookings/:id", async (req, res) => {
  const booking = await prisma.booking.findUnique({ where: { id: Number(req.params.id) }, include: bookingInclude });
  booking ? res.json(booking) : res.status(404).json({ error: "Booking not found" });
});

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
  const event = await prisma.event.findUnique({
    where: { id: Number(req.params.id) },
    include: {
      venue: true,
      category: true,
      organizer: { select: { firstName: true, lastName: true } },
      organization: true,
      ticketTypes: { orderBy: { price: "asc" } },
      reviews: { include: { user: { select: { firstName: true } } } },
    },
  });
  if (!event) return res.status(404).json({ error: "Event not found" });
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

// CREATE (organizer)
app.post("/api/events", async (req, res) => {
  const { organizerId, organizationId, venueId, categoryId, title, description, startTime, endTime } = req.body;
  const event = await prisma.event.create({
    data: { organizerId, organizationId, venueId, categoryId, title, description, startTime: new Date(startTime), endTime: new Date(endTime) },
  });
  res.status(201).json(event);
});

// UPDATE
app.patch("/api/events/:id", async (req, res) => {
  const event = await prisma.event.update({ where: { id: Number(req.params.id) }, data: req.body });
  res.json(event);
});

// DELETE (only drafts; published events are cancelled instead)
app.delete("/api/events/:id", async (req, res) => {
  await prisma.event.delete({ where: { id: Number(req.params.id), status: "draft" } });
  res.status(204).end();
});

// Booking + payment
app.post("/api/bookings", async (req, res) => {
  try {
    res.status(201).json(await createBooking(req.body.userId, req.body.lines));
  } catch (e) {
    res.status(409).json({ error: (e as Error).message });
  }
});

app.post("/api/bookings/:id/pay", async (req, res) => {
  try {
    const payment = await payBooking(Number(req.params.id), req.body.method, req.body.transactionRef);
    res.status(201).json(payment);
  } catch (e) {
    res.status(409).json({ error: "This booking is already paid" });
  }
});

// Locally: start a server. On Vercel the exported app runs as a function and public/ is served by the CDN.
if (!process.env.VERCEL) {
  const port = Number(process.env.PORT ?? 3000);
  app.listen(port, () => console.log(`API on http://localhost:${port}`));
}

export default app;
