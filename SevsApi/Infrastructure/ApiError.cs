using System.Text.Json.Serialization;
using Microsoft.AspNetCore.Mvc.ModelBinding;

namespace SevsApi.Infrastructure;

/// <summary>Every failed request returns this shape: one message, plus messages per field for a 400.</summary>
public record ApiError(
    string Error,
    [property: JsonIgnore(Condition = JsonIgnoreCondition.WhenWritingNull)] IDictionary<string, string>? Errors = null)
{
    public static ApiError Field(string field, string message) =>
        new("Please check the highlighted fields", new Dictionary<string, string> { [field] = message });

    public static ApiError From(ModelStateDictionary state)
    {
        // A "$" key means the JSON itself could not be read (for example text where a number belongs).
        var errors = state.Where(s => s.Value!.Errors.Count > 0 && s.Key.Length > 0)
            .GroupBy(s => ToJsonName(s.Key))
            .Where(g => g.Key.Length > 0)
            .ToDictionary(g => g.Key, g => g.Any(s => s.Key.StartsWith('$'))
                ? "This value is not in the right format"
                : g.First().Value!.Errors[0].ErrorMessage);

        // When the body is missing or unreadable, MVC names the C# parameter ("input"). That means nothing to a client.
        errors.Remove("input");
        if (errors.Count == 0) return new ApiError("Send the data as a valid JSON body");
        return new ApiError("Please check the highlighted fields", errors);
    }

    // "TicketTypes[0].Price" -> "ticketTypes[0].price"
    private static string ToJsonName(string key) =>
        string.Join('.', key.TrimStart('$').TrimStart('.').Split('.').Select(p => p.Length == 0 ? p : char.ToLowerInvariant(p[0]) + p[1..]));
}
