-- ============================================================
--  009 — Area (sector) admins
--  One row per city an Admin looks after. A SuperAdmin needs no rows (sees everything).
--  Run once on ConnectGuru_MobileDatabase. Safe to run again (IF NOT EXISTS).
-- ============================================================

USE ConnectGuru_MobileDatabase;

CREATE TABLE IF NOT EXISTS AdminSectors (
    AdminSectorId  INT          NOT NULL AUTO_INCREMENT,
    UserId         INT          NOT NULL,              -- the Admin
    City           VARCHAR(100) NOT NULL,              -- matches Users.City / Businesses.City
    CreatedAt      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (AdminSectorId),
    UNIQUE KEY UX_AdminSectors_User_City (UserId, City),
    KEY IX_AdminSectors_City (City),
    CONSTRAINT FK_AdminSectors_User FOREIGN KEY (UserId) REFERENCES Users (UserId) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Check: the four roles the code expects (SuperAdmin may be written with or without a space)
SELECT RoleId, RoleName FROM Roles ORDER BY RoleId;
