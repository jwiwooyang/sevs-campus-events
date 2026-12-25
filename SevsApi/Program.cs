using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using SevsApi.Data;
using SevsApi.Infrastructure;

var builder = WebApplication.CreateBuilder(args);

// 1. The connection string comes from .NET User Secrets, so no password is in the code or on GitHub.
var connectionString = builder.Configuration.GetConnectionString("DefaultConnection")
    ?? throw new InvalidOperationException("Connection string 'DefaultConnection' not found. See SevsApi/README.md, step 3.");

// 2. Register SevsDbContext with the MySQL provider and retry on short connection drops.
builder.Services.AddDbContext<SevsDbContext>(options =>
    options.UseMySQL(connectionString, mysql => mysql.EnableRetryOnFailure(3)));

// 3. Controllers, JSON dates in Manila time, and one error shape: { error, errors }.
builder.Services.AddControllers()
    .AddJsonOptions(o => o.JsonSerializerOptions.Converters.Add(new ManilaDateTimeConverter()))
    .ConfigureApiBehaviorOptions(o =>
        o.InvalidModelStateResponseFactory = context => new BadRequestObjectResult(ApiError.From(context.ModelState)));
builder.Services.AddExceptionHandler<DatabaseExceptionHandler>();
builder.Services.AddProblemDetails();

var app = builder.Build();

app.UseExceptionHandler();
app.UseDefaultFiles();   // "/" serves wwwroot/index.html
app.UseStaticFiles();    // the HTML, CSS and JavaScript front end
app.MapControllers();
app.MapFallback("/api/{**path}", () => Results.NotFound(new ApiError("No such API route")));

app.Run();
