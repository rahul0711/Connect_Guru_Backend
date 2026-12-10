using Connect_Guru.Repositories;
using Connect_Guru.Services;
using Connect_Guru.Services.Loyalty;
using Microsoft.AspNetCore.Mvc;

namespace Connect_Guru.Controllers.AdminPanel
{
    /// <summary>Admin full access: edit / delete people and companies, remove reward points.</summary>
    public partial class AdminPanelController
    {
        // ═══════════════════════ people ═══════════════════════

        [HttpPost("customers/{id:int}/edit")]
        public Task<IActionResult> CustomerEdit(int id, AdminUserEdit form) => Do(async () =>
        {
            await Svc<AdminManageRepository>().UpdateUserAsync(id, form, AdminId, Ip, User.IsInRole(AdminRoles.SuperAdmin));
            return "Profile saved.";
        }, $"/admin/customers/{id}");

        [HttpPost("customers/{id:int}/delete")]
        public async Task<IActionResult> CustomerDelete(int id)
        {
            try
            {
                // an area admin may not wipe out a company that sits in another admin's city
                var scope = Svc<AdminScope>();
                await scope.EnsureAsync();
                if (scope.IsLimited)
                    foreach (var (bid, bname) in await Svc<AdminManageRepository>().OwnedBusinessesAsync(id))
                        if (!await scope.CanSeeBusinessAsync(bid))
                            throw LoyaltyException.BadRequest($"This person owns “{bname}”, which is outside your area. Ask the Super Admin to delete this account.");

                var name = await Svc<AdminManageRepository>().DeleteUserAsync(id, AdminId, Ip);
                Flash($"“{name}” and everything linked to the account was deleted.");
                return Redirect("/admin/customers");
            }
            catch (LoyaltyException ex) { Flash(ex.Message, "error"); }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Admin delete of user {Id} failed.", id);
                Flash("Something went wrong — nothing was deleted. Please try again.", "error");
            }
            return Redirect($"/admin/customers/{id}");
        }

        // ═══════════════════════ companies ═══════════════════════

        [HttpPost("companies/{id:int}/edit")]
        public Task<IActionResult> CompanyEdit(int id, AdminBusinessEdit form, bool categoriesPosted) => Do(async () =>
        {
            if (!categoriesPosted) form.CategoryIds = null;          // form had no category picker → leave them as they are
            else form.CategoryIds ??= new List<int>();
            await Svc<AdminManageRepository>().UpdateBusinessAsync(id, form, AdminId, Ip);
            return "Company details saved.";
        }, $"/admin/companies/{id}");

        [HttpPost("companies/{id:int}/pending")]
        public Task<IActionResult> CompanyPending(int id)
        {
            Flash("Company moved back to Pending review — hidden from the app until approved.");
            return ChangeBusinessStatus(id, "Pending", null);
        }

        [HttpPost("companies/{id:int}/delete")]
        public async Task<IActionResult> CompanyDelete(int id)
        {
            try
            {
                var name = await Svc<AdminManageRepository>().DeleteBusinessAsync(id, AdminId, Ip);
                Flash($"“{name}” and everything linked to it was deleted.");
                return Redirect("/admin/companies");
            }
            catch (LoyaltyException ex) { Flash(ex.Message, "error"); }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Admin delete of business {Id} failed.", id);
                Flash("Something went wrong — nothing was deleted. Please try again.", "error");
            }
            return Redirect($"/admin/companies/{id}");
        }

        // ═══════════════════════ admins & areas (SuperAdmin only — see AdminAreaGuard) ═══════════════════════

        [HttpGet("admins")]
        public async Task<IActionResult> Admins()
        {
            var repo = Svc<AdminManageRepository>();
            ViewBag.KnownCities = await repo.KnownCitiesAsync();
            return View(await repo.AdminsAsync());
        }

        [HttpPost("admins/{userId:int}/areas")]
        public Task<IActionResult> AdminAreas(int userId, string? cities) => Do(async () =>
        {
            var list = (cities ?? "").Split(new[] { '\n', '\r', ',' }, StringSplitOptions.RemoveEmptyEntries);
            await Svc<AdminManageRepository>().SetAdminCitiesAsync(userId, list, AdminId, Ip);
            return "Area saved. The admin sees the new area from their next page load.";
        }, "/admin/admins");

        // ═══════════════════════ reward points ═══════════════════════

        [HttpPost("loyalty/wallets/{userId:int}/debit")]
        public Task<IActionResult> LoyaltyDebit(int userId, int points, string reason, bool notify) => Do(async () =>
        {
            await Svc<WalletService>().DebitAsync(userId, points, reason, AdminId, Ip, notify);
            return $"{points:N0} points removed from the wallet." + (notify ? " The customer was notified." : "");
        }, $"/admin/customers/{userId}#loyalty");
    }
}
