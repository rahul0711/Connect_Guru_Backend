using Connect_Guru.DTOs;
using Connect_Guru.Models;
using Connect_Guru.Repositories;
using Connect_Guru.Services;
using Microsoft.AspNetCore.Mvc;

namespace Connect_Guru.Controllers
{
    /// <summary>
    /// Handles public authentication endpoints: Register and Login.
    /// Route: /api/auth
    /// </summary>
    [ApiController]
    [Route("api/[controller]")]
    public class AuthController : ControllerBase
    {
        private readonly UserRepository _userRepository;
        private readonly AuthService _authService;
        private readonly ILogger<AuthController> _logger;

        public AuthController(
            UserRepository userRepository,
            AuthService authService,
            ILogger<AuthController> logger)
        {
            _userRepository = userRepository;
            _authService    = authService;
            _logger         = logger;
        }

        // ──────────────────────────────────────────────
        // POST /api/auth/register
        // ──────────────────────────────────────────────

        /// <summary>
        /// Registers a new user. Hashes the password, checks for duplicates,
        /// creates the user, and assigns the "User" role.
        /// </summary>
        [HttpPost("register")]
        public async Task<IActionResult> Register([FromBody] RegisterRequestDto dto)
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
                var emailValue = !string.IsNullOrWhiteSpace(dto.Email) ? dto.Email.Trim().ToLowerInvariant() : string.Empty;

                // Duplicate email check (only if email was provided)
                if (!string.IsNullOrEmpty(emailValue) && await _userRepository.EmailExistsAsync(emailValue))
                    return Conflict(ApiResponseDto.Fail("An account with this email already exists."));

                // Duplicate phone check
                if (await _userRepository.PhoneExistsAsync(dto.PhoneNumber.Trim()))
                    return Conflict(ApiResponseDto.Fail("An account with this phone number already exists."));

                // Hash the password using BCrypt
                var passwordHash = BCrypt.Net.BCrypt.HashPassword(dto.Password);

                var newUser = new User
                {
                    FullName     = dto.FullName.Trim(),
                    Email        = emailValue,
                    PhoneNumber  = dto.PhoneNumber.Trim(),
                    PasswordHash = passwordHash,
                    Address      = dto.Address?.Trim(),
                    City         = dto.City?.Trim(),
                    State        = dto.State?.Trim(),
                    Country      = dto.Country?.Trim(),
                    Pincode      = dto.Pincode?.Trim(),
                    Gender       = dto.Gender?.Trim(),
                    DateOfBirth  = dto.DateOfBirth,
                };

                // Insert user and get the new UserId
                var userId = await _userRepository.CreateUserAsync(newUser);

                // Validate role selection: Allow "User" or "Business" (defaults to "User" if omitted)
                var roleInput = dto.Role?.Trim();
                string requestedRole = "User";

                if (!string.IsNullOrEmpty(roleInput))
                {
                    if (string.Equals(roleInput, "Business", StringComparison.OrdinalIgnoreCase))
                    {
                        requestedRole = "Business";
                    }
                    else if (string.Equals(roleInput, "User", StringComparison.OrdinalIgnoreCase))
                    {
                        requestedRole = "User";
                    }
                    else
                    {
                        return BadRequest(ApiResponseDto.Fail("Invalid role specified. Role must be either 'User' or 'Business'."));
                    }
                }

                var roleId = await _userRepository.GetOrCreateRoleAsync(requestedRole);
                await _userRepository.AssignRoleAsync(userId, roleId);

                _logger.LogInformation("New user registered: UserId={UserId}, Email={Email}", userId, newUser.Email);

                return StatusCode(StatusCodes.Status201Created,
                    ApiResponseDto<object>.Ok(
                        new { UserId = userId },
                        "Registration successful. You can now log in."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error during user registration.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred. Please try again."));
            }
        }

        // ──────────────────────────────────────────────
        // POST /api/auth/login
        // ──────────────────────────────────────────────

        /// <summary>
        /// Authenticates a user by email and password.
        /// Returns a JWT token on success.
        /// </summary>
        [HttpPost("login")]
        public async Task<IActionResult> Login([FromBody] LoginRequestDto dto)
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
                // Fetch user by Email or Phone Number (includes PasswordHash for verification)
                var user = await _userRepository.GetUserByEmailOrPhoneAsync(dto.Email.Trim().ToLowerInvariant());

                // Generic message to avoid revealing whether the email exists
                if (user == null)
                    return Unauthorized(ApiResponseDto.Fail("Invalid email or password."));

                // Verify BCrypt hash
                if (!BCrypt.Net.BCrypt.Verify(dto.Password, user.PasswordHash))
                    return Unauthorized(ApiResponseDto.Fail("Invalid email or password."));

                // Block inactive accounts
                if (!string.Equals(user.Status, "Active", StringComparison.OrdinalIgnoreCase))
                    return Unauthorized(ApiResponseDto.Fail("Your account is not active. Please contact support."));

                // Fetch the user's role
                var role = await _userRepository.GetUserRoleAsync(user.UserId);

                // Generate JWT
                var (token, expiresAt) = _authService.GenerateJwtToken(user.UserId, role);

                _logger.LogInformation("User logged in: UserId={UserId}", user.UserId);

                var response = new LoginResponseDto
                {
                    Token    = token,
                    UserId   = user.UserId,
                    FullName = user.FullName,
                    Email    = user.Email,
                    Role     = role,
                    ExpiresAt = expiresAt,
                };

                return Ok(ApiResponseDto<LoginResponseDto>.Ok(response, "Login successful."));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error during login.");
                return StatusCode(StatusCodes.Status500InternalServerError,
                    ApiResponseDto.Fail("An unexpected error occurred. Please try again."));
            }
        }
    }
}
