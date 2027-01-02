import { createInterface } from "node:readline/promises";
import { hashPassword } from "./auth.js";
import { prisma } from "./db.js";

// Gives an existing account a password: npm run set-password -- carla@school.edu
const email = process.argv[2]?.toLowerCase();
const rl = createInterface({ input: process.stdin, output: process.stdout });
const password = email ? await rl.question(`New password for ${email} (shown as you type): `) : "";
rl.close();
if (!email || password.length < 8) {
  console.error("Usage: npm run set-password -- <email>   (the password needs at least 8 characters)");
  process.exitCode = 1;
} else {
  const user = await prisma.user.findUnique({ where: { email } });
  if (!user) {
    console.error(`No account uses ${email}`);
    process.exitCode = 1;
  } else {
    await prisma.$transaction([
      prisma.user.update({ where: { id: user.id }, data: { passwordHash: await hashPassword(password) } }),
      prisma.session.deleteMany({ where: { userId: user.id } }), // signs out every device
    ]);
    console.log(`Password set for ${email}`);
  }
}
await prisma.$disconnect();
