using Connect_Guru.DTOs;
using Connect_Guru.Models;
using Connect_Guru.Repositories;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Connect_Guru.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    [Authorize]
    public class CategoriesController : ControllerBase
    {
        private readonly CategoryRepository _categoryRepository;
        private readonly ILogger<CategoriesController> _logger;
        private readonly IWebHostEnvironment _env;

        public CategoriesController(
            CategoryRepository categoryRepository,
            ILogger<CategoriesController> logger,
            IWebHostEnvironment env)
        {
            _categoryRepository = categoryRepository;
            _logger             = logger;
            _env                = env;
        }

        // ──────────────────────────────────────────────
        // HELPERS
        // ──────────────────────────────────────────────
        private async Task<string?> SaveImageAsync(IFormFile? image)
        {
            if (image == null || image.Length == 0)
                return null;

            var uploadsFolder = Path.Combine(_env.WebRootPath, "images", "categories");
            Directory.CreateDirectory(uploadsFolder);

            var uniqueFileName = Guid.NewGuid().ToString() + "_" + image.FileName;
            var filePath = Path.Combine(uploadsFolder, uniqueFileName);

            using (var fileStream = new FileStream(filePath, FileMode.Create))
            {
                await image.CopyToAsync(fileStream);
            }

            // Return relative path to save in DB
            return $"/images/categories/{uniqueFileName}";
        }

        // ──────────────────────────────────────────────
        // GET /api/categories
        // ──────────────────────────────────────────────
        [HttpGet]
        [AllowAnonymous]
        public async Task<IActionResult> GetAllCategories()
        {
            try
            {
                var isAdmin = User.IsInRole("Admin");
                // Regular users get only active categories, Admins get all
                var categories = await _categoryRepository.GetAllCategoriesAsync(onlyActive: !isAdmin);

                var dtos = categories.Select(c => new CategoryDto
                {
                    CategoryId   = c.CategoryId,
                    CategoryName = c.CategoryName,
                    Description  = c.Description,
                    ImageUrl     = c.ImageUrl,
                    IsActive     = c.IsActive,
                    CreatedAt    = c.CreatedAt,
                    UpdatedAt    = c.UpdatedAt
                }).ToList();

                return Ok(ApiResponseDto<List<CategoryDto>>.Ok(dtos));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching categories.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ──────────────────────────────────────────────
        // GET /api/categories/{id}
        // ──────────────────────────────────────────────
        [HttpGet("{id}")]
        [AllowAnonymous]
        public async Task<IActionResult> GetCategoryById(int id)
        {
            try
            {
                var category = await _categoryRepository.GetCategoryByIdAsync(id);
                
                if (category == null)
                    return NotFound(ApiResponseDto.Fail("Category not found."));

                var isAdmin = User.IsInRole("Admin");
                if (!category.IsActive && !isAdmin)
                    return NotFound(ApiResponseDto.Fail("Category not found.")); // Hide inactive from non-admins

                var dto = new CategoryDto
                {
                    CategoryId   = category.CategoryId,
                    CategoryName = category.CategoryName,
                    Description  = category.Description,
                    ImageUrl     = category.ImageUrl,
                    IsActive     = category.IsActive,
                    CreatedAt    = category.CreatedAt,
                    UpdatedAt    = category.UpdatedAt
                };

                return Ok(ApiResponseDto<CategoryDto>.Ok(dto));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error fetching category id {CategoryId}", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ──────────────────────────────────────────────
        // POST /api/categories
        // ──────────────────────────────────────────────
        [HttpPost]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> CreateCategory([FromForm] CreateCategoryRequestDto dto)
        {
            if (!ModelState.IsValid)
            {
                var errors = ModelState.Values
                    .SelectMany(v => v.Errors)
                    .Select(e => e.ErrorMessage);
                return BadRequest(ApiResponseDto<object>.Fail(string.Join(" | ", errors)));
            }

            try
            {
                if (await _categoryRepository.CategoryNameExistsAsync(dto.CategoryName.Trim()))
                    return Conflict(ApiResponseDto.Fail("A category with this name already exists."));

                var imageUrl = await SaveImageAsync(dto.Image);

                var newCategory = new Category
                {
                    CategoryName = dto.CategoryName.Trim(),
                    Description  = dto.Description?.Trim(),
                    ImageUrl     = imageUrl,
                    IsActive     = true // Default for new
                };

                var id = await _categoryRepository.CreateCategoryAsync(newCategory);
                _logger.LogInformation("Category created: CategoryId={CategoryId}, Name={Name}", id, newCategory.CategoryName);

                return StatusCode(StatusCodes.Status201Created,
                    ApiResponseDto<object>.Ok(new { CategoryId = id }, "Category created successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error creating category.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ──────────────────────────────────────────────
        // PATCH /api/categories/{id}
        // ──────────────────────────────────────────────
        [HttpPatch("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> UpdateCategory(int id, [FromForm] UpdateCategoryRequestDto dto)
        {
            if (!ModelState.IsValid)
            {
                var errors = ModelState.Values
                    .SelectMany(v => v.Errors)
                    .Select(e => e.ErrorMessage);
                return BadRequest(ApiResponseDto<object>.Fail(string.Join(" | ", errors)));
            }

            try
            {
                var existing = await _categoryRepository.GetCategoryByIdAsync(id);
                if (existing == null)
                    return NotFound(ApiResponseDto.Fail("Category not found."));

                if (dto.CategoryName.Trim() != existing.CategoryName)
                {
                    if (await _categoryRepository.CategoryNameExistsAsync(dto.CategoryName.Trim(), excludeId: id))
                        return Conflict(ApiResponseDto.Fail("A category with this name already exists."));
                }

                // Only update image if a new one is provided, otherwise keep existing
                var imageUrl = existing.ImageUrl;
                if (dto.Image != null)
                {
                    imageUrl = await SaveImageAsync(dto.Image);
                }

                // We need to pass the resolved imageUrl to the repository.
                // We'll update the DTO or use a separate object.
                // Since the repository uses the DTO which no longer has an ImageUrl string field, we need to adapt it.
                // Let's create an anonymous object or update the repository signature, or better, pass the values explicitly.
                // Ah, the repository method uses `dto.ImageUrl`. I need to change that.
                
                // For now I'll just change the repository to accept the string imageUrl.
                var updated = await _categoryRepository.UpdateCategoryAsync(id, new UpdateCategoryRequestDto {
                    CategoryName = dto.CategoryName,
                    Description = dto.Description
                }, imageUrl);

                if (!updated)
                    return StatusCode(StatusCodes.Status500InternalServerError,
                        ApiResponseDto.Fail("Category could not be updated."));

                _logger.LogInformation("Category updated: CategoryId={CategoryId}", id);
                return Ok(ApiResponseDto.Ok("Category updated successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error updating category id {CategoryId}", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ──────────────────────────────────────────────
        // PATCH /api/categories/{id}/status
        // ──────────────────────────────────────────────
        [HttpPatch("{id}/status")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> UpdateCategoryStatus(int id, [FromBody] UpdateCategoryStatusRequestDto dto)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ApiResponseDto.Fail("Invalid data provided."));
            }

            try
            {
                var existing = await _categoryRepository.GetCategoryByIdAsync(id);
                if (existing == null)
                    return NotFound(ApiResponseDto.Fail("Category not found."));

                var updated = await _categoryRepository.UpdateCategoryStatusAsync(id, dto.IsActive);
                if (!updated)
                    return StatusCode(StatusCodes.Status500InternalServerError,
                        ApiResponseDto.Fail("Category status could not be updated."));

                _logger.LogInformation("Category status updated: CategoryId={CategoryId}, IsActive={IsActive}", id, dto.IsActive);
                return Ok(ApiResponseDto.Ok($"Category {(dto.IsActive ? "activated" : "deactivated")} successfully."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error updating status for category id {CategoryId}", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }

        // ──────────────────────────────────────────────
        // DELETE /api/categories/{id}
        // ──────────────────────────────────────────────
        [HttpDelete("{id}")]
        [Authorize(Roles = "Admin")]
        public async Task<IActionResult> DeleteCategory(int id)
        {
            try
            {
                var existing = await _categoryRepository.GetCategoryByIdAsync(id);
                if (existing == null)
                    return NotFound(ApiResponseDto.Fail("Category not found."));

                var deleted = await _categoryRepository.DeleteCategoryAsync(id);
                if (!deleted)
                    return StatusCode(StatusCodes.Status500InternalServerError,
                        ApiResponseDto.Fail("Category could not be deleted."));

                _logger.LogInformation("Category deleted: CategoryId={CategoryId}", id);
                return Ok(ApiResponseDto.Ok("Category deleted successfully."));
            }
            catch (InvalidOperationException ex) // Thrown when foreign key constraint fails
            {
                _logger.LogWarning(ex, "Failed to delete category {CategoryId} because it's in use.", id);
                return Conflict(ApiResponseDto.Fail(ex.Message));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error deleting category id {CategoryId}", id);
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred."));
            }
        }
    }
}
