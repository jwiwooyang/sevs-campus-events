using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class VEventCatalog
{
    public uint EventId { get; set; }

    public string Title { get; set; } = null!;

    public string Organization { get; set; } = null!;

    public string Category { get; set; } = null!;

    public string Venue { get; set; } = null!;

    public string Building { get; set; } = null!;

    public DateTime StartTime { get; set; }

    public DateTime EndTime { get; set; }

    public decimal? PriceFrom { get; set; }

    public decimal? TotalSeats { get; set; }
}
