using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class TicketType
{
    public uint TicketTypeId { get; set; }

    public uint EventId { get; set; }

    public string Name { get; set; } = null!;

    public decimal Price { get; set; }

    public uint Quantity { get; set; }

    public DateTime SalesStart { get; set; }

    public DateTime SalesEnd { get; set; }

    public virtual ICollection<BookingItem> BookingItems { get; set; } = new List<BookingItem>();

    public virtual Event Event { get; set; } = null!;
}
