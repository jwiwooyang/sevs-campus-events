using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using SevsApi.Data;
using SevsApi.Models.Dtos;

namespace SevsApi.Controllers;

/// <summary>Short read-only lists that fill the filters and dropdowns.</summary>
[ApiController]
[Route("api")]
public class LookupsController(SevsDbContext db) : ControllerBase
{
    [HttpGet("organizations")]
    public async Task<IActionResult> Organizations() => Ok(await db.Organizations.AsNoTracking()
        .OrderBy(o => o.Name)
        .Select(o => new OrganizationDto(o.OrganizationId, o.Name, o.ShortName, o.Description))
        .ToListAsync());

    [HttpGet("categories")]
    public async Task<IActionResult> Categories() => Ok(await db.Categories.AsNoTracking()
        .OrderBy(c => c.Name)
        .Select(c => new CategoryDto(c.CategoryId, c.Name, c.Description))
        .ToListAsync());

    [HttpGet("venues")]
    public async Task<IActionResult> Venues() => Ok(await db.Venues.AsNoTracking()
        .OrderBy(v => v.Name)
        .Select(v => new VenueDto(v.VenueId, v.Name, v.Building, v.Room, v.Capacity))
        .ToListAsync());
}
