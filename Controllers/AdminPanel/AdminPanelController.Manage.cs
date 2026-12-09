using Connect_Guru.Repositories;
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
            await Svc<AdminManageRepository>().UpdateUserAsync(id, form, AdminId, Ip);
            return "Profile saved.";
        }, $"/admin/customers/{id}");

        [HttpPost("customers/{id:int}/delete")]
        public async Task<IActionResult> CustomerDelete(int id)
        {
            try
            {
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

        // ═══════════════════════ reward points ═══════════════════════

        [HttpPost("loyalty/wallets/{userId:int}/debit")]
        public Task<IActionResult> LoyaltyDebit(int userId, int points, string reason, bool notify) => Do(async () =>
        {
            await Svc<WalletService>().DebitAsync(userId, points, reason, AdminId, Ip, notify);
            return $"{points:N0} points removed from the wallet." + (notify ? " The customer was notified." : "");
        }, $"/admin/customers/{userId}#loyalty");
    }
}
