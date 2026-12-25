using Microsoft.EntityFrameworkCore;
using SevsApi.Models.Entities;

namespace SevsApi.Data;

public static class BookingQueries
{
    /// <summary>Loads a booking with everything its ticket shows: holder, payment, event, venue, host.</summary>
    public static IQueryable<Booking> WithTicketDetails(this IQueryable<Booking> bookings) => bookings
        .Include(b => b.User)
        .Include(b => b.Payment)
        .Include(b => b.BookingItems).ThenInclude(i => i.TicketType).ThenInclude(t => t.Event).ThenInclude(e => e.Venue)
        .Include(b => b.BookingItems).ThenInclude(i => i.TicketType).ThenInclude(t => t.Event).ThenInclude(e => e.Category)
        .Include(b => b.BookingItems).ThenInclude(i => i.TicketType).ThenInclude(t => t.Event).ThenInclude(e => e.Organization);
}
