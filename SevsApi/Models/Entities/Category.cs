using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class Category
{
    public uint CategoryId { get; set; }

    public string Name { get; set; } = null!;

    public string? Description { get; set; }

    public virtual ICollection<Event> Events { get; set; } = new List<Event>();
}
