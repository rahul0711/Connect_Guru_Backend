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
        private const int MaxWrongAttempts = 5;
        private readonly IMemoryCache _cache;
        private readonly Dictionary<string, string> _fixedOtps;

        public OtpService(IMemoryCache cache, IConfiguration config)
        {
            _cache = cache;
            // "FixedOtps" in appsettings: { "<mobile>": "<6-digit code>" } — demo accounts without a real phone.
            // These numbers get no SMS and always accept their fixed code. Leave the section empty in production.
            _fixedOtps = config.GetSection("FixedOtps").GetChildren()
                .Where(c => !string.IsNullOrWhiteSpace(c.Key) && !string.IsNullOrWhiteSpace(c.Value))
                .ToDictionary(c => c.Key.Trim(), c => c.Value!.Trim());
        }

        /// <summary>True for a demo number with a fixed OTP — callers skip sending the SMS.</summary>
        public bool IsFixed(string mobileNumber) => _fixedOtps.ContainsKey(mobileNumber.Trim());

        /// <summary>Login/registration OTPs keep the original key; other purposes (e.g. "reset") get their own slot,
        /// so requesting one kind of OTP can never overwrite or satisfy another.</summary>
        private static string CacheKey(string mobileNumber, string? purpose = null) =>
            purpose == null ? $"otp:{mobileNumber}" : $"otp:{purpose}:{mobileNumber}";

        /// <summary>Generates a new 6-digit OTP and stores it, overwriting any still-pending one for this number.</summary>
        public string GenerateAndStore(string mobileNumber, string? purpose = null)
        {
            var otp = _fixedOtps.TryGetValue(mobileNumber.Trim(), out var fixedOtp)
                ? fixedOtp
                : Random.Shared.Next(100000, 999999).ToString();
            _cache.Set(CacheKey(mobileNumber, purpose), otp, OtpLifetime);
            _cache.Remove(CacheKey(mobileNumber, purpose) + ":attempts");
            return otp;
        }

        /// <summary>Verifies the OTP and consumes it (single-use) so a correct code can't be replayed.</summary>
        public bool VerifyAndConsume(string mobileNumber, string otp, string? purpose = null)
        {
            var key = CacheKey(mobileNumber, purpose);
            var attemptsKey = key + ":attempts";
            if (_cache.TryGetValue(key, out string? storedOtp) && storedOtp == otp)
            {
                _cache.Remove(key);
                _cache.Remove(attemptsKey);
                return true;
            }

            // Brute-force guard: after MaxWrongAttempts wrong guesses the pending OTP is discarded,
            // so the caller must request a new code.
            if (storedOtp != null)
            {
                var attempts = _cache.TryGetValue(attemptsKey, out int a) ? a + 1 : 1;
                if (attempts >= MaxWrongAttempts)
                {
                    _cache.Remove(key);
                    _cache.Remove(attemptsKey);
                }
                else
                {
                    _cache.Set(attemptsKey, attempts, OtpLifetime);
                }
            }
            return false;
        }
    }
}
