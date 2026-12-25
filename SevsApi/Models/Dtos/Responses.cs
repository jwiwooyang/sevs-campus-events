using SevsApi.Models.Entities;

namespace SevsApi.Models.Dtos;

// What the API sends back. Entities are never returned directly: that would leak columns
// such as password_hash and loop forever through the navigation properties.

public record UserDto(uint Id, string FirstName, string LastName, string Role);
public record PersonDto(uint Id, string FirstName, string LastName);
public record OrganizationDto(uint Id, string Name, string ShortName, string? Description);
public record CategoryDto(uint Id, string Name, string? Description);
public record VenueDto(uint Id, string Name, string Building, string? Room, uint Capacity);
public record TicketTypeDto(uint Id, uint EventId, string Name, decimal Price, uint Quantity, DateTime SalesStart, DateTime SalesEnd, int? Remaining);
public record ReviewDto(uint Id, byte Rating, string? Comment, string FirstName);
public record PaymentDto(uint Id, decimal Amount, string Method, string Status, string? TransactionRef, DateTime? PaidAt);

public record EventDto(
    uint Id, string Title, string? Description, DateTime StartTime, DateTime EndTime, string Status,
    OrganizationDto Organization, CategoryDto Category, VenueDto Venue, PersonDto? Organizer,
    IEnumerable<TicketTypeDto>? TicketTypes, IEnumerable<ReviewDto>? Reviews);

/// <summary>An event on the organizer's Manage page, with its sales figures.</summary>
public record ManagedEventDto(EventDto Event, int TicketsSold, decimal Revenue);

public record BookedTicketDto(uint Id, string Name, EventDto Event);
public record BookingItemDto(uint Id, uint TicketTypeId, uint Quantity, decimal UnitPrice, BookedTicketDto TicketType);
public record BookingDto(uint Id, string Status, DateTime BookedAt, PersonDto User, IEnumerable<BookingItemDto> Items, PaymentDto? Payment);

public static class Mapping
{
    public static OrganizationDto ToDto(this Organization o) => new(o.OrganizationId, o.Name, o.ShortName, o.Description);
    public static CategoryDto ToDto(this Category c) => new(c.CategoryId, c.Name, c.Description);
    public static VenueDto ToDto(this Venue v) => new(v.VenueId, v.Name, v.Building, v.Room, v.Capacity);
    public static PersonDto ToPersonDto(this User u) => new(u.UserId, u.FirstName, u.LastName);
    public static PaymentDto ToDto(this Payment p) => new(p.PaymentId, p.Amount, p.Method, p.Status, p.TransactionRef, p.PaidAt);

    public static TicketTypeDto ToDto(this TicketType t, int? remaining = null) =>
        new(t.TicketTypeId, t.EventId, t.Name, t.Price, t.Quantity, t.SalesStart, t.SalesEnd, remaining);

    /// <param name="remaining">Seats left per ticket type id, when the caller looked them up.</param>
    public static EventDto ToDto(this Event e, IReadOnlyDictionary<uint, int>? remaining = null, bool withTickets = true) => new(
        e.EventId, e.Title, e.Description, e.StartTime, e.EndTime, e.Status,
        e.Organization.ToDto(), e.Category.ToDto(), e.Venue.ToDto(), e.Organizer?.ToPersonDto(),
        withTickets ? e.TicketTypes.OrderBy(t => t.Price).Select(t => t.ToDto(remaining?.GetValueOrDefault(t.TicketTypeId))) : null,
        withTickets ? e.Reviews.Where(r => r.User is not null).Select(r => new ReviewDto(r.ReviewId, r.Rating, r.Comment, r.User.FirstName)) : null);

    public static BookingDto ToDto(this Booking b) => new(
        b.BookingId, b.Status, b.BookedAt, b.User.ToPersonDto(),
        b.BookingItems.Select(i => new BookingItemDto(i.BookingItemId, i.TicketTypeId, i.Quantity, i.UnitPrice,
            new BookedTicketDto(i.TicketTypeId, i.TicketType.Name, i.TicketType.Event.ToDto(withTickets: false)))),
        b.Payment?.ToDto());
}
