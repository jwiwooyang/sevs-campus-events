using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class VEventSalesReport
{
    public uint EventId { get; set; }

    public string Title { get; set; } = null!;

    public string Organization { get; set; } = null!;

    public string Status { get; set; } = null!;

    public long ConfirmedBookings { get; set; }

    public decimal TicketsSold { get; set; }

    public decimal GrossRevenue { get; set; }
}
