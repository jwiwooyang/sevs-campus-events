using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using SevsApi.Data;
using SevsApi.Infrastructure;
using SevsApi.Models.Dtos;

namespace SevsApi.Controllers;

[ApiController]
[Route("api/users")]
public class UsersController(SevsDbContext db) : ControllerBase
{
    // GET /api/users: the demo account switcher (stands in for a login)
    [HttpGet]
    public async Task<IActionResult> GetAll() => Ok(await db.Users.AsNoTracking()
        .OrderBy(u => u.UserId)
        .Select(u => new UserDto(u.UserId, u.FirstName, u.LastName, u.Role))
        .ToListAsync());

    // GET /api/users/2/bookings: My Tickets, newest first
    [HttpGet("{id}/bookings")]
    public async Task<IActionResult> GetBookings(uint id)
    {
        if (!await db.Users.AnyAsync(u => u.UserId == id)) return NotFound(new ApiError("User not found"));

        var bookings = await db.Bookings.AsNoTracking()
            .WithTicketDetails()
            .Where(b => b.UserId == id)
            .OrderByDescending(b => b.BookedAt).ThenByDescending(b => b.BookingId)
            .ToListAsync();
        return Ok(bookings.Select(b => b.ToDto()));
    }

    // GET /api/users/1/events: every event this organizer manages, drafts included, with sales figures
    [HttpGet("{id}/events")]
    public async Task<IActionResult> GetManagedEvents(uint id)
    {
        if (!await db.Users.AnyAsync(u => u.UserId == id)) return NotFound(new ApiError("User not found"));

        var events = await db.Events.AsNoTracking()
            .Include(e => e.Organization).Include(e => e.Category).Include(e => e.Venue).Include(e => e.TicketTypes)
            .Where(e => e.OrganizerId == id)
            .OrderByDescending(e => e.StartTime)
            .ToListAsync();

        // The sales figures come from the database view v_event_sales_report.
        var ids = events.Select(e => e.EventId).ToList();
        var sales = await db.VEventSalesReports.AsNoTracking()
            .Where(r => ids.Contains(r.EventId))
            .ToDictionaryAsync(r => r.EventId);

        return Ok(events.Select(e => new ManagedEventDto(e.ToDto(), (int)sales[e.EventId].TicketsSold, sales[e.EventId].GrossRevenue)));
    }
}
