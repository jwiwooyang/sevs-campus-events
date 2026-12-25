using System.Globalization;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace SevsApi.Infrastructure;

/// <summary>MySQL DATETIME has no time zone. SEVS stores Manila time, so "now" must be Manila time too.</summary>
public static class Manila
{
    public static readonly TimeSpan Offset = TimeSpan.FromHours(8); // no daylight saving in the Philippines

    /// <summary>Current Manila time, cut to whole seconds like the DATETIME columns.</summary>
    public static DateTime Now
    {
        get
        {
            var now = DateTime.SpecifyKind(DateTime.UtcNow + Offset, DateTimeKind.Unspecified);
            return now.AddTicks(-(now.Ticks % TimeSpan.TicksPerSecond));
        }
    }
}

/// <summary>Writes dates as 2027-02-10T09:00:00+08:00 and reads them with or without an offset.</summary>
public class ManilaDateTimeConverter : JsonConverter<DateTime>
{
    public override DateTime Read(ref Utf8JsonReader reader, Type type, JsonSerializerOptions options)
    {
        if (reader.TokenType == JsonTokenType.String &&
            DateTimeOffset.TryParse(reader.GetString() + "", CultureInfo.InvariantCulture, DateTimeStyles.AssumeUniversal, out var value))
        {
            var text = reader.GetString()!;
            var hasOffset = text.EndsWith('Z') || text.LastIndexOfAny(['+', '-']) > text.IndexOf('T') && text.Contains('T');
            // No offset (what a datetime-local input sends) already means Manila time.
            return DateTime.SpecifyKind(hasOffset ? value.ToOffset(Manila.Offset).DateTime : value.DateTime, DateTimeKind.Unspecified);
        }
        throw new JsonException("Not a valid date and time");
    }

    public override void Write(Utf8JsonWriter writer, DateTime value, JsonSerializerOptions options) =>
        writer.WriteStringValue(value.ToString("yyyy-MM-dd'T'HH:mm:ss", CultureInfo.InvariantCulture) + "+08:00");
}
