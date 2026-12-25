using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class Review
{
    public uint ReviewId { get; set; }

    public uint UserId { get; set; }

    public uint EventId { get; set; }

    public byte Rating { get; set; }

    public string? Comment { get; set; }

    public DateTime CreatedAt { get; set; }

    public virtual Event Event { get; set; } = null!;

    public virtual User User { get; set; } = null!;
}
