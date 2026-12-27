using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

public abstract class RouteScaffoldController : ControllerBase
{
    protected IActionResult NotImplementedRoute() => StatusCode(
        StatusCodes.Status501NotImplemented,
        new ProblemDetails
        {
            Status = StatusCodes.Status501NotImplemented,
            Title = "Endpoint not implemented",
            Detail = "The route is registered, but its application service has not been implemented."
        });
}
