using Microsoft.Extensions.Caching.Memory;

namespace Connect_Guru.Services
{
    /// <summary>
    /// Short-lived OTP storage. Deliberately in-memory rather than a database table -- OTPs are inherently
    /// ephemeral (5 minute lifetime, single-use), so a permanent table would just be dead rows accumulating
    /// forever. If this app is ever run behind multiple server instances, this would need to move to a
    /// shared cache (e.g. Redis) since in-memory state isn't shared across instances.
    /// </summary>
    public class OtpService
    {
        private static readonly TimeSpan OtpLifetime = TimeSpan.FromMinutes(5);
        private readonly IMemoryCache _cache;

        public OtpService(IMemoryCache cache)
        {
            _cache = cache;
        }

        private static string CacheKey(string mobileNumber) => $"otp:{mobileNumber}";

        /// <summary>Generates a new 6-digit OTP and stores it, overwriting any still-pending one for this number.</summary>
        public string GenerateAndStore(string mobileNumber)
        {
            var otp = Random.Shared.Next(100000, 999999).ToString();
            _cache.Set(CacheKey(mobileNumber), otp, OtpLifetime);
            return otp;
        }

        /// <summary>Verifies the OTP and consumes it (single-use) so a correct code can't be replayed.</summary>
        public bool VerifyAndConsume(string mobileNumber, string otp)
        {
            var key = CacheKey(mobileNumber);
            if (_cache.TryGetValue(key, out string? storedOtp) && storedOtp == otp)
            {
                _cache.Remove(key);
                return true;
            }

            return false;
        }
    }
}
