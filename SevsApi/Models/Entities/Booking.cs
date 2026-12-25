using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class Booking
{
    public uint BookingId { get; set; }

    public uint UserId { get; set; }

    public string Status { get; set; } = null!;

    public DateTime BookedAt { get; set; }

    public virtual ICollection<BookingItem> BookingItems { get; set; } = new List<BookingItem>();

    public virtual Payment? Payment { get; set; }

    public virtual User User { get; set; } = null!;
}
