using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Microsoft.AspNetCore.Mvc.ViewFeatures;

namespace Connect_Guru.Services
{
    /// <summary>
    /// Runs before every admin page (/admin/…) and admin API call (/api/admin/…).
    /// SuperAdmin → always allowed.
    /// Area Admin → blocked from app-wide settings, and from any customer / company / claim / redemption /
    ///              ticket / fraud flag that is outside their cities.
    /// </summary>
    /// <summary>Put on an admin controller to apply <see cref="AdminAreaGuard"/> to every action.</summary>
    [AttributeUsage(AttributeTargets.Class)]
    public sealed class AdminAreaFilterAttribute : Attribute, IAsyncActionFilter
    {
        public async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
        {
            var denied = await AdminAreaGuard.CheckAsync(context);
            if (denied != null) { context.Result = denied; return; }
            await next();
        }
    }

    public static class AdminAreaGuard
    {
        /// <summary>Sections only a SuperAdmin may open (path after "admin/" or "api/admin/").</summary>
        private static readonly string[] SuperOnly =
        {
            "admins", "categories", "ads", "plans",
            "loyalty/rules", "loyalty/rewards", "loyalty/reward-categories", "loyalty/settings", "loyalty/audit",
        };

        public static async Task<IActionResult?> CheckAsync(ActionExecutingContext ctx)
        {
            var scope = ctx.HttpContext.RequestServices.GetRequiredService<AdminScope>();
            await scope.EnsureAsync();
            if (!scope.IsLimited) return null;

            var template = (ctx.ActionDescriptor.AttributeRouteInfo?.Template ?? "").ToLowerInvariant();
            var isApi = template.StartsWith("api/");
            var path = template.StartsWith("api/admin/") ? template["api/admin/".Length..]
                     : template.StartsWith("admin/") ? template["admin/".Length..] : template;

            if (path is "login" or "logout") return null;

            if (SuperOnly.Any(p => path == p || path.StartsWith(p + "/")))
                return Deny(ctx, isApi, "Only the Super Admin can open this section.");

            object? Arg(string name) => ctx.ActionArguments.TryGetValue(name, out var v) ? v : null;
            int? IntArg(string name) => Arg(name) switch { int i => i, long l => (int)l, string s when int.TryParse(s, out var n) => n, _ => null };

            bool ok = true;
            if (path.StartsWith("customers/{id"))
            {
                var id = IntArg("id") ?? 0;
                ok = await scope.CanSeeUserAsync(id);
                // an area admin may look at themself, but never change another admin / the super admin
                if (ok && id != scope.UserId && ctx.HttpContext.Request.Method != "GET")
                    ok = !await scope.ExistsAsync(@"SELECT 1 FROM UserRoles ur JOIN Roles r ON r.RoleId = ur.RoleId
                        WHERE ur.UserId = @Id AND REPLACE(LOWER(r.RoleName),' ','') IN ('admin','superadmin')", id);
            }
            else if (path.StartsWith("loyalty/wallets/{userid"))
                ok = await scope.CanSeeUserAsync(IntArg("userId") ?? 0);
            else if (path.StartsWith("companies/{id"))
                ok = await scope.CanSeeBusinessAsync(IntArg("id") ?? 0);
            else if (path.StartsWith("loyalty/merchants/{businessid"))
                ok = await scope.CanSeeBusinessAsync(IntArg("businessId") ?? 0);
            else if (path == "loyalty/merchants/enroll")
                ok = await EnrollTargetOk(ctx, scope);
            else if (path.StartsWith("loyalty/claims/{txnref"))
                ok = await scope.ExistsAsync($"SELECT 1 FROM RewardTransactions t WHERE t.TxnRef = @Id AND {scope.Biz("t.BusinessId")}", Arg("txnRef") ?? "");
            else if (path.StartsWith("loyalty/redemptions/{redemptionref"))
                ok = await scope.ExistsAsync($"SELECT 1 FROM Redemptions r WHERE r.RedemptionRef = @Id AND {scope.Usr("r.UserId")}", Arg("redemptionRef") ?? "");
            else if (path.StartsWith("loyalty/fraud/{id"))
                ok = await scope.ExistsAsync($"SELECT 1 FROM FraudFlags f WHERE f.FraudFlagId = @Id AND ({scope.Biz("f.BusinessId")} OR {scope.Usr("f.UserId")})", Arg("id") ?? 0);
            else if (path.StartsWith("support/{ticketref") || path.StartsWith("support/tickets/{ticketref"))
                ok = await scope.ExistsAsync($"SELECT 1 FROM SupportTickets k WHERE k.TicketRef = @Id AND {scope.Usr("k.UserId")}", Arg("ticketRef") ?? "");
            else if (path.StartsWith("reviews/{id"))
                ok = await scope.ExistsAsync($"SELECT 1 FROM BusinessReviews rv WHERE rv.ReviewId = @Id AND {scope.Biz("rv.BusinessId")}", IntArg("id") ?? 0);
            else if (path.StartsWith("requirements/{id"))
                ok = await scope.ExistsAsync($"SELECT 1 FROM Demands d WHERE d.DemandId = @Id AND {scope.City("d")}", IntArg("id") ?? 0);
            else if (path.StartsWith("comments/{id"))
                ok = await scope.ExistsAsync($"SELECT 1 FROM DemandComments dc JOIN Demands d ON d.DemandId = dc.DemandId WHERE dc.CommentId = @Id AND {scope.City("d")}", IntArg("id") ?? 0);

            return ok ? null : Deny(ctx, isApi, "This record is outside your area.");
        }

        /// <summary>Enroll takes the company id from the form (web) or the JSON body (API).</summary>
        private static async Task<bool> EnrollTargetOk(ActionExecutingContext ctx, AdminScope scope)
        {
            if (ctx.ActionArguments.TryGetValue("businessId", out var direct) && direct is int id)
                return await scope.CanSeeBusinessAsync(id);
            foreach (var v in ctx.ActionArguments.Values)
            {
                var prop = v?.GetType().GetProperty("BusinessId");
                if (prop?.GetValue(v) is int b) return await scope.CanSeeBusinessAsync(b);
            }
            return false;
        }

        private static IActionResult Deny(ActionExecutingContext ctx, bool isApi, string message)
        {
            if (isApi)
                return new ObjectResult(DTOs.ApiResponseDto.Fail(message)) { StatusCode = StatusCodes.Status403Forbidden };

            var factory = ctx.HttpContext.RequestServices.GetRequiredService<ITempDataDictionaryFactory>();
            var temp = factory.GetTempData(ctx.HttpContext);
            temp["flash"] = message;
            temp["flashTone"] = "error";
            return new RedirectResult("/admin");
        }
    }
}
