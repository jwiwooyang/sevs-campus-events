using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class AuditLog
{
    public ulong AuditId { get; set; }

    public string TableName { get; set; } = null!;

    public uint RecordId { get; set; }

    public string Action { get; set; } = null!;

    public string? OldValue { get; set; }

    public string? NewValue { get; set; }

    public string ChangedBy { get; set; } = null!;

    public DateTime ChangedAt { get; set; }
}
