using System.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using SevsApi.Data;
using SevsApi.Infrastructure;
using SevsApi.Models.Dtos;
using SevsApi.Models.Entities;

namespace SevsApi.Controllers;

[ApiController]
[Route("api/bookings")]
public class BookingsController(SevsDbContext db) : ControllerBase
{
    // READ: GET /api/bookings/14 -> 200, or 404
    [HttpGet("{id}")]
    public async Task<IActionResult> GetOne(uint id)
    {
        var booking = await LoadBooking(id);
        return booking is null ? NotFound(new ApiError("Booking not found")) : Ok(booking);
    }

    // CREATE: POST /api/bookings -> 201, 400 for bad input, 409 when sold out or not on sale
    [HttpPost]
    public async Task<IActionResult> Create(CreateBookingInput input)
    {
        if (!await db.Users.AnyAsync(u => u.UserId == input.UserId)) return BadRequest(ApiError.Field("userId", "Unknown user"));

        // Retry-on-failure needs the whole transaction as one unit that it can run again.
        var (booking, problem) = await db.Database.CreateExecutionStrategy().ExecuteAsync(() => HoldSeats(input));
        return problem ?? CreatedAtAction(nameof(GetOne), new { id = booking }, await LoadBooking(booking));
    }

    private async Task<(uint BookingId, IActionResult? Problem)> HoldSeats(CreateBookingInput input)
    {
        db.ChangeTracker.Clear();
        await using var transaction = await db.Database.BeginTransactionAsync();

        // Lock the ticket types first (always in id order) so two buyers can't take the same last seat.
        var types = new List<TicketType>();
        foreach (var id in input.Lines!.Select(l => l.TicketTypeId!.Value).Order())
            types.AddRange(await db.TicketTypes
                .FromSql($"SELECT * FROM ticket_types WHERE ticket_type_id = {id} FOR UPDATE")
                .AsNoTracking().ToListAsync());

        if (types.Count != input.Lines!.Count) return (0, BadRequest(ApiError.Field("lines", "Unknown ticket type")));
        if (types.Select(t => t.EventId).Distinct().Count() > 1)
            return (0, BadRequest(ApiError.Field("lines", "A booking covers one event only")));

        var status = await db.Events.Where(e => e.EventId == types[0].EventId).Select(e => e.Status).FirstAsync();
        if (status != Event.Published) return (0, Conflict(new ApiError("This event is not open for booking")));

        var now = Manila.Now;
        var booking = new Booking { UserId = input.UserId!.Value, Status = "pending", BookedAt = now };
        foreach (var line in input.Lines!)
        {
            var type = types.Single(t => t.TicketTypeId == line.TicketTypeId);
            if (now < type.SalesStart || now > type.SalesEnd)
                return (0, Conflict(new ApiError($"{type.Name} tickets are not on sale")));

            var sold = await db.BookingItems
                .Where(i => i.TicketTypeId == type.TicketTypeId && i.Booking.Status != "cancelled")
                .SumAsync(i => (long)i.Quantity);
            if (sold + line.Quantity > type.Quantity)
                return (0, Conflict(new ApiError($"Not enough {type.Name} tickets left")));

            // The price is copied, so a later price change never alters an old booking.
            booking.BookingItems.Add(new BookingItem { TicketTypeId = type.TicketTypeId, Quantity = (uint)line.Quantity!.Value, UnitPrice = type.Price });
        }

        db.Bookings.Add(booking);
        await db.SaveChangesAsync();
        await transaction.CommitAsync();
        return (booking.BookingId, null);
    }

    // CREATE: POST /api/bookings/14/pay -> 201, or 400 / 404 / 409
    [HttpPost("{id}/pay")]
    public async Task<IActionResult> Pay(uint id, PaymentInput input)
    {
        if (!await db.Bookings.AnyAsync(b => b.BookingId == id)) return NotFound(new ApiError("Booking not found"));

        // The stored procedure records the payment and confirms the booking in one transaction.
        await db.Database.ExecuteSqlAsync($"CALL sp_process_payment({id}, {input.Method}, {input.TransactionRef})");

        var payment = await db.Payments.AsNoTracking().FirstAsync(p => p.BookingId == id);
        return CreatedAtAction(nameof(GetOne), new { id }, payment.ToDto());
    }

    // UPDATE: POST /api/bookings/14/cancel -> 200, or 404 / 409
    [HttpPost("{id}/cancel")]
    public async Task<IActionResult> Cancel(uint id)
    {
        if (!await db.Bookings.AnyAsync(b => b.BookingId == id)) return NotFound(new ApiError("Booking not found"));

        // The stored procedure gives the seats back and marks a payment as refunded in one transaction.
        await db.Database.ExecuteSqlAsync($"CALL sp_cancel_booking({id})");
        return Ok(await LoadBooking(id));
    }

    private async Task<BookingDto?> LoadBooking(uint id) =>
        (await db.Bookings.AsNoTracking().WithTicketDetails().FirstOrDefaultAsync(b => b.BookingId == id))?.ToDto();
}
