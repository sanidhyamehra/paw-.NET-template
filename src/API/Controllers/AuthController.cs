using Microsoft.AspNetCore.Mvc;
using Template.Application.Features.Auth.Commands.Login;

namespace Template.API.Controllers;

public class AuthController : BaseApiController
{
    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginCommand command)
    {
        var result = await Mediator.Send(command);
        return Ok(result);
    }
}
