using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class Event
{
    public uint EventId { get; set; }

    public uint OrganizerId { get; set; }

    public uint OrganizationId { get; set; }

    public uint VenueId { get; set; }

    public uint CategoryId { get; set; }

    public string Title { get; set; } = null!;

    public string? Description { get; set; }

    public DateTime StartTime { get; set; }

    public DateTime EndTime { get; set; }

    public string Status { get; set; } = null!;

    public DateTime CreatedAt { get; set; }

    public virtual Category Category { get; set; } = null!;

    public virtual Organization Organization { get; set; } = null!;

    public virtual User Organizer { get; set; } = null!;

    public virtual ICollection<Review> Reviews { get; set; } = new List<Review>();

    public virtual ICollection<TicketType> TicketTypes { get; set; } = new List<TicketType>();

    public virtual Venue Venue { get; set; } = null!;
}
