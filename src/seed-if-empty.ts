import { prisma } from "./db.js";

// Used by the Vercel build: load the demo data only when the database is empty,
// so redeploys never wipe bookings made on the live site.
const users = await prisma.user.count();
if (users === 0) {
  console.log("Empty database: loading demo data");
  await import("./seed.js");
} else {
  console.log(`Database already has ${users} users: skipping seed`);
  await prisma.$disconnect();
}
