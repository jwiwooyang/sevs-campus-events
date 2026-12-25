using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class VTicketAvailability
{
    public uint TicketTypeId { get; set; }

    public uint EventId { get; set; }

    public string EventTitle { get; set; } = null!;

    public string TicketType { get; set; } = null!;

    public decimal Price { get; set; }

    public uint TotalSeats { get; set; }

    public decimal Sold { get; set; }

    public decimal Remaining { get; set; }

    public DateTime SalesStart { get; set; }

    public DateTime SalesEnd { get; set; }
}
