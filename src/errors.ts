// An error whose message is safe to show to the user, with the HTTP status to send.
export class ApiError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

// Ids are PostgreSQL integers: anything else is a bad request, not a database error.
export function toId(value: unknown, name = "id"): number {
  const id = typeof value === "string" && /^\d+$/.test(value) ? Number(value) : value;
  if (typeof id !== "number" || !Number.isInteger(id) || id < 1 || id > 2147483647)
    throw new ApiError(400, `Invalid ${name}`);
  return id;
}
