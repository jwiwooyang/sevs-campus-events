using Microsoft.EntityFrameworkCore;
using SevsApi.Models.Entities;

namespace SevsApi.Data;

// Hand-written half of the partial class. Re-running the scaffold with --force replaces
// SevsDbContext.cs but never touches this file.
public partial class SevsDbContext
{
    partial void OnModelCreatingPartial(ModelBuilder modelBuilder)
    {
        // The MySQL provider scaffolds DECIMAL(10,2) without its scale. Put the centavos back.
        modelBuilder.Entity<TicketType>().Property(t => t.Price).HasPrecision(10, 2);
        modelBuilder.Entity<BookingItem>().Property(i => i.UnitPrice).HasPrecision(10, 2);
        modelBuilder.Entity<Payment>().Property(p => p.Amount).HasPrecision(10, 2);
    }
}
