using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class BookingItem
{
    public uint BookingItemId { get; set; }

    public uint BookingId { get; set; }

    public uint TicketTypeId { get; set; }

    public uint Quantity { get; set; }

    public decimal UnitPrice { get; set; }

    public virtual Booking Booking { get; set; } = null!;

    public virtual TicketType TicketType { get; set; } = null!;
}
