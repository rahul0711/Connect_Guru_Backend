-- =====================================================================================
-- connectguru_vapi_valsad_seed.sql — Vapi & Valsad demo data for ConnectGuru
-- DATA ONLY. Uses existing tables; no CREATE / ALTER / DROP / DELETE / TRUNCATE.
-- Safe to run again: everything that already exists is skipped (nothing is overwritten).
--
-- What it adds
--   • 8 people (2 area admins, 2 shop owners, 4 customers) + 5 owners for the other shops
--     (the app allows ONE business per owner). No passwords: OTP-login placeholder.
--   • 7 approved shops (4 Vapi, 3 Valsad): 2 bakeries, 2 stationery, 3 kirana — each with
--     category, rewards enrolment (dues account) and a counter QR code.
--   • Sonu → Vapi admin, Dainisha → Valsad admin (AdminSectors, if that table exists).
--   • 10-item reward marketplace (6 shop vouchers + 4 Connect Guru code vouchers, 5 codes each).
--   • 18 approved bill claims (2.5–6 days old) → points batches + points ledger + shop dues ledger.
--   • 6 redemptions (4 fulfilled, 2 waiting) paid from those batches.
--   • Final ready-to-redeem points: Bhavini 3,450 · Harshil 2,850 · Heet 4,200 · Nehal 2,600.
--   • A few reviews, follows, saves, profile views, inquiries and notifications.
--
-- NOT added (on purpose): Payments / subscriptions / merchant settlements — those are real
-- Razorpay records and fake ones would show up as real revenue. Shop dues stay "to be settled".
--
-- If MySQL Workbench stops on an error, run:  ROLLBACK;   (nothing will have been saved)
-- =====================================================================================
SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;

-- ▼▼ Phone numbers / emails for the 5 extra shop owners — REPLACE with the real ones before running ▼▼
SET @ph_fusion  = '9000000301', @em_fusion  = 'fusionstores.vapi@connectguru.in';
SET @ph_lakhani = '9000000302', @em_lakhani = 'lakhanistore.valsad@connectguru.in';
SET @ph_bayosa  = '9000000303', @em_bayosa  = 'bayosamataji.vapi@connectguru.in';
SET @ph_durga   = '9000000304', @em_durga   = 'durgakirana.vapi@connectguru.in';
SET @ph_anand   = '9000000305', @em_anand   = 'anandgeneral.valsad@connectguru.in';
-- ▲▲ ─────────────────────────────────────────────────────────────────────────────────── ▲▲

START TRANSACTION;
SET @now = NOW();

-- ── 1. roles (must already exist — nothing is created) ───────────────────────────────────
SET @r_user  = (SELECT RoleId FROM Roles WHERE REPLACE(LOWER(RoleName),' ','') = 'user'     ORDER BY RoleId LIMIT 1);
SET @r_biz   = (SELECT RoleId FROM Roles WHERE REPLACE(LOWER(RoleName),' ','') = 'business' ORDER BY RoleId LIMIT 1);
SET @r_admin = (SELECT RoleId FROM Roles WHERE REPLACE(LOWER(RoleName),' ','') = 'admin'    ORDER BY RoleId LIMIT 1);
SELECT IF(@r_user IS NULL OR @r_biz IS NULL OR @r_admin IS NULL,
          'STOP: Roles table is missing User / Business / Admin — run ROLLBACK;', 'Roles OK') AS step_1_roles;

-- ── 2. people (skipped if the phone OR email already exists — existing people are never changed)
-- Sonu Santhosh (Admin, Vapi)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Sonu Santhosh', LOWER('sonu@gmail.com'), '9726098725', CONCAT('otp-', REPLACE(UUID(), '-', '')), 'C-311, M-Cube, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST('9726098725' AS BINARY) OR LOWER(Email) = CAST(LOWER('sonu@gmail.com') AS BINARY));
SET @u_SON = (SELECT UserId FROM Users WHERE PhoneNumber = CAST('9726098725' AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_SON, @r_admin, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_SON IS NOT NULL AND @r_admin IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_SON);
-- Shivang Patel (Business, Vapi)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Shivang Patel', LOWER('shivang@gmail.com'), '8734991111', CONCAT('otp-', REPLACE(UUID(), '-', '')), 'Flat No. 402, Shantiniketan Residency, Near Gunjan Chokdi, GIDC, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST('8734991111' AS BINARY) OR LOWER(Email) = CAST(LOWER('shivang@gmail.com') AS BINARY));
SET @u_SHV = (SELECT UserId FROM Users WHERE PhoneNumber = CAST('8734991111' AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_SHV, @r_biz, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_SHV IS NOT NULL AND @r_biz IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_SHV);
-- Bhavini (User, Vapi)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Bhavini', LOWER('bhavini@gmail.com'), '9727694971', CONCAT('otp-', REPLACE(UUID(), '-', '')), 'B-204, Gokul Dham Apartment, Near Silvassa Road, Chala, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST('9727694971' AS BINARY) OR LOWER(Email) = CAST(LOWER('bhavini@gmail.com') AS BINARY));
SET @u_BHV = (SELECT UserId FROM Users WHERE PhoneNumber = CAST('9727694971' AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_BHV, @r_user, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_BHV IS NOT NULL AND @r_user IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_BHV);
-- Dainisha (Admin, Valsad)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Dainisha', LOWER('dainisha@gmail.com'), '9624858177', CONCAT('otp-', REPLACE(UUID(), '-', '')), 'A-301, Shivam Heights, Near Tithal Road, Halar, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST('9624858177' AS BINARY) OR LOWER(Email) = CAST(LOWER('dainisha@gmail.com') AS BINARY));
SET @u_DAI = (SELECT UserId FROM Users WHERE PhoneNumber = CAST('9624858177' AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_DAI, @r_admin, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_DAI IS NOT NULL AND @r_admin IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_DAI);
-- Yukti (Business, Valsad)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Yukti', LOWER('yukti@gmail.com'), '8200634931', CONCAT('otp-', REPLACE(UUID(), '-', '')), '14, Nilkanth Park Society, Near Dharampur Road, Abrama, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST('8200634931' AS BINARY) OR LOWER(Email) = CAST(LOWER('yukti@gmail.com') AS BINARY));
SET @u_YUK = (SELECT UserId FROM Users WHERE PhoneNumber = CAST('8200634931' AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_YUK, @r_biz, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_YUK IS NOT NULL AND @r_biz IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_YUK);
-- Harshil (User, Valsad)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Harshil', LOWER('harshil@gmail.com'), '6355722744', CONCAT('otp-', REPLACE(UUID(), '-', '')), 'C-105, Sahyadri Enclave, Near Nanakwada Road, Mograwadi, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST('6355722744' AS BINARY) OR LOWER(Email) = CAST(LOWER('harshil@gmail.com') AS BINARY));
SET @u_HAR = (SELECT UserId FROM Users WHERE PhoneNumber = CAST('6355722744' AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_HAR, @r_user, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_HAR IS NOT NULL AND @r_user IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_HAR);
-- Heet (User, Valsad)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Heet', LOWER('heet@gmail.com'), '9726877179', CONCAT('otp-', REPLACE(UUID(), '-', '')), 'B-12, Suryoday Residency, Near Station Road, Bechar Road, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST('9726877179' AS BINARY) OR LOWER(Email) = CAST(LOWER('heet@gmail.com') AS BINARY));
SET @u_HEE = (SELECT UserId FROM Users WHERE PhoneNumber = CAST('9726877179' AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_HEE, @r_user, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_HEE IS NOT NULL AND @r_user IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_HEE);
-- Nehal (User, Vapi)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Nehal', LOWER('nehal@gmail.com'), '7984559231', CONCAT('otp-', REPLACE(UUID(), '-', '')), 'D-503, Green Valley Residency, Near Vapi-Daman Main Road, Chanod, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST('7984559231' AS BINARY) OR LOWER(Email) = CAST(LOWER('nehal@gmail.com') AS BINARY));
SET @u_NEH = (SELECT UserId FROM Users WHERE PhoneNumber = CAST('7984559231' AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_NEH, @r_user, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_NEH IS NOT NULL AND @r_user IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_NEH);
-- Fusion Stores (Owner) (Business, Vapi)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Fusion Stores (Owner)', LOWER(@em_fusion), @ph_fusion, CONCAT('otp-', REPLACE(UUID(), '-', '')), 'Shop No. 10, Rajmoti Complex, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST(@ph_fusion AS BINARY) OR LOWER(Email) = CAST(LOWER(@em_fusion) AS BINARY));
SET @u_OFU = (SELECT UserId FROM Users WHERE PhoneNumber = CAST(@ph_fusion AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_OFU, @r_biz, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_OFU IS NOT NULL AND @r_biz IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_OFU);
-- Lakhani Store (Owner) (Business, Valsad)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Lakhani Store (Owner)', LOWER(@em_lakhani), @ph_lakhani, CONCAT('otp-', REPLACE(UUID(), '-', '')), 'M.G. Road, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST(@ph_lakhani AS BINARY) OR LOWER(Email) = CAST(LOWER(@em_lakhani) AS BINARY));
SET @u_OLA = (SELECT UserId FROM Users WHERE PhoneNumber = CAST(@ph_lakhani AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_OLA, @r_biz, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_OLA IS NOT NULL AND @r_biz IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_OLA);
-- Bayosa Mataji Kirana Store (Owner) (Business, Vapi)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Bayosa Mataji Kirana Store (Owner)', LOWER(@em_bayosa), @ph_bayosa, CONCAT('otp-', REPLACE(UUID(), '-', '')), 'Custom Road, Chala, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST(@ph_bayosa AS BINARY) OR LOWER(Email) = CAST(LOWER(@em_bayosa) AS BINARY));
SET @u_OBA = (SELECT UserId FROM Users WHERE PhoneNumber = CAST(@ph_bayosa AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_OBA, @r_biz, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_OBA IS NOT NULL AND @r_biz IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_OBA);
-- Durga Kirana Store (Owner) (Business, Vapi)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Durga Kirana Store (Owner)', LOWER(@em_durga), @ph_durga, CONCAT('otp-', REPLACE(UUID(), '-', '')), 'J Type Road, Imran Nagar, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST(@ph_durga AS BINARY) OR LOWER(Email) = CAST(LOWER(@em_durga) AS BINARY));
SET @u_ODU = (SELECT UserId FROM Users WHERE PhoneNumber = CAST(@ph_durga AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_ODU, @r_biz, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_ODU IS NOT NULL AND @r_biz IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_ODU);
-- Anand General Stores (Owner) (Business, Valsad)
INSERT INTO Users (FullName, Email, PhoneNumber, PasswordHash, Address, City, State, Country, Pincode, Status, CreatedAt, UpdatedAt)
SELECT 'Anand General Stores (Owner)', LOWER(@em_anand), @ph_anand, CONCAT('otp-', REPLACE(UUID(), '-', '')), 'Ambedkar Shopping Center, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Active', (@now - INTERVAL 43200 MINUTE), @now
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Users WHERE PhoneNumber = CAST(@ph_anand AS BINARY) OR LOWER(Email) = CAST(LOWER(@em_anand) AS BINARY));
SET @u_OAN = (SELECT UserId FROM Users WHERE PhoneNumber = CAST(@ph_anand AS BINARY) ORDER BY UserId LIMIT 1);
INSERT INTO UserRoles (UserId, RoleId, CreatedAt)
SELECT @u_OAN, @r_biz, (@now - INTERVAL 43200 MINUTE) FROM DUAL
WHERE @u_OAN IS NOT NULL AND @r_biz IS NOT NULL AND NOT EXISTS (SELECT 1 FROM UserRoles WHERE UserId = @u_OAN);

-- ── 3. area admins: Sonu → Vapi, Dainisha → Valsad (only if the AdminSectors table exists)
SET @has_sectors = (SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'AdminSectors');
SET @sql = IF(@has_sectors = 1,
  CONCAT('INSERT INTO AdminSectors (UserId, City, CreatedAt) SELECT UserId, ''Vapi'', NOW() FROM Users WHERE UserId = ', COALESCE(@u_SON, 0),
         ' AND NOT EXISTS (SELECT 1 FROM AdminSectors WHERE UserId = ', COALESCE(@u_SON, 0), ' AND City = ''Vapi'')'),
  'SELECT ''AdminSectors table not found — area admins skipped (run 009_admin_sectors.sql, then this script again)'' AS step_3_note');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;
SET @sql = IF(@has_sectors = 1,
  CONCAT('INSERT INTO AdminSectors (UserId, City, CreatedAt) SELECT UserId, ''Valsad'', NOW() FROM Users WHERE UserId = ', COALESCE(@u_DAI, 0),
         ' AND NOT EXISTS (SELECT 1 FROM AdminSectors WHERE UserId = ', COALESCE(@u_DAI, 0), ' AND City = ''Valsad'')'),
  'SELECT 1');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

-- ── 4. business categories (added only if missing)
INSERT INTO Categories (CategoryName, Description, IsActive, CreatedAt, UpdatedAt)
SELECT 'Bakery', 'Bakeries, cake shops and fresh breads', 1, @now, @now FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Categories WHERE CategoryName = 'Bakery');
INSERT INTO Categories (CategoryName, Description, IsActive, CreatedAt, UpdatedAt)
SELECT 'Stationery', 'Stationery, books and office supplies', 1, @now, @now FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Categories WHERE CategoryName = 'Stationery');
INSERT INTO Categories (CategoryName, Description, IsActive, CreatedAt, UpdatedAt)
SELECT 'Kirana & Grocery', 'Kirana, grocery and daily-needs stores', 1, @now, @now FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM Categories WHERE CategoryName = 'Kirana & Grocery');

-- ── 5. shops (one per owner — skipped if that owner already has a business)
-- Mr. Bake (Vapi)
INSERT INTO Businesses (OwnerUserId, BusinessName, Email, PhoneNumber, Address, City, State, Country, Pincode, Description, WhatsAppNumber,
                        Status, ApprovedAt, ApprovedBy, CreatedAt, UpdatedAt)
SELECT u.UserId, 'Mr. Bake', COALESCE(u.Email, ''), u.PhoneNumber, 'Chala, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Cakes, pastries, breads and fresh bakery snacks.', u.PhoneNumber,
       'Approved', (@now - INTERVAL 41760 MINUTE), @u_SON, (@now - INTERVAL 42000 MINUTE), @now
FROM Users u WHERE u.UserId = @u_SHV AND NOT EXISTS (SELECT 1 FROM Businesses WHERE OwnerUserId = @u_SHV);
SET @b_MRB = (SELECT BusinessId FROM Businesses WHERE OwnerUserId = @u_SHV AND BusinessName = 'Mr. Bake' ORDER BY BusinessId LIMIT 1);
INSERT INTO BusinessCategories (BusinessId, CategoryId, CreatedAt)
SELECT @b_MRB, c.CategoryId, @now FROM Categories c
WHERE @b_MRB IS NOT NULL AND c.CategoryName = 'Bakery'
  AND NOT EXISTS (SELECT 1 FROM BusinessCategories x WHERE x.BusinessId = @b_MRB AND x.CategoryId = c.CategoryId)
ORDER BY c.CategoryId LIMIT 1;
INSERT INTO MerchantLoyaltyAccounts (BusinessId, IsEnrolled, AmountLimit, SettlementCycleDays, CreatedAt)
SELECT @b_MRB, 1,
       COALESCE((SELECT CAST(SettingValue AS DECIMAL(12,2)) FROM LoyaltySettings WHERE SettingKey = 'DefaultMerchantAmountLimit'), 2000),
       COALESCE((SELECT CAST(SettingValue AS UNSIGNED) FROM LoyaltySettings WHERE SettingKey = 'DefaultSettlementCycleDays'), 7), (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_MRB IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_MRB);
INSERT INTO MerchantQrCodes (BusinessId, QrToken, Label, CreatedAt)
SELECT @b_MRB, REPLACE(REPLACE(REPLACE(TO_BASE64(RANDOM_BYTES(18)), '+', '-'), '/', '_'), '=', ''), 'Main counter', (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_MRB IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantQrCodes WHERE BusinessId = @b_MRB AND IsActive = 1);
SET @q_MRB = (SELECT QrCodeId FROM MerchantQrCodes WHERE BusinessId = @b_MRB AND IsActive = 1 ORDER BY QrCodeId LIMIT 1);
SET @o_MRB = @u_SHV;
-- Atul Bakery (Valsad)
INSERT INTO Businesses (OwnerUserId, BusinessName, Email, PhoneNumber, Address, City, State, Country, Pincode, Description, WhatsAppNumber,
                        Status, ApprovedAt, ApprovedBy, CreatedAt, UpdatedAt)
SELECT u.UserId, 'Atul Bakery', COALESCE(u.Email, ''), u.PhoneNumber, 'Tithal Road, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Breads, cakes, cookies and bakery snacks.', u.PhoneNumber,
       'Approved', (@now - INTERVAL 41760 MINUTE), @u_DAI, (@now - INTERVAL 42000 MINUTE), @now
FROM Users u WHERE u.UserId = @u_YUK AND NOT EXISTS (SELECT 1 FROM Businesses WHERE OwnerUserId = @u_YUK);
SET @b_ATB = (SELECT BusinessId FROM Businesses WHERE OwnerUserId = @u_YUK AND BusinessName = 'Atul Bakery' ORDER BY BusinessId LIMIT 1);
INSERT INTO BusinessCategories (BusinessId, CategoryId, CreatedAt)
SELECT @b_ATB, c.CategoryId, @now FROM Categories c
WHERE @b_ATB IS NOT NULL AND c.CategoryName = 'Bakery'
  AND NOT EXISTS (SELECT 1 FROM BusinessCategories x WHERE x.BusinessId = @b_ATB AND x.CategoryId = c.CategoryId)
ORDER BY c.CategoryId LIMIT 1;
INSERT INTO MerchantLoyaltyAccounts (BusinessId, IsEnrolled, AmountLimit, SettlementCycleDays, CreatedAt)
SELECT @b_ATB, 1,
       COALESCE((SELECT CAST(SettingValue AS DECIMAL(12,2)) FROM LoyaltySettings WHERE SettingKey = 'DefaultMerchantAmountLimit'), 2000),
       COALESCE((SELECT CAST(SettingValue AS UNSIGNED) FROM LoyaltySettings WHERE SettingKey = 'DefaultSettlementCycleDays'), 7), (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_ATB IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_ATB);
INSERT INTO MerchantQrCodes (BusinessId, QrToken, Label, CreatedAt)
SELECT @b_ATB, REPLACE(REPLACE(REPLACE(TO_BASE64(RANDOM_BYTES(18)), '+', '-'), '/', '_'), '=', ''), 'Main counter', (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_ATB IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantQrCodes WHERE BusinessId = @b_ATB AND IsActive = 1);
SET @q_ATB = (SELECT QrCodeId FROM MerchantQrCodes WHERE BusinessId = @b_ATB AND IsActive = 1 ORDER BY QrCodeId LIMIT 1);
SET @o_ATB = @u_YUK;
-- Fusion Stores (Vapi)
INSERT INTO Businesses (OwnerUserId, BusinessName, Email, PhoneNumber, Address, City, State, Country, Pincode, Description, WhatsAppNumber,
                        Status, ApprovedAt, ApprovedBy, CreatedAt, UpdatedAt)
SELECT u.UserId, 'Fusion Stores', COALESCE(u.Email, ''), u.PhoneNumber, 'Shop No. 10, Rajmoti Complex, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'School and office stationery, books and gifts.', u.PhoneNumber,
       'Approved', (@now - INTERVAL 41760 MINUTE), @u_SON, (@now - INTERVAL 42000 MINUTE), @now
FROM Users u WHERE u.UserId = @u_OFU AND NOT EXISTS (SELECT 1 FROM Businesses WHERE OwnerUserId = @u_OFU);
SET @b_FUS = (SELECT BusinessId FROM Businesses WHERE OwnerUserId = @u_OFU AND BusinessName = 'Fusion Stores' ORDER BY BusinessId LIMIT 1);
INSERT INTO BusinessCategories (BusinessId, CategoryId, CreatedAt)
SELECT @b_FUS, c.CategoryId, @now FROM Categories c
WHERE @b_FUS IS NOT NULL AND c.CategoryName = 'Stationery'
  AND NOT EXISTS (SELECT 1 FROM BusinessCategories x WHERE x.BusinessId = @b_FUS AND x.CategoryId = c.CategoryId)
ORDER BY c.CategoryId LIMIT 1;
INSERT INTO MerchantLoyaltyAccounts (BusinessId, IsEnrolled, AmountLimit, SettlementCycleDays, CreatedAt)
SELECT @b_FUS, 1,
       COALESCE((SELECT CAST(SettingValue AS DECIMAL(12,2)) FROM LoyaltySettings WHERE SettingKey = 'DefaultMerchantAmountLimit'), 2000),
       COALESCE((SELECT CAST(SettingValue AS UNSIGNED) FROM LoyaltySettings WHERE SettingKey = 'DefaultSettlementCycleDays'), 7), (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_FUS IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_FUS);
INSERT INTO MerchantQrCodes (BusinessId, QrToken, Label, CreatedAt)
SELECT @b_FUS, REPLACE(REPLACE(REPLACE(TO_BASE64(RANDOM_BYTES(18)), '+', '-'), '/', '_'), '=', ''), 'Main counter', (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_FUS IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantQrCodes WHERE BusinessId = @b_FUS AND IsActive = 1);
SET @q_FUS = (SELECT QrCodeId FROM MerchantQrCodes WHERE BusinessId = @b_FUS AND IsActive = 1 ORDER BY QrCodeId LIMIT 1);
SET @o_FUS = @u_OFU;
-- Lakhani Store (Valsad)
INSERT INTO Businesses (OwnerUserId, BusinessName, Email, PhoneNumber, Address, City, State, Country, Pincode, Description, WhatsAppNumber,
                        Status, ApprovedAt, ApprovedBy, CreatedAt, UpdatedAt)
SELECT u.UserId, 'Lakhani Store', COALESCE(u.Email, ''), u.PhoneNumber, 'M.G. Road, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Notebooks, school stationery and office supplies.', u.PhoneNumber,
       'Approved', (@now - INTERVAL 41760 MINUTE), @u_DAI, (@now - INTERVAL 42000 MINUTE), @now
FROM Users u WHERE u.UserId = @u_OLA AND NOT EXISTS (SELECT 1 FROM Businesses WHERE OwnerUserId = @u_OLA);
SET @b_LAK = (SELECT BusinessId FROM Businesses WHERE OwnerUserId = @u_OLA AND BusinessName = 'Lakhani Store' ORDER BY BusinessId LIMIT 1);
INSERT INTO BusinessCategories (BusinessId, CategoryId, CreatedAt)
SELECT @b_LAK, c.CategoryId, @now FROM Categories c
WHERE @b_LAK IS NOT NULL AND c.CategoryName = 'Stationery'
  AND NOT EXISTS (SELECT 1 FROM BusinessCategories x WHERE x.BusinessId = @b_LAK AND x.CategoryId = c.CategoryId)
ORDER BY c.CategoryId LIMIT 1;
INSERT INTO MerchantLoyaltyAccounts (BusinessId, IsEnrolled, AmountLimit, SettlementCycleDays, CreatedAt)
SELECT @b_LAK, 1,
       COALESCE((SELECT CAST(SettingValue AS DECIMAL(12,2)) FROM LoyaltySettings WHERE SettingKey = 'DefaultMerchantAmountLimit'), 2000),
       COALESCE((SELECT CAST(SettingValue AS UNSIGNED) FROM LoyaltySettings WHERE SettingKey = 'DefaultSettlementCycleDays'), 7), (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_LAK IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_LAK);
INSERT INTO MerchantQrCodes (BusinessId, QrToken, Label, CreatedAt)
SELECT @b_LAK, REPLACE(REPLACE(REPLACE(TO_BASE64(RANDOM_BYTES(18)), '+', '-'), '/', '_'), '=', ''), 'Main counter', (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_LAK IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantQrCodes WHERE BusinessId = @b_LAK AND IsActive = 1);
SET @q_LAK = (SELECT QrCodeId FROM MerchantQrCodes WHERE BusinessId = @b_LAK AND IsActive = 1 ORDER BY QrCodeId LIMIT 1);
SET @o_LAK = @u_OLA;
-- Bayosa Mataji Kirana Store (Vapi)
INSERT INTO Businesses (OwnerUserId, BusinessName, Email, PhoneNumber, Address, City, State, Country, Pincode, Description, WhatsAppNumber,
                        Status, ApprovedAt, ApprovedBy, CreatedAt, UpdatedAt)
SELECT u.UserId, 'Bayosa Mataji Kirana Store', COALESCE(u.Email, ''), u.PhoneNumber, 'Custom Road, Chala, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Everyday groceries and household essentials.', u.PhoneNumber,
       'Approved', (@now - INTERVAL 41760 MINUTE), @u_SON, (@now - INTERVAL 42000 MINUTE), @now
FROM Users u WHERE u.UserId = @u_OBA AND NOT EXISTS (SELECT 1 FROM Businesses WHERE OwnerUserId = @u_OBA);
SET @b_BAY = (SELECT BusinessId FROM Businesses WHERE OwnerUserId = @u_OBA AND BusinessName = 'Bayosa Mataji Kirana Store' ORDER BY BusinessId LIMIT 1);
INSERT INTO BusinessCategories (BusinessId, CategoryId, CreatedAt)
SELECT @b_BAY, c.CategoryId, @now FROM Categories c
WHERE @b_BAY IS NOT NULL AND c.CategoryName = 'Kirana & Grocery'
  AND NOT EXISTS (SELECT 1 FROM BusinessCategories x WHERE x.BusinessId = @b_BAY AND x.CategoryId = c.CategoryId)
ORDER BY c.CategoryId LIMIT 1;
INSERT INTO MerchantLoyaltyAccounts (BusinessId, IsEnrolled, AmountLimit, SettlementCycleDays, CreatedAt)
SELECT @b_BAY, 1,
       COALESCE((SELECT CAST(SettingValue AS DECIMAL(12,2)) FROM LoyaltySettings WHERE SettingKey = 'DefaultMerchantAmountLimit'), 2000),
       COALESCE((SELECT CAST(SettingValue AS UNSIGNED) FROM LoyaltySettings WHERE SettingKey = 'DefaultSettlementCycleDays'), 7), (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_BAY IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_BAY);
INSERT INTO MerchantQrCodes (BusinessId, QrToken, Label, CreatedAt)
SELECT @b_BAY, REPLACE(REPLACE(REPLACE(TO_BASE64(RANDOM_BYTES(18)), '+', '-'), '/', '_'), '=', ''), 'Main counter', (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_BAY IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantQrCodes WHERE BusinessId = @b_BAY AND IsActive = 1);
SET @q_BAY = (SELECT QrCodeId FROM MerchantQrCodes WHERE BusinessId = @b_BAY AND IsActive = 1 ORDER BY QrCodeId LIMIT 1);
SET @o_BAY = @u_OBA;
-- Durga Kirana Store (Vapi)
INSERT INTO Businesses (OwnerUserId, BusinessName, Email, PhoneNumber, Address, City, State, Country, Pincode, Description, WhatsAppNumber,
                        Status, ApprovedAt, ApprovedBy, CreatedAt, UpdatedAt)
SELECT u.UserId, 'Durga Kirana Store', COALESCE(u.Email, ''), u.PhoneNumber, 'J Type Road, Imran Nagar, Vapi', 'Vapi', 'Gujarat', 'India', '396191', 'Daily groceries, staples and household items.', u.PhoneNumber,
       'Approved', (@now - INTERVAL 41760 MINUTE), @u_SON, (@now - INTERVAL 42000 MINUTE), @now
FROM Users u WHERE u.UserId = @u_ODU AND NOT EXISTS (SELECT 1 FROM Businesses WHERE OwnerUserId = @u_ODU);
SET @b_DUR = (SELECT BusinessId FROM Businesses WHERE OwnerUserId = @u_ODU AND BusinessName = 'Durga Kirana Store' ORDER BY BusinessId LIMIT 1);
INSERT INTO BusinessCategories (BusinessId, CategoryId, CreatedAt)
SELECT @b_DUR, c.CategoryId, @now FROM Categories c
WHERE @b_DUR IS NOT NULL AND c.CategoryName = 'Kirana & Grocery'
  AND NOT EXISTS (SELECT 1 FROM BusinessCategories x WHERE x.BusinessId = @b_DUR AND x.CategoryId = c.CategoryId)
ORDER BY c.CategoryId LIMIT 1;
INSERT INTO MerchantLoyaltyAccounts (BusinessId, IsEnrolled, AmountLimit, SettlementCycleDays, CreatedAt)
SELECT @b_DUR, 1,
       COALESCE((SELECT CAST(SettingValue AS DECIMAL(12,2)) FROM LoyaltySettings WHERE SettingKey = 'DefaultMerchantAmountLimit'), 2000),
       COALESCE((SELECT CAST(SettingValue AS UNSIGNED) FROM LoyaltySettings WHERE SettingKey = 'DefaultSettlementCycleDays'), 7), (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_DUR IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_DUR);
INSERT INTO MerchantQrCodes (BusinessId, QrToken, Label, CreatedAt)
SELECT @b_DUR, REPLACE(REPLACE(REPLACE(TO_BASE64(RANDOM_BYTES(18)), '+', '-'), '/', '_'), '=', ''), 'Main counter', (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_DUR IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantQrCodes WHERE BusinessId = @b_DUR AND IsActive = 1);
SET @q_DUR = (SELECT QrCodeId FROM MerchantQrCodes WHERE BusinessId = @b_DUR AND IsActive = 1 ORDER BY QrCodeId LIMIT 1);
SET @o_DUR = @u_ODU;
-- Anand General Stores (Valsad)
INSERT INTO Businesses (OwnerUserId, BusinessName, Email, PhoneNumber, Address, City, State, Country, Pincode, Description, WhatsAppNumber,
                        Status, ApprovedAt, ApprovedBy, CreatedAt, UpdatedAt)
SELECT u.UserId, 'Anand General Stores', COALESCE(u.Email, ''), u.PhoneNumber, 'Ambedkar Shopping Center, Valsad', 'Valsad', 'Gujarat', 'India', '396001', 'Groceries, packaged foods and daily needs.', u.PhoneNumber,
       'Approved', (@now - INTERVAL 41760 MINUTE), @u_DAI, (@now - INTERVAL 42000 MINUTE), @now
FROM Users u WHERE u.UserId = @u_OAN AND NOT EXISTS (SELECT 1 FROM Businesses WHERE OwnerUserId = @u_OAN);
SET @b_ANA = (SELECT BusinessId FROM Businesses WHERE OwnerUserId = @u_OAN AND BusinessName = 'Anand General Stores' ORDER BY BusinessId LIMIT 1);
INSERT INTO BusinessCategories (BusinessId, CategoryId, CreatedAt)
SELECT @b_ANA, c.CategoryId, @now FROM Categories c
WHERE @b_ANA IS NOT NULL AND c.CategoryName = 'Kirana & Grocery'
  AND NOT EXISTS (SELECT 1 FROM BusinessCategories x WHERE x.BusinessId = @b_ANA AND x.CategoryId = c.CategoryId)
ORDER BY c.CategoryId LIMIT 1;
INSERT INTO MerchantLoyaltyAccounts (BusinessId, IsEnrolled, AmountLimit, SettlementCycleDays, CreatedAt)
SELECT @b_ANA, 1,
       COALESCE((SELECT CAST(SettingValue AS DECIMAL(12,2)) FROM LoyaltySettings WHERE SettingKey = 'DefaultMerchantAmountLimit'), 2000),
       COALESCE((SELECT CAST(SettingValue AS UNSIGNED) FROM LoyaltySettings WHERE SettingKey = 'DefaultSettlementCycleDays'), 7), (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_ANA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_ANA);
INSERT INTO MerchantQrCodes (BusinessId, QrToken, Label, CreatedAt)
SELECT @b_ANA, REPLACE(REPLACE(REPLACE(TO_BASE64(RANDOM_BYTES(18)), '+', '-'), '/', '_'), '=', ''), 'Main counter', (@now - INTERVAL 41760 MINUTE)
FROM DUAL WHERE @b_ANA IS NOT NULL AND NOT EXISTS (SELECT 1 FROM MerchantQrCodes WHERE BusinessId = @b_ANA AND IsActive = 1);
SET @q_ANA = (SELECT QrCodeId FROM MerchantQrCodes WHERE BusinessId = @b_ANA AND IsActive = 1 ORDER BY QrCodeId LIMIT 1);
SET @o_ANA = @u_OAN;

-- ── 6. reward rule (only if NO active global rule exists) + marketplace
INSERT INTO RewardRules (RuleName, Scope, PointsPerRupee, CommissionPercent, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT 'Default', 'Global', 0.2000, 5.00, 1, NULL, @now, @now FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM RewardRules WHERE Scope = 'Global' AND IsActive = 1);
-- the claims below record this rule only if it gives the same 0.20 pts/₹ and 5 % commission
SET @rule = (SELECT RewardRuleId FROM RewardRules WHERE Scope = 'Global' AND IsActive = 1 AND PointsPerRupee = 0.2000 AND CommissionPercent = 5.00
             AND (ValidFrom IS NULL OR ValidFrom <= @now) AND (ValidTo IS NULL OR ValidTo > @now) ORDER BY RewardRuleId DESC LIMIT 1);

INSERT INTO RewardCategories (Name, DisplayOrder, IsActive, CreatedAt)
SELECT 'Food & Dining', 2, 1, @now FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM RewardCategories WHERE Name = 'Food & Dining');
INSERT INTO RewardCategories (Name, DisplayOrder, IsActive, CreatedAt)
SELECT 'Gift Vouchers', 3, 1, @now FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM RewardCategories WHERE Name = 'Gift Vouchers');
INSERT INTO RewardCategories (Name, DisplayOrder, IsActive, CreatedAt)
SELECT 'Products & Merchandise', 4, 1, @now FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM RewardCategories WHERE Name = 'Products & Merchandise');
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, @b_MRB, '₹50 Bakery Voucher – Mr. Bake, Vapi', '₹50 off your bill at Mr. Bake, Chala, Vapi.', 500, 50.00, 'PartnerRedeem', 50, 2,
       NULL, @now + INTERVAL 6 MONTH, 'Show the redemption reference at the shop counter. One voucher per bill. Valid until the date shown.', 1, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Food & Dining' AND @b_MRB IS NOT NULL 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹50 Bakery Voucher – Mr. Bake, Vapi')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R1 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹50 Bakery Voucher – Mr. Bake, Vapi' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, @b_ATB, '₹100 Bakery Voucher – Atul Bakery, Valsad', '₹100 off your bill at Atul Bakery, Tithal Road, Valsad.', 900, 100.00, 'PartnerRedeem', 50, 2,
       NULL, @now + INTERVAL 6 MONTH, 'Show the redemption reference at the shop counter. One voucher per bill. Valid until the date shown.', 2, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Food & Dining' AND @b_ATB IS NOT NULL 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹100 Bakery Voucher – Atul Bakery, Valsad')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R2 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹100 Bakery Voucher – Atul Bakery, Valsad' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, @b_BAY, '₹50 Grocery Voucher – Bayosa Mataji Kirana Store', '₹50 off your grocery bill at Bayosa Mataji Kirana Store, Chala, Vapi.', 500, 50.00, 'PartnerRedeem', 50, 2,
       NULL, @now + INTERVAL 6 MONTH, 'Show the redemption reference at the shop counter. One voucher per bill. Valid until the date shown.', 3, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Food & Dining' AND @b_BAY IS NOT NULL 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹50 Grocery Voucher – Bayosa Mataji Kirana Store')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R3 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹50 Grocery Voucher – Bayosa Mataji Kirana Store' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, @b_ANA, '₹100 Grocery Voucher – Anand General Stores', '₹100 off your grocery bill at Anand General Stores, Valsad.', 900, 100.00, 'PartnerRedeem', 50, 2,
       NULL, @now + INTERVAL 6 MONTH, 'Show the redemption reference at the shop counter. One voucher per bill. Valid until the date shown.', 4, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Food & Dining' AND @b_ANA IS NOT NULL 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹100 Grocery Voucher – Anand General Stores')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R4 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹100 Grocery Voucher – Anand General Stores' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, @b_FUS, '₹50 Stationery Voucher – Fusion Stores, Vapi', '₹50 off stationery at Fusion Stores, Rajmoti Complex, Vapi.', 450, 50.00, 'PartnerRedeem', 50, 2,
       NULL, @now + INTERVAL 6 MONTH, 'Show the redemption reference at the shop counter. One voucher per bill. Valid until the date shown.', 5, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Products & Merchandise' AND @b_FUS IS NOT NULL 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹50 Stationery Voucher – Fusion Stores, Vapi')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R5 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹50 Stationery Voucher – Fusion Stores, Vapi' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, @b_LAK, '₹100 Stationery Voucher – Lakhani Store, Valsad', '₹100 off stationery at Lakhani Store, M.G. Road, Valsad.', 850, 100.00, 'PartnerRedeem', 50, 2,
       NULL, @now + INTERVAL 6 MONTH, 'Show the redemption reference at the shop counter. One voucher per bill. Valid until the date shown.', 6, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Products & Merchandise' AND @b_LAK IS NOT NULL 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹100 Stationery Voucher – Lakhani Store, Valsad')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R6 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹100 Stationery Voucher – Lakhani Store, Valsad' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, NULL, '₹100 Shopping Voucher', 'Connect Guru shopping voucher worth ₹100. The code appears in My Rewards.', 1000, 100.00, 'VoucherCode', NULL, 3,
       NULL, @now + INTERVAL 6 MONTH, 'Use the voucher code before it expires. Cannot be exchanged for cash.', 7, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Gift Vouchers' 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹100 Shopping Voucher')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R7 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹100 Shopping Voucher' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R7, 'CGSHOP100-0001', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R7 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R7 AND v.Code = 'CGSHOP100-0001');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R7, 'CGSHOP100-0002', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R7 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R7 AND v.Code = 'CGSHOP100-0002');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R7, 'CGSHOP100-0003', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R7 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R7 AND v.Code = 'CGSHOP100-0003');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R7, 'CGSHOP100-0004', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R7 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R7 AND v.Code = 'CGSHOP100-0004');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R7, 'CGSHOP100-0005', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R7 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R7 AND v.Code = 'CGSHOP100-0005');
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, NULL, '₹200 Shopping Voucher', 'Connect Guru shopping voucher worth ₹200. The code appears in My Rewards.', 1800, 200.00, 'VoucherCode', NULL, 2,
       NULL, @now + INTERVAL 6 MONTH, 'Use the voucher code before it expires. Cannot be exchanged for cash.', 8, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Gift Vouchers' 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹200 Shopping Voucher')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R8 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹200 Shopping Voucher' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R8, 'CGSHOP200-0001', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R8 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R8 AND v.Code = 'CGSHOP200-0001');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R8, 'CGSHOP200-0002', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R8 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R8 AND v.Code = 'CGSHOP200-0002');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R8, 'CGSHOP200-0003', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R8 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R8 AND v.Code = 'CGSHOP200-0003');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R8, 'CGSHOP200-0004', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R8 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R8 AND v.Code = 'CGSHOP200-0004');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R8, 'CGSHOP200-0005', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R8 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R8 AND v.Code = 'CGSHOP200-0005');
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, NULL, '₹250 Special Reward', 'Special Connect Guru reward worth ₹250. The code appears in My Rewards.', 2200, 250.00, 'VoucherCode', NULL, 1,
       NULL, @now + INTERVAL 6 MONTH, 'Use the voucher code before it expires. Cannot be exchanged for cash.', 9, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Gift Vouchers' 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹250 Special Reward')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R9 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹250 Special Reward' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R9, 'CGSPL250-0001', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R9 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R9 AND v.Code = 'CGSPL250-0001');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R9, 'CGSPL250-0002', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R9 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R9 AND v.Code = 'CGSPL250-0002');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R9, 'CGSPL250-0003', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R9 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R9 AND v.Code = 'CGSPL250-0003');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R9, 'CGSPL250-0004', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R9 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R9 AND v.Code = 'CGSPL250-0004');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R9, 'CGSPL250-0005', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R9 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R9 AND v.Code = 'CGSPL250-0005');
INSERT INTO RewardItems (RewardCategoryId, PartnerBusinessId, Title, Description, PointsCost, MrpAmount, FulfilmentType, StockQuantity, PerUserLimit,
                         ValidFrom, ValidTo, Terms, DisplayOrder, IsActive, CreatedBy, CreatedAt, UpdatedAt)
SELECT c.RewardCategoryId, NULL, '₹500 Premium Reward', 'Premium Connect Guru reward worth ₹500. The code appears in My Rewards.', 4000, 500.00, 'VoucherCode', NULL, 1,
       NULL, @now + INTERVAL 6 MONTH, 'Use the voucher code before it expires. Cannot be exchanged for cash.', 10, 1, NULL, (@now - INTERVAL 10080 MINUTE), @now
FROM RewardCategories c WHERE c.Name = 'Gift Vouchers' 
  AND NOT EXISTS (SELECT 1 FROM RewardItems WHERE Title = '₹500 Premium Reward')
ORDER BY c.RewardCategoryId LIMIT 1;
SET @i_R10 = (SELECT RewardItemId FROM RewardItems WHERE Title = '₹500 Premium Reward' ORDER BY RewardItemId LIMIT 1);
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R10, 'CGPRM500-0001', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R10 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R10 AND v.Code = 'CGPRM500-0001');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R10, 'CGPRM500-0002', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R10 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R10 AND v.Code = 'CGPRM500-0002');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R10, 'CGPRM500-0003', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R10 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R10 AND v.Code = 'CGPRM500-0003');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R10, 'CGPRM500-0004', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R10 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R10 AND v.Code = 'CGPRM500-0004');
INSERT INTO RewardVoucherCodes (RewardItemId, Code, Status, ExpiresAt, CreatedAt)
SELECT @i_R10, 'CGPRM500-0005', 'Available', @now + INTERVAL 6 MONTH, (@now - INTERVAL 10080 MINUTE) FROM DUAL
WHERE @i_R10 IS NOT NULL AND NOT EXISTS (SELECT 1 FROM RewardVoucherCodes v WHERE v.RewardItemId = @i_R10 AND v.Code = 'CGPRM500-0005');

-- ── 7. points, claims, redemptions, activity — runs ONCE (marker: ClientRequestId 'vvseed-…')
SET @ok = IF(@u_BHV IS NOT NULL AND @u_HAR IS NOT NULL AND @u_HEE IS NOT NULL AND @u_NEH IS NOT NULL AND @b_MRB IS NOT NULL AND @q_MRB IS NOT NULL AND @b_ATB IS NOT NULL AND @q_ATB IS NOT NULL AND @b_FUS IS NOT NULL AND @q_FUS IS NOT NULL AND @b_LAK IS NOT NULL AND @q_LAK IS NOT NULL AND @b_BAY IS NOT NULL AND @q_BAY IS NOT NULL AND @b_DUR IS NOT NULL AND @q_DUR IS NOT NULL AND @b_ANA IS NOT NULL AND @q_ANA IS NOT NULL AND @i_R1 IS NOT NULL AND @i_R2 IS NOT NULL AND @i_R3 IS NOT NULL AND @i_R4 IS NOT NULL AND @i_R5 IS NOT NULL AND @i_R6 IS NOT NULL AND @i_R7 IS NOT NULL AND @i_R8 IS NOT NULL AND @i_R9 IS NOT NULL AND @i_R10 IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM RewardTransactions WHERE ClientRequestId LIKE 'vvseed-%')
  AND (SELECT COUNT(*) FROM MerchantLoyaltyAccounts WHERE BusinessId IN (@b_MRB, @b_ATB, @b_FUS, @b_LAK, @b_BAY, @b_DUR, @b_ANA)) = 7, 1, 0);
SELECT IF(@ok = 1, 'OK — adding claims, points, redemptions and activity',
          'SKIPPED step 7 — already done before, or a person / shop / QR / reward above was not created (see the conflict check at the end)') AS step_7_status;

SET @av_BHV = COALESCE((SELECT AvailablePoints FROM Wallets WHERE UserId = @u_BHV), 0), @lk_BHV = COALESCE((SELECT LockedPoints FROM Wallets WHERE UserId = @u_BHV), 0), @er_BHV = 0, @rd_BHV = 0;
SET @av_HAR = COALESCE((SELECT AvailablePoints FROM Wallets WHERE UserId = @u_HAR), 0), @lk_HAR = COALESCE((SELECT LockedPoints FROM Wallets WHERE UserId = @u_HAR), 0), @er_HAR = 0, @rd_HAR = 0;
SET @av_HEE = COALESCE((SELECT AvailablePoints FROM Wallets WHERE UserId = @u_HEE), 0), @lk_HEE = COALESCE((SELECT LockedPoints FROM Wallets WHERE UserId = @u_HEE), 0), @er_HEE = 0, @rd_HEE = 0;
SET @av_NEH = COALESCE((SELECT AvailablePoints FROM Wallets WHERE UserId = @u_NEH), 0), @lk_NEH = COALESCE((SELECT LockedPoints FROM Wallets WHERE UserId = @u_NEH), 0), @er_NEH = 0, @rd_NEH = 0;
SET @due_MRB = COALESCE((SELECT OutstandingAmount FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_MRB), 0);
SET @due_ATB = COALESCE((SELECT OutstandingAmount FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_ATB), 0);
SET @due_FUS = COALESCE((SELECT OutstandingAmount FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_FUS), 0);
SET @due_LAK = COALESCE((SELECT OutstandingAmount FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_LAK), 0);
SET @due_BAY = COALESCE((SELECT OutstandingAmount FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_BAY), 0);
SET @due_DUR = COALESCE((SELECT OutstandingAmount FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_DUR), 0);
SET @due_ANA = COALESCE((SELECT OutstandingAmount FROM MerchantLoyaltyAccounts WHERE BusinessId = @b_ANA), 0);

-- ── claims, unlocks and redemptions in time order (oldest first)
-- claim 1: Bhavini at Mr. Bake, ₹2,250 bill → 450 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 8460 MINUTE), '%y%m%d'), '-VV0001'), @u_BHV, @b_MRB, @q_MRB, 'vvseed-1', 2250.00, 2250.00, NULL, 450, 450,
       @rule, 0.2000, 5.00, 112.50, 'Approved', (@now - INTERVAL 8460 MINUTE), (@now - INTERVAL 5580 MINUTE), (@now - INTERVAL 5580 MINUTE), (@now - INTERVAL 7860 MINUTE), @o_MRB, (@now - INTERVAL 7860 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t1 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref1 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t1);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t1, 'Created', NULL, 2250.00, NULL, 450, @u_BHV, 'Customer', NULL, (@now - INTERVAL 8460 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t1, 'Approved', @o_MRB, 'Merchant', (@now - INTERVAL 7860 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_BHV, 'Purchase', @t1, 450, 450, 'Available', (@now - INTERVAL 8460 MINUTE), (@now - INTERVAL 5580 MINUTE), (@now - INTERVAL 8460 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb1 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_BHV = @lk_BHV + 450, @er_BHV = @er_BHV + 450;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb1, 'Credit', 450, @av_BHV, @lk_BHV, 'RewardTransaction', @t1, 'Purchase at Mr. Bake (locked for 48 h)', (@now - INTERVAL 8460 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_MRB = @due_MRB + 112.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_MRB, 'Liability', 112.50, @due_MRB, 'RewardTransaction', @t1, CONCAT('Claim ', @ref1, ': ₹2250 bill'), (@now - INTERVAL 8460 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_MRB, 'New reward claim to review', CONCAT('₹2,250.00 bill — 450 points (claim ', @ref1, ').'), 'RewardClaim', 'RewardTransaction', @t1, 1, (@now - INTERVAL 8460 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'You earned 450 points 🎉', '450 points from Mr. Bake are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t1, 1, (@now - INTERVAL 8460 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 2: Nehal at Durga Kirana Store, ₹4,750 bill → 950 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 8280 MINUTE), '%y%m%d'), '-VV0002'), @u_NEH, @b_DUR, @q_DUR, 'vvseed-2', 4750.00, 4750.00, NULL, 950, 950,
       @rule, 0.2000, 5.00, 237.50, 'Approved', (@now - INTERVAL 8280 MINUTE), (@now - INTERVAL 5400 MINUTE), (@now - INTERVAL 5400 MINUTE), (@now - INTERVAL 7680 MINUTE), @o_DUR, (@now - INTERVAL 7680 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t2 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref2 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t2);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t2, 'Created', NULL, 4750.00, NULL, 950, @u_NEH, 'Customer', NULL, (@now - INTERVAL 8280 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t2, 'Approved', @o_DUR, 'Merchant', (@now - INTERVAL 7680 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_NEH, 'Purchase', @t2, 950, 950, 'Available', (@now - INTERVAL 8280 MINUTE), (@now - INTERVAL 5400 MINUTE), (@now - INTERVAL 8280 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb2 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_NEH = @lk_NEH + 950, @er_NEH = @er_NEH + 950;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, @pb2, 'Credit', 950, @av_NEH, @lk_NEH, 'RewardTransaction', @t2, 'Purchase at Durga Kirana Store (locked for 48 h)', (@now - INTERVAL 8280 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_DUR = @due_DUR + 237.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_DUR, 'Liability', 237.50, @due_DUR, 'RewardTransaction', @t2, CONCAT('Claim ', @ref2, ': ₹4750 bill'), (@now - INTERVAL 8280 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_DUR, 'New reward claim to review', CONCAT('₹4,750.00 bill — 950 points (claim ', @ref2, ').'), 'RewardClaim', 'RewardTransaction', @t2, 1, (@now - INTERVAL 8280 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'You earned 950 points 🎉', '950 points from Durga Kirana Store are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t2, 1, (@now - INTERVAL 8280 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 3: Heet at Anand General Stores, ₹9,500 bill → 1900 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 8160 MINUTE), '%y%m%d'), '-VV0003'), @u_HEE, @b_ANA, @q_ANA, 'vvseed-3', 9500.00, 9500.00, NULL, 1900, 1900,
       @rule, 0.2000, 5.00, 475.00, 'Approved', (@now - INTERVAL 8160 MINUTE), (@now - INTERVAL 5280 MINUTE), (@now - INTERVAL 5280 MINUTE), (@now - INTERVAL 7560 MINUTE), @o_ANA, (@now - INTERVAL 7560 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t3 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref3 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t3);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t3, 'Created', NULL, 9500.00, NULL, 1900, @u_HEE, 'Customer', NULL, (@now - INTERVAL 8160 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t3, 'Approved', @o_ANA, 'Merchant', (@now - INTERVAL 7560 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HEE, 'Purchase', @t3, 1900, 1900, 'Available', (@now - INTERVAL 8160 MINUTE), (@now - INTERVAL 5280 MINUTE), (@now - INTERVAL 8160 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb3 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HEE = @lk_HEE + 1900, @er_HEE = @er_HEE + 1900;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb3, 'Credit', 1900, @av_HEE, @lk_HEE, 'RewardTransaction', @t3, 'Purchase at Anand General Stores (locked for 48 h)', (@now - INTERVAL 8160 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_ANA = @due_ANA + 475.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_ANA, 'Liability', 475.00, @due_ANA, 'RewardTransaction', @t3, CONCAT('Claim ', @ref3, ': ₹9500 bill'), (@now - INTERVAL 8160 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ANA, 'New reward claim to review', CONCAT('₹9,500.00 bill — 1900 points (claim ', @ref3, ').'), 'RewardClaim', 'RewardTransaction', @t3, 1, (@now - INTERVAL 8160 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'You earned 1900 points 🎉', '1900 points from Anand General Stores are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t3, 1, (@now - INTERVAL 8160 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 4: Harshil at Atul Bakery, ₹3,500 bill → 700 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 7980 MINUTE), '%y%m%d'), '-VV0004'), @u_HAR, @b_ATB, @q_ATB, 'vvseed-4', 3500.00, 3500.00, NULL, 700, 700,
       @rule, 0.2000, 5.00, 175.00, 'Approved', (@now - INTERVAL 7980 MINUTE), (@now - INTERVAL 5100 MINUTE), (@now - INTERVAL 5100 MINUTE), (@now - INTERVAL 7380 MINUTE), @o_ATB, (@now - INTERVAL 7380 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t4 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref4 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t4);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t4, 'Created', NULL, 3500.00, NULL, 700, @u_HAR, 'Customer', NULL, (@now - INTERVAL 7980 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t4, 'Approved', @o_ATB, 'Merchant', (@now - INTERVAL 7380 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HAR, 'Purchase', @t4, 700, 700, 'Available', (@now - INTERVAL 7980 MINUTE), (@now - INTERVAL 5100 MINUTE), (@now - INTERVAL 7980 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb4 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HAR = @lk_HAR + 700, @er_HAR = @er_HAR + 700;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, @pb4, 'Credit', 700, @av_HAR, @lk_HAR, 'RewardTransaction', @t4, 'Purchase at Atul Bakery (locked for 48 h)', (@now - INTERVAL 7980 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_ATB = @due_ATB + 175.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_ATB, 'Liability', 175.00, @due_ATB, 'RewardTransaction', @t4, CONCAT('Claim ', @ref4, ': ₹3500 bill'), (@now - INTERVAL 7980 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ATB, 'New reward claim to review', CONCAT('₹3,500.00 bill — 700 points (claim ', @ref4, ').'), 'RewardClaim', 'RewardTransaction', @t4, 1, (@now - INTERVAL 7980 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'You earned 700 points 🎉', '700 points from Atul Bakery are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t4, 1, (@now - INTERVAL 7980 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 5: Bhavini at Bayosa Mataji Kirana Store, ₹6,500 bill → 1300 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 7620 MINUTE), '%y%m%d'), '-VV0005'), @u_BHV, @b_BAY, @q_BAY, 'vvseed-5', 6500.00, 6500.00, NULL, 1300, 1300,
       @rule, 0.2000, 5.00, 325.00, 'Approved', (@now - INTERVAL 7620 MINUTE), (@now - INTERVAL 4740 MINUTE), (@now - INTERVAL 4740 MINUTE), (@now - INTERVAL 7020 MINUTE), @o_BAY, (@now - INTERVAL 7020 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t5 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref5 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t5);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t5, 'Created', NULL, 6500.00, NULL, 1300, @u_BHV, 'Customer', NULL, (@now - INTERVAL 7620 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t5, 'Approved', @o_BAY, 'Merchant', (@now - INTERVAL 7020 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_BHV, 'Purchase', @t5, 1300, 1300, 'Available', (@now - INTERVAL 7620 MINUTE), (@now - INTERVAL 4740 MINUTE), (@now - INTERVAL 7620 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb5 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_BHV = @lk_BHV + 1300, @er_BHV = @er_BHV + 1300;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb5, 'Credit', 1300, @av_BHV, @lk_BHV, 'RewardTransaction', @t5, 'Purchase at Bayosa Mataji Kirana Store (locked for 48 h)', (@now - INTERVAL 7620 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_BAY = @due_BAY + 325.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_BAY, 'Liability', 325.00, @due_BAY, 'RewardTransaction', @t5, CONCAT('Claim ', @ref5, ': ₹6500 bill'), (@now - INTERVAL 7620 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_BAY, 'New reward claim to review', CONCAT('₹6,500.00 bill — 1300 points (claim ', @ref5, ').'), 'RewardClaim', 'RewardTransaction', @t5, 1, (@now - INTERVAL 7620 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'You earned 1300 points 🎉', '1300 points from Bayosa Mataji Kirana Store are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t5, 1, (@now - INTERVAL 7620 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 6: Nehal at Mr. Bake, ₹2,500 bill → 500 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 7380 MINUTE), '%y%m%d'), '-VV0006'), @u_NEH, @b_MRB, @q_MRB, 'vvseed-6', 2500.00, 2500.00, NULL, 500, 500,
       @rule, 0.2000, 5.00, 125.00, 'Approved', (@now - INTERVAL 7380 MINUTE), (@now - INTERVAL 4500 MINUTE), (@now - INTERVAL 4500 MINUTE), (@now - INTERVAL 6780 MINUTE), @o_MRB, (@now - INTERVAL 6780 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t6 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref6 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t6);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t6, 'Created', NULL, 2500.00, NULL, 500, @u_NEH, 'Customer', NULL, (@now - INTERVAL 7380 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t6, 'Approved', @o_MRB, 'Merchant', (@now - INTERVAL 6780 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_NEH, 'Purchase', @t6, 500, 500, 'Available', (@now - INTERVAL 7380 MINUTE), (@now - INTERVAL 4500 MINUTE), (@now - INTERVAL 7380 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb6 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_NEH = @lk_NEH + 500, @er_NEH = @er_NEH + 500;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, @pb6, 'Credit', 500, @av_NEH, @lk_NEH, 'RewardTransaction', @t6, 'Purchase at Mr. Bake (locked for 48 h)', (@now - INTERVAL 7380 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_MRB = @due_MRB + 125.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_MRB, 'Liability', 125.00, @due_MRB, 'RewardTransaction', @t6, CONCAT('Claim ', @ref6, ': ₹2500 bill'), (@now - INTERVAL 7380 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_MRB, 'New reward claim to review', CONCAT('₹2,500.00 bill — 500 points (claim ', @ref6, ').'), 'RewardClaim', 'RewardTransaction', @t6, 1, (@now - INTERVAL 7380 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'You earned 500 points 🎉', '500 points from Mr. Bake are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t6, 1, (@now - INTERVAL 7380 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 7: Heet at Atul Bakery, ₹4,000 bill → 800 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 7140 MINUTE), '%y%m%d'), '-VV0007'), @u_HEE, @b_ATB, @q_ATB, 'vvseed-7', 4000.00, 4000.00, NULL, 800, 800,
       @rule, 0.2000, 5.00, 200.00, 'Approved', (@now - INTERVAL 7140 MINUTE), (@now - INTERVAL 4260 MINUTE), (@now - INTERVAL 4260 MINUTE), (@now - INTERVAL 6540 MINUTE), @o_ATB, (@now - INTERVAL 6540 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t7 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref7 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t7);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t7, 'Created', NULL, 4000.00, NULL, 800, @u_HEE, 'Customer', NULL, (@now - INTERVAL 7140 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t7, 'Approved', @o_ATB, 'Merchant', (@now - INTERVAL 6540 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HEE, 'Purchase', @t7, 800, 800, 'Available', (@now - INTERVAL 7140 MINUTE), (@now - INTERVAL 4260 MINUTE), (@now - INTERVAL 7140 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb7 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HEE = @lk_HEE + 800, @er_HEE = @er_HEE + 800;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb7, 'Credit', 800, @av_HEE, @lk_HEE, 'RewardTransaction', @t7, 'Purchase at Atul Bakery (locked for 48 h)', (@now - INTERVAL 7140 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_ATB = @due_ATB + 200.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_ATB, 'Liability', 200.00, @due_ATB, 'RewardTransaction', @t7, CONCAT('Claim ', @ref7, ': ₹4000 bill'), (@now - INTERVAL 7140 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ATB, 'New reward claim to review', CONCAT('₹4,000.00 bill — 800 points (claim ', @ref7, ').'), 'RewardClaim', 'RewardTransaction', @t7, 1, (@now - INTERVAL 7140 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'You earned 800 points 🎉', '800 points from Atul Bakery are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t7, 1, (@now - INTERVAL 7140 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 8: Harshil at Anand General Stores, ₹8,250 bill → 1650 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 6900 MINUTE), '%y%m%d'), '-VV0008'), @u_HAR, @b_ANA, @q_ANA, 'vvseed-8', 8250.00, 8250.00, NULL, 1650, 1650,
       @rule, 0.2000, 5.00, 412.50, 'Approved', (@now - INTERVAL 6900 MINUTE), (@now - INTERVAL 4020 MINUTE), (@now - INTERVAL 4020 MINUTE), (@now - INTERVAL 6300 MINUTE), @o_ANA, (@now - INTERVAL 6300 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t8 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref8 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t8);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t8, 'Created', NULL, 8250.00, NULL, 1650, @u_HAR, 'Customer', NULL, (@now - INTERVAL 6900 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t8, 'Approved', @o_ANA, 'Merchant', (@now - INTERVAL 6300 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HAR, 'Purchase', @t8, 1650, 1650, 'Available', (@now - INTERVAL 6900 MINUTE), (@now - INTERVAL 4020 MINUTE), (@now - INTERVAL 6900 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb8 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HAR = @lk_HAR + 1650, @er_HAR = @er_HAR + 1650;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, @pb8, 'Credit', 1650, @av_HAR, @lk_HAR, 'RewardTransaction', @t8, 'Purchase at Anand General Stores (locked for 48 h)', (@now - INTERVAL 6900 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_ANA = @due_ANA + 412.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_ANA, 'Liability', 412.50, @due_ANA, 'RewardTransaction', @t8, CONCAT('Claim ', @ref8, ': ₹8250 bill'), (@now - INTERVAL 6900 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ANA, 'New reward claim to review', CONCAT('₹8,250.00 bill — 1650 points (claim ', @ref8, ').'), 'RewardClaim', 'RewardTransaction', @t8, 1, (@now - INTERVAL 6900 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'You earned 1650 points 🎉', '1650 points from Anand General Stores are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t8, 1, (@now - INTERVAL 6900 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 9: Bhavini at Durga Kirana Store, ₹5,250 bill → 1050 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 6480 MINUTE), '%y%m%d'), '-VV0009'), @u_BHV, @b_DUR, @q_DUR, 'vvseed-9', 5250.00, 5250.00, NULL, 1050, 1050,
       @rule, 0.2000, 5.00, 262.50, 'Approved', (@now - INTERVAL 6480 MINUTE), (@now - INTERVAL 3600 MINUTE), (@now - INTERVAL 3600 MINUTE), (@now - INTERVAL 5880 MINUTE), @o_DUR, (@now - INTERVAL 5880 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t9 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref9 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t9);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t9, 'Created', NULL, 5250.00, NULL, 1050, @u_BHV, 'Customer', NULL, (@now - INTERVAL 6480 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t9, 'Approved', @o_DUR, 'Merchant', (@now - INTERVAL 5880 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_BHV, 'Purchase', @t9, 1050, 1050, 'Available', (@now - INTERVAL 6480 MINUTE), (@now - INTERVAL 3600 MINUTE), (@now - INTERVAL 6480 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb9 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_BHV = @lk_BHV + 1050, @er_BHV = @er_BHV + 1050;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb9, 'Credit', 1050, @av_BHV, @lk_BHV, 'RewardTransaction', @t9, 'Purchase at Durga Kirana Store (locked for 48 h)', (@now - INTERVAL 6480 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_DUR = @due_DUR + 262.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_DUR, 'Liability', 262.50, @due_DUR, 'RewardTransaction', @t9, CONCAT('Claim ', @ref9, ': ₹5250 bill'), (@now - INTERVAL 6480 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_DUR, 'New reward claim to review', CONCAT('₹5,250.00 bill — 1050 points (claim ', @ref9, ').'), 'RewardClaim', 'RewardTransaction', @t9, 1, (@now - INTERVAL 6480 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'You earned 1050 points 🎉', '1050 points from Durga Kirana Store are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t9, 1, (@now - INTERVAL 6480 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 10: Heet at Lakhani Store, ₹6,000 bill → 1200 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 6300 MINUTE), '%y%m%d'), '-VV0010'), @u_HEE, @b_LAK, @q_LAK, 'vvseed-10', 6000.00, 6000.00, NULL, 1200, 1200,
       @rule, 0.2000, 5.00, 300.00, 'Approved', (@now - INTERVAL 6300 MINUTE), (@now - INTERVAL 3420 MINUTE), (@now - INTERVAL 3420 MINUTE), (@now - INTERVAL 5700 MINUTE), @o_LAK, (@now - INTERVAL 5700 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t10 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref10 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t10);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t10, 'Created', NULL, 6000.00, NULL, 1200, @u_HEE, 'Customer', NULL, (@now - INTERVAL 6300 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t10, 'Approved', @o_LAK, 'Merchant', (@now - INTERVAL 5700 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HEE, 'Purchase', @t10, 1200, 1200, 'Available', (@now - INTERVAL 6300 MINUTE), (@now - INTERVAL 3420 MINUTE), (@now - INTERVAL 6300 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb10 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HEE = @lk_HEE + 1200, @er_HEE = @er_HEE + 1200;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb10, 'Credit', 1200, @av_HEE, @lk_HEE, 'RewardTransaction', @t10, 'Purchase at Lakhani Store (locked for 48 h)', (@now - INTERVAL 6300 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_LAK = @due_LAK + 300.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_LAK, 'Liability', 300.00, @due_LAK, 'RewardTransaction', @t10, CONCAT('Claim ', @ref10, ': ₹6000 bill'), (@now - INTERVAL 6300 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_LAK, 'New reward claim to review', CONCAT('₹6,000.00 bill — 1200 points (claim ', @ref10, ').'), 'RewardClaim', 'RewardTransaction', @t10, 1, (@now - INTERVAL 6300 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'You earned 1200 points 🎉', '1200 points from Lakhani Store are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t10, 1, (@now - INTERVAL 6300 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 11: Nehal at Fusion Stores, ₹3,250 bill → 650 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 6060 MINUTE), '%y%m%d'), '-VV0011'), @u_NEH, @b_FUS, @q_FUS, 'vvseed-11', 3250.00, 3250.00, NULL, 650, 650,
       @rule, 0.2000, 5.00, 162.50, 'Approved', (@now - INTERVAL 6060 MINUTE), (@now - INTERVAL 3180 MINUTE), (@now - INTERVAL 3180 MINUTE), (@now - INTERVAL 5460 MINUTE), @o_FUS, (@now - INTERVAL 5460 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t11 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref11 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t11);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t11, 'Created', NULL, 3250.00, NULL, 650, @u_NEH, 'Customer', NULL, (@now - INTERVAL 6060 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t11, 'Approved', @o_FUS, 'Merchant', (@now - INTERVAL 5460 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_NEH, 'Purchase', @t11, 650, 650, 'Available', (@now - INTERVAL 6060 MINUTE), (@now - INTERVAL 3180 MINUTE), (@now - INTERVAL 6060 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb11 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_NEH = @lk_NEH + 650, @er_NEH = @er_NEH + 650;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, @pb11, 'Credit', 650, @av_NEH, @lk_NEH, 'RewardTransaction', @t11, 'Purchase at Fusion Stores (locked for 48 h)', (@now - INTERVAL 6060 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_FUS = @due_FUS + 162.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_FUS, 'Liability', 162.50, @due_FUS, 'RewardTransaction', @t11, CONCAT('Claim ', @ref11, ': ₹3250 bill'), (@now - INTERVAL 6060 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_FUS, 'New reward claim to review', CONCAT('₹3,250.00 bill — 650 points (claim ', @ref11, ').'), 'RewardClaim', 'RewardTransaction', @t11, 1, (@now - INTERVAL 6060 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'You earned 650 points 🎉', '650 points from Fusion Stores are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t11, 1, (@now - INTERVAL 6060 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 12: Harshil at Lakhani Store, ₹2,750 bill → 550 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 5700 MINUTE), '%y%m%d'), '-VV0012'), @u_HAR, @b_LAK, @q_LAK, 'vvseed-12', 2750.00, 2750.00, NULL, 550, 550,
       @rule, 0.2000, 5.00, 137.50, 'Approved', (@now - INTERVAL 5700 MINUTE), (@now - INTERVAL 2820 MINUTE), (@now - INTERVAL 2820 MINUTE), (@now - INTERVAL 5100 MINUTE), @o_LAK, (@now - INTERVAL 5100 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t12 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref12 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t12);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t12, 'Created', NULL, 2750.00, NULL, 550, @u_HAR, 'Customer', NULL, (@now - INTERVAL 5700 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t12, 'Approved', @o_LAK, 'Merchant', (@now - INTERVAL 5100 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HAR, 'Purchase', @t12, 550, 550, 'Available', (@now - INTERVAL 5700 MINUTE), (@now - INTERVAL 2820 MINUTE), (@now - INTERVAL 5700 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb12 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HAR = @lk_HAR + 550, @er_HAR = @er_HAR + 550;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, @pb12, 'Credit', 550, @av_HAR, @lk_HAR, 'RewardTransaction', @t12, 'Purchase at Lakhani Store (locked for 48 h)', (@now - INTERVAL 5700 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_LAK = @due_LAK + 137.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_LAK, 'Liability', 137.50, @due_LAK, 'RewardTransaction', @t12, CONCAT('Claim ', @ref12, ': ₹2750 bill'), (@now - INTERVAL 5700 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_LAK, 'New reward claim to review', CONCAT('₹2,750.00 bill — 550 points (claim ', @ref12, ').'), 'RewardClaim', 'RewardTransaction', @t12, 1, (@now - INTERVAL 5700 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'You earned 550 points 🎉', '550 points from Lakhani Store are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t12, 1, (@now - INTERVAL 5700 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 1 unlocks: 450 points for Bhavini
SET @av_BHV = @av_BHV + 450, @lk_BHV = @lk_BHV - 450;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb1, 'Unlock', 450, @av_BHV, @lk_BHV, 'RewardTransaction', @t1, 'Points unlocked — ready to redeem', (@now - INTERVAL 5580 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'Points unlocked ✅', '450 points from Mr. Bake are now available to redeem.', 'PointsAvailable', 'Wallet', @t1, 1, (@now - INTERVAL 5580 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 2 unlocks: 950 points for Nehal
SET @av_NEH = @av_NEH + 950, @lk_NEH = @lk_NEH - 950;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, @pb2, 'Unlock', 950, @av_NEH, @lk_NEH, 'RewardTransaction', @t2, 'Points unlocked — ready to redeem', (@now - INTERVAL 5400 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'Points unlocked ✅', '950 points from Durga Kirana Store are now available to redeem.', 'PointsAvailable', 'Wallet', @t2, 1, (@now - INTERVAL 5400 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 13: Bhavini at Fusion Stores, ₹3,000 bill → 600 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 5400 MINUTE), '%y%m%d'), '-VV0013'), @u_BHV, @b_FUS, @q_FUS, 'vvseed-13', 3000.00, 3000.00, NULL, 600, 600,
       @rule, 0.2000, 5.00, 150.00, 'Approved', (@now - INTERVAL 5400 MINUTE), (@now - INTERVAL 2520 MINUTE), (@now - INTERVAL 2520 MINUTE), (@now - INTERVAL 4800 MINUTE), @o_FUS, (@now - INTERVAL 4800 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t13 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref13 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t13);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t13, 'Created', NULL, 3000.00, NULL, 600, @u_BHV, 'Customer', NULL, (@now - INTERVAL 5400 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t13, 'Approved', @o_FUS, 'Merchant', (@now - INTERVAL 4800 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_BHV, 'Purchase', @t13, 600, 600, 'Available', (@now - INTERVAL 5400 MINUTE), (@now - INTERVAL 2520 MINUTE), (@now - INTERVAL 5400 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb13 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_BHV = @lk_BHV + 600, @er_BHV = @er_BHV + 600;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb13, 'Credit', 600, @av_BHV, @lk_BHV, 'RewardTransaction', @t13, 'Purchase at Fusion Stores (locked for 48 h)', (@now - INTERVAL 5400 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_FUS = @due_FUS + 150.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_FUS, 'Liability', 150.00, @due_FUS, 'RewardTransaction', @t13, CONCAT('Claim ', @ref13, ': ₹3000 bill'), (@now - INTERVAL 5400 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_FUS, 'New reward claim to review', CONCAT('₹3,000.00 bill — 600 points (claim ', @ref13, ').'), 'RewardClaim', 'RewardTransaction', @t13, 1, (@now - INTERVAL 5400 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'You earned 600 points 🎉', '600 points from Fusion Stores are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t13, 1, (@now - INTERVAL 5400 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 3 unlocks: 1900 points for Heet
SET @av_HEE = @av_HEE + 1900, @lk_HEE = @lk_HEE - 1900;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb3, 'Unlock', 1900, @av_HEE, @lk_HEE, 'RewardTransaction', @t3, 'Points unlocked — ready to redeem', (@now - INTERVAL 5280 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'Points unlocked ✅', '1900 points from Anand General Stores are now available to redeem.', 'PointsAvailable', 'Wallet', @t3, 1, (@now - INTERVAL 5280 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 14: Heet at Anand General Stores, ₹7,500 bill → 1500 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 5160 MINUTE), '%y%m%d'), '-VV0014'), @u_HEE, @b_ANA, @q_ANA, 'vvseed-14', 7500.00, 7500.00, NULL, 1500, 1500,
       @rule, 0.2000, 5.00, 375.00, 'Approved', (@now - INTERVAL 5160 MINUTE), (@now - INTERVAL 2280 MINUTE), (@now - INTERVAL 2280 MINUTE), (@now - INTERVAL 4560 MINUTE), @o_ANA, (@now - INTERVAL 4560 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t14 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref14 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t14);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t14, 'Created', NULL, 7500.00, NULL, 1500, @u_HEE, 'Customer', NULL, (@now - INTERVAL 5160 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t14, 'Approved', @o_ANA, 'Merchant', (@now - INTERVAL 4560 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HEE, 'Purchase', @t14, 1500, 1500, 'Available', (@now - INTERVAL 5160 MINUTE), (@now - INTERVAL 2280 MINUTE), (@now - INTERVAL 5160 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb14 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HEE = @lk_HEE + 1500, @er_HEE = @er_HEE + 1500;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb14, 'Credit', 1500, @av_HEE, @lk_HEE, 'RewardTransaction', @t14, 'Purchase at Anand General Stores (locked for 48 h)', (@now - INTERVAL 5160 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_ANA = @due_ANA + 375.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_ANA, 'Liability', 375.00, @due_ANA, 'RewardTransaction', @t14, CONCAT('Claim ', @ref14, ': ₹7500 bill'), (@now - INTERVAL 5160 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ANA, 'New reward claim to review', CONCAT('₹7,500.00 bill — 1500 points (claim ', @ref14, ').'), 'RewardClaim', 'RewardTransaction', @t14, 1, (@now - INTERVAL 5160 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'You earned 1500 points 🎉', '1500 points from Anand General Stores are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t14, 1, (@now - INTERVAL 5160 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 4 unlocks: 700 points for Harshil
SET @av_HAR = @av_HAR + 700, @lk_HAR = @lk_HAR - 700;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, @pb4, 'Unlock', 700, @av_HAR, @lk_HAR, 'RewardTransaction', @t4, 'Points unlocked — ready to redeem', (@now - INTERVAL 5100 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'Points unlocked ✅', '700 points from Atul Bakery are now available to redeem.', 'PointsAvailable', 'Wallet', @t4, 1, (@now - INTERVAL 5100 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 15: Nehal at Bayosa Mataji Kirana Store, ₹4,750 bill → 950 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 4920 MINUTE), '%y%m%d'), '-VV0015'), @u_NEH, @b_BAY, @q_BAY, 'vvseed-15', 4750.00, 4750.00, NULL, 950, 950,
       @rule, 0.2000, 5.00, 237.50, 'Approved', (@now - INTERVAL 4920 MINUTE), (@now - INTERVAL 2040 MINUTE), (@now - INTERVAL 2040 MINUTE), (@now - INTERVAL 4320 MINUTE), @o_BAY, (@now - INTERVAL 4320 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t15 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref15 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t15);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t15, 'Created', NULL, 4750.00, NULL, 950, @u_NEH, 'Customer', NULL, (@now - INTERVAL 4920 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t15, 'Approved', @o_BAY, 'Merchant', (@now - INTERVAL 4320 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_NEH, 'Purchase', @t15, 950, 950, 'Available', (@now - INTERVAL 4920 MINUTE), (@now - INTERVAL 2040 MINUTE), (@now - INTERVAL 4920 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb15 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_NEH = @lk_NEH + 950, @er_NEH = @er_NEH + 950;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, @pb15, 'Credit', 950, @av_NEH, @lk_NEH, 'RewardTransaction', @t15, 'Purchase at Bayosa Mataji Kirana Store (locked for 48 h)', (@now - INTERVAL 4920 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_BAY = @due_BAY + 237.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_BAY, 'Liability', 237.50, @due_BAY, 'RewardTransaction', @t15, CONCAT('Claim ', @ref15, ': ₹4750 bill'), (@now - INTERVAL 4920 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_BAY, 'New reward claim to review', CONCAT('₹4,750.00 bill — 950 points (claim ', @ref15, ').'), 'RewardClaim', 'RewardTransaction', @t15, 1, (@now - INTERVAL 4920 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'You earned 950 points 🎉', '950 points from Bayosa Mataji Kirana Store are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t15, 1, (@now - INTERVAL 4920 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 5 unlocks: 1300 points for Bhavini
SET @av_BHV = @av_BHV + 1300, @lk_BHV = @lk_BHV - 1300;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb5, 'Unlock', 1300, @av_BHV, @lk_BHV, 'RewardTransaction', @t5, 'Points unlocked — ready to redeem', (@now - INTERVAL 4740 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'Points unlocked ✅', '1300 points from Bayosa Mataji Kirana Store are now available to redeem.', 'PointsAvailable', 'Wallet', @t5, 1, (@now - INTERVAL 4740 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 16: Harshil at Anand General Stores, ₹4,250 bill → 850 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 4680 MINUTE), '%y%m%d'), '-VV0016'), @u_HAR, @b_ANA, @q_ANA, 'vvseed-16', 4250.00, 4250.00, NULL, 850, 850,
       @rule, 0.2000, 5.00, 212.50, 'Approved', (@now - INTERVAL 4680 MINUTE), (@now - INTERVAL 1800 MINUTE), (@now - INTERVAL 1800 MINUTE), (@now - INTERVAL 4080 MINUTE), @o_ANA, (@now - INTERVAL 4080 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t16 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref16 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t16);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t16, 'Created', NULL, 4250.00, NULL, 850, @u_HAR, 'Customer', NULL, (@now - INTERVAL 4680 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t16, 'Approved', @o_ANA, 'Merchant', (@now - INTERVAL 4080 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HAR, 'Purchase', @t16, 850, 850, 'Available', (@now - INTERVAL 4680 MINUTE), (@now - INTERVAL 1800 MINUTE), (@now - INTERVAL 4680 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb16 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HAR = @lk_HAR + 850, @er_HAR = @er_HAR + 850;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, @pb16, 'Credit', 850, @av_HAR, @lk_HAR, 'RewardTransaction', @t16, 'Purchase at Anand General Stores (locked for 48 h)', (@now - INTERVAL 4680 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_ANA = @due_ANA + 212.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_ANA, 'Liability', 212.50, @due_ANA, 'RewardTransaction', @t16, CONCAT('Claim ', @ref16, ': ₹4250 bill'), (@now - INTERVAL 4680 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ANA, 'New reward claim to review', CONCAT('₹4,250.00 bill — 850 points (claim ', @ref16, ').'), 'RewardClaim', 'RewardTransaction', @t16, 1, (@now - INTERVAL 4680 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'You earned 850 points 🎉', '850 points from Anand General Stores are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t16, 1, (@now - INTERVAL 4680 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 6 unlocks: 500 points for Nehal
SET @av_NEH = @av_NEH + 500, @lk_NEH = @lk_NEH - 500;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, @pb6, 'Unlock', 500, @av_NEH, @lk_NEH, 'RewardTransaction', @t6, 'Points unlocked — ready to redeem', (@now - INTERVAL 4500 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'Points unlocked ✅', '500 points from Mr. Bake are now available to redeem.', 'PointsAvailable', 'Wallet', @t6, 1, (@now - INTERVAL 4500 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 17: Bhavini at Bayosa Mataji Kirana Store, ₹7,750 bill → 1550 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 4380 MINUTE), '%y%m%d'), '-VV0017'), @u_BHV, @b_BAY, @q_BAY, 'vvseed-17', 7750.00, 7750.00, NULL, 1550, 1550,
       @rule, 0.2000, 5.00, 387.50, 'Approved', (@now - INTERVAL 4380 MINUTE), (@now - INTERVAL 1500 MINUTE), (@now - INTERVAL 1500 MINUTE), (@now - INTERVAL 3780 MINUTE), @o_BAY, (@now - INTERVAL 3780 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t17 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref17 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t17);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t17, 'Created', NULL, 7750.00, NULL, 1550, @u_BHV, 'Customer', NULL, (@now - INTERVAL 4380 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t17, 'Approved', @o_BAY, 'Merchant', (@now - INTERVAL 3780 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_BHV, 'Purchase', @t17, 1550, 1550, 'Available', (@now - INTERVAL 4380 MINUTE), (@now - INTERVAL 1500 MINUTE), (@now - INTERVAL 4380 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb17 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_BHV = @lk_BHV + 1550, @er_BHV = @er_BHV + 1550;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb17, 'Credit', 1550, @av_BHV, @lk_BHV, 'RewardTransaction', @t17, 'Purchase at Bayosa Mataji Kirana Store (locked for 48 h)', (@now - INTERVAL 4380 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_BAY = @due_BAY + 387.50;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_BAY, 'Liability', 387.50, @due_BAY, 'RewardTransaction', @t17, CONCAT('Claim ', @ref17, ': ₹7750 bill'), (@now - INTERVAL 4380 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_BAY, 'New reward claim to review', CONCAT('₹7,750.00 bill — 1550 points (claim ', @ref17, ').'), 'RewardClaim', 'RewardTransaction', @t17, 1, (@now - INTERVAL 4380 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'You earned 1550 points 🎉', '1550 points from Bayosa Mataji Kirana Store are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t17, 1, (@now - INTERVAL 4380 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 7 unlocks: 800 points for Heet
SET @av_HEE = @av_HEE + 800, @lk_HEE = @lk_HEE - 800;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb7, 'Unlock', 800, @av_HEE, @lk_HEE, 'RewardTransaction', @t7, 'Points unlocked — ready to redeem', (@now - INTERVAL 4260 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'Points unlocked ✅', '800 points from Atul Bakery are now available to redeem.', 'PointsAvailable', 'Wallet', @t7, 1, (@now - INTERVAL 4260 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 18: Heet at Atul Bakery, ₹7,500 bill → 1500 points
INSERT INTO RewardTransactions (TxnRef, UserId, BusinessId, QrCodeId, ClientRequestId, BillAmount, OriginalBillAmount, BillNumber, Points, OriginalPoints,
       RewardRuleId, PointsPerRupeeApplied, CommissionPercentApplied, MerchantLiability, Status, ClaimedAt, LockUntil, ActionDeadline,
       ActionedAt, ActionedByUserId, UpdatedAt)
SELECT CONCAT('CG-', DATE_FORMAT((@now - INTERVAL 4140 MINUTE), '%y%m%d'), '-VV0018'), @u_HEE, @b_ATB, @q_ATB, 'vvseed-18', 7500.00, 7500.00, NULL, 1500, 1500,
       @rule, 0.2000, 5.00, 375.00, 'Approved', (@now - INTERVAL 4140 MINUTE), (@now - INTERVAL 1260 MINUTE), (@now - INTERVAL 1260 MINUTE), (@now - INTERVAL 3540 MINUTE), @o_ATB, (@now - INTERVAL 3540 MINUTE) FROM DUAL WHERE @ok = 1;
SET @t18 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
SET @ref18 = (SELECT TxnRef FROM RewardTransactions WHERE RewardTransactionId = @t18);
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, OldBillAmount, NewBillAmount, OldPoints, NewPoints, ActorUserId, ActorType, Reason, CreatedAt)
SELECT @t18, 'Created', NULL, 7500.00, NULL, 1500, @u_HEE, 'Customer', NULL, (@now - INTERVAL 4140 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO RewardTransactionActions (RewardTransactionId, Action, ActorUserId, ActorType, CreatedAt)
SELECT @t18, 'Approved', @o_ATB, 'Merchant', (@now - INTERVAL 3540 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO PointBatches (UserId, SourceType, SourceId, PointsEarned, PointsRemaining, Status, CreditedAt, UnlockAt, ExpiresAt)
SELECT @u_HEE, 'Purchase', @t18, 1500, 1500, 'Available', (@now - INTERVAL 4140 MINUTE), (@now - INTERVAL 1260 MINUTE), (@now - INTERVAL 4140 MINUTE) + INTERVAL 3 MONTH FROM DUAL WHERE @ok = 1;
SET @pb18 = IF(@ok = 1, LAST_INSERT_ID(), NULL), @lk_HEE = @lk_HEE + 1500, @er_HEE = @er_HEE + 1500;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb18, 'Credit', 1500, @av_HEE, @lk_HEE, 'RewardTransaction', @t18, 'Purchase at Atul Bakery (locked for 48 h)', (@now - INTERVAL 4140 MINUTE) FROM DUAL WHERE @ok = 1;
SET @due_ATB = @due_ATB + 375.00;
INSERT INTO MerchantLedger (BusinessId, EntryType, Amount, BalanceAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @b_ATB, 'Liability', 375.00, @due_ATB, 'RewardTransaction', @t18, CONCAT('Claim ', @ref18, ': ₹7500 bill'), (@now - INTERVAL 4140 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ATB, 'New reward claim to review', CONCAT('₹7,500.00 bill — 1500 points (claim ', @ref18, ').'), 'RewardClaim', 'RewardTransaction', @t18, 1, (@now - INTERVAL 4140 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'You earned 1500 points 🎉', '1500 points from Atul Bakery are in your wallet. They unlock in 48 hours.', 'PointsEarned', 'RewardTransaction', @t18, 1, (@now - INTERVAL 4140 MINUTE) FROM DUAL WHERE @ok = 1;

-- claim 8 unlocks: 1650 points for Harshil
SET @av_HAR = @av_HAR + 1650, @lk_HAR = @lk_HAR - 1650;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, @pb8, 'Unlock', 1650, @av_HAR, @lk_HAR, 'RewardTransaction', @t8, 'Points unlocked — ready to redeem', (@now - INTERVAL 4020 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'Points unlocked ✅', '1650 points from Anand General Stores are now available to redeem.', 'PointsAvailable', 'Wallet', @t8, 1, (@now - INTERVAL 4020 MINUTE) FROM DUAL WHERE @ok = 1;
-- redemption 1: Bhavini → ₹50 Bakery Voucher – Mr. Bake, Vapi (500 points, Fulfilled)
INSERT INTO Redemptions (RedemptionRef, UserId, RewardItemId, Quantity, PointsSpent, Status, FulfilledAt, CreatedAt, UpdatedAt)
SELECT CONCAT('RD-', DATE_FORMAT((@now - INTERVAL 3900 MINUTE), '%y%m%d'), '-VV0001'), @u_BHV, @i_R1, 1, 500, 'Fulfilled',
       (@now - INTERVAL 3870 MINUTE), (@now - INTERVAL 3900 MINUTE), (@now - INTERVAL 3870 MINUTE) FROM DUAL WHERE @ok = 1;
SET @rd1 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
UPDATE PointBatches SET Status = IF(PointsRemaining - 450 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 450 WHERE PointBatchId = @pb1 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd1, @pb1, 450 FROM DUAL WHERE @ok = 1;
UPDATE PointBatches SET Status = IF(PointsRemaining - 50 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 50 WHERE PointBatchId = @pb5 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd1, @pb5, 50 FROM DUAL WHERE @ok = 1;
SET @av_BHV = @av_BHV - 500, @rd_BHV = @rd_BHV + 500;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, NULL, 'Redeem', -500, @av_BHV, @lk_BHV, 'Redemption', @rd1, 'Redeemed 1 × ₹50 Bakery Voucher – Mr. Bake, Vapi', (@now - INTERVAL 3900 MINUTE) FROM DUAL WHERE @ok = 1;
UPDATE RewardItems SET StockQuantity = StockQuantity - 1 WHERE RewardItemId = @i_R1 AND StockQuantity > 0 AND @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'Reward redeemed 🎉', '1 × ₹50 Bakery Voucher – Mr. Bake, Vapi for 500 points. Show the reference at the shop counter.', 'Redemption', 'Redemption', @rd1, 1, (@now - INTERVAL 3900 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'Your reward is on its way 🎁', '₹50 Bakery Voucher – Mr. Bake, Vapi has been fulfilled.', 'Redemption', 'Redemption', NULL, 1, (@now - INTERVAL 3870 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 9 unlocks: 1050 points for Bhavini
SET @av_BHV = @av_BHV + 1050, @lk_BHV = @lk_BHV - 1050;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb9, 'Unlock', 1050, @av_BHV, @lk_BHV, 'RewardTransaction', @t9, 'Points unlocked — ready to redeem', (@now - INTERVAL 3600 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'Points unlocked ✅', '1050 points from Durga Kirana Store are now available to redeem.', 'PointsAvailable', 'Wallet', @t9, 1, (@now - INTERVAL 3600 MINUTE) FROM DUAL WHERE @ok = 1;
-- redemption 4: Heet → ₹200 Shopping Voucher (1800 points, Fulfilled)
INSERT INTO Redemptions (RedemptionRef, UserId, RewardItemId, Quantity, PointsSpent, Status, FulfilledAt, CreatedAt, UpdatedAt)
SELECT CONCAT('RD-', DATE_FORMAT((@now - INTERVAL 3600 MINUTE), '%y%m%d'), '-VV0004'), @u_HEE, @i_R8, 1, 1800, 'Fulfilled',
       (@now - INTERVAL 3600 MINUTE), (@now - INTERVAL 3600 MINUTE), (@now - INTERVAL 3600 MINUTE) FROM DUAL WHERE @ok = 1;
SET @rd4 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
UPDATE PointBatches SET Status = IF(PointsRemaining - 1800 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 1800 WHERE PointBatchId = @pb3 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd4, @pb3, 1800 FROM DUAL WHERE @ok = 1;
SET @av_HEE = @av_HEE - 1800, @rd_HEE = @rd_HEE + 1800;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, NULL, 'Redeem', -1800, @av_HEE, @lk_HEE, 'Redemption', @rd4, 'Redeemed 1 × ₹200 Shopping Voucher', (@now - INTERVAL 3600 MINUTE) FROM DUAL WHERE @ok = 1;
UPDATE RewardVoucherCodes SET Status = 'Assigned', RedemptionId = @rd4, AssignedAt = (@now - INTERVAL 3600 MINUTE)
WHERE RewardItemId = @i_R8 AND Code = 'CGSHOP200-0001' AND Status = 'Available' AND @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'Reward redeemed 🎉', '1 × ₹200 Shopping Voucher for 1,800 points. Your voucher code is in My Rewards.', 'Redemption', 'Redemption', @rd4, 1, (@now - INTERVAL 3600 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 10 unlocks: 1200 points for Heet
SET @av_HEE = @av_HEE + 1200, @lk_HEE = @lk_HEE - 1200;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb10, 'Unlock', 1200, @av_HEE, @lk_HEE, 'RewardTransaction', @t10, 'Points unlocked — ready to redeem', (@now - INTERVAL 3420 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'Points unlocked ✅', '1200 points from Lakhani Store are now available to redeem.', 'PointsAvailable', 'Wallet', @t10, 1, (@now - INTERVAL 3420 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 11 unlocks: 650 points for Nehal
SET @av_NEH = @av_NEH + 650, @lk_NEH = @lk_NEH - 650;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, @pb11, 'Unlock', 650, @av_NEH, @lk_NEH, 'RewardTransaction', @t11, 'Points unlocked — ready to redeem', (@now - INTERVAL 3180 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'Points unlocked ✅', '650 points from Fusion Stores are now available to redeem.', 'PointsAvailable', 'Wallet', @t11, 1, (@now - INTERVAL 3180 MINUTE) FROM DUAL WHERE @ok = 1;
-- redemption 2: Bhavini → ₹100 Shopping Voucher (1000 points, Fulfilled)
INSERT INTO Redemptions (RedemptionRef, UserId, RewardItemId, Quantity, PointsSpent, Status, FulfilledAt, CreatedAt, UpdatedAt)
SELECT CONCAT('RD-', DATE_FORMAT((@now - INTERVAL 3000 MINUTE), '%y%m%d'), '-VV0002'), @u_BHV, @i_R7, 1, 1000, 'Fulfilled',
       (@now - INTERVAL 3000 MINUTE), (@now - INTERVAL 3000 MINUTE), (@now - INTERVAL 3000 MINUTE) FROM DUAL WHERE @ok = 1;
SET @rd2 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
UPDATE PointBatches SET Status = IF(PointsRemaining - 1000 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 1000 WHERE PointBatchId = @pb5 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd2, @pb5, 1000 FROM DUAL WHERE @ok = 1;
SET @av_BHV = @av_BHV - 1000, @rd_BHV = @rd_BHV + 1000;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, NULL, 'Redeem', -1000, @av_BHV, @lk_BHV, 'Redemption', @rd2, 'Redeemed 1 × ₹100 Shopping Voucher', (@now - INTERVAL 3000 MINUTE) FROM DUAL WHERE @ok = 1;
UPDATE RewardVoucherCodes SET Status = 'Assigned', RedemptionId = @rd2, AssignedAt = (@now - INTERVAL 3000 MINUTE)
WHERE RewardItemId = @i_R7 AND Code = 'CGSHOP100-0001' AND Status = 'Available' AND @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'Reward redeemed 🎉', '1 × ₹100 Shopping Voucher for 1,000 points. Your voucher code is in My Rewards.', 'Redemption', 'Redemption', @rd2, 1, (@now - INTERVAL 3000 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 12 unlocks: 550 points for Harshil
SET @av_HAR = @av_HAR + 550, @lk_HAR = @lk_HAR - 550;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, @pb12, 'Unlock', 550, @av_HAR, @lk_HAR, 'RewardTransaction', @t12, 'Points unlocked — ready to redeem', (@now - INTERVAL 2820 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'Points unlocked ✅', '550 points from Lakhani Store are now available to redeem.', 'PointsAvailable', 'Wallet', @t12, 1, (@now - INTERVAL 2820 MINUTE) FROM DUAL WHERE @ok = 1;
-- redemption 5: Heet → ₹100 Grocery Voucher – Anand General Stores (900 points, Fulfilled)
INSERT INTO Redemptions (RedemptionRef, UserId, RewardItemId, Quantity, PointsSpent, Status, FulfilledAt, CreatedAt, UpdatedAt)
SELECT CONCAT('RD-', DATE_FORMAT((@now - INTERVAL 2700 MINUTE), '%y%m%d'), '-VV0005'), @u_HEE, @i_R4, 1, 900, 'Fulfilled',
       (@now - INTERVAL 2670 MINUTE), (@now - INTERVAL 2700 MINUTE), (@now - INTERVAL 2670 MINUTE) FROM DUAL WHERE @ok = 1;
SET @rd5 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
UPDATE PointBatches SET Status = IF(PointsRemaining - 100 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 100 WHERE PointBatchId = @pb3 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd5, @pb3, 100 FROM DUAL WHERE @ok = 1;
UPDATE PointBatches SET Status = IF(PointsRemaining - 800 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 800 WHERE PointBatchId = @pb7 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd5, @pb7, 800 FROM DUAL WHERE @ok = 1;
SET @av_HEE = @av_HEE - 900, @rd_HEE = @rd_HEE + 900;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, NULL, 'Redeem', -900, @av_HEE, @lk_HEE, 'Redemption', @rd5, 'Redeemed 1 × ₹100 Grocery Voucher – Anand General Stores', (@now - INTERVAL 2700 MINUTE) FROM DUAL WHERE @ok = 1;
UPDATE RewardItems SET StockQuantity = StockQuantity - 1 WHERE RewardItemId = @i_R4 AND StockQuantity > 0 AND @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'Reward redeemed 🎉', '1 × ₹100 Grocery Voucher – Anand General Stores for 900 points. Show the reference at the shop counter.', 'Redemption', 'Redemption', @rd5, 0, (@now - INTERVAL 2700 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'Your reward is on its way 🎁', '₹100 Grocery Voucher – Anand General Stores has been fulfilled.', 'Redemption', 'Redemption', NULL, 1, (@now - INTERVAL 2670 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 13 unlocks: 600 points for Bhavini
SET @av_BHV = @av_BHV + 600, @lk_BHV = @lk_BHV - 600;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb13, 'Unlock', 600, @av_BHV, @lk_BHV, 'RewardTransaction', @t13, 'Points unlocked — ready to redeem', (@now - INTERVAL 2520 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'Points unlocked ✅', '600 points from Fusion Stores are now available to redeem.', 'PointsAvailable', 'Wallet', @t13, 1, (@now - INTERVAL 2520 MINUTE) FROM DUAL WHERE @ok = 1;
-- redemption 3: Harshil → ₹100 Bakery Voucher – Atul Bakery, Valsad (900 points, Confirmed)
INSERT INTO Redemptions (RedemptionRef, UserId, RewardItemId, Quantity, PointsSpent, Status, FulfilledAt, CreatedAt, UpdatedAt)
SELECT CONCAT('RD-', DATE_FORMAT((@now - INTERVAL 2400 MINUTE), '%y%m%d'), '-VV0003'), @u_HAR, @i_R2, 1, 900, 'Confirmed',
       NULL, (@now - INTERVAL 2400 MINUTE), (@now - INTERVAL 2400 MINUTE) FROM DUAL WHERE @ok = 1;
SET @rd3 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
UPDATE PointBatches SET Status = IF(PointsRemaining - 700 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 700 WHERE PointBatchId = @pb4 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd3, @pb4, 700 FROM DUAL WHERE @ok = 1;
UPDATE PointBatches SET Status = IF(PointsRemaining - 200 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 200 WHERE PointBatchId = @pb8 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd3, @pb8, 200 FROM DUAL WHERE @ok = 1;
SET @av_HAR = @av_HAR - 900, @rd_HAR = @rd_HAR + 900;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, NULL, 'Redeem', -900, @av_HAR, @lk_HAR, 'Redemption', @rd3, 'Redeemed 1 × ₹100 Bakery Voucher – Atul Bakery, Valsad', (@now - INTERVAL 2400 MINUTE) FROM DUAL WHERE @ok = 1;
UPDATE RewardItems SET StockQuantity = StockQuantity - 1 WHERE RewardItemId = @i_R2 AND StockQuantity > 0 AND @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'Reward redeemed 🎉', '1 × ₹100 Bakery Voucher – Atul Bakery, Valsad for 900 points. Show the reference at the shop counter.', 'Redemption', 'Redemption', @rd3, 0, (@now - INTERVAL 2400 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 14 unlocks: 1500 points for Heet
SET @av_HEE = @av_HEE + 1500, @lk_HEE = @lk_HEE - 1500;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb14, 'Unlock', 1500, @av_HEE, @lk_HEE, 'RewardTransaction', @t14, 'Points unlocked — ready to redeem', (@now - INTERVAL 2280 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'Points unlocked ✅', '1500 points from Anand General Stores are now available to redeem.', 'PointsAvailable', 'Wallet', @t14, 1, (@now - INTERVAL 2280 MINUTE) FROM DUAL WHERE @ok = 1;
-- redemption 6: Nehal → ₹50 Stationery Voucher – Fusion Stores, Vapi (450 points, Confirmed)
INSERT INTO Redemptions (RedemptionRef, UserId, RewardItemId, Quantity, PointsSpent, Status, FulfilledAt, CreatedAt, UpdatedAt)
SELECT CONCAT('RD-', DATE_FORMAT((@now - INTERVAL 2100 MINUTE), '%y%m%d'), '-VV0006'), @u_NEH, @i_R5, 1, 450, 'Confirmed',
       NULL, (@now - INTERVAL 2100 MINUTE), (@now - INTERVAL 2100 MINUTE) FROM DUAL WHERE @ok = 1;
SET @rd6 = IF(@ok = 1, LAST_INSERT_ID(), NULL);
UPDATE PointBatches SET Status = IF(PointsRemaining - 450 = 0, 'Consumed', Status), PointsRemaining = PointsRemaining - 450 WHERE PointBatchId = @pb2 AND @ok = 1;
INSERT INTO RedemptionBatchAllocations (RedemptionId, PointBatchId, Points) SELECT @rd6, @pb2, 450 FROM DUAL WHERE @ok = 1;
SET @av_NEH = @av_NEH - 450, @rd_NEH = @rd_NEH + 450;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, NULL, 'Redeem', -450, @av_NEH, @lk_NEH, 'Redemption', @rd6, 'Redeemed 1 × ₹50 Stationery Voucher – Fusion Stores, Vapi', (@now - INTERVAL 2100 MINUTE) FROM DUAL WHERE @ok = 1;
UPDATE RewardItems SET StockQuantity = StockQuantity - 1 WHERE RewardItemId = @i_R5 AND StockQuantity > 0 AND @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'Reward redeemed 🎉', '1 × ₹50 Stationery Voucher – Fusion Stores, Vapi for 450 points. Show the reference at the shop counter.', 'Redemption', 'Redemption', @rd6, 0, (@now - INTERVAL 2100 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 15 unlocks: 950 points for Nehal
SET @av_NEH = @av_NEH + 950, @lk_NEH = @lk_NEH - 950;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_NEH, @pb15, 'Unlock', 950, @av_NEH, @lk_NEH, 'RewardTransaction', @t15, 'Points unlocked — ready to redeem', (@now - INTERVAL 2040 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_NEH, 'Points unlocked ✅', '950 points from Bayosa Mataji Kirana Store are now available to redeem.', 'PointsAvailable', 'Wallet', @t15, 1, (@now - INTERVAL 2040 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 16 unlocks: 850 points for Harshil
SET @av_HAR = @av_HAR + 850, @lk_HAR = @lk_HAR - 850;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HAR, @pb16, 'Unlock', 850, @av_HAR, @lk_HAR, 'RewardTransaction', @t16, 'Points unlocked — ready to redeem', (@now - INTERVAL 1800 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HAR, 'Points unlocked ✅', '850 points from Anand General Stores are now available to redeem.', 'PointsAvailable', 'Wallet', @t16, 1, (@now - INTERVAL 1800 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 17 unlocks: 1550 points for Bhavini
SET @av_BHV = @av_BHV + 1550, @lk_BHV = @lk_BHV - 1550;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_BHV, @pb17, 'Unlock', 1550, @av_BHV, @lk_BHV, 'RewardTransaction', @t17, 'Points unlocked — ready to redeem', (@now - INTERVAL 1500 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_BHV, 'Points unlocked ✅', '1550 points from Bayosa Mataji Kirana Store are now available to redeem.', 'PointsAvailable', 'Wallet', @t17, 1, (@now - INTERVAL 1500 MINUTE) FROM DUAL WHERE @ok = 1;
-- claim 18 unlocks: 1500 points for Heet
SET @av_HEE = @av_HEE + 1500, @lk_HEE = @lk_HEE - 1500;
INSERT INTO PointLedger (UserId, PointBatchId, EntryType, Points, AvailableAfter, LockedAfter, ReferenceType, ReferenceId, Note, CreatedAt)
SELECT @u_HEE, @pb18, 'Unlock', 1500, @av_HEE, @lk_HEE, 'RewardTransaction', @t18, 'Points unlocked — ready to redeem', (@now - INTERVAL 1260 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @u_HEE, 'Points unlocked ✅', '1500 points from Atul Bakery are now available to redeem.', 'PointsAvailable', 'Wallet', @t18, 0, (@now - INTERVAL 1260 MINUTE) FROM DUAL WHERE @ok = 1;

-- ── wallets (created if missing, otherwise these points are added on top)
UPDATE Wallets SET AvailablePoints = @av_BHV, LockedPoints = @lk_BHV, LifetimeEarned = LifetimeEarned + @er_BHV, LifetimeRedeemed = LifetimeRedeemed + @rd_BHV, UpdatedAt = @now
WHERE UserId = @u_BHV AND @ok = 1;
INSERT INTO Wallets (UserId, AvailablePoints, LockedPoints, LifetimeEarned, LifetimeRedeemed, LifetimeExpired, LifetimeReversed, CreatedAt, UpdatedAt)
SELECT @u_BHV, @av_BHV, @lk_BHV, @er_BHV, @rd_BHV, 0, 0, (@now - INTERVAL 8460 MINUTE), @now FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM Wallets WHERE UserId = @u_BHV);
UPDATE Wallets SET AvailablePoints = @av_HAR, LockedPoints = @lk_HAR, LifetimeEarned = LifetimeEarned + @er_HAR, LifetimeRedeemed = LifetimeRedeemed + @rd_HAR, UpdatedAt = @now
WHERE UserId = @u_HAR AND @ok = 1;
INSERT INTO Wallets (UserId, AvailablePoints, LockedPoints, LifetimeEarned, LifetimeRedeemed, LifetimeExpired, LifetimeReversed, CreatedAt, UpdatedAt)
SELECT @u_HAR, @av_HAR, @lk_HAR, @er_HAR, @rd_HAR, 0, 0, (@now - INTERVAL 7980 MINUTE), @now FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM Wallets WHERE UserId = @u_HAR);
UPDATE Wallets SET AvailablePoints = @av_HEE, LockedPoints = @lk_HEE, LifetimeEarned = LifetimeEarned + @er_HEE, LifetimeRedeemed = LifetimeRedeemed + @rd_HEE, UpdatedAt = @now
WHERE UserId = @u_HEE AND @ok = 1;
INSERT INTO Wallets (UserId, AvailablePoints, LockedPoints, LifetimeEarned, LifetimeRedeemed, LifetimeExpired, LifetimeReversed, CreatedAt, UpdatedAt)
SELECT @u_HEE, @av_HEE, @lk_HEE, @er_HEE, @rd_HEE, 0, 0, (@now - INTERVAL 8160 MINUTE), @now FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM Wallets WHERE UserId = @u_HEE);
UPDATE Wallets SET AvailablePoints = @av_NEH, LockedPoints = @lk_NEH, LifetimeEarned = LifetimeEarned + @er_NEH, LifetimeRedeemed = LifetimeRedeemed + @rd_NEH, UpdatedAt = @now
WHERE UserId = @u_NEH AND @ok = 1;
INSERT INTO Wallets (UserId, AvailablePoints, LockedPoints, LifetimeEarned, LifetimeRedeemed, LifetimeExpired, LifetimeReversed, CreatedAt, UpdatedAt)
SELECT @u_NEH, @av_NEH, @lk_NEH, @er_NEH, @rd_NEH, 0, 0, (@now - INTERVAL 8280 MINUTE), @now FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM Wallets WHERE UserId = @u_NEH);

-- ── shop dues (OutstandingSince = oldest unsettled claim, as the app computes it)
UPDATE MerchantLoyaltyAccounts SET OutstandingAmount = @due_MRB,
       OutstandingSince = (SELECT MIN(ClaimedAt) FROM RewardTransactions WHERE BusinessId = @b_MRB AND MerchantSettlementId IS NULL AND MerchantLiability > 0 AND Status <> 'RolledBack')
WHERE BusinessId = @b_MRB AND @ok = 1;
UPDATE MerchantLoyaltyAccounts SET OutstandingAmount = @due_ATB,
       OutstandingSince = (SELECT MIN(ClaimedAt) FROM RewardTransactions WHERE BusinessId = @b_ATB AND MerchantSettlementId IS NULL AND MerchantLiability > 0 AND Status <> 'RolledBack')
WHERE BusinessId = @b_ATB AND @ok = 1;
UPDATE MerchantLoyaltyAccounts SET OutstandingAmount = @due_FUS,
       OutstandingSince = (SELECT MIN(ClaimedAt) FROM RewardTransactions WHERE BusinessId = @b_FUS AND MerchantSettlementId IS NULL AND MerchantLiability > 0 AND Status <> 'RolledBack')
WHERE BusinessId = @b_FUS AND @ok = 1;
UPDATE MerchantLoyaltyAccounts SET OutstandingAmount = @due_LAK,
       OutstandingSince = (SELECT MIN(ClaimedAt) FROM RewardTransactions WHERE BusinessId = @b_LAK AND MerchantSettlementId IS NULL AND MerchantLiability > 0 AND Status <> 'RolledBack')
WHERE BusinessId = @b_LAK AND @ok = 1;
UPDATE MerchantLoyaltyAccounts SET OutstandingAmount = @due_BAY,
       OutstandingSince = (SELECT MIN(ClaimedAt) FROM RewardTransactions WHERE BusinessId = @b_BAY AND MerchantSettlementId IS NULL AND MerchantLiability > 0 AND Status <> 'RolledBack')
WHERE BusinessId = @b_BAY AND @ok = 1;
UPDATE MerchantLoyaltyAccounts SET OutstandingAmount = @due_DUR,
       OutstandingSince = (SELECT MIN(ClaimedAt) FROM RewardTransactions WHERE BusinessId = @b_DUR AND MerchantSettlementId IS NULL AND MerchantLiability > 0 AND Status <> 'RolledBack')
WHERE BusinessId = @b_DUR AND @ok = 1;
UPDATE MerchantLoyaltyAccounts SET OutstandingAmount = @due_ANA,
       OutstandingSince = (SELECT MIN(ClaimedAt) FROM RewardTransactions WHERE BusinessId = @b_ANA AND MerchantSettlementId IS NULL AND MerchantLiability > 0 AND Status <> 'RolledBack')
WHERE BusinessId = @b_ANA AND @ok = 1;

-- ── activity: reviews, follows, saves, views, inquiries, approval notices
INSERT INTO BusinessReviews (BusinessId, UserId, Rating, Comment, CreatedAt, UpdatedAt)
SELECT @b_MRB, @u_BHV, 5, 'Fresh cakes and quick service. Got reward points on my bill too.', (@now - INTERVAL 3800 MINUTE), (@now - INTERVAL 3800 MINUTE) FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM BusinessReviews WHERE BusinessId = @b_MRB AND UserId = @u_BHV);
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_MRB, 'New review ⭐', '5-star review: “Fresh cakes and quick service. Got reward points on my bill too.”', 'Review', 'Business', @b_MRB, 1, (@now - INTERVAL 3800 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessReviews (BusinessId, UserId, Rating, Comment, CreatedAt, UpdatedAt)
SELECT @b_BAY, @u_BHV, 4, 'All monthly groceries in one place, friendly owner.', (@now - INTERVAL 3500 MINUTE), (@now - INTERVAL 3500 MINUTE) FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM BusinessReviews WHERE BusinessId = @b_BAY AND UserId = @u_BHV);
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_BAY, 'New review ⭐', '4-star review: “All monthly groceries in one place, friendly owner.”', 'Review', 'Business', @b_BAY, 1, (@now - INTERVAL 3500 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessReviews (BusinessId, UserId, Rating, Comment, CreatedAt, UpdatedAt)
SELECT @b_DUR, @u_NEH, 5, 'Good prices and home delivery nearby.', (@now - INTERVAL 3300 MINUTE), (@now - INTERVAL 3300 MINUTE) FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM BusinessReviews WHERE BusinessId = @b_DUR AND UserId = @u_NEH);
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_DUR, 'New review ⭐', '5-star review: “Good prices and home delivery nearby.”', 'Review', 'Business', @b_DUR, 1, (@now - INTERVAL 3300 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessReviews (BusinessId, UserId, Rating, Comment, CreatedAt, UpdatedAt)
SELECT @b_FUS, @u_NEH, 4, 'Good collection of school stationery.', (@now - INTERVAL 2900 MINUTE), (@now - INTERVAL 2900 MINUTE) FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM BusinessReviews WHERE BusinessId = @b_FUS AND UserId = @u_NEH);
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_FUS, 'New review ⭐', '4-star review: “Good collection of school stationery.”', 'Review', 'Business', @b_FUS, 1, (@now - INTERVAL 2900 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessReviews (BusinessId, UserId, Rating, Comment, CreatedAt, UpdatedAt)
SELECT @b_ATB, @u_HAR, 5, 'Best bread and cookies on Tithal Road.', (@now - INTERVAL 3700 MINUTE), (@now - INTERVAL 3700 MINUTE) FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM BusinessReviews WHERE BusinessId = @b_ATB AND UserId = @u_HAR);
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ATB, 'New review ⭐', '5-star review: “Best bread and cookies on Tithal Road.”', 'Review', 'Business', @b_ATB, 1, (@now - INTERVAL 3700 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessReviews (BusinessId, UserId, Rating, Comment, CreatedAt, UpdatedAt)
SELECT @b_ANA, @u_HAR, 4, 'Well stocked store, billing is fast.', (@now - INTERVAL 3100 MINUTE), (@now - INTERVAL 3100 MINUTE) FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM BusinessReviews WHERE BusinessId = @b_ANA AND UserId = @u_HAR);
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ANA, 'New review ⭐', '4-star review: “Well stocked store, billing is fast.”', 'Review', 'Business', @b_ANA, 1, (@now - INTERVAL 3100 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessReviews (BusinessId, UserId, Rating, Comment, CreatedAt, UpdatedAt)
SELECT @b_ANA, @u_HEE, 5, 'Regular shop for groceries. Points add up quickly!', (@now - INTERVAL 3400 MINUTE), (@now - INTERVAL 3400 MINUTE) FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM BusinessReviews WHERE BusinessId = @b_ANA AND UserId = @u_HEE);
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ANA, 'New review ⭐', '5-star review: “Regular shop for groceries. Points add up quickly!”', 'Review', 'Business', @b_ANA, 1, (@now - INTERVAL 3400 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessReviews (BusinessId, UserId, Rating, Comment, CreatedAt, UpdatedAt)
SELECT @b_LAK, @u_HEE, 4, 'Notebooks and office supplies at fair prices.', (@now - INTERVAL 2600 MINUTE), (@now - INTERVAL 2600 MINUTE) FROM DUAL WHERE @ok = 1 AND NOT EXISTS (SELECT 1 FROM BusinessReviews WHERE BusinessId = @b_LAK AND UserId = @u_HEE);
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_LAK, 'New review ⭐', '4-star review: “Notebooks and office supplies at fair prices.”', 'Review', 'Business', @b_LAK, 1, (@now - INTERVAL 2600 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_BHV, @b_MRB, (@now - INTERVAL 7000 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_BHV AND BusinessId = @b_MRB);
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_BHV, @b_BAY, (@now - INTERVAL 6700 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_BHV AND BusinessId = @b_BAY);
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_NEH, @b_DUR, (@now - INTERVAL 6400 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_NEH AND BusinessId = @b_DUR);
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_NEH, @b_MRB, (@now - INTERVAL 6100 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_NEH AND BusinessId = @b_MRB);
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_HAR, @b_ATB, (@now - INTERVAL 5800 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_HAR AND BusinessId = @b_ATB);
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_HAR, @b_ANA, (@now - INTERVAL 5500 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_HAR AND BusinessId = @b_ANA);
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_HEE, @b_ANA, (@now - INTERVAL 5200 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_HEE AND BusinessId = @b_ANA);
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_HEE, @b_ATB, (@now - INTERVAL 4900 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_HEE AND BusinessId = @b_ATB);
INSERT INTO BusinessFollowers (UserId, BusinessId, CreatedAt) SELECT @u_HEE, @b_LAK, (@now - INTERVAL 4600 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM BusinessFollowers WHERE UserId = @u_HEE AND BusinessId = @b_LAK);
INSERT INTO SavedBusinesses (UserId, BusinessId, CreatedAt) SELECT @u_BHV, @b_FUS, (@now - INTERVAL 6000 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM SavedBusinesses WHERE UserId = @u_BHV AND BusinessId = @b_FUS);
INSERT INTO SavedBusinesses (UserId, BusinessId, CreatedAt) SELECT @u_NEH, @b_BAY, (@now - INTERVAL 5600 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM SavedBusinesses WHERE UserId = @u_NEH AND BusinessId = @b_BAY);
INSERT INTO SavedBusinesses (UserId, BusinessId, CreatedAt) SELECT @u_HAR, @b_LAK, (@now - INTERVAL 5200 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM SavedBusinesses WHERE UserId = @u_HAR AND BusinessId = @b_LAK);
INSERT INTO SavedBusinesses (UserId, BusinessId, CreatedAt) SELECT @u_HEE, @b_ATB, (@now - INTERVAL 4800 MINUTE) FROM DUAL WHERE @ok = 1
AND NOT EXISTS (SELECT 1 FROM SavedBusinesses WHERE UserId = @u_HEE AND BusinessId = @b_ATB);
INSERT INTO BusinessViews (BusinessId, ViewerUserId, ViewedAt)
SELECT x.b, x.u, @now - INTERVAL x.m MINUTE FROM (SELECT @b_MRB AS b, @u_BHV AS u, 600 AS m UNION ALL SELECT @b_MRB AS b, @u_BHV AS u, 1900 AS m UNION ALL SELECT @b_FUS AS b, @u_BHV AS u, 811 AS m UNION ALL SELECT @b_FUS AS b, @u_BHV AS u, 2111 AS m UNION ALL SELECT @b_BAY AS b, @u_BHV AS u, 1022 AS m UNION ALL SELECT @b_BAY AS b, @u_BHV AS u, 2322 AS m UNION ALL SELECT @b_DUR AS b, @u_BHV AS u, 1233 AS m UNION ALL SELECT @b_DUR AS b, @u_BHV AS u, 2533 AS m UNION ALL SELECT @b_ATB AS b, @u_HAR AS u, 697 AS m UNION ALL SELECT @b_ATB AS b, @u_HAR AS u, 1997 AS m UNION ALL SELECT @b_LAK AS b, @u_HAR AS u, 908 AS m UNION ALL SELECT @b_LAK AS b, @u_HAR AS u, 2208 AS m UNION ALL SELECT @b_ANA AS b, @u_HAR AS u, 1119 AS m UNION ALL SELECT @b_ANA AS b, @u_HAR AS u, 2419 AS m UNION ALL SELECT @b_ATB AS b, @u_HEE AS u, 794 AS m UNION ALL SELECT @b_ATB AS b, @u_HEE AS u, 2094 AS m UNION ALL SELECT @b_LAK AS b, @u_HEE AS u, 1005 AS m UNION ALL SELECT @b_LAK AS b, @u_HEE AS u, 2305 AS m UNION ALL SELECT @b_ANA AS b, @u_HEE AS u, 1216 AS m UNION ALL SELECT @b_ANA AS b, @u_HEE AS u, 2516 AS m UNION ALL SELECT @b_MRB AS b, @u_NEH AS u, 891 AS m UNION ALL SELECT @b_MRB AS b, @u_NEH AS u, 2191 AS m UNION ALL SELECT @b_FUS AS b, @u_NEH AS u, 1102 AS m UNION ALL SELECT @b_FUS AS b, @u_NEH AS u, 2402 AS m UNION ALL SELECT @b_BAY AS b, @u_NEH AS u, 1313 AS m UNION ALL SELECT @b_BAY AS b, @u_NEH AS u, 2613 AS m UNION ALL SELECT @b_DUR AS b, @u_NEH AS u, 1524 AS m UNION ALL SELECT @b_DUR AS b, @u_NEH AS u, 2824 AS m) x WHERE @ok = 1;
INSERT INTO BusinessInquiries (BusinessId, UserId, Message, Status, CreatedAt, UpdatedAt)
SELECT @b_FUS, @u_NEH, 'Do you have Classmate long notebooks in bulk (50 pcs)?', 'New', (@now - INTERVAL 1500 MINUTE), (@now - INTERVAL 1500 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_FUS, 'New inquiry 💬', 'Do you have Classmate long notebooks in bulk (50 pcs)?', 'Inquiry', 'BusinessInquiry', LAST_INSERT_ID(), 0, (@now - INTERVAL 1500 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessInquiries (BusinessId, UserId, Message, Status, CreatedAt, UpdatedAt)
SELECT @b_ATB, @u_HAR, 'Can I order a 1 kg chocolate cake for Sunday evening?', 'Closed', (@now - INTERVAL 2800 MINUTE), (@now - INTERVAL 2800 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ATB, 'New inquiry 💬', 'Can I order a 1 kg chocolate cake for Sunday evening?', 'Inquiry', 'BusinessInquiry', LAST_INSERT_ID(), 1, (@now - INTERVAL 2800 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO BusinessInquiries (BusinessId, UserId, Message, Status, CreatedAt, UpdatedAt)
SELECT @b_DUR, @u_BHV, 'Do you deliver to Gokul Dham Apartment, Chala?', 'New', (@now - INTERVAL 900 MINUTE), (@now - INTERVAL 900 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_DUR, 'New inquiry 💬', 'Do you deliver to Gokul Dham Apartment, Chala?', 'Inquiry', 'BusinessInquiry', LAST_INSERT_ID(), 0, (@now - INTERVAL 900 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_MRB, 'Business approved 🎉', '"Mr. Bake" is now live on Connect Guru.', 'BusinessApproved', 'Business', @b_MRB, 1, (@now - INTERVAL 41760 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ATB, 'Business approved 🎉', '"Atul Bakery" is now live on Connect Guru.', 'BusinessApproved', 'Business', @b_ATB, 1, (@now - INTERVAL 41760 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_FUS, 'Business approved 🎉', '"Fusion Stores" is now live on Connect Guru.', 'BusinessApproved', 'Business', @b_FUS, 1, (@now - INTERVAL 41760 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_LAK, 'Business approved 🎉', '"Lakhani Store" is now live on Connect Guru.', 'BusinessApproved', 'Business', @b_LAK, 1, (@now - INTERVAL 41760 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_BAY, 'Business approved 🎉', '"Bayosa Mataji Kirana Store" is now live on Connect Guru.', 'BusinessApproved', 'Business', @b_BAY, 1, (@now - INTERVAL 41760 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_DUR, 'Business approved 🎉', '"Durga Kirana Store" is now live on Connect Guru.', 'BusinessApproved', 'Business', @b_DUR, 1, (@now - INTERVAL 41760 MINUTE) FROM DUAL WHERE @ok = 1;
INSERT INTO Notifications (UserId, Title, Message, Type, ReferenceType, ReferenceId, IsRead, CreatedAt)
SELECT @o_ANA, 'Business approved 🎉', '"Anand General Stores" is now live on Connect Guru.', 'BusinessApproved', 'Business', @b_ANA, 1, (@now - INTERVAL 41760 MINUTE) FROM DUAL WHERE @ok = 1;

COMMIT;

-- =====================================================================================
-- VERIFICATION (read-only)
-- =====================================================================================
-- A. conflicts: a seed person that already existed with a different name / role, or a shop that could not be created
SELECT s.phone, s.wanted_name, u.UserId, u.FullName AS existing_name,
       (SELECT r.RoleName FROM UserRoles ur JOIN Roles r ON r.RoleId = ur.RoleId WHERE ur.UserId = u.UserId LIMIT 1) AS existing_role
FROM (SELECT '9726098725' AS phone, 'Sonu Santhosh' AS wanted_name UNION ALL SELECT '8734991111' AS phone, 'Shivang Patel' AS wanted_name UNION ALL SELECT '9727694971' AS phone, 'Bhavini' AS wanted_name UNION ALL SELECT '9624858177' AS phone, 'Dainisha' AS wanted_name UNION ALL SELECT '8200634931' AS phone, 'Yukti' AS wanted_name UNION ALL SELECT '6355722744' AS phone, 'Harshil' AS wanted_name UNION ALL SELECT '9726877179' AS phone, 'Heet' AS wanted_name UNION ALL SELECT '7984559231' AS phone, 'Nehal' AS wanted_name) s
LEFT JOIN Users u ON u.PhoneNumber = CAST(s.phone AS BINARY)
WHERE u.UserId IS NULL OR u.FullName <> CAST(s.wanted_name AS BINARY);
SELECT x.shop, x.bid AS BusinessId FROM (SELECT 'Mr. Bake' AS shop, @b_MRB AS bid UNION ALL SELECT 'Atul Bakery' AS shop, @b_ATB AS bid UNION ALL SELECT 'Fusion Stores' AS shop, @b_FUS AS bid UNION ALL SELECT 'Lakhani Store' AS shop, @b_LAK AS bid UNION ALL SELECT 'Bayosa Mataji Kirana Store' AS shop, @b_BAY AS bid UNION ALL SELECT 'Durga Kirana Store' AS shop, @b_DUR AS bid UNION ALL SELECT 'Anand General Stores' AS shop, @b_ANA AS bid) x WHERE x.bid IS NULL;

-- B. people & roles
SELECT u.UserId, u.FullName, u.PhoneNumber, u.City, r.RoleName
FROM Users u LEFT JOIN UserRoles ur ON ur.UserId = u.UserId LEFT JOIN Roles r ON r.RoleId = ur.RoleId
WHERE u.UserId IN (@u_SON, @u_SHV, @u_BHV, @u_DAI, @u_YUK, @u_HAR, @u_HEE, @u_NEH, @u_OFU, @u_OLA, @u_OBA, @u_ODU, @u_OAN) ORDER BY r.RoleName, u.City, u.FullName;
SELECT r.RoleName, COUNT(*) AS people FROM UserRoles ur JOIN Roles r ON r.RoleId = ur.RoleId GROUP BY r.RoleName;
SET @sql = IF(@has_sectors = 1, 'SELECT u.FullName AS admin, s.City FROM AdminSectors s JOIN Users u ON u.UserId = s.UserId ORDER BY s.City', 'SELECT ''AdminSectors not installed'' AS note');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

-- C. shops
SELECT b.BusinessId, b.BusinessName, b.City, c.CategoryName, o.FullName AS owner, b.Status, a.LoyaltyStatus, a.OutstandingAmount AS dues_to_settle,
       a.AmountLimit, (SELECT COUNT(*) FROM MerchantQrCodes q WHERE q.BusinessId = b.BusinessId AND q.IsActive = 1) AS active_qr
FROM Businesses b JOIN Users o ON o.UserId = b.OwnerUserId
LEFT JOIN BusinessCategories bc ON bc.BusinessId = b.BusinessId LEFT JOIN Categories c ON c.CategoryId = bc.CategoryId
LEFT JOIN MerchantLoyaltyAccounts a ON a.BusinessId = b.BusinessId
WHERE b.BusinessId IN (@b_MRB, @b_ATB, @b_FUS, @b_LAK, @b_BAY, @b_DUR, @b_ANA) ORDER BY b.City, c.CategoryName;

-- D. customer points: wallet vs batches vs last ledger row (all three must match; expected 3450 / 2850 / 4200 / 2600)
SELECT u.FullName, w.AvailablePoints, w.LockedPoints, w.LifetimeEarned, w.LifetimeRedeemed,
       (SELECT COALESCE(SUM(PointsRemaining),0) FROM PointBatches p WHERE p.UserId = u.UserId AND p.Status = 'Available') AS batches_available,
       (SELECT l.AvailableAfter FROM PointLedger l WHERE l.UserId = u.UserId ORDER BY l.PointLedgerId DESC LIMIT 1) AS ledger_available,
       IF(w.AvailablePoints > 2000, 'OK > 2000', 'LOW') AS check_2000
FROM Wallets w JOIN Users u ON u.UserId = w.UserId WHERE w.UserId IN (@u_BHV, @u_HAR, @u_HEE, @u_NEH);

-- E. shop dues: account vs ledger vs claims (all three must match)
SELECT b.BusinessName, a.OutstandingAmount,
       (SELECT l.BalanceAfter FROM MerchantLedger l WHERE l.BusinessId = b.BusinessId ORDER BY l.MerchantLedgerId DESC LIMIT 1) AS ledger_balance,
       (SELECT COALESCE(SUM(MerchantLiability),0) FROM RewardTransactions t WHERE t.BusinessId = b.BusinessId AND t.MerchantSettlementId IS NULL AND t.Status <> 'RolledBack') AS unsettled_claims
FROM MerchantLoyaltyAccounts a JOIN Businesses b ON b.BusinessId = a.BusinessId WHERE a.BusinessId IN (@b_MRB, @b_ATB, @b_FUS, @b_LAK, @b_BAY, @b_DUR, @b_ANA);

-- F. marketplace & redemptions
SELECT i.RewardItemId, i.Title, i.PointsCost, i.FulfilmentType, i.StockQuantity, i.IsActive, i.ValidTo,
       (SELECT COUNT(*) FROM RewardVoucherCodes v WHERE v.RewardItemId = i.RewardItemId AND v.Status = 'Available') AS codes_available
FROM RewardItems i ORDER BY i.DisplayOrder, i.RewardItemId;
SELECT r.Status, COUNT(*) AS redemptions, SUM(r.PointsSpent) AS points FROM Redemptions r GROUP BY r.Status;
SELECT r.RedemptionId, r.PointsSpent, (SELECT COALESCE(SUM(a.Points),0) FROM RedemptionBatchAllocations a WHERE a.RedemptionId = r.RedemptionId) AS allocated
FROM Redemptions r HAVING allocated <> r.PointsSpent;              -- expect no rows
SELECT Code, COUNT(*) FROM RewardVoucherCodes GROUP BY RewardItemId, Code HAVING COUNT(*) > 1;   -- expect no rows

-- G. duplicates / orphans (expect no rows)
SELECT PhoneNumber, COUNT(*) FROM Users GROUP BY PhoneNumber HAVING COUNT(*) > 1;
SELECT OwnerUserId, COUNT(*) FROM Businesses GROUP BY OwnerUserId HAVING COUNT(*) > 1;
SELECT p.PointBatchId FROM PointBatches p LEFT JOIN Users u ON u.UserId = p.UserId WHERE u.UserId IS NULL;

-- H. activity
SELECT (SELECT COUNT(*) FROM Notifications) AS notifications, (SELECT COUNT(*) FROM BusinessViews) AS views,
       (SELECT COUNT(*) FROM BusinessInquiries) AS inquiries, (SELECT COUNT(*) FROM BusinessReviews) AS reviews,
       (SELECT COUNT(*) FROM BusinessFollowers) AS followers, (SELECT COUNT(*) FROM SavedBusinesses) AS saved;

