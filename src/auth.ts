import { createHash, randomBytes, scrypt, timingSafeEqual } from "node:crypto";
import type { Request, Response } from "express";
import { prisma } from "./db.js";
import { ApiError } from "./errors.js";

const COOKIE = "sevs_session";
const SESSION_MS = 7 * 864e5;

const derive = (password: string, salt: string) =>
  new Promise<Buffer>((resolve, reject) => scrypt(password, salt, 64, (err, key) => (err ? reject(err) : resolve(key))));

export async function hashPassword(password: string) {
  const salt = randomBytes(16).toString("hex");
  return `scrypt$${salt}$${(await derive(password, salt)).toString("hex")}`;
}

async function checkPassword(password: string, stored: string) {
  const [kind, salt, hash] = stored.split("$");
  // Accounts without a usable hash can't sign in. The work is still done, so timing doesn't reveal them.
  const key = await derive(password, salt ?? "none");
  return kind === "scrypt" && hash?.length === 128 && timingSafeEqual(key, Buffer.from(hash, "hex"));
}

// Only a hash of the session token is stored, so a leaked table can't be used to sign in.
const tokenHash = (token: string) => createHash("sha256").update(token).digest("hex");
const readToken = (req: Request) =>
  req.headers.cookie?.split(";").map((c) => c.trim()).find((c) => c.startsWith(`${COOKIE}=`))?.slice(COOKIE.length + 1);
const cookieOptions = { httpOnly: true, sameSite: "lax", secure: Boolean(process.env.VERCEL), path: "/" } as const;

const publicUser = { id: true, firstName: true, lastName: true, role: true } as const;

async function startSession(res: Response, userId: number) {
  const token = randomBytes(32).toString("base64url");
  await prisma.session.deleteMany({ where: { expiresAt: { lte: new Date() } } });
  await prisma.session.create({ data: { tokenHash: tokenHash(token), userId, expiresAt: new Date(Date.now() + SESSION_MS) } });
  res.cookie(COOKIE, token, { ...cookieOptions, maxAge: SESSION_MS });
}

const text = (value: unknown, label: string, max: number) => {
  if (typeof value !== "string" || !value.trim() || value.trim().length > max) throw new ApiError(400, `Enter your ${label} (up to ${max} characters)`);
  return value.trim();
};

const WINDOW_MS = 15 * 6e4;
const MAX_PER_ACCOUNT = 10; // per email and network, so a stranger elsewhere can't lock someone out
const MAX_PER_NETWORK = 100; // campus Wi-Fi shares one address, so this is generous

const hash = (value: string) => createHash("sha256").update(value).digest("hex");
// Vercel sets x-real-ip itself. Anywhere else a visitor could fake it, so use the connection's address.
const networkOf = (req: Request) => (process.env.VERCEL && req.get("x-real-ip")) || req.socket.remoteAddress || "unknown";

// Counts this try before checking the password, so many tries at once can't slip past the limit.
async function limitAttempts(keys: [key: string, max: number][]) {
  const since = new Date(Date.now() - WINDOW_MS);
  await prisma.loginAttempt.deleteMany({ where: { attemptedAt: { lt: since } } });
  await prisma.loginAttempt.createMany({ data: keys.map(([key]) => ({ keyHash: hash(key) })) });
  for (const [key, max] of keys)
    if ((await prisma.loginAttempt.count({ where: { keyHash: hash(key), attemptedAt: { gte: since } } })) > max)
      throw new ApiError(429, "Too many tries. Wait 15 minutes, then try again.");
}

export async function signUp(req: Request, res: Response, body: any) {
  const firstName = text(body?.firstName, "first name", 50);
  const lastName = text(body?.lastName, "last name", 50);
  const email = text(body?.email, "email", 120).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) throw new ApiError(400, "Enter a valid email");
  const password = body?.password;
  if (typeof password !== "string" || password.length < 8 || password.length > 200) throw new ApiError(400, "Use a password of 8 to 200 characters");
  await limitAttempts([[`signup|${networkOf(req)}`, MAX_PER_NETWORK]]);
  if (await prisma.user.findUnique({ where: { email } })) throw new ApiError(409, "That email already has an account");
  // Sign-up always makes an attendee: organizers are set up by the team.
  const user = await prisma.user.create({ data: { firstName, lastName, email, passwordHash: await hashPassword(password) }, select: publicUser });
  await startSession(res, user.id);
  return user;
}

export async function signIn(req: Request, res: Response, body: any) {
  const email = typeof body?.email === "string" ? body.email.trim().toLowerCase() : "";
  const password = typeof body?.password === "string" ? body.password.slice(0, 200) : "";
  const account = `login|${email}|${networkOf(req)}`;
  await limitAttempts([[account, MAX_PER_ACCOUNT], [`login|${networkOf(req)}`, MAX_PER_NETWORK]]);
  const found = await prisma.user.findUnique({ where: { email } });
  const ok = await checkPassword(password, found?.passwordHash ?? "");
  if (!found || !ok) throw new ApiError(401, "Wrong email or password");
  await prisma.loginAttempt.deleteMany({ where: { keyHash: hash(account) } });
  await startSession(res, found.id);
  return { id: found.id, firstName: found.firstName, lastName: found.lastName, role: found.role };
}

export async function signOut(req: Request, res: Response) {
  const token = readToken(req);
  if (token) await prisma.session.deleteMany({ where: { tokenHash: tokenHash(token) } });
  res.clearCookie(COOKIE, cookieOptions);
}

export async function currentUser(req: Request) {
  const token = readToken(req);
  if (!token) return null;
  const session = await prisma.session.findUnique({ where: { tokenHash: tokenHash(token) }, include: { user: { select: publicUser } } });
  return session && session.expiresAt > new Date() ? session.user : null;
}

export async function requireUser(req: Request) {
  const user = await currentUser(req);
  if (!user) throw new ApiError(401, "Sign in first");
  return user;
}

export async function requireOrganizer(req: Request) {
  const user = await requireUser(req);
  if (user.role !== "organizer" && user.role !== "admin") throw new ApiError(403, "Only organizers can manage events");
  return user;
}
