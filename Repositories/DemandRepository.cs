using Connect_Guru.DTOs;
using Connect_Guru.Models;
using MySql.Data.MySqlClient;

namespace Connect_Guru.Repositories
{
    public class DemandRepository
    {
        private readonly string _connectionString;

        public DemandRepository(IConfiguration configuration)
        {
            _connectionString = configuration.GetConnectionString("DefaultConnection")
                ?? throw new InvalidOperationException("Connection string 'DefaultConnection' is not configured.");
        }

        private MySqlConnection CreateConnection() => new MySqlConnection(_connectionString);

        private static Demand MapDemand(MySqlDataReader reader)
        {
            return new Demand
            {
                DemandId    = reader.GetInt32("DemandId"),
                UserId      = reader.GetInt32("UserId"),
                CategoryId  = reader.GetInt32("CategoryId"),
                Title       = reader.GetString("Title"),
                Description = reader.GetString("Description"),
                Address     = reader.GetString("Address"),
                City        = reader.GetString("City"),
                State       = reader.GetString("State"),
                Country     = reader.GetString("Country"),
                Pincode     = reader.IsDBNull(reader.GetOrdinal("Pincode"))   ? null : reader.GetString("Pincode"),
                Latitude    = reader.IsDBNull(reader.GetOrdinal("Latitude"))  ? null : reader.GetDecimal("Latitude"),
                Longitude   = reader.IsDBNull(reader.GetOrdinal("Longitude")) ? null : reader.GetDecimal("Longitude"),
                Status      = reader.GetString("Status"),
                CreatedAt   = reader.GetDateTime("CreatedAt"),
                UpdatedAt   = reader.GetDateTime("UpdatedAt"),
            };
        }

        public async Task<int> CreateDemandAsync(Demand demand)
        {
            const string sql = @"
                INSERT INTO Demands (
                    UserId, CategoryId, Title, Description, Address, City, State, Country,
                    Pincode, Latitude, Longitude, Status, CreatedAt, UpdatedAt
                ) VALUES (
                    @UserId, @CategoryId, @Title, @Description, @Address, @City, @State, @Country,
                    @Pincode, @Latitude, @Longitude, @Status, NOW(), NOW()
                );
                SELECT LAST_INSERT_ID();";

            await using var conn = CreateConnection();
            await conn.OpenAsync();
            await using var cmd = new MySqlCommand(sql, conn);

            cmd.Parameters.AddWithValue("@UserId",      demand.UserId);
            cmd.Parameters.AddWithValue("@CategoryId",  demand.CategoryId);
            cmd.Parameters.AddWithValue("@Title",       demand.Title);
            cmd.Parameters.AddWithValue("@Description", demand.Description);
            cmd.Parameters.AddWithValue("@Address",     demand.Address);
            cmd.Parameters.AddWithValue("@City",        demand.City);
            cmd.Parameters.AddWithValue("@State",       demand.State);
            cmd.Parameters.AddWithValue("@Country",     demand.Country);
            cmd.Parameters.AddWithValue("@Pincode",     (object?)demand.Pincode   ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@Latitude",    (object?)demand.Latitude  ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@Longitude",   (object?)demand.Longitude ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@Status",      demand.Status);

            return Convert.ToInt32(await cmd.ExecuteScalarAsync());
        }

        public async Task<Demand?> GetDemandByIdAsync(int demandId)
        {
            const string sql = "SELECT * FROM Demands WHERE DemandId = @DemandId LIMIT 1";
            await using var conn = CreateConnection();
            await conn.OpenAsync();
            await using var cmd = new MySqlCommand(sql, conn);
            cmd.Parameters.AddWithValue("@DemandId", demandId);

            await using var reader = (MySqlDataReader)await cmd.ExecuteReaderAsync();
            if (await reader.ReadAsync())
                return MapDemand(reader);

            return null;
        }

        public async Task<List<Demand>> GetDemandsByUserIdAsync(int userId)
        {
            const string sql = "SELECT * FROM Demands WHERE UserId = @UserId ORDER BY CreatedAt DESC";
            var demands = new List<Demand>();

            await using var conn = CreateConnection();
            await conn.OpenAsync();
            await using var cmd = new MySqlCommand(sql, conn);
            cmd.Parameters.AddWithValue("@UserId", userId);

            await using var reader = (MySqlDataReader)await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
                demands.Add(MapDemand(reader));

            return demands;
        }

        /// <summary>
        /// Only demands whose category is currently active are returned, so a demand
        /// posted under a category that has since been deactivated drops out of discovery.
        /// </summary>
        public async Task<List<Demand>> GetOpenDemandsAsync()
        {
            const string sql = @"
                SELECT d.* FROM Demands d
                INNER JOIN Categories c ON c.CategoryId = d.CategoryId
                WHERE d.Status = 'Open' AND c.IsActive = TRUE
                ORDER BY d.CreatedAt DESC";

            var demands = new List<Demand>();
            await using var conn = CreateConnection();
            await conn.OpenAsync();
            await using var cmd = new MySqlCommand(sql, conn);

            await using var reader = (MySqlDataReader)await cmd.ExecuteReaderAsync();
            while (await reader.ReadAsync())
                demands.Add(MapDemand(reader));

            return demands;
        }

        public async Task<bool> UpdateDemandAsync(int demandId, UpdateDemandRequestDto dto, Demand existing)
        {
            const string sql = @"
                UPDATE Demands SET
                    CategoryId  = @CategoryId,
                    Title       = @Title,
                    Description = @Description,
                    Address     = @Address,
                    City        = @City,
                    State       = @State,
                    Country     = @Country,
                    Pincode     = @Pincode,
                    Latitude    = @Latitude,
                    Longitude   = @Longitude,
                    UpdatedAt   = NOW()
                WHERE DemandId = @DemandId";

            await using var conn = CreateConnection();
            await conn.OpenAsync();
            await using var cmd = new MySqlCommand(sql, conn);

            cmd.Parameters.AddWithValue("@DemandId",    demandId);
            cmd.Parameters.AddWithValue("@CategoryId",  dto.CategoryId  ?? existing.CategoryId);
            cmd.Parameters.AddWithValue("@Title",       dto.Title       ?? existing.Title);
            cmd.Parameters.AddWithValue("@Description", dto.Description ?? existing.Description);
            cmd.Parameters.AddWithValue("@Address",     dto.Address     ?? existing.Address);
            cmd.Parameters.AddWithValue("@City",        dto.City        ?? existing.City);
            cmd.Parameters.AddWithValue("@State",       dto.State       ?? existing.State);
            cmd.Parameters.AddWithValue("@Country",     dto.Country     ?? existing.Country);
            cmd.Parameters.AddWithValue("@Pincode",     (object?)(dto.Pincode ?? existing.Pincode)     ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@Latitude",    (object?)(dto.Latitude ?? existing.Latitude)   ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@Longitude",   (object?)(dto.Longitude ?? existing.Longitude) ?? DBNull.Value);

            var rows = await cmd.ExecuteNonQueryAsync();
            return rows > 0;
        }

        public async Task<bool> UpdateDemandStatusAsync(int demandId, string status)
        {
            const string sql = @"
                UPDATE Demands SET
                    Status    = @Status,
                    UpdatedAt = NOW()
                WHERE DemandId = @DemandId";

            await using var conn = CreateConnection();
            await conn.OpenAsync();
            await using var cmd = new MySqlCommand(sql, conn);

            cmd.Parameters.AddWithValue("@DemandId", demandId);
            cmd.Parameters.AddWithValue("@Status",   status);

            var rows = await cmd.ExecuteNonQueryAsync();
            return rows > 0;
        }
    }
}
