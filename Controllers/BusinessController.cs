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
    public class BusinessesController : ControllerBase
    {
        private readonly BusinessRepository _businessRepository;
        private readonly CategoryRepository _categoryRepository;
        private readonly PlanRepository _planRepository;
        private readonly SubscriptionRepository _subscriptionRepository;
        private readonly ILogger<BusinessesController> _logger;
        private readonly IWebHostEnvironment _env;

        public BusinessesController(
            BusinessRepository businessRepository,
            CategoryRepository categoryRepository,
            PlanRepository planRepository,
            SubscriptionRepository subscriptionRepository,
            ILogger<BusinessesController> logger,
            IWebHostEnvironment env)
        {
            _businessRepository     = businessRepository;
            _categoryRepository     = categoryRepository;
            _planRepository         = planRepository;
            _subscriptionRepository = subscriptionRepository;
            _logger                  = logger;
            _env                     = env;
        }

        private int GetUserIdFromToken()
        {
            var userIdClaim = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (int.TryParse(userIdClaim, out int userId))
                return userId;
            throw new UnauthorizedAccessException("Invalid user token.");
        }

        private static BusinessDto MapToDto(Business b)
        {
            return new BusinessDto
            {
                BusinessId      = b.BusinessId,
                OwnerUserId     = b.OwnerUserId,
                BusinessName    = b.BusinessName,
                Email           = b.Email,
                PhoneNumber     = b.PhoneNumber,
                Address         = b.Address,
                City            = b.City,
                State           = b.State,
                Country         = b.Country,
                Pincode         = b.Pincode,
                Latitude        = b.Latitude,
                Longitude       = b.Longitude,
                Description     = b.Description,
                Status          = b.Status,
                RejectionReason = b.RejectionReason,
                ApprovedAt      = b.ApprovedAt,
                CreatedAt       = b.CreatedAt,
                UpdatedAt       = b.UpdatedAt
            };
        }

        /// <summary>Loads categories/services/images for a business and composes the full DTO.</summary>
        private async Task<BusinessDto> ComposeBusinessDtoAsync(Business business)
        {
            var categories = await _businessRepository.GetCategoriesForBusinessAsync(business.BusinessId);
            var services   = await _businessRepository.GetServicesForBusinessAsync(business.BusinessId);
            var images     = await _businessRepository.GetImagesForBusinessAsync(business.BusinessId);

            var dto = MapToDto(business);

            dto.Categories = categories.Select(c => new CategoryDto
            {
                CategoryId   = c.CategoryId,
                CategoryName = c.CategoryName,
                Description  = c.Description,
                ImageUrl     = c.ImageUrl,
                IsActive     = c.IsActive,
                CreatedAt    = c.CreatedAt,
                UpdatedAt    = c.UpdatedAt
            }).ToList();

            dto.Services = services.Select(s => new BusinessServiceDto
            {
                ServiceId   = s.ServiceId,
                ServiceName = s.ServiceName,
                Description = s.Description,
                IsActive    = s.IsActive
            }).ToList();

            dto.Images = images.Select(i => new BusinessImageDto
            {
                BusinessImageId = i.BusinessImageId,
                ImageUrl        = i.ImageUrl,
                DisplayOrder    = i.DisplayOrder
            }).ToList();

            return dto;
        }

        private async Task<string?> SaveImageAsync(IFormFile? image)
        {
            if (image == null || image.Length == 0)
                return null;

            var uploadsFolder = Path.Combine(_env.WebRootPath, "images", "businesses");
            Directory.CreateDirectory(uploadsFolder);

            var uniqueFileName = Guid.NewGuid().ToString() + "_" + image.FileName;
            var filePath = Path.Combine(uploadsFolder, uniqueFileName);

            using (var fileStream = new FileStream(filePath, FileMode.Create))
            {
                await image.CopyToAsync(fileStream);
            }

            return uniqueFileName;
        }

        /// <summary>Best-effort cleanup of files saved to disk when the DB transaction that would reference them fails.</summary>
        private void DeleteSavedImageFiles(IEnumerable<string> relativeUrls)
        {
            foreach (var url in relativeUrls)
            {
                try
                {
                    var relative = url.TrimStart('/').Replace('/', Path.DirectorySeparatorChar);
                    var fullPath = Path.Combine(_env.WebRootPath, relative);
                    if (System.IO.File.Exists(fullPath))
                        System.IO.File.Delete(fullPath);
                }
                catch (Exception ex)
                {
                    _logger.LogWarning(ex, "Failed to clean up orphaned image file {Url}.", url);
                }
            }
        }

        /// <summary>
        /// A business created without choosing a plan is treated as being on the Free plan by default.
        /// Best-effort: silently does nothing if no active Free (Price = 0) plan exists yet, and never
        /// fails business creation itself if this step errors.
        /// </summary>
        private async Task AutoAssignFreePlanAsync(int businessId)
        {
            try
            {
                var freePlan = (await _planRepository.GetAllPlansAsync(onlyActive: true))
                    .FirstOrDefault(p => p.Price == 0);

                if (freePlan == null)
                    return;

                var now = DateTime.UtcNow;
                await _subscriptionRepository.CreateActiveSubscriptionAsync(new BusinessSubscription
                {
                    BusinessId = businessId,
                    PlanId     = freePlan.PlanId,
                    StartDate  = now,
                    EndDate    = now.AddDays(freePlan.DurationInDays),
                    Status     = "Active"
                });
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Could not auto-assign Free plan to new business {BusinessId}.", businessId);
            }
        }

        // ────────────────────────────────────────────────────────────
        // PUBLIC ENDPOINTS
        // ────────────────────────────────────────────────────────────

        [HttpGet]
        [AllowAnonymous]
        public async Task<IActionResult> GetApprovedBusinesses()
        {
            try
            {
                var businesses = await _businessRepository.GetBusinessesByStatusAsync("Approved");
                var dtos = new List<BusinessDto>();
                foreach (var business in businesses)
                    dtos.Add(await ComposeBusinessDtoAsync(business));

                return Ok(ApiResponseDto<List<BusinessDto>>.Ok(dtos));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching approved businesses.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        [HttpGet("{id}")]
        [AllowAnonymous]
        public async Task<IActionResult> GetApprovedBusinessById(int id)
        {
            try
            {
                var business = await _businessRepository.GetBusinessByIdAsync(id);

                if (business == null || business.Status != "Approved")
                    return NotFound(ApiResponseDto.Fail("Business not found."));

                return Ok(ApiResponseDto<BusinessDto>.Ok(await ComposeBusinessDtoAsync(business)));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching business {Id}.", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ────────────────────────────────────────────────────────────
        // BUSINESS OWNER ENDPOINTS
        // ────────────────────────────────────────────────────────────

        [HttpPost]
        [Authorize(Roles = "Business")]
        [Consumes("multipart/form-data")]
        public async Task<IActionResult> CreateBusiness([FromForm] CreateBusinessRequestDto dto)
        {
            if (!ModelState.IsValid)
                return BadRequest(ApiResponseDto.Fail("Invalid data provided."));

            try
            {
                var ownerId = GetUserIdFromToken();

                // Ensure they don't already have a business (1-to-1 assumption for MVP)
                var existing = await _businessRepository.GetBusinessByOwnerIdAsync(ownerId);
                if (existing != null)
                    return Conflict(ApiResponseDto.Fail("You already have a business registered."));

                var requestedCategoryIds = dto.CategoryIds.Distinct().ToList();
                var validCategoryIds = await _categoryRepository.GetExistingCategoryIdsAsync(requestedCategoryIds);
                if (validCategoryIds.Count != requestedCategoryIds.Count)
                    return BadRequest(ApiResponseDto.Fail("One or more selected categories are invalid or inactive."));

                var savedImagePaths = new List<string>();
                try
                {
                    if (dto.Images != null)
                    {
                        foreach (var image in dto.Images)
                        {
                            var path = await SaveImageAsync(image);
                            if (path != null)
                                savedImagePaths.Add(path);
                        }
                    }

                    var newBusiness = new Business
                    {
                        OwnerUserId  = ownerId,
                        BusinessName = dto.BusinessName,
                        Email        = dto.Email,
                        PhoneNumber  = dto.PhoneNumber,
                        Address      = dto.Address,
                        City         = dto.City,
                        State        = dto.State,
                        Country      = dto.Country,
                        Pincode      = dto.Pincode,
                        Latitude     = dto.Latitude,
                        Longitude    = dto.Longitude,
                        Description  = dto.Description,
                        Status       = "Pending" // Forced pending status
                    };

                    var id = await _businessRepository.CreateBusinessWithDetailsAsync(
                        newBusiness, requestedCategoryIds, dto.Services, savedImagePaths);

                    await AutoAssignFreePlanAsync(id);

                    return StatusCode(StatusCodes.Status201Created,
                        ApiResponseDto<object>.Ok(new { BusinessId = id }, "Business created successfully and is pending approval."));
                }
                catch
                {
                    DeleteSavedImageFiles(savedImagePaths);
                    throw;
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error creating business.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        [HttpGet("my")]
        [Authorize(Roles = "Business")]
        public async Task<IActionResult> GetMyBusiness()
        {
            try
            {
                var ownerId = GetUserIdFromToken();
                var business = await _businessRepository.GetBusinessByOwnerIdAsync(ownerId);

                if (business == null)
                    return NotFound(ApiResponseDto.Fail("You do not have a business registered."));

                return Ok(ApiResponseDto<BusinessDto>.Ok(await ComposeBusinessDtoAsync(business)));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching owner's business.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        [HttpPatch("my")]
        [Authorize(Roles = "Business")]
        [Consumes("multipart/form-data")]
        public async Task<IActionResult> UpdateMyBusiness([FromForm] UpdateBusinessRequestDto dto)
        {
            if (!ModelState.IsValid)
                return BadRequest(ApiResponseDto.Fail("Invalid data provided."));

            try
            {
                var ownerId = GetUserIdFromToken();
                var business = await _businessRepository.GetBusinessByOwnerIdAsync(ownerId);

                if (business == null)
                    return NotFound(ApiResponseDto.Fail("You do not have a business registered."));

                List<int>? categoryIds = null;
                if (dto.CategoryIds != null)
                {
                    categoryIds = dto.CategoryIds.Distinct().ToList();
                    if (categoryIds.Count == 0)
                        return BadRequest(ApiResponseDto.Fail("At least one category must remain selected."));

                    var validCategoryIds = await _categoryRepository.GetExistingCategoryIdsAsync(categoryIds);
                    if (validCategoryIds.Count != categoryIds.Count)
                        return BadRequest(ApiResponseDto.Fail("One or more selected categories are invalid or inactive."));
                }

                // Only allow removing images that actually belong to this business.
                List<int>? removeImageIds = null;
                if (dto.RemoveImageIds != null && dto.RemoveImageIds.Count > 0)
                {
                    var ownedImages = await _businessRepository.GetImagesForBusinessAsync(business.BusinessId);
                    var ownedImageIds = ownedImages.Select(i => i.BusinessImageId).ToHashSet();
                    removeImageIds = dto.RemoveImageIds.Where(ownedImageIds.Contains).Distinct().ToList();
                }

                var savedImagePaths = new List<string>();
                try
                {
                    var incomingImages = new List<IFormFile>();
                    if (dto.NewImages != null) incomingImages.AddRange(dto.NewImages);
                    if (dto.Images != null) incomingImages.AddRange(dto.Images);

                    if (incomingImages.Count > 0)
                    {
                        foreach (var image in incomingImages)
                        {
                            var path = await SaveImageAsync(image);
                            if (path != null)
                                savedImagePaths.Add(path);
                        }
                    }

                    var updated = await _businessRepository.UpdateBusinessWithDetailsAsync(
                        business.BusinessId, dto, business, categoryIds, dto.Services, removeImageIds, savedImagePaths);

                    if (!updated)
                    {
                        DeleteSavedImageFiles(savedImagePaths);
                        return StatusCode(StatusCodes.Status500InternalServerError,
                            ApiResponseDto.Fail("Failed to update business details."));
                    }

                    return Ok(ApiResponseDto.Ok("Business updated successfully."));
                }
                catch
                {
                    DeleteSavedImageFiles(savedImagePaths);
                    throw;
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error updating owner's business.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ────────────────────────────────────────────────────────────
        // ADMIN ENDPOINTS
        // ────────────────────────────────────────────────────────────

        [HttpGet("admin/all")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> AdminGetAllBusinesses([FromQuery] string? status)
        {
            try
            {
                List<Business> businesses;
                if (!string.IsNullOrWhiteSpace(status))
                {
                    businesses = await _businessRepository.GetBusinessesByStatusAsync(status.Trim());
                }
                else
                {
                    businesses = await _businessRepository.GetAllBusinessesAsync();
                }

                var dtos = new List<BusinessDto>();
                foreach (var business in businesses)
                    dtos.Add(await ComposeBusinessDtoAsync(business));

                return Ok(ApiResponseDto<List<BusinessDto>>.Ok(dtos));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching all businesses for admin.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        [HttpGet("admin/pending")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> GetPendingBusinesses()
        {
            try
            {
                var businesses = await _businessRepository.GetBusinessesByStatusAsync("Pending");
                var dtos = new List<BusinessDto>();
                foreach (var business in businesses)
                    dtos.Add(await ComposeBusinessDtoAsync(business));

                return Ok(ApiResponseDto<List<BusinessDto>>.Ok(dtos));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching pending businesses.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        [HttpGet("admin/{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> AdminGetBusinessById(int id)
        {
            try
            {
                // Admin can see any business regardless of status
                var business = await _businessRepository.GetBusinessByIdAsync(id);

                if (business == null)
                    return NotFound(ApiResponseDto.Fail("Business not found."));

                return Ok(ApiResponseDto<BusinessDto>.Ok(await ComposeBusinessDtoAsync(business)));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching business {Id} for admin.", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        [HttpPatch("admin/{id}/approve")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> ApproveBusiness(int id)
        {
            try
            {
                var adminId = GetUserIdFromToken();
                var business = await _businessRepository.GetBusinessByIdAsync(id);
                if (business == null) return NotFound(ApiResponseDto.Fail("Business not found."));

                var updated = await _businessRepository.UpdateBusinessStatusAsync(id, "Approved", adminId, null);

                if (!updated)
                    return StatusCode(StatusCodes.Status500InternalServerError,
                        ApiResponseDto.Fail("Failed to approve business."));

                return Ok(ApiResponseDto.Ok("Business approved successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error approving business {Id}.", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        [HttpPatch("admin/{id}/reject")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> RejectBusiness(int id, [FromBody] RejectBusinessRequestDto dto)
        {
            if (!ModelState.IsValid)
                return BadRequest(ApiResponseDto.Fail("Invalid data provided. Rejection reason is required."));

            try
            {
                var adminId = GetUserIdFromToken();
                var business = await _businessRepository.GetBusinessByIdAsync(id);
                if (business == null) return NotFound(ApiResponseDto.Fail("Business not found."));

                var updated = await _businessRepository.UpdateBusinessStatusAsync(id, "Rejected", adminId, dto.RejectionReason);

                if (!updated)
                    return StatusCode(StatusCodes.Status500InternalServerError,
                        ApiResponseDto.Fail("Failed to reject business."));

                return Ok(ApiResponseDto.Ok("Business rejected successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error rejecting business {Id}.", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        [HttpPatch("admin/{id}/suspend")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> SuspendBusiness(int id)
        {
            try
            {
                var adminId = GetUserIdFromToken();
                var business = await _businessRepository.GetBusinessByIdAsync(id);
                if (business == null) return NotFound(ApiResponseDto.Fail("Business not found."));

                var updated = await _businessRepository.UpdateBusinessStatusAsync(id, "Suspended", adminId, "Suspended by Admin");

                if (!updated)
                    return StatusCode(StatusCodes.Status500InternalServerError,
                        ApiResponseDto.Fail("Failed to suspend business."));

                return Ok(ApiResponseDto.Ok("Business suspended successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error suspending business {Id}.", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }
    }
}
