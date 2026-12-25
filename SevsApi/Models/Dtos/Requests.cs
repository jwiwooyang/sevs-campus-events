using System.ComponentModel.DataAnnotations;
using SevsApi.Infrastructure;

namespace SevsApi.Models.Dtos;

// What the browser sends. [ApiController] checks these rules first and answers 400 if one fails.

public class EventInput : IValidatableObject
{
    [Required(ErrorMessage = "Give the event a title")]
    [StringLength(150, MinimumLength = 3, ErrorMessage = "Use 3 to 150 characters")]
    public string? Title { get; set; }

    [StringLength(2000, ErrorMessage = "Keep the description under 2,000 characters")]
    public string? Description { get; set; }

    [Required(ErrorMessage = "Choose an organization")]
    public uint? OrganizationId { get; set; }

    [Required(ErrorMessage = "Choose a category")]
    public uint? CategoryId { get; set; }

    [Required(ErrorMessage = "Choose a venue")]
    public uint? VenueId { get; set; }

    [Required(ErrorMessage = "Set when the event starts")]
    public DateTime? StartTime { get; set; }

    [Required(ErrorMessage = "Set when the event ends")]
    public DateTime? EndTime { get; set; }

    public virtual IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (StartTime <= Manila.Now)
            yield return new ValidationResult("The start must be in the future", [nameof(StartTime)]);
        if (EndTime <= StartTime)
            yield return new ValidationResult("The end must be after the start", [nameof(EndTime)]);
    }
}

public class CreateEventInput : EventInput
{
    [Required(ErrorMessage = "Choose the organizer account")]
    public uint? OrganizerId { get; set; }

    [Required(ErrorMessage = "Add at least one ticket type")]
    [Length(1, 5, ErrorMessage = "Add 1 to 5 ticket types")]
    public List<TicketTypeInput>? TicketTypes { get; set; }

    public override IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        foreach (var problem in base.Validate(context)) yield return problem;
        if (TicketTypes?.Any(t => t is null) == true)
            yield return new ValidationResult("A ticket type is empty", [nameof(TicketTypes)]);
        else if (TicketTypes?.GroupBy(t => t.Name?.Trim().ToLowerInvariant()).Any(g => g.Count() > 1) == true)
            yield return new ValidationResult("Each ticket type needs its own name", [nameof(TicketTypes)]);
    }
}

public class TicketTypeInput
{
    [Required(ErrorMessage = "Name the ticket")]
    [StringLength(50, ErrorMessage = "Use up to 50 characters")]
    public string? Name { get; set; }

    [Required(ErrorMessage = "Set a price (0 means free)")]
    [Range(0, 100000, ErrorMessage = "Use a price from 0 to 100,000")]
    public decimal? Price { get; set; }

    [Required(ErrorMessage = "Set the number of seats")]
    [Range(1, 100000, ErrorMessage = "Offer at least 1 seat")]
    public int? Quantity { get; set; }
}

public class EventStatusInput
{
    [Required(ErrorMessage = "Choose a status")]
    [AllowedValues("published", "cancelled", ErrorMessage = "Status must be published or cancelled")]
    public string? Status { get; set; }
}

public class CreateBookingInput : IValidatableObject
{
    [Required(ErrorMessage = "Choose who is booking")]
    public uint? UserId { get; set; }

    [Required(ErrorMessage = "Choose at least one ticket")]
    [Length(1, 5, ErrorMessage = "Choose 1 to 5 ticket types")]
    public List<BookingLineInput>? Lines { get; set; }

    public IEnumerable<ValidationResult> Validate(ValidationContext context)
    {
        if (Lines?.Any(l => l is null) == true)
            yield return new ValidationResult("A ticket line is empty", [nameof(Lines)]);
        else if (Lines?.GroupBy(l => l.TicketTypeId).Any(g => g.Count() > 1) == true)
            yield return new ValidationResult("List each ticket type once", [nameof(Lines)]);
    }
}

public class BookingLineInput
{
    [Required(ErrorMessage = "Choose a ticket type")]
    public uint? TicketTypeId { get; set; }

    [Required(ErrorMessage = "Set how many tickets")]
    [Range(1, 10, ErrorMessage = "Book 1 to 10 tickets of each type")]
    public int? Quantity { get; set; }
}

public class PaymentInput
{
    [Required(ErrorMessage = "Choose how to pay")]
    [AllowedValues("card", "gcash", "cash", ErrorMessage = "Pay with card, gcash or cash")]
    public string? Method { get; set; }

    [Required(ErrorMessage = "A transaction reference is needed")]
    [StringLength(100, ErrorMessage = "Use up to 100 characters")]
    public string? TransactionRef { get; set; }
}
