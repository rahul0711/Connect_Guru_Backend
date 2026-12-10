using System.Text.Json;
using Connect_Guru.Services.Loyalty;
using MySql.Data.MySqlClient;

namespace Connect_Guru.Repositories
{
    /// <summary>Values the admin can edit on a person.</summary>
    public class AdminUserEdit
    {
        public string FullName { get; set; } = "";
        public string PhoneNumber { get; set; } = "";
        public string? Email { get; set; }
        public string? Gender { get; set; }
        public string? Address { get; set; }
        public string? City { get; set; }
        public string? State { get; set; }
        public string? Country { get; set; }
        public string? Pincode { get; set; }
        public string? Role { get; set; }          // User | Business | Admin | SuperAdmin
    }

    /// <summary>Values the admin can edit on a company.</summary>
    public class AdminBusinessEdit
    {
        public string BusinessName { get; set; } = "";
        public string PhoneNumber { get; set; } = "";
        public string? Email { get; set; }
        public string? WhatsAppNumber { get; set; }
        public string? Website { get; set; }
        public string? Description { get; set; }
        public string? Address { get; set; }
        public string? City { get; set; }
        public string? State { get; set; }
        public string? Country { get; set; }
        public string? Pincode { get; set; }
        public string? OpeningTime { get; set; }   // "HH:mm"
        public string? ClosingTime { get; set; }
        public string? WorkingDays { get; set; }
        public int? OwnerUserId { get; set; }
        public List<int>? CategoryIds { get; set; }
    }

    /// <summary>
    /// Admin "full access" writes: edit / delete people and companies.
    /// Deletes follow the database's own foreign keys (read from information_schema), so every linked
    /// row is removed child-first in one transaction — nothing is left orphaned and nothing half-deleted.
    /// Only columns that exist in the live database are written.
    /// </summary>
    public class AdminManageRepository
    {
        private readonly string _cs;
        public AdminManageRepository(IConfiguration configuration)
        {
            _cs = configuration.GetConnectionString("DefaultConnection")
                  ?? throw new InvalidOperationException("Connection string 'DefaultConnection' is not configured.");
        }

        // ───────────────────────── people ─────────────────────────

        public async Task UpdateUserAsync(int userId, AdminUserEdit d, int adminId, string? ip, bool actorIsSuper = true)
        {
            var name = d.FullName?.Trim() ?? "";
            var phone = d.PhoneNumber?.Trim() ?? "";
            var email = string.IsNullOrWhiteSpace(d.Email) ? "" : d.Email.Trim();
            if (name.Length == 0) throw LoyaltyException.BadRequest("Name is required.");
            if (phone.Length < 10 || phone.Length > 15 || !phone.TrimStart('+').All(char.IsDigit))
                throw LoyaltyException.BadRequest("Enter a valid phone number (10–15 digits).");

            await using var conn = await OpenAsync();
            await using var tx = await conn.BeginTransactionAsync();
            var cols = await ColumnsAsync(conn, tx, "Users");
            if (await ScalarAsync(conn, tx, "SELECT 1 FROM Users WHERE UserId = @Id", ("@Id", userId)) == null)
                throw LoyaltyException.NotFound("Person not found.");
            if (await ScalarAsync(conn, tx, "SELECT 1 FROM Users WHERE PhoneNumber = @P AND UserId <> @Id LIMIT 1", ("@P", phone), ("@Id", userId)) != null)
                throw LoyaltyException.BadRequest($"Another account already uses the phone number {phone}.");
            if (email.Length > 0 && await ScalarAsync(conn, tx, "SELECT 1 FROM Users WHERE Email = @E AND UserId <> @Id LIMIT 1", ("@E", email), ("@Id", userId)) != null)
                throw LoyaltyException.BadRequest($"Another account already uses the email {email}.");

            var set = new List<string>();
            var ps = new List<(string, object?)> { ("@Id", userId) };
            void Put(string col, object? v) { if (cols.Contains(col)) { set.Add($"`{col}` = @{col}"); ps.Add(($"@{col}", v)); } }
            Put("FullName", name);
            Put("PhoneNumber", phone);
            Put("Email", email);
            Put("Gender", Blank(d.Gender));
            Put("Address", Blank(d.Address));
            Put("City", Blank(d.City));
            Put("State", Blank(d.State));
            Put("Country", Blank(d.Country));
            Put("Pincode", Blank(d.Pincode));
            if (cols.Contains("UpdatedAt")) set.Add("UpdatedAt = NOW()");
            await ExecAsync(conn, tx, $"UPDATE Users SET {string.Join(", ", set)} WHERE UserId = @Id", ps.ToArray());

            if (!string.IsNullOrWhiteSpace(d.Role))
            {
                var wanted = d.Role.Trim();
                var currentName = Convert.ToString(await ScalarAsync(conn, tx,
                    "SELECT r.RoleName FROM UserRoles ur JOIN Roles r ON r.RoleId = ur.RoleId WHERE ur.UserId = @Id LIMIT 1", ("@Id", userId))) ?? "User";
                var changing = !string.Equals(currentName.Replace(" ", ""), wanted.Replace(" ", ""), StringComparison.OrdinalIgnoreCase);
                if (changing && !actorIsSuper && (Services.AdminRoles.IsAdminLike(wanted) || Services.AdminRoles.IsAdminLike(currentName)))
                    throw LoyaltyException.BadRequest("Only the Super Admin can give or take away admin access.");
                if (changing && userId == adminId)
                    throw LoyaltyException.BadRequest("You can't change your own role.");
                // match the role loosely, so "SuperAdmin" finds "Super Admin" / "superadmin" in the Roles table
                var roleId = await ScalarAsync(conn, tx,
                    "SELECT RoleId FROM Roles WHERE REPLACE(REPLACE(LOWER(RoleName),' ',''),'_','') = REPLACE(REPLACE(LOWER(@R),' ',''),'_','') LIMIT 1", ("@R", wanted));
                if (roleId == null) throw LoyaltyException.BadRequest($"The role “{wanted}” does not exist in the Roles table.");
                var current = await ScalarAsync(conn, tx, "SELECT RoleId FROM UserRoles WHERE UserId = @Id LIMIT 1", ("@Id", userId));
                if (current == null)
                    await ExecAsync(conn, tx, "INSERT INTO UserRoles (UserId, RoleId, CreatedAt) VALUES (@Id, @R, NOW())", ("@Id", userId), ("@R", roleId));
                else if (Convert.ToInt32(current) != Convert.ToInt32(roleId))
                {
                    await ExecAsync(conn, tx, "DELETE FROM UserRoles WHERE UserId = @Id", ("@Id", userId));
                    await ExecAsync(conn, tx, "INSERT INTO UserRoles (UserId, RoleId, CreatedAt) VALUES (@Id, @R, NOW())", ("@Id", userId), ("@R", roleId));
                }
            }
            await AuditAsync(conn, tx, adminId, "User.Edit", "User", userId, new { name, phone, email, d.City, d.Role }, ip);
            await tx.CommitAsync();
        }

        // ───────────────────────── admins & their areas (SuperAdmin) ─────────────────────────

        public record AdminWithArea(int UserId, string Name, string Phone, string Role, string Status, List<string> Cities);

        /// <summary>Everyone with the Admin or SuperAdmin role, with the cities each one looks after.</summary>
        public async Task<List<AdminWithArea>> AdminsAsync()
        {
            await using var conn = await OpenAsync();
            var hasSectors = await ScalarAsync(conn, null, "SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'AdminSectors'") != null;
            var list = new List<AdminWithArea>();
            await using (var cmd = new MySqlCommand($@"SELECT u.UserId, COALESCE(NULLIF(u.FullName,''), u.PhoneNumber) AS Name, u.PhoneNumber, r.RoleName, u.Status,
                    {(hasSectors ? "(SELECT GROUP_CONCAT(TRIM(s.City) ORDER BY s.City SEPARATOR '\n') FROM AdminSectors s WHERE s.UserId = u.UserId)" : "NULL")} AS Cities
                FROM Users u JOIN UserRoles ur ON ur.UserId = u.UserId JOIN Roles r ON r.RoleId = ur.RoleId
                WHERE REPLACE(LOWER(r.RoleName),' ','') IN ('admin','superadmin')
                ORDER BY (REPLACE(LOWER(r.RoleName),' ','') = 'superadmin') DESC, Name", conn))
            await using (var r = await cmd.ExecuteReaderAsync())
                while (await r.ReadAsync())
                    list.Add(new AdminWithArea(r.GetInt32(0), r.GetString(1), r.IsDBNull(2) ? "" : r.GetString(2), r.GetString(3),
                        r.IsDBNull(4) ? "" : r.GetString(4),
                        r.IsDBNull(5) ? new() : r.GetString(5).Split('\n', StringSplitOptions.RemoveEmptyEntries).ToList()));
            return list;
        }

        /// <summary>Distinct cities already used by companies and customers (suggestions for the area picker).</summary>
        public async Task<List<string>> KnownCitiesAsync()
        {
            await using var conn = await OpenAsync();
            var list = new List<string>();
            await using var cmd = new MySqlCommand(@"SELECT DISTINCT c FROM (
                    SELECT TRIM(City) AS c FROM Businesses UNION SELECT TRIM(City) FROM Users) x
                WHERE c IS NOT NULL AND c <> '' ORDER BY c", conn);
            await using var r = await cmd.ExecuteReaderAsync();
            while (await r.ReadAsync()) list.Add(r.GetString(0));
            return list;
        }

        /// <summary>Replaces the cities an admin looks after.</summary>
        public async Task SetAdminCitiesAsync(int userId, IEnumerable<string> cities, int actorId, string? ip)
        {
            var clean = cities.Select(c => c.Trim()).Where(c => c.Length > 0).Distinct(StringComparer.OrdinalIgnoreCase).ToList();
            if (clean.Any(c => c.Length > 100)) throw LoyaltyException.BadRequest("A city name can be at most 100 characters.");
            await using var conn = await OpenAsync();
            await using var tx = await conn.BeginTransactionAsync();
            if (await ScalarAsync(conn, tx, "SELECT 1 FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'AdminSectors'") == null)
                throw LoyaltyException.BadRequest("The AdminSectors table is missing. Run Database/Migrations/009_admin_sectors.sql first.");
            var role = Convert.ToString(await ScalarAsync(conn, tx,
                "SELECT r.RoleName FROM UserRoles ur JOIN Roles r ON r.RoleId = ur.RoleId WHERE ur.UserId = @U LIMIT 1", ("@U", userId)));
            if (!Services.AdminRoles.IsAdminLike(role)) throw LoyaltyException.BadRequest("This person is not an admin. Give them the Admin role first.");
            await ExecAsync(conn, tx, "DELETE FROM AdminSectors WHERE UserId = @U", ("@U", userId));
            foreach (var c in clean)
                await ExecAsync(conn, tx, "INSERT INTO AdminSectors (UserId, City, CreatedAt) VALUES (@U, @C, NOW())", ("@U", userId), ("@C", c));
            await AuditAsync(conn, tx, actorId, "Admin.SetArea", "User", userId, new { cities = clean }, ip);
            await tx.CommitAsync();
        }

        /// <summary>Category ids currently linked to a company.</summary>
        public async Task<List<int>> CategoryIdsAsync(int businessId)
        {
            await using var conn = await OpenAsync();
            var list = new List<int>();
            await using var cmd = new MySqlCommand("SELECT CategoryId FROM BusinessCategories WHERE BusinessId = @B", conn);
            cmd.Parameters.AddWithValue("@B", businessId);
            await using var r = await cmd.ExecuteReaderAsync();
            while (await r.ReadAsync()) list.Add(r.GetInt32(0));
            return list;
        }

        /// <summary>Companies owned by a person (to warn before deleting them).</summary>
        public async Task<List<(int Id, string Name)>> OwnedBusinessesAsync(int userId)
        {
            await using var conn = await OpenAsync();
            var list = new List<(int, string)>();
            await using var cmd = new MySqlCommand("SELECT BusinessId, BusinessName FROM Businesses WHERE OwnerUserId = @U ORDER BY BusinessId", conn);
            cmd.Parameters.AddWithValue("@U", userId);
            await using var r = await cmd.ExecuteReaderAsync();
            while (await r.ReadAsync()) list.Add((r.GetInt32(0), r.GetString(1)));
            return list;
        }

        /// <summary>Deletes a person, the companies they own, and everything linked to them.</summary>
        public async Task<string> DeleteUserAsync(int userId, int adminId, string? ip)
        {
            if (userId == adminId) throw LoyaltyException.BadRequest("You can't delete your own account.");
            await using var conn = await OpenAsync();
            await using var tx = await conn.BeginTransactionAsync();
            var name = Convert.ToString(await ScalarAsync(conn, tx, "SELECT COALESCE(NULLIF(FullName,''), PhoneNumber) FROM Users WHERE UserId = @Id", ("@Id", userId)));
            if (name == null) throw LoyaltyException.NotFound("Person not found.");
            var g = await GraphAsync(conn, tx);
            try
            {
                var owned = new List<int>();
                await using (var cmd = new MySqlCommand("SELECT BusinessId FROM Businesses WHERE OwnerUserId = @U", conn, tx))
                {
                    cmd.Parameters.AddWithValue("@U", userId);
                    await using var r = await cmd.ExecuteReaderAsync();
                    while (await r.ReadAsync()) owned.Add(r.GetInt32(0));
                }
                foreach (var b in owned) await DeleteBusinessRowsAsync(conn, tx, g, b);

                // every table that stores this person's own rows (UserId column), FK or not
                foreach (var t in g.TablesWithColumn("UserId").Where(t => !t.Equals("Users", StringComparison.OrdinalIgnoreCase)))
                    await DeleteWhereAsync(conn, tx, g, t, "`UserId` = @Id", new() { ("@Id", userId) }, 0);
                await DeleteWhereAsync(conn, tx, g, "Users", "`UserId` = @Id", new() { ("@Id", userId) }, 0);
                await AuditAsync(conn, tx, adminId, "User.Delete", "User", userId, new { name, companiesDeleted = owned }, ip);
                await tx.CommitAsync();
                return name;
            }
            catch (MySqlException ex) when (ex.Number == 1451)
            {
                await tx.RollbackAsync();
                throw LoyaltyException.Conflict("This account is still linked to other records, so nothing was deleted. Deactivate it instead. (" + ex.Message + ")");
            }
        }

        // ───────────────────────── companies ─────────────────────────

        public async Task UpdateBusinessAsync(int businessId, AdminBusinessEdit d, int adminId, string? ip)
        {
            var name = d.BusinessName?.Trim() ?? "";
            var phone = d.PhoneNumber?.Trim() ?? "";
            if (name.Length == 0) throw LoyaltyException.BadRequest("Company name is required.");
            if (phone.Length < 10 || phone.Length > 15 || !phone.TrimStart('+').All(char.IsDigit))
                throw LoyaltyException.BadRequest("Enter a valid phone number (10–15 digits).");
            TimeSpan? open = Time(d.OpeningTime, "opening"), close = Time(d.ClosingTime, "closing");

            await using var conn = await OpenAsync();
            await using var tx = await conn.BeginTransactionAsync();
            var cols = await ColumnsAsync(conn, tx, "Businesses");
            if (await ScalarAsync(conn, tx, "SELECT 1 FROM Businesses WHERE BusinessId = @Id", ("@Id", businessId)) == null)
                throw LoyaltyException.NotFound("Company not found.");
            if (d.OwnerUserId.HasValue && await ScalarAsync(conn, tx, "SELECT 1 FROM Users WHERE UserId = @U", ("@U", d.OwnerUserId.Value)) == null)
                throw LoyaltyException.BadRequest($"There is no person with id #{d.OwnerUserId}.");

            var set = new List<string>();
            var ps = new List<(string, object?)> { ("@Id", businessId) };
            void Put(string col, object? v) { if (cols.Contains(col)) { set.Add($"`{col}` = @{col}"); ps.Add(($"@{col}", v)); } }
            Put("BusinessName", name);
            Put("PhoneNumber", phone);
            Put("Email", d.Email?.Trim() ?? "");
            Put("WhatsAppNumber", Blank(d.WhatsAppNumber));
            Put("Website", Blank(d.Website));
            Put("Description", Blank(d.Description));
            Put("Address", d.Address?.Trim() ?? "");
            Put("City", d.City?.Trim() ?? "");
            Put("State", d.State?.Trim() ?? "");
            Put("Country", d.Country?.Trim() ?? "");
            Put("Pincode", Blank(d.Pincode));
            Put("OpeningTime", open);
            Put("ClosingTime", close);
            Put("WorkingDays", Blank(d.WorkingDays));
            if (d.OwnerUserId.HasValue) Put("OwnerUserId", d.OwnerUserId.Value);
            if (cols.Contains("UpdatedAt")) set.Add("UpdatedAt = NOW()");
            await ExecAsync(conn, tx, $"UPDATE Businesses SET {string.Join(", ", set)} WHERE BusinessId = @Id", ps.ToArray());

            if (d.CategoryIds != null && (await ColumnsAsync(conn, tx, "BusinessCategories")).Count > 0)
            {
                await ExecAsync(conn, tx, "DELETE FROM BusinessCategories WHERE BusinessId = @Id", ("@Id", businessId));
                foreach (var c in d.CategoryIds.Distinct())
                    await ExecAsync(conn, tx, "INSERT INTO BusinessCategories (BusinessId, CategoryId, CreatedAt) SELECT @Id, CategoryId, NOW() FROM Categories WHERE CategoryId = @C",
                        ("@Id", businessId), ("@C", c));
            }
            await AuditAsync(conn, tx, adminId, "Business.Edit", "Business", businessId, new { name, phone, d.City, d.OwnerUserId, d.CategoryIds }, ip);
            await tx.CommitAsync();
        }

        /// <summary>Deletes a company and everything linked to it (services, products, images, reviews, rewards data, payments…).</summary>
        public async Task<string> DeleteBusinessAsync(int businessId, int adminId, string? ip)
        {
            await using var conn = await OpenAsync();
            await using var tx = await conn.BeginTransactionAsync();
            var name = Convert.ToString(await ScalarAsync(conn, tx, "SELECT BusinessName FROM Businesses WHERE BusinessId = @Id", ("@Id", businessId)));
            if (name == null) throw LoyaltyException.NotFound("Company not found.");
            var g = await GraphAsync(conn, tx);
            try
            {
                await DeleteBusinessRowsAsync(conn, tx, g, businessId);
                await AuditAsync(conn, tx, adminId, "Business.Delete", "Business", businessId, new { name }, ip);
                await tx.CommitAsync();
                return name;
            }
            catch (MySqlException ex) when (ex.Number == 1451)
            {
                await tx.RollbackAsync();
                throw LoyaltyException.Conflict("This company is still linked to other records, so nothing was deleted. Suspend it instead. (" + ex.Message + ")");
            }
        }

        private static async Task DeleteBusinessRowsAsync(MySqlConnection conn, MySqlTransaction tx, Graph g, int businessId)
        {
            foreach (var t in g.TablesWithColumn("BusinessId").Where(t => !t.Equals("Businesses", StringComparison.OrdinalIgnoreCase)))
                await DeleteWhereAsync(conn, tx, g, t, "`BusinessId` = @B", new() { ("@B", businessId) }, 0);
            await DeleteWhereAsync(conn, tx, g, "Businesses", "`BusinessId` = @B", new() { ("@B", businessId) }, 0);
        }

        // ───────────────────────── FK-aware delete ─────────────────────────

        private sealed record Fk(string Table, string Column, string RefTable, string RefColumn, string Rule, bool Nullable);

        private sealed class Graph
        {
            public List<Fk> Fks { get; } = new();
            public Dictionary<string, HashSet<string>> Columns { get; } = new(StringComparer.OrdinalIgnoreCase);
            public IEnumerable<string> TablesWithColumn(string col) =>
                Columns.Where(kv => kv.Value.Contains(col)).Select(kv => kv.Key).OrderBy(t => t).ToList();
        }

        private static async Task<Graph> GraphAsync(MySqlConnection conn, MySqlTransaction tx)
        {
            var g = new Graph();
            var nullable = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            await using (var cmd = new MySqlCommand(@"SELECT c.TABLE_NAME, c.COLUMN_NAME, c.IS_NULLABLE FROM information_schema.COLUMNS c
                    JOIN information_schema.TABLES t ON t.TABLE_SCHEMA = c.TABLE_SCHEMA AND t.TABLE_NAME = c.TABLE_NAME AND t.TABLE_TYPE = 'BASE TABLE'
                    WHERE c.TABLE_SCHEMA = DATABASE()", conn, tx))
            await using (var r = await cmd.ExecuteReaderAsync())
                while (await r.ReadAsync())
                {
                    var t = r.GetString(0); var c = r.GetString(1);
                    if (!g.Columns.TryGetValue(t, out var set)) g.Columns[t] = set = new(StringComparer.OrdinalIgnoreCase);
                    set.Add(c);
                    if (r.GetString(2) == "YES") nullable.Add(t + "." + c);
                }
            await using (var cmd = new MySqlCommand(@"SELECT k.TABLE_NAME, k.COLUMN_NAME, k.REFERENCED_TABLE_NAME, k.REFERENCED_COLUMN_NAME, rc.DELETE_RULE
                    FROM information_schema.KEY_COLUMN_USAGE k
                    JOIN information_schema.REFERENTIAL_CONSTRAINTS rc
                      ON rc.CONSTRAINT_SCHEMA = k.CONSTRAINT_SCHEMA AND rc.CONSTRAINT_NAME = k.CONSTRAINT_NAME AND rc.TABLE_NAME = k.TABLE_NAME
                    WHERE k.TABLE_SCHEMA = DATABASE() AND k.REFERENCED_TABLE_NAME IS NOT NULL", conn, tx))
            await using (var r = await cmd.ExecuteReaderAsync())
                while (await r.ReadAsync())
                {
                    var t = r.GetString(0); var c = r.GetString(1);
                    g.Fks.Add(new Fk(t, c, r.GetString(2), r.GetString(3), r.GetString(4), nullable.Contains(t + "." + c)));
                }
            return g;
        }

        /// <summary>Deletes rows of <paramref name="table"/> matching <paramref name="where"/>, removing blocking child rows first.</summary>
        private static async Task DeleteWhereAsync(MySqlConnection conn, MySqlTransaction tx, Graph g, string table, string where,
            List<(string, object?)> ps, int depth)
        {
            if (depth > 8) return;
            foreach (var fk in g.Fks.Where(f => f.RefTable.Equals(table, StringComparison.OrdinalIgnoreCase)
                                             && !f.Table.Equals(table, StringComparison.OrdinalIgnoreCase)))
            {
                var childWhere = $"`{fk.Column}` IN (SELECT `{fk.RefColumn}` FROM `{table}` WHERE {where})";
                if (fk.Nullable && fk.Rule != "CASCADE")
                {
                    // optional link (e.g. Businesses.ApprovedBy) → just clear it, never delete the other row
                    if (fk.Rule != "SET NULL")
                        await ExecAsync(conn, tx, $"UPDATE `{fk.Table}` SET `{fk.Column}` = NULL WHERE {childWhere}", ps.ToArray());
                    continue;
                }
                await DeleteWhereAsync(conn, tx, g, fk.Table, childWhere, ps, depth + 1);
            }
            await ExecAsync(conn, tx, $"DELETE FROM `{table}` WHERE {where}", ps.ToArray());
        }

        // ───────────────────────── helpers ─────────────────────────

        private static string? Blank(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();

        private static TimeSpan? Time(string? s, string what)
        {
            if (string.IsNullOrWhiteSpace(s)) return null;
            if (TimeSpan.TryParse(s, out var t) && t >= TimeSpan.Zero && t < TimeSpan.FromDays(1)) return t;
            throw LoyaltyException.BadRequest($"Enter the {what} time as HH:mm.");
        }

        private async Task<MySqlConnection> OpenAsync()
        {
            var conn = new MySqlConnection(_cs);
            await conn.OpenAsync();
            return conn;
        }

        private static async Task<HashSet<string>> ColumnsAsync(MySqlConnection conn, MySqlTransaction tx, string table)
        {
            var set = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            await using var cmd = new MySqlCommand("SELECT COLUMN_NAME FROM information_schema.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = @T", conn, tx);
            cmd.Parameters.AddWithValue("@T", table);
            await using var r = await cmd.ExecuteReaderAsync();
            while (await r.ReadAsync()) set.Add(r.GetString(0));
            return set;
        }

        private static async Task<object?> ScalarAsync(MySqlConnection conn, MySqlTransaction? tx, string sql, params (string, object?)[] ps)
        {
            await using var cmd = new MySqlCommand(sql, conn, tx);
            foreach (var (n, v) in ps) cmd.Parameters.AddWithValue(n, v ?? DBNull.Value);
            var o = await cmd.ExecuteScalarAsync();
            return o is DBNull ? null : o;
        }

        private static async Task<int> ExecAsync(MySqlConnection conn, MySqlTransaction tx, string sql, params (string, object?)[] ps)
        {
            await using var cmd = new MySqlCommand(sql, conn, tx);
            foreach (var (n, v) in ps) cmd.Parameters.AddWithValue(n, v ?? DBNull.Value);
            return await cmd.ExecuteNonQueryAsync();
        }

        private static async Task AuditAsync(MySqlConnection conn, MySqlTransaction tx, int adminId, string action, string entity, int id, object values, string? ip)
        {
            if ((await ColumnsAsync(conn, tx, "AuditLogs")).Count == 0) return;   // rewards tables not installed
            await ExecAsync(conn, tx, @"INSERT INTO AuditLogs (ActorUserId, ActorRole, Action, EntityType, EntityId, OldValues, NewValues, IpAddress, CreatedAt)
                                        VALUES (@A, 'Admin', @Ac, @E, @Id, NULL, @N, @Ip, NOW())",
                ("@A", adminId), ("@Ac", action), ("@E", entity), ("@Id", id.ToString()), ("@N", JsonSerializer.Serialize(values)), ("@Ip", ip));
        }
    }
}
