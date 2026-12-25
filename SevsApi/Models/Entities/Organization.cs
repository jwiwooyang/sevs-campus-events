using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class Organization
{
    public uint OrganizationId { get; set; }

    public string Name { get; set; } = null!;

    public string ShortName { get; set; } = null!;

    public string? Description { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual ICollection<Event> Events { get; set; } = new List<Event>();
}
