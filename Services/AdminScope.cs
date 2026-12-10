using System.Security.Claims;
using MySql.Data.MySqlClient;

namespace Connect_Guru.Services
{
    /// <summary>Role names used by the admin side. Role text in the database is compared loosely ("SuperAdmin", "Super Admin", "superadmin" all work).</summary>
    public static class AdminRoles
    {
        public const string Admin = "Admin";
        public const string SuperAdmin = "SuperAdmin";

        private static string Norm(string? role) => (role ?? "").Replace(" ", "").Replace("_", "").Replace("-", "").ToLowerInvariant();
        public static bool IsSuper(string? role) => Norm(role) == "superadmin";
        public static bool IsAdminLike(string? role) => Norm(role) is "admin" or "superadmin";

        /// <summary>Role claims to put in a login cookie / JWT: a SuperAdmin also gets "Admin" so every existing admin page and API keeps working.</summary>
        public static IEnumerable<string> ClaimRoles(string role) =>
            IsSuper(role) ? new[] { Admin, SuperAdmin } : new[] { Norm(role) == "admin" ? Admin : role };
    }

    /// <summary>
    /// Which part of the data the signed-in admin may see.
    ///  • SuperAdmin → everything.
    ///  • Admin      → only customers, companies (and their rewards data) whose City is one of the cities
    ///                 assigned to them in AdminSectors. No cities assigned → sees nothing.
    ///  • Anyone else (normal app users) → not limited here; this class is only used by admin code.
    /// One instance per request.
    /// </summary>
    public class AdminScope
    {
        private readonly IHttpContextAccessor _http;
        private readonly string _cs;
        private bool _loaded;

        public bool IsLimited { get; private set; }
        public bool IsSuper { get; private set; }
        public int UserId { get; private set; }
        public List<string> Cities { get; private set; } = new();

        public AdminScope(IHttpContextAccessor http, IConfiguration configuration)
        {
            _http = http;
            _cs = configuration.GetConnectionString("DefaultConnection")
                  ?? throw new InvalidOperationException("Connection string 'DefaultConnection' is not configured.");
        }

        public async Task EnsureAsync()
        {
            if (_loaded) return;
            _loaded = true;
            var user = _http.HttpContext?.User;
            if (user?.Identity?.IsAuthenticated != true) return;
            int.TryParse(user.FindFirstValue(ClaimTypes.NameIdentifier), out var id);
            UserId = id;
            IsSuper = user.IsInRole(AdminRoles.SuperAdmin);
            if (IsSuper || !user.IsInRole(AdminRoles.Admin)) return;

            IsLimited = true;
            Cities = await CitiesForAsync(id);
        }

        /// <summary>SQL condition on <c>{alias}.City</c>: "1=1" for SuperAdmin, the admin's cities otherwise.</summary>
        public string City(string alias)
        {
            if (!IsLimited) return "1=1";
            if (Cities.Count == 0) return "1=0";
            return $"TRIM({alias}.City) IN ({string.Join(", ", Cities.Select(c => "'" + MySqlHelper.EscapeString(c) + "'"))})";
        }

        /// <summary>SQL condition for a BusinessId column: the company must be in the admin's cities.</summary>
        public string Biz(string businessIdColumn) =>
            IsLimited ? $"{businessIdColumn} IN (SELECT sb.BusinessId FROM Businesses sb WHERE {City("sb")})" : "1=1";

        /// <summary>SQL condition for a UserId column: the person must be in the admin's cities.</summary>
        public string Usr(string userIdColumn) =>
            IsLimited ? $"{userIdColumn} IN (SELECT su.UserId FROM Users su WHERE {City("su")})" : "1=1";

        public async Task<bool> CanSeeUserAsync(int userId) => !IsLimited || await ExistsAsync($"SELECT 1 FROM Users u WHERE u.UserId = @Id AND {City("u")}", userId);
        public async Task<bool> CanSeeBusinessAsync(int businessId) => !IsLimited || await ExistsAsync($"SELECT 1 FROM Businesses b WHERE b.BusinessId = @Id AND {City("b")}", businessId);

        /// <summary>Generic check: does <paramref name="sql"/> (which must use @Id and this scope's filters) return a row?</summary>
        public async Task<bool> ExistsAsync(string sql, object id)
        {
            await using var conn = new MySqlConnection(_cs);
            await conn.OpenAsync();
            await using var cmd = new MySqlCommand(sql, conn);
            cmd.Parameters.AddWithValue("@Id", id);
            return await cmd.ExecuteScalarAsync() != null;
        }

        public async Task<List<string>> CitiesForAsync(int userId)
        {
            var list = new List<string>();
            try
            {
                await using var conn = new MySqlConnection(_cs);
                await conn.OpenAsync();
                await using var cmd = new MySqlCommand("SELECT TRIM(City) FROM AdminSectors WHERE UserId = @U AND TRIM(City) <> '' ORDER BY City", conn);
                cmd.Parameters.AddWithValue("@U", userId);
                await using var r = await cmd.ExecuteReaderAsync();
                while (await r.ReadAsync()) list.Add(r.GetString(0));
            }
            catch (MySqlException ex) when (ex.Number == 1146) { /* AdminSectors not created yet → no cities */ }
            return list;
        }
    }
}
