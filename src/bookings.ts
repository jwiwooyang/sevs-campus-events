import { prisma } from "./db.js";

type Line = { ticketTypeId: number; quantity: number };

// Creates a booking for one event, never overselling (BR4) and copying the price (BR8).
export async function createBooking(userId: number, lines: Line[]) {
  return prisma.$transaction(async (tx) => {
    const ids = lines.map((l) => l.ticketTypeId);

    // Lock the ticket type rows so two checkouts cannot sell the same last seat.
    await tx.$queryRaw`SELECT ticket_type_id FROM ticket_types
                       WHERE ticket_type_id = ANY(${ids}) FOR UPDATE`;

    const types = await tx.ticketType.findMany({ where: { id: { in: ids } } });
    if (types.length !== ids.length) throw new Error("Unknown ticket type");
    if (new Set(types.map((t) => t.eventId)).size !== 1)
      throw new Error("A booking covers one event only");

    const now = new Date();
    for (const line of lines) {
      const type = types.find((t) => t.id === line.ticketTypeId)!;
      if (now < type.salesStart || now > type.salesEnd)
        throw new Error(`${type.name} tickets are not on sale`);

      const sold = await tx.bookingItem.aggregate({
        _sum: { quantity: true },
        where: { ticketTypeId: type.id, booking: { status: { not: "cancelled" } } },
      });
      if ((sold._sum.quantity ?? 0) + line.quantity > type.quantity)
        throw new Error(`Not enough ${type.name} tickets left`);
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
export async function payBooking(bookingId: number, method: "card" | "gcash" | "cash", transactionRef: string) {
  return prisma.$transaction(async (tx) => {
    const items = await tx.bookingItem.findMany({ where: { bookingId } });
    const amount = items.reduce((sum, i) => sum + Number(i.unitPrice) * i.quantity, 0);
    const payment = await tx.payment.create({
      data: { bookingId, amount, method, status: "paid", transactionRef, paidAt: new Date() },
    });
    await tx.booking.update({ where: { id: bookingId }, data: { status: "confirmed" } });
    return payment;
  });
}
