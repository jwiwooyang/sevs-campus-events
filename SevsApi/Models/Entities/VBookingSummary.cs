using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class VBookingSummary
{
    public uint BookingId { get; set; }

    public uint UserId { get; set; }

    public string Attendee { get; set; } = null!;

    public string EventTitle { get; set; } = null!;

    public DateTime StartTime { get; set; }

    public string BookingStatus { get; set; } = null!;

    public decimal? Tickets { get; set; }

    public decimal? TotalAmount { get; set; }

    public string PaymentStatus { get; set; } = null!;

    public string? PaymentMethod { get; set; }
}
