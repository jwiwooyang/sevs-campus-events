import { hashPassword } from "./auth.js";
import { prisma } from "./db.js";

// Demo data: run with `npm run seed` (safe to re-run: it clears the tables first).
await prisma.$transaction([
  prisma.review.deleteMany(), prisma.payment.deleteMany(), prisma.bookingItem.deleteMany(),
  prisma.booking.deleteMany(), prisma.ticketType.deleteMany(), prisma.event.deleteMany(),
  prisma.venue.deleteMany(), prisma.category.deleteMany(), prisma.organization.deleteMany(), prisma.user.deleteMany(),
]);

// Ana and Ben share the public demo password. Carla (organizer) is locked until `npm run set-password`.
const demoHash = await hashPassword("sevs-demo");
const carla = await prisma.user.create({ data: { firstName: "Carla", lastName: "Reyes", email: "carla@school.edu", passwordHash: "locked", role: "organizer" } });
await prisma.user.create({ data: { firstName: "Ana", lastName: "Cruz", email: "ana@school.edu", passwordHash: demoHash } });
await prisma.user.create({ data: { firstName: "Ben", lastName: "Lim", email: "ben@school.edu", passwordHash: demoHash } });

const hall = await prisma.venue.create({ data: { name: "Main Hall", building: "Student Center", capacity: 300 } });
const lab = await prisma.venue.create({ data: { name: "Lab 204", building: "Engineering Building", room: "204", capacity: 40 } });
const workshop = await prisma.category.create({ data: { name: "Workshop", description: "Hands-on learning sessions" } });
const concert = await prisma.category.create({ data: { name: "Concert", description: "Live music" } });

// Student organizations that host events
const devs = await prisma.organization.create({ data: { name: "Iskolar Developers Society", shortName: "IDS", description: "Student developers building for the PUP community" } });
const music = await prisma.organization.create({ data: { name: "Sinta Music Collective", shortName: "SMC", description: "Bands, choirs and open mics on campus" } });
const council = await prisma.organization.create({ data: { name: "Central Student Council", shortName: "CSC", description: "The student government of the university" } });
const wit = await prisma.organization.create({ data: { name: "Women in Tech PUP", shortName: "WIT", description: "Community for women in computing" } });

const salesStart = new Date("2026-12-01T00:00:00+08:00");
const salesEnd = new Date("2027-02-09T23:59:00+08:00");

await prisma.event.create({
  data: {
    title: "Web Dev Summit", status: "published",
    startTime: new Date("2027-02-10T09:00:00+08:00"), endTime: new Date("2027-02-10T17:00:00+08:00"),
    organizerId: carla.id, organizationId: devs.id, venueId: hall.id, categoryId: workshop.id,
    ticketTypes: { create: [
      { name: "Student", price: 150, quantity: 200, salesStart, salesEnd },
      { name: "Regular", price: 250, quantity: 80, salesStart, salesEnd },
      { name: "VIP", price: 500, quantity: 20, salesStart, salesEnd },
    ] },
  },
});
await prisma.event.create({
  data: {
    title: "SQL Bootcamp", status: "published",
    startTime: new Date("2027-01-20T13:00:00+08:00"), endTime: new Date("2027-01-20T16:00:00+08:00"),
    organizerId: carla.id, organizationId: devs.id, venueId: lab.id, categoryId: workshop.id,
    ticketTypes: { create: [{ name: "Student", price: 0, quantity: 40, salesStart, salesEnd: new Date("2027-01-19T23:59:00+08:00") }] },
  },
});
await prisma.event.create({
  data: {
    title: "Battle of the Bands", status: "published",
    startTime: new Date("2027-03-05T18:00:00+08:00"), endTime: new Date("2027-03-05T22:00:00+08:00"),
    organizerId: carla.id, organizationId: music.id, venueId: hall.id, categoryId: concert.id,
    ticketTypes: { create: [{ name: "General", price: 100, quantity: 250, salesStart, salesEnd: new Date("2027-03-04T23:59:00+08:00") }] },
  },
});

// Past events (status "completed") with bookings, so My Tickets has an archive to show.
const [ana, ben] = await prisma.user.findMany({ where: { role: "attendee" }, orderBy: { id: "asc" } });
const talk = await prisma.category.create({ data: { name: "Talk", description: "Talks and forums" } });
const past = [
  { title: "Freshmen Welcome Night", start: "2026-08-22T18:00:00+08:00", hours: 4, org: council, venue: hall, cat: concert, tier: "General", price: 50, qty: 2, method: "gcash" as const },
  { title: "Intro to Figma", start: "2026-09-12T13:00:00+08:00", hours: 3, org: devs, venue: lab, cat: workshop, tier: "Student", price: 0, qty: 1, method: null },
  { title: "Women in Tech Forum", start: "2026-10-08T10:00:00+08:00", hours: 5, org: wit, venue: hall, cat: talk, tier: "Regular", price: 120, qty: 1, method: "card" as const },
  { title: "Paskuhan sa PUP", start: "2026-12-05T17:00:00+08:00", hours: 5, org: council, venue: hall, cat: concert, tier: "General", price: 80, qty: 3, method: "cash" as const },
];
for (const [i, p] of past.entries()) {
  const startTime = new Date(p.start);
  const endTime = new Date(startTime.getTime() + p.hours * 36e5);
  const ev = await prisma.event.create({
    data: {
      title: p.title, status: "completed", startTime, endTime,
      organizerId: carla.id, organizationId: p.org.id, venueId: p.venue.id, categoryId: p.cat.id,
      ticketTypes: { create: [{ name: p.tier, price: p.price, quantity: 200, salesStart: new Date(startTime.getTime() - 30 * 864e5), salesEnd: startTime }] },
    },
    include: { ticketTypes: true },
  });
  for (const user of i === 2 ? [ana] : [ana, ben]) {
    const bookedAt = new Date(startTime.getTime() - 7 * 864e5);
    await prisma.booking.create({
      data: {
        userId: user.id, status: "confirmed", bookedAt,
        items: { create: [{ ticketTypeId: ev.ticketTypes[0].id, quantity: p.qty, unitPrice: p.price }] },
        ...(p.method && { payment: { create: { amount: p.price * p.qty, method: p.method, status: "paid", paidAt: bookedAt, transactionRef: `SEED-${ev.id}-${user.id}` } } }),
      },
    });
  }
}

console.log("Seeded:", await prisma.user.count(), "users,", await prisma.organization.count(), "organizations,", await prisma.event.count(), "events,", await prisma.ticketType.count(), "ticket types");
await prisma.$disconnect();
