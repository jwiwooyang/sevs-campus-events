using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class Venue
{
    public uint VenueId { get; set; }

    public string Name { get; set; } = null!;

    public string Building { get; set; } = null!;

    public string? Room { get; set; }

    public uint Capacity { get; set; }

    public virtual ICollection<Event> Events { get; set; } = new List<Event>();
}
