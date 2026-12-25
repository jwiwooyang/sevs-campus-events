using Microsoft.AspNetCore.Diagnostics;
using MySql.Data.MySqlClient;

namespace SevsApi.Infrastructure;

/// <summary>Turns errors raised by MySQL (triggers, stored procedures, constraints) into proper HTTP status codes.</summary>
public class DatabaseExceptionHandler(ILogger<DatabaseExceptionHandler> logger) : IExceptionHandler
{
    private const int SignalledByTriggerOrProcedure = 1644, DuplicateKey = 1062, MissingParentRow = 1452, CheckViolated = 3819;

    public async ValueTask<bool> TryHandleAsync(HttpContext http, Exception exception, CancellationToken cancel)
    {
        var (status, message) = FindMySqlError(exception) switch
        {
            { Number: SignalledByTriggerOrProcedure } e => (409, e.Message),
            { Number: DuplicateKey } => (409, "That record already exists"),
            { Number: MissingParentRow } => (400, "One of the selected records does not exist"),
            { Number: CheckViolated } => (400, "A value is outside the allowed range"),
            _ => (500, "Something went wrong on our side. Please try again."),
        };
        if (status == 500) logger.LogError(exception, "Unhandled error");

        http.Response.StatusCode = status;
        await http.Response.WriteAsJsonAsync(new ApiError(message), cancel);
        return true;
    }

    // EF Core wraps the MySQL error, so walk down to it.
    private static MySqlException? FindMySqlError(Exception? e)
    {
        for (; e is not null; e = e.InnerException)
            if (e is MySqlException { Number: > 0 } mysql) return mysql;
        return null;
    }
}
