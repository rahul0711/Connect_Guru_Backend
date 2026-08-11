using System.ComponentModel.DataAnnotations;

namespace Connect_Guru.DTOs
{
    public class CreateBusinessRequestDto
    {
        [Required(ErrorMessage = "BusinessName is required.")]
        [MaxLength(200)]
        public string BusinessName { get; set; } = string.Empty;

        [Required(ErrorMessage = "Email is required.")]
        [EmailAddress]
        [MaxLength(150)]
        public string Email { get; set; } = string.Empty;

        [Required(ErrorMessage = "PhoneNumber is required.")]
        [MaxLength(20)]
        public string PhoneNumber { get; set; } = string.Empty;

        [Required(ErrorMessage = "Address is required.")]
        [MaxLength(500)]
        public string Address { get; set; } = string.Empty;

        [Required(ErrorMessage = "City is required.")]
        [MaxLength(100)]
        public string City { get; set; } = string.Empty;

        [Required(ErrorMessage = "State is required.")]
        [MaxLength(100)]
        public string State { get; set; } = string.Empty;

        [Required(ErrorMessage = "Country is required.")]
        [MaxLength(100)]
        public string Country { get; set; } = string.Empty;

        [MaxLength(20)]
        public string? Pincode { get; set; }

        public decimal? Latitude { get; set; }
        public decimal? Longitude { get; set; }

        public string? Description { get; set; }

        [Required(ErrorMessage = "At least one CategoryId is required.")]
        [MinLength(1, ErrorMessage = "At least one CategoryId is required.")]
        public List<int> CategoryIds { get; set; } = new();

        [Required(ErrorMessage = "At least one Service is required.")]
        [MinLength(1, ErrorMessage = "At least one Service is required.")]
        public List<BusinessServiceRequestDto> Services { get; set; } = new();

        public List<IFormFile>? Images { get; set; }
    }
}
