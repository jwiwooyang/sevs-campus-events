import "dotenv/config";
import { PrismaPg } from "@prisma/adapter-pg";
import { PrismaClient } from "../generated/prisma/client.js";

// Prisma's pg adapter expects a UTC session: on a database set to Manila time, every date would be
// 8 hours off. The hosted database is already UTC, and its pooler may refuse startup options.
const adapter = new PrismaPg({
  connectionString: process.env.DATABASE_URL,
  ...(!process.env.VERCEL && { options: "-c timezone=UTC" }),
});
export const prisma = new PrismaClient({ adapter });
