using System;
using System.Collections.Generic;

namespace SevsApi.Models.Entities;

public partial class VUserDirectory
{
    public uint UserId { get; set; }

    public string FullName { get; set; } = null!;

    public string Email { get; set; } = null!;

    public string Role { get; set; } = null!;

    public DateTime CreatedAt { get; set; }
}
