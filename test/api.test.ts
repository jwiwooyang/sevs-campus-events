import "dotenv/config";
import assert from "node:assert/strict";
import { after, before, test } from "node:test";

// These tests write to the database, so they only run against a local one.
const host = new URL(process.env.DATABASE_URL ?? "postgresql://missing").hostname;
if (!["localhost", "127.0.0.1", "[::1]"].includes(host)) throw new Error(`Refusing to test against ${host}: set DATABASE_URL to a local database`);

process.env.PORT = process.env.TEST_PORT ?? "3457";
const base = `http://localhost:${process.env.PORT}`;
const { prisma } = await import("../src/db.js");
await import("../src/server.js");

const run = `t${Date.now()}`;
const started = new Date();
const day = 864e5;
const iso = (days: number) => new Date(Date.now() + days * day).toISOString();

class Client {
  cookie = "";
  async call(method: string, path: string, body?: unknown) {
    const res = await fetch(base + path, { method, headers: { "content-type": "application/json", cookie: this.cookie }, body: body === undefined ? undefined : JSON.stringify(body) });
    const set = res.headers.get("set-cookie");
    if (set) this.cookie = set.split(";")[0];
    const text = await res.text();
    return { status: res.status, body: text ? JSON.parse(text) : null };
  }
  async join(name: string) {
    const r = await this.call("POST", "/api/signup", { firstName: name, lastName: "Test", email: `${name}-${run}@test.local`, password: "password-1" });
    assert.equal(r.status, 201);
    return r.body.id as number;
  }
}

const guest = new Client(), student = new Client(), other = new Client(), organizer = new Client(), rival = new Client();
const ids: Record<string, number> = {};
let details: Record<string, unknown>;

/** Makes a published event and returns it with its ticket types. */
async function publish(title: string, ticketTypes = [{ name: "General", price: 100, quantity: 5 }]) {
  const made = await organizer.call("POST", "/api/events", { ...details, title, ticketTypes });
  assert.equal(made.status, 201);
  assert.equal((await organizer.call("PATCH", `/api/events/${made.body.id}/status`, { status: "published" })).status, 200);
  return made.body;
}
const book = (who: Client, ticketTypeId: number, quantity = 1) => who.call("POST", "/api/bookings", { lines: [{ ticketTypeId, quantity }] });
let ref = 0;
const pay = (who: Client, id: number) => who.call("POST", `/api/bookings/${id}/pay`, { method: "cash", transactionRef: `${run}-${++ref}` });
const remaining = async (eventId: number) => (await guest.call("GET", `/api/events/${eventId}`)).body.ticketTypes[0].remaining;

before(async () => {
  for (let i = 0; i < 50; i++) { try { await fetch(`${base}/api/me`); break; } catch { await new Promise((r) => setTimeout(r, 100)); } }
  ids.student = await student.join("student");
  ids.other = await other.join("other");
  ids.organizer = await organizer.join("organizer");
  ids.rival = await rival.join("rival");
  await prisma.user.updateMany({ where: { id: { in: [ids.organizer, ids.rival] } }, data: { role: "organizer" } });
  const venue = await prisma.venue.create({ data: { name: `Hall ${run}`, building: "Test", capacity: 50 } });
  const category = await prisma.category.create({ data: { name: `Category ${run}` } });
  const organization = await prisma.organization.create({ data: { name: `Org ${run}`, shortName: run.slice(-8) } });
  Object.assign(ids, { venue: venue.id, category: category.id, organization: organization.id });
  details = { description: null, venueId: venue.id, categoryId: category.id, organizationId: organization.id, startTime: iso(30), endTime: iso(30.1) };
});

after(async () => {
  const users = [ids.student, ids.other, ids.organizer, ids.rival];
  const mine = { userId: { in: users } };
  await prisma.payment.deleteMany({ where: { booking: mine } });
  await prisma.booking.deleteMany({ where: mine });
  await prisma.event.deleteMany({ where: { organizerId: { in: users } } });
  await prisma.user.deleteMany({ where: { id: { in: users } } });
  await prisma.venue.deleteMany({ where: { id: ids.venue } });
  await prisma.category.deleteMany({ where: { id: ids.category } });
  await prisma.organization.deleteMany({ where: { id: ids.organization } });
  await prisma.loginAttempt.deleteMany({ where: { attemptedAt: { gte: started } } });
  await prisma.$disconnect();
});

test("guests and attendees can't manage events", async () => {
  const body = { ...details, title: "Nope", ticketTypes: [{ name: "A", price: 1, quantity: 1 }] };
  assert.equal((await guest.call("POST", "/api/events", body)).status, 401);
  assert.equal((await student.call("POST", "/api/events", body)).status, 403);
  const event = await publish("Private");
  assert.equal((await rival.call("PATCH", `/api/events/${event.id}`, { title: "Stolen" })).status, 403);
});

test("bookings are private to their owner", async () => {
  const event = await publish("Privacy");
  const { body } = await book(student, event.ticketTypes[0].id);
  assert.equal((await guest.call("GET", `/api/bookings/${body.id}`)).status, 401);
  for (const r of [await other.call("GET", `/api/bookings/${body.id}`), await pay(other, body.id), await other.call("POST", `/api/bookings/${body.id}/cancel`)])
    assert.equal(r.status, 404);
});

test("the last seats can't be oversold", async () => {
  const event = await publish("Busy");
  const results = await Promise.all(Array.from({ length: 12 }, () => book(student, event.ticketTypes[0].id)));
  assert.equal(results.filter((r) => r.status === 201).length, 5);
  assert.equal(await remaining(event.id), 0);
});

test("a student can cancel an unpaid booking but not a paid one", async () => {
  const event = await publish("Cancel");
  const type = event.ticketTypes[0].id;
  const first = (await book(student, type, 2)).body.id;
  assert.equal(await remaining(event.id), 3);
  assert.equal((await student.call("POST", `/api/bookings/${first}/cancel`)).status, 204);
  assert.equal(await remaining(event.id), 5);
  assert.equal((await student.call("POST", `/api/bookings/${first}/cancel`)).status, 409);
  assert.equal((await pay(student, first)).status, 409);

  const second = (await book(student, type)).body.id;
  assert.equal((await pay(student, second)).status, 201);
  assert.equal((await student.call("POST", `/api/bookings/${second}/cancel`)).status, 409);
});

test("paying and cancelling at once leaves one clear result", async () => {
  const event = await publish("Race", [{ name: "General", price: 10, quantity: 50 }]);
  for (let i = 0; i < 8; i++) {
    const { id } = (await book(student, event.ticketTypes[0].id)).body;
    const [paid, cancelled] = await Promise.all([pay(student, id), student.call("POST", `/api/bookings/${id}/cancel`)]);
    const saved = await prisma.booking.findUniqueOrThrow({ where: { id }, include: { payment: true } });
    assert.equal(Number(paid.status === 201) + Number(cancelled.status === 204), 1);
    assert.equal(saved.status, paid.status === 201 ? "confirmed" : "cancelled");
    assert.equal(Boolean(saved.payment), paid.status === 201);
  }
});

test("unpaid bookings expire after 24 hours", async () => {
  const event = await publish("Expiry");
  const { id } = (await book(student, event.ticketTypes[0].id)).body;
  await prisma.booking.update({ where: { id }, data: { bookedAt: new Date(Date.now() - 23 * 36e5) } });
  assert.equal(await remaining(event.id), 4);
  await prisma.booking.update({ where: { id }, data: { bookedAt: new Date(Date.now() - 25 * 36e5) } });
  assert.equal(await remaining(event.id), 5);
});

test("ticket types can be edited without breaking bookings", async () => {
  const event = await publish("Tickets", [{ name: "General", price: 100, quantity: 5 }, { name: "VIP", price: 300, quantity: 5 }]);
  const [general, vip] = event.ticketTypes;
  const booking = (await book(student, general.id, 3)).body;
  const edit = (ticketTypes: unknown, who = organizer) => who.call("PATCH", `/api/events/${event.id}`, { ticketTypes });
  const keep = { id: general.id, name: "General", price: 100, quantity: 5 };

  assert.equal((await edit([{ ...keep, quantity: 2 }])).status, 409, "below the booked seats");
  assert.equal((await edit([{ name: "New", price: 1, quantity: 1 }])).status, 409, "removes a booked type");
  assert.equal((await edit([{ ...keep, quantity: 51 }])).status, 400, "over the venue capacity");
  assert.equal((await edit([keep, { ...keep, name: "Twin" }])).status, 400, "same id twice");
  const foreign = await publish("Foreign");
  assert.equal((await edit([keep, { id: foreign.ticketTypes[0].id, name: "X", price: 1, quantity: 1 }])).status, 400, "another event's type");
  assert.equal((await edit([keep], rival)).status, 403);

  const saved = await edit([{ ...keep, name: "Regular", price: 120, quantity: 3 }, { name: "Student", price: 50, quantity: 10 }]);
  assert.equal(saved.status, 200);
  assert.deepEqual(saved.body.ticketTypes.map((t: any) => [t.name, Number(t.price), t.quantity]), [["Student", 50, 10], ["Regular", 120, 3]]);
  assert.equal(await prisma.ticketType.count({ where: { id: vip.id } }), 0);
  assert.equal((await book(student, general.id)).status, 409, "sold out at the new size");
  assert.equal(Number((await pay(student, booking.id)).body.amount), 300, "keeps the price it was booked at");
});

test("cancelling an event refunds its bookings", async () => {
  const event = await publish("Called off");
  const { id } = (await book(student, event.ticketTypes[0].id)).body;
  await pay(student, id);
  assert.equal((await organizer.call("PATCH", `/api/events/${event.id}/status`, { status: "cancelled" })).status, 200);
  const saved = await prisma.booking.findUniqueOrThrow({ where: { id }, include: { payment: true } });
  assert.deepEqual([saved.status, saved.payment?.status], ["cancelled", "refunded"]);
});

test("password guesses are limited for each account", async () => {
  const login = (name: string, password: string) => new Client().call("POST", "/api/login", { email: `${name}-${run}@test.local`, password });
  for (let i = 0; i < 9; i++) assert.equal((await login("other", "wrong")).status, 401);
  assert.equal((await login("other", "password-1")).status, 200, "a correct sign-in clears the count");
  const tries = await Promise.all(Array.from({ length: 14 }, () => login("other", "wrong")));
  assert.ok(tries.filter((r) => r.status === 401).length <= 10);
  assert.equal((await login("other", "password-1")).status, 429);
  assert.equal((await login("rival", "password-1")).status, 200, "other accounts still work");
});
