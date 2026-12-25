using System;
using System.Collections.Generic;
using Microsoft.EntityFrameworkCore;
using SevsApi.Models.Entities;

namespace SevsApi.Data;

public partial class SevsDbContext : DbContext
{
    public SevsDbContext(DbContextOptions<SevsDbContext> options)
        : base(options)
    {
    }

    public virtual DbSet<AuditLog> AuditLogs { get; set; }

    public virtual DbSet<Booking> Bookings { get; set; }

    public virtual DbSet<BookingItem> BookingItems { get; set; }

    public virtual DbSet<Category> Categories { get; set; }

    public virtual DbSet<Event> Events { get; set; }

    public virtual DbSet<Organization> Organizations { get; set; }

    public virtual DbSet<Payment> Payments { get; set; }

    public virtual DbSet<Review> Reviews { get; set; }

    public virtual DbSet<TicketType> TicketTypes { get; set; }

    public virtual DbSet<User> Users { get; set; }

    public virtual DbSet<VBookingSummary> VBookingSummaries { get; set; }

    public virtual DbSet<VEventCatalog> VEventCatalogs { get; set; }

    public virtual DbSet<VEventSalesReport> VEventSalesReports { get; set; }

    public virtual DbSet<VTicketAvailability> VTicketAvailabilities { get; set; }

    public virtual DbSet<VUserDirectory> VUserDirectories { get; set; }

    public virtual DbSet<Venue> Venues { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<AuditLog>(entity =>
        {
            entity.HasKey(e => e.AuditId).HasName("PRIMARY");

            entity.ToTable("audit_log");

            entity.HasIndex(e => new { e.TableName, e.RecordId }, "idx_audit_table_record");

            entity.Property(e => e.AuditId).HasColumnName("audit_id");
            entity.Property(e => e.Action)
                .HasColumnType("enum('INSERT','UPDATE','DELETE')")
                .HasColumnName("action");
            entity.Property(e => e.ChangedAt)
                .HasDefaultValueSql("CURRENT_TIMESTAMP")
                .HasColumnType("datetime")
                .HasColumnName("changed_at");
            entity.Property(e => e.ChangedBy)
                .HasMaxLength(100)
                .HasColumnName("changed_by");
            entity.Property(e => e.NewValue)
                .HasMaxLength(255)
                .HasColumnName("new_value");
            entity.Property(e => e.OldValue)
                .HasMaxLength(255)
                .HasColumnName("old_value");
            entity.Property(e => e.RecordId).HasColumnName("record_id");
            entity.Property(e => e.TableName)
                .HasMaxLength(64)
                .HasColumnName("table_name");
        });

        modelBuilder.Entity<Booking>(entity =>
        {
            entity.HasKey(e => e.BookingId).HasName("PRIMARY");

            entity.ToTable("bookings");

            entity.HasIndex(e => e.UserId, "fk_bookings_user");

            entity.HasIndex(e => e.Status, "idx_bookings_status");

            entity.Property(e => e.BookingId).HasColumnName("booking_id");
            entity.Property(e => e.BookedAt)
                .HasDefaultValueSql("CURRENT_TIMESTAMP")
                .HasColumnType("datetime")
                .HasColumnName("booked_at");
            entity.Property(e => e.Status)
                .HasDefaultValueSql("'pending'")
                .HasColumnType("enum('pending','confirmed','cancelled')")
                .HasColumnName("status");
            entity.Property(e => e.UserId).HasColumnName("user_id");

            entity.HasOne(d => d.User).WithMany(p => p.Bookings)
                .HasForeignKey(d => d.UserId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("fk_bookings_user");
        });

        modelBuilder.Entity<BookingItem>(entity =>
        {
            entity.HasKey(e => e.BookingItemId).HasName("PRIMARY");

            entity.ToTable("booking_items");

            entity.HasIndex(e => e.TicketTypeId, "fk_bi_ticket_type");

            entity.HasIndex(e => new { e.BookingId, e.TicketTypeId }, "uq_bi_booking_type").IsUnique();

            entity.Property(e => e.BookingItemId).HasColumnName("booking_item_id");
            entity.Property(e => e.BookingId).HasColumnName("booking_id");
            entity.Property(e => e.Quantity).HasColumnName("quantity");
            entity.Property(e => e.TicketTypeId).HasColumnName("ticket_type_id");
            entity.Property(e => e.UnitPrice)
                .HasPrecision(10)
                .HasColumnName("unit_price");

            entity.HasOne(d => d.Booking).WithMany(p => p.BookingItems)
                .HasForeignKey(d => d.BookingId)
                .HasConstraintName("fk_bi_booking");

            entity.HasOne(d => d.TicketType).WithMany(p => p.BookingItems)
                .HasForeignKey(d => d.TicketTypeId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("fk_bi_ticket_type");
        });

        modelBuilder.Entity<Category>(entity =>
        {
            entity.HasKey(e => e.CategoryId).HasName("PRIMARY");

            entity.ToTable("categories");

            entity.HasIndex(e => e.Name, "uq_categories_name").IsUnique();

            entity.Property(e => e.CategoryId).HasColumnName("category_id");
            entity.Property(e => e.Description)
                .HasColumnType("text")
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(50)
                .HasColumnName("name");
        });

        modelBuilder.Entity<Event>(entity =>
        {
            entity.HasKey(e => e.EventId).HasName("PRIMARY");

            entity.ToTable("events");

            entity.HasIndex(e => e.CategoryId, "fk_events_category");

            entity.HasIndex(e => e.OrganizationId, "fk_events_organization");

            entity.HasIndex(e => e.OrganizerId, "fk_events_organizer");

            entity.HasIndex(e => e.VenueId, "fk_events_venue");

            entity.HasIndex(e => e.StartTime, "idx_events_start_time");

            entity.HasIndex(e => new { e.Status, e.StartTime }, "idx_events_status_start");

            entity.Property(e => e.EventId).HasColumnName("event_id");
            entity.Property(e => e.CategoryId).HasColumnName("category_id");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("CURRENT_TIMESTAMP")
                .HasColumnType("datetime")
                .HasColumnName("created_at");
            entity.Property(e => e.Description)
                .HasColumnType("text")
                .HasColumnName("description");
            entity.Property(e => e.EndTime)
                .HasColumnType("datetime")
                .HasColumnName("end_time");
            entity.Property(e => e.OrganizationId).HasColumnName("organization_id");
            entity.Property(e => e.OrganizerId).HasColumnName("organizer_id");
            entity.Property(e => e.StartTime)
                .HasColumnType("datetime")
                .HasColumnName("start_time");
            entity.Property(e => e.Status)
                .HasDefaultValueSql("'draft'")
                .HasColumnType("enum('draft','published','cancelled','completed')")
                .HasColumnName("status");
            entity.Property(e => e.Title)
                .HasMaxLength(150)
                .HasColumnName("title");
            entity.Property(e => e.VenueId).HasColumnName("venue_id");

            entity.HasOne(d => d.Category).WithMany(p => p.Events)
                .HasForeignKey(d => d.CategoryId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("fk_events_category");

            entity.HasOne(d => d.Organization).WithMany(p => p.Events)
                .HasForeignKey(d => d.OrganizationId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("fk_events_organization");

            entity.HasOne(d => d.Organizer).WithMany(p => p.Events)
                .HasForeignKey(d => d.OrganizerId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("fk_events_organizer");

            entity.HasOne(d => d.Venue).WithMany(p => p.Events)
                .HasForeignKey(d => d.VenueId)
                .OnDelete(DeleteBehavior.Restrict)
                .HasConstraintName("fk_events_venue");
        });

        modelBuilder.Entity<Organization>(entity =>
        {
            entity.HasKey(e => e.OrganizationId).HasName("PRIMARY");

            entity.ToTable("organizations");

            entity.HasIndex(e => e.Name, "uq_org_name").IsUnique();

            entity.HasIndex(e => e.ShortName, "uq_org_short").IsUnique();

            entity.Property(e => e.OrganizationId).HasColumnName("organization_id");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("CURRENT_TIMESTAMP")
                .HasColumnType("datetime")
                .HasColumnName("created_at");
            entity.Property(e => e.Description)
                .HasColumnType("text")
                .HasColumnName("description");
            entity.Property(e => e.Name)
                .HasMaxLength(120)
                .HasColumnName("name");
            entity.Property(e => e.ShortName)
                .HasMaxLength(20)
                .HasColumnName("short_name");
        });

        modelBuilder.Entity<Payment>(entity =>
        {
            entity.HasKey(e => e.PaymentId).HasName("PRIMARY");

            entity.ToTable("payments");

            entity.HasIndex(e => e.BookingId, "uq_payments_booking").IsUnique();

            entity.HasIndex(e => e.TransactionRef, "uq_payments_ref").IsUnique();

            entity.Property(e => e.PaymentId).HasColumnName("payment_id");
            entity.Property(e => e.Amount)
                .HasPrecision(10)
                .HasColumnName("amount");
            entity.Property(e => e.BookingId).HasColumnName("booking_id");
            entity.Property(e => e.Method)
                .HasColumnType("enum('card','gcash','cash')")
                .HasColumnName("method");
            entity.Property(e => e.PaidAt)
                .HasColumnType("datetime")
                .HasColumnName("paid_at");
            entity.Property(e => e.Status)
                .HasDefaultValueSql("'pending'")
                .HasColumnType("enum('pending','paid','failed','refunded')")
                .HasColumnName("status");
            entity.Property(e => e.TransactionRef)
                .HasMaxLength(100)
                .HasColumnName("transaction_ref");

            entity.HasOne(d => d.Booking).WithOne(p => p.Payment)
                .HasForeignKey<Payment>(d => d.BookingId)
                .HasConstraintName("fk_payments_booking");
        });

        modelBuilder.Entity<Review>(entity =>
        {
            entity.HasKey(e => e.ReviewId).HasName("PRIMARY");

            entity.ToTable("reviews");

            entity.HasIndex(e => e.EventId, "fk_reviews_event");

            entity.HasIndex(e => new { e.UserId, e.EventId }, "uq_reviews_user_event").IsUnique();

            entity.Property(e => e.ReviewId).HasColumnName("review_id");
            entity.Property(e => e.Comment)
                .HasColumnType("text")
                .HasColumnName("comment");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("CURRENT_TIMESTAMP")
                .HasColumnType("datetime")
                .HasColumnName("created_at");
            entity.Property(e => e.EventId).HasColumnName("event_id");
            entity.Property(e => e.Rating).HasColumnName("rating");
            entity.Property(e => e.UserId).HasColumnName("user_id");

            entity.HasOne(d => d.Event).WithMany(p => p.Reviews)
                .HasForeignKey(d => d.EventId)
                .HasConstraintName("fk_reviews_event");

            entity.HasOne(d => d.User).WithMany(p => p.Reviews)
                .HasForeignKey(d => d.UserId)
                .HasConstraintName("fk_reviews_user");
        });

        modelBuilder.Entity<TicketType>(entity =>
        {
            entity.HasKey(e => e.TicketTypeId).HasName("PRIMARY");

            entity.ToTable("ticket_types");

            entity.HasIndex(e => new { e.EventId, e.Name }, "uq_tt_event_name").IsUnique();

            entity.Property(e => e.TicketTypeId).HasColumnName("ticket_type_id");
            entity.Property(e => e.EventId).HasColumnName("event_id");
            entity.Property(e => e.Name)
                .HasMaxLength(50)
                .HasColumnName("name");
            entity.Property(e => e.Price)
                .HasPrecision(10)
                .HasColumnName("price");
            entity.Property(e => e.Quantity).HasColumnName("quantity");
            entity.Property(e => e.SalesEnd)
                .HasColumnType("datetime")
                .HasColumnName("sales_end");
            entity.Property(e => e.SalesStart)
                .HasColumnType("datetime")
                .HasColumnName("sales_start");

            entity.HasOne(d => d.Event).WithMany(p => p.TicketTypes)
                .HasForeignKey(d => d.EventId)
                .HasConstraintName("fk_tt_event");
        });

        modelBuilder.Entity<User>(entity =>
        {
            entity.HasKey(e => e.UserId).HasName("PRIMARY");

            entity.ToTable("users");

            entity.HasIndex(e => e.Email, "uq_users_email").IsUnique();

            entity.Property(e => e.UserId).HasColumnName("user_id");
            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("CURRENT_TIMESTAMP")
                .HasColumnType("datetime")
                .HasColumnName("created_at");
            entity.Property(e => e.Email)
                .HasMaxLength(120)
                .HasColumnName("email");
            entity.Property(e => e.FirstName)
                .HasMaxLength(50)
                .HasColumnName("first_name");
            entity.Property(e => e.LastName)
                .HasMaxLength(50)
                .HasColumnName("last_name");
            entity.Property(e => e.PasswordHash)
                .HasMaxLength(255)
                .HasColumnName("password_hash");
            entity.Property(e => e.Role)
                .HasDefaultValueSql("'attendee'")
                .HasColumnType("enum('attendee','organizer','admin')")
                .HasColumnName("role");
        });

        modelBuilder.Entity<VBookingSummary>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("v_booking_summary");

            entity.Property(e => e.Attendee)
                .HasMaxLength(101)
                .HasDefaultValueSql("''")
                .HasColumnName("attendee");
            entity.Property(e => e.BookingId).HasColumnName("booking_id");
            entity.Property(e => e.BookingStatus)
                .HasDefaultValueSql("'pending'")
                .HasColumnType("enum('pending','confirmed','cancelled')")
                .HasColumnName("booking_status");
            entity.Property(e => e.EventTitle)
                .HasMaxLength(150)
                .HasColumnName("event_title");
            entity.Property(e => e.PaymentMethod)
                .HasColumnType("enum('card','gcash','cash')")
                .HasColumnName("payment_method");
            entity.Property(e => e.PaymentStatus)
                .HasMaxLength(8)
                .HasDefaultValueSql("''")
                .HasColumnName("payment_status");
            entity.Property(e => e.StartTime)
                .HasColumnType("datetime")
                .HasColumnName("start_time");
            entity.Property(e => e.Tickets)
                .HasPrecision(32)
                .HasColumnName("tickets");
            entity.Property(e => e.TotalAmount)
                .HasPrecision(42)
                .HasColumnName("total_amount");
            entity.Property(e => e.UserId).HasColumnName("user_id");
        });

        modelBuilder.Entity<VEventCatalog>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("v_event_catalog");

            entity.Property(e => e.Building)
                .HasMaxLength(100)
                .HasColumnName("building");
            entity.Property(e => e.Category)
                .HasMaxLength(50)
                .HasColumnName("category");
            entity.Property(e => e.EndTime)
                .HasColumnType("datetime")
                .HasColumnName("end_time");
            entity.Property(e => e.EventId).HasColumnName("event_id");
            entity.Property(e => e.Organization)
                .HasMaxLength(20)
                .HasColumnName("organization");
            entity.Property(e => e.PriceFrom)
                .HasPrecision(10)
                .HasColumnName("price_from");
            entity.Property(e => e.StartTime)
                .HasColumnType("datetime")
                .HasColumnName("start_time");
            entity.Property(e => e.Title)
                .HasMaxLength(150)
                .HasColumnName("title");
            entity.Property(e => e.TotalSeats)
                .HasPrecision(32)
                .HasColumnName("total_seats");
            entity.Property(e => e.Venue)
                .HasMaxLength(100)
                .HasColumnName("venue");
        });

        modelBuilder.Entity<VEventSalesReport>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("v_event_sales_report");

            entity.Property(e => e.ConfirmedBookings).HasColumnName("confirmed_bookings");
            entity.Property(e => e.EventId).HasColumnName("event_id");
            entity.Property(e => e.GrossRevenue)
                .HasPrecision(42)
                .HasColumnName("gross_revenue");
            entity.Property(e => e.Organization)
                .HasMaxLength(120)
                .HasColumnName("organization");
            entity.Property(e => e.Status)
                .HasDefaultValueSql("'draft'")
                .HasColumnType("enum('draft','published','cancelled','completed')")
                .HasColumnName("status");
            entity.Property(e => e.TicketsSold)
                .HasPrecision(32)
                .HasColumnName("tickets_sold");
            entity.Property(e => e.Title)
                .HasMaxLength(150)
                .HasColumnName("title");
        });

        modelBuilder.Entity<VTicketAvailability>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("v_ticket_availability");

            entity.Property(e => e.EventId).HasColumnName("event_id");
            entity.Property(e => e.EventTitle)
                .HasMaxLength(150)
                .HasColumnName("event_title");
            entity.Property(e => e.Price)
                .HasPrecision(10)
                .HasColumnName("price");
            entity.Property(e => e.Remaining)
                .HasPrecision(33)
                .HasColumnName("remaining");
            entity.Property(e => e.SalesEnd)
                .HasColumnType("datetime")
                .HasColumnName("sales_end");
            entity.Property(e => e.SalesStart)
                .HasColumnType("datetime")
                .HasColumnName("sales_start");
            entity.Property(e => e.Sold)
                .HasPrecision(32)
                .HasColumnName("sold");
            entity.Property(e => e.TicketType)
                .HasMaxLength(50)
                .HasColumnName("ticket_type");
            entity.Property(e => e.TicketTypeId).HasColumnName("ticket_type_id");
            entity.Property(e => e.TotalSeats).HasColumnName("total_seats");
        });

        modelBuilder.Entity<VUserDirectory>(entity =>
        {
            entity
                .HasNoKey()
                .ToView("v_user_directory");

            entity.Property(e => e.CreatedAt)
                .HasDefaultValueSql("CURRENT_TIMESTAMP")
                .HasColumnType("datetime")
                .HasColumnName("created_at");
            entity.Property(e => e.Email)
                .HasMaxLength(120)
                .HasColumnName("email");
            entity.Property(e => e.FullName)
                .HasMaxLength(101)
                .HasDefaultValueSql("''")
                .HasColumnName("full_name");
            entity.Property(e => e.Role)
                .HasDefaultValueSql("'attendee'")
                .HasColumnType("enum('attendee','organizer','admin')")
                .HasColumnName("role");
            entity.Property(e => e.UserId).HasColumnName("user_id");
        });

        modelBuilder.Entity<Venue>(entity =>
        {
            entity.HasKey(e => e.VenueId).HasName("PRIMARY");

            entity.ToTable("venues");

            entity.HasIndex(e => e.Name, "uq_venues_name").IsUnique();

            entity.Property(e => e.VenueId).HasColumnName("venue_id");
            entity.Property(e => e.Building)
                .HasMaxLength(100)
                .HasColumnName("building");
            entity.Property(e => e.Capacity).HasColumnName("capacity");
            entity.Property(e => e.Name)
                .HasMaxLength(100)
                .HasColumnName("name");
            entity.Property(e => e.Room)
                .HasMaxLength(20)
                .HasColumnName("room");
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}
