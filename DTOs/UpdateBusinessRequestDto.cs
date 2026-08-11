using System.ComponentModel.DataAnnotations;

namespace Connect_Guru.DTOs
{
    public class UpdateBusinessRequestDto
    {
        [MaxLength(200)]
        public string? BusinessName { get; set; }

        [EmailAddress]
        [MaxLength(150)]
        public string? Email { get; set; }

        [MaxLength(20)]
        public string? PhoneNumber { get; set; }

        [MaxLength(500)]
        public string? Address { get; set; }

        [MaxLength(100)]
        public string? City { get; set; }

        [MaxLength(100)]
        public string? State { get; set; }

        [MaxLength(100)]
        public string? Country { get; set; }

        [MaxLength(20)]
        public string? Pincode { get; set; }

        public decimal? Latitude { get; set; }
        public decimal? Longitude { get; set; }

        public string? Description { get; set; }

        /// <summary>Null = leave categories unchanged. Non-null = replace the full category set (must be non-empty).</summary>
        public List<int>? CategoryIds { get; set; }

        /// <summary>Null = leave services unchanged. Non-null = diff against existing services (add/update/remove).</summary>
        public List<BusinessServiceRequestDto>? Services { get; set; }

        /// <summary>New images to append (alias for Images).</summary>
        public List<IFormFile>? NewImages { get; set; }

        /// <summary>Alias for NewImages so both key names work during update.</summary>
        public List<IFormFile>? Images { get; set; }

        /// <summary>BusinessImageIds to delete (must belong to the caller's own business).</summary>
        public List<int>? RemoveImageIds { get; set; }
    }
}
