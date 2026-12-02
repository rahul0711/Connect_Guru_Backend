namespace Connect_Guru.DTOs
{
    public class DemandDto
    {
        public int DemandId { get; set; }
        public int UserId { get; set; }
        public int CategoryId { get; set; }
        public string Title { get; set; } = string.Empty;
        public string Description { get; set; } = string.Empty;
        public string Address { get; set; } = string.Empty;
        public string City { get; set; } = string.Empty;
        public string State { get; set; } = string.Empty;
        public string Country { get; set; } = string.Empty;
        public string? Pincode { get; set; }
        public decimal? Latitude { get; set; }
        public decimal? Longitude { get; set; }
        public string Status { get; set; } = string.Empty;
        public DateTime CreatedAt { get; set; }
        public DateTime UpdatedAt { get; set; }

        public CategoryDto? Category { get; set; }

        /// <summary>
        /// True when the viewing business is on the Free tier -- all fields except Title/Status/Category
        /// are blanked out. Full details only load for a business with an Active paid (Pro) subscription.
        /// </summary>
        public bool DetailsLocked { get; set; }

        /// <summary>
        /// Number of distinct businesses that have viewed this demand. Only populated on the User-owner's
        /// own view of their demand (GetMyDemands/GetDemandById) -- 0 elsewhere.
        /// </summary>
        public int ViewCount { get; set; }
    }
}
