using Connect_Guru.DTOs;
using Connect_Guru.Models;
using Connect_Guru.Repositories;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace Connect_Guru.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize]
    public class DemandsController : ControllerBase
    {
        private readonly DemandRepository _demandRepository;
        private readonly CategoryRepository _categoryRepository;
        private readonly ILogger<DemandsController> _logger;

        public DemandsController(
            DemandRepository demandRepository,
            CategoryRepository categoryRepository,
            ILogger<DemandsController> logger)
        {
            _demandRepository   = demandRepository;
            _categoryRepository = categoryRepository;
            _logger              = logger;
        }

        private int GetUserIdFromToken()
        {
            var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (int.TryParse(userIdClaim, out int userId))
                return userId;
            throw new UnauthorizedAccessException("Invalid user token.");
        }

        private static DemandDto MapToDto(Demand d, Category? category)
        {
            return new DemandDto
            {
                DemandId    = d.DemandId,
                UserId      = d.UserId,
                CategoryId  = d.CategoryId,
                Title       = d.Title,
                Description = d.Description,
                Address     = d.Address,
                City        = d.City,
                State       = d.State,
                Country     = d.Country,
                Pincode     = d.Pincode,
                Latitude    = d.Latitude,
                Longitude   = d.Longitude,
                Status      = d.Status,
                CreatedAt   = d.CreatedAt,
                UpdatedAt   = d.UpdatedAt,
                Category    = category == null ? null : new CategoryDto
                {
                    CategoryId   = category.CategoryId,
                    CategoryName = category.CategoryName,
                    Description  = category.Description,
                    ImageUrl     = category.ImageUrl,
                    IsActive     = category.IsActive,
                    CreatedAt    = category.CreatedAt,
                    UpdatedAt    = category.UpdatedAt
                }
            };
        }

        private async Task<DemandDto> ComposeDemandDtoAsync(Demand demand)
        {
            var category = await _categoryRepository.GetCategoryByIdAsync(demand.CategoryId);
            var dto = MapToDto(demand, category);
            dto.ViewCount = await _demandRepository.GetDemandViewCountAsync(demand.DemandId);
            return dto;
        }

        // ────────────────────────────────────────────────────────────
        // CREATE DEMAND
        // ────────────────────────────────────────────────────────────

        [HttpPost]
        [Authorize(Roles = "User,Business")]
        public async Task<IActionResult> CreateDemand([FromBody] CreateDemandRequestDto dto)
        {
            if (!ModelState.IsValid)
                return BadRequest(ApiResponseDto.Fail("Invalid data provided."));

            try
            {
                var userId = GetUserIdFromToken();

                var category = await _categoryRepository.GetCategoryByIdAsync(dto.CategoryId);
                if (category == null || !category.IsActive)
                    return BadRequest(ApiResponseDto.Fail("Selected category is invalid or inactive."));

                var newDemand = new Demand
                {
                    UserId      = userId,
                    CategoryId  = dto.CategoryId,
                    Title       = dto.Title,
                    Description = dto.Description,
                    Address     = dto.Address,
                    City        = dto.City,
                    State       = dto.State,
                    Country     = dto.Country,
                    Pincode     = dto.Pincode,
                    Latitude    = dto.Latitude,
                    Longitude   = dto.Longitude,
                    Status      = "Open" // Forced default status; client cannot override
                };

                var id = await _demandRepository.CreateDemandAsync(newDemand);

                return StatusCode(StatusCodes.Status201Created,
                    ApiResponseDto<object>.Ok(new { DemandId = id }, "Demand created successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error creating demand.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ────────────────────────────────────────────────────────────
        // GET MY DEMANDS
        // ────────────────────────────────────────────────────────────

        [HttpGet("my")]
        [Authorize(Roles = "User,Business")]
        public async Task<IActionResult> GetMyDemands()
        {
            try
            {
                var userId = GetUserIdFromToken();
                var demands = await _demandRepository.GetDemandsByUserIdAsync(userId);

                var dtos = new List<DemandDto>();
                foreach (var demand in demands)
                    dtos.Add(await ComposeDemandDtoAsync(demand));

                return Ok(ApiResponseDto<List<DemandDto>>.Ok(dtos));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching my demands.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ────────────────────────────────────────────────────────────
        // GET OPEN DEMANDS (any authenticated role -- Business will consume this later)
        // ────────────────────────────────────────────────────────────

        [HttpGet("open")]
        public async Task<IActionResult> GetOpenDemands()
        {
            try
            {
                var demands = await _demandRepository.GetOpenDemandsAsync();

                var dtos = new List<DemandDto>();
                foreach (var demand in demands)
                    dtos.Add(await ComposeDemandDtoAsync(demand));

                return Ok(ApiResponseDto<List<DemandDto>>.Ok(dtos));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching open demands.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ────────────────────────────────────────────────────────────
        // GET DEMAND BY ID (owner-side access only, for now)
        // ────────────────────────────────────────────────────────────

        [HttpGet("{id}")]
        [Authorize(Roles = "User,Business")]
        public async Task<IActionResult> GetDemandById(int id)
        {
            try
            {
                var userId = GetUserIdFromToken();
                var demand = await _demandRepository.GetDemandByIdAsync(id);

                if (demand == null)
                    return NotFound(ApiResponseDto.Fail("Demand not found."));

                if (demand.UserId != userId)
                    return StatusCode(StatusCodes.Status403Forbidden,
                        ApiResponseDto.Fail("You do not have permission to view this demand."));

                return Ok(ApiResponseDto<DemandDto>.Ok(await ComposeDemandDtoAsync(demand)));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching demand {Id}.", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ────────────────────────────────────────────────────────────
        // UPDATE DEMAND
        // ────────────────────────────────────────────────────────────

        [HttpPatch("{id}")]
        [Authorize(Roles = "User,Business")]
        public async Task<IActionResult> UpdateDemand(int id, [FromBody] UpdateDemandRequestDto dto)
        {
            if (!ModelState.IsValid)
                return BadRequest(ApiResponseDto.Fail("Invalid data provided."));

            try
            {
                var userId = GetUserIdFromToken();
                var demand = await _demandRepository.GetDemandByIdAsync(id);

                if (demand == null)
                    return NotFound(ApiResponseDto.Fail("Demand not found."));

                if (demand.UserId != userId)
                    return StatusCode(StatusCodes.Status403Forbidden,
                        ApiResponseDto.Fail("You do not have permission to update this demand."));

                if (dto.CategoryId.HasValue)
                {
                    var category = await _categoryRepository.GetCategoryByIdAsync(dto.CategoryId.Value);
                    if (category == null || !category.IsActive)
                        return BadRequest(ApiResponseDto.Fail("Selected category is invalid or inactive."));
                }

                var updated = await _demandRepository.UpdateDemandAsync(id, dto, demand);

                if (!updated)
                    return StatusCode(StatusCodes.Status500InternalServerError,
                        ApiResponseDto.Fail("Failed to update demand."));

                return Ok(ApiResponseDto.Ok("Demand updated successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error updating demand {Id}.", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ────────────────────────────────────────────────────────────
        // CLOSE / CANCEL DEMAND
        // ────────────────────────────────────────────────────────────

        [HttpPatch("{id}/close")]
        [Authorize(Roles = "User,Business")]
        public Task<IActionResult> CloseDemand(int id) => ChangeStatusAsync(id, "Closed");

        [HttpPatch("{id}/cancel")]
        [Authorize(Roles = "User,Business")]
        public Task<IActionResult> CancelDemand(int id) => ChangeStatusAsync(id, "Cancelled");

        /// <summary>
        /// Shared by Close/Cancel. Only a demand currently 'Open' may transition, so a demand
        /// can't be re-closed/re-cancelled or bounced between terminal states.
        /// </summary>
        private async Task<IActionResult> ChangeStatusAsync(int demandId, string targetStatus)
        {
            try
            {
                var userId = GetUserIdFromToken();
                var demand = await _demandRepository.GetDemandByIdAsync(demandId);

                if (demand == null)
                    return NotFound(ApiResponseDto.Fail("Demand not found."));

                if (demand.UserId != userId)
                    return StatusCode(StatusCodes.Status403Forbidden,
                        ApiResponseDto.Fail("You do not have permission to modify this demand."));

                if (demand.Status != "Open")
                    return Conflict(ApiResponseDto.Fail($"Demand is already '{demand.Status}' and cannot be changed."));

                var updated = await _demandRepository.UpdateDemandStatusAsync(demandId, targetStatus);

                if (!updated)
                    return StatusCode(StatusCodes.Status500InternalServerError,
                        ApiResponseDto.Fail("Failed to update demand status."));

                return Ok(ApiResponseDto.Ok($"Demand {targetStatus.ToLowerInvariant()} successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error changing status for demand {Id}.", demandId);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }
    }
}
