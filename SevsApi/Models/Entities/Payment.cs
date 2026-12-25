using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class Payment
{
    public uint PaymentId { get; set; }

    public uint BookingId { get; set; }

    public decimal Amount { get; set; }

    public string Method { get; set; } = null!;

    public string Status { get; set; } = null!;

    public string? TransactionRef { get; set; }

    public DateTime? PaidAt { get; set; }

    public virtual Booking Booking { get; set; } = null!;
}
