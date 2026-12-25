using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using SevsApi.Data;
using SevsApi.Infrastructure;
using SevsApi.Models.Dtos;
using SevsApi.Models.Entities;

namespace SevsApi.Controllers;

[ApiController]
[Route("api/events")]
public class EventsController(SevsDbContext db) : ControllerBase
{
    // READ (list): GET /api/events?category=Workshop -> 200
    [HttpGet]
    public async Task<IActionResult> GetAll(string? category)
    {
        var events = await db.Events.AsNoTracking()
            .Include(e => e.Organization).Include(e => e.Category).Include(e => e.Venue).Include(e => e.TicketTypes)
            .Where(e => e.Status == Event.Published && (category == null || e.Category.Name == category))
            .OrderBy(e => e.StartTime)
            .ToListAsync();
        return Ok(events.Select(e => e.ToDto()));
    }

    // READ (one): GET /api/events/6 -> 200, or 404
    [HttpGet("{id}")]
    public async Task<IActionResult> GetOne(uint id)
    {
        var ev = await LoadEvent(id);
        return ev is null ? NotFound(new ApiError("Event not found")) : Ok(ev);
    }

    // CREATE: POST /api/events -> 201 with the new draft, or 400 / 403
    [HttpPost]
    public async Task<IActionResult> Create(CreateEventInput input)
    {
        var organizer = await db.Users.FindAsync(input.OrganizerId);
        if (organizer?.Role is not ("organizer" or "admin"))
            return StatusCode(403, new ApiError("Only organizer accounts can create events"));

        var seats = input.TicketTypes!.Sum(t => t.Quantity!.Value);
        if (await FindProblem(input, seats) is { } problem) return BadRequest(problem);

        var now = Manila.Now;
        var ev = new Event
        {
            OrganizerId = organizer.UserId,
            Status = Event.Draft,
            CreatedAt = now,
            TicketTypes = input.TicketTypes!.Select(t => new TicketType
            {
                Name = t.Name!.Trim(),
                Price = t.Price!.Value,
                Quantity = (uint)t.Quantity!.Value,
                SalesStart = now,
                SalesEnd = input.StartTime!.Value, // sales close when the event starts
            }).ToList(),
        };
        Apply(input, ev);

        db.Events.Add(ev);
        await db.SaveChangesAsync(); // one transaction: the event and its tickets are saved together
        return CreatedAtAction(nameof(GetOne), new { id = ev.EventId }, await LoadEvent(ev.EventId));
    }

    // UPDATE: PUT /api/events/11 -> 200, or 400 / 404 / 409
    [HttpPut("{id}")]
    public async Task<IActionResult> Update(uint id, EventInput input)
    {
        var ev = await db.Events.Include(e => e.TicketTypes).FirstOrDefaultAsync(e => e.EventId == id);
        if (ev is null) return NotFound(new ApiError("Event not found"));
        if (!ev.CanBeEdited || ev.EndTime <= Manila.Now) return Conflict(new ApiError("Past or cancelled events can't be edited"));
        if (await FindProblem(input, ev.TicketTypes.Sum(t => t.Quantity)) is { } problem) return BadRequest(problem);

        // Ticket sales that closed at the old start time follow the new one, and none may run past it.
        var newStart = input.StartTime!.Value;
        foreach (var t in ev.TicketTypes.Where(t => t.SalesEnd == ev.StartTime || t.SalesEnd > newStart))
        {
            if (t.SalesStart >= newStart)
                return BadRequest(ApiError.Field("startTime", $"{t.Name} tickets only go on sale after this time"));
            t.SalesEnd = newStart;
        }
        Apply(input, ev);

        await db.SaveChangesAsync(); // EF Core sends an UPDATE with only the changed columns
        return Ok(await LoadEvent(id));
    }

    // UPDATE (status only): PATCH /api/events/11/status -> 200, or 400 / 404 / 409
    [HttpPatch("{id}/status")]
    public async Task<IActionResult> ChangeStatus(uint id, EventStatusInput input)
    {
        var ev = await db.Events.FindAsync(id);
        if (ev is null) return NotFound(new ApiError("Event not found"));

        if (input.Status == Event.Published)
        {
            if (ev.Status != Event.Draft) return Conflict(new ApiError("Only drafts can be published"));
            if (ev.StartTime <= Manila.Now) return Conflict(new ApiError("Move the start to a future date before publishing"));
        }
        else
        {
            if (ev.Status != Event.Published || ev.EndTime <= Manila.Now) return Conflict(new ApiError("Only upcoming published events can be cancelled"));
            var active = await db.Bookings.CountAsync(b => b.Status != "cancelled" && b.BookingItems.Any(i => i.TicketType.EventId == id));
            if (active > 0) return Conflict(new ApiError($"{active} active booking{(active == 1 ? "" : "s")} must be cancelled and refunded first"));
        }

        ev.Status = input.Status!;
        await db.SaveChangesAsync(); // the trigger trg_events_after_update writes this change to audit_log
        return Ok(await LoadEvent(id));
    }

    // DELETE: DELETE /api/events/11 -> 204, or 404 / 409
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(uint id)
    {
        var ev = await db.Events.FindAsync(id);
        if (ev is null) return NotFound(new ApiError("Event not found"));
        if (ev.Status != Event.Draft) return Conflict(new ApiError("Only drafts can be deleted. Cancel a published event instead."));

        db.Events.Remove(ev);
        await db.SaveChangesAsync(); // its ticket types go too (ON DELETE CASCADE)
        return NoContent();
    }

    // ---------- Helpers ----------

    private async Task<EventDto?> LoadEvent(uint id)
    {
        var ev = await db.Events.AsNoTracking()
            .Include(e => e.Organization).Include(e => e.Category).Include(e => e.Venue).Include(e => e.Organizer)
            .Include(e => e.TicketTypes)
            .Include(e => e.Reviews).ThenInclude(r => r.User)
            .AsSplitQuery()
            .FirstOrDefaultAsync(e => e.EventId == id);
        if (ev is null) return null;

        // Seats left come from the database view v_ticket_availability.
        var remaining = await db.VTicketAvailabilities.AsNoTracking()
            .Where(t => t.EventId == id)
            .ToDictionaryAsync(t => t.TicketTypeId, t => (int)t.Remaining);
        return ev.ToDto(remaining);
    }

    private static void Apply(EventInput input, Event ev)
    {
        ev.Title = input.Title!.Trim();
        ev.Description = string.IsNullOrWhiteSpace(input.Description) ? null : input.Description.Trim();
        ev.OrganizationId = input.OrganizationId!.Value;
        ev.CategoryId = input.CategoryId!.Value;
        ev.VenueId = input.VenueId!.Value;
        ev.StartTime = input.StartTime!.Value;
        ev.EndTime = input.EndTime!.Value;
    }

    /// <summary>Checks the rules that need the database: the chosen records exist and the seats fit the venue.</summary>
    private async Task<ApiError?> FindProblem(EventInput input, long seats)
    {
        if (!await db.Organizations.AnyAsync(o => o.OrganizationId == input.OrganizationId)) return ApiError.Field("organizationId", "Choose an organization");
        if (!await db.Categories.AnyAsync(c => c.CategoryId == input.CategoryId)) return ApiError.Field("categoryId", "Choose a category");

        var venue = await db.Venues.AsNoTracking().FirstOrDefaultAsync(v => v.VenueId == input.VenueId);
        if (venue is null) return ApiError.Field("venueId", "Choose a venue");
        return seats > venue.Capacity
            ? ApiError.Field("venueId", $"{venue.Name} holds {venue.Capacity} people, but this event has {seats} seats")
            : null;
    }
}
