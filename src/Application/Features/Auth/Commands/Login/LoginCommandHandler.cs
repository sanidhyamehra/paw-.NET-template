using MediatR;
using Microsoft.EntityFrameworkCore;
using Template.Application.Common.Interfaces;
using Template.Application.Features.Auth.Dtos;

namespace Template.Application.Features.Auth.Commands.Login;

public class LoginCommandHandler(IAppDbContext context, IJwtTokenService jwtTokenService)
    : IRequestHandler<LoginCommand, AuthResponse>
{
    public async Task<AuthResponse> Handle(LoginCommand request, CancellationToken cancellationToken)
    {
        var user = await context.Users
            .FirstOrDefaultAsync(u => u.Email == request.Email, cancellationToken)
            ?? throw new UnauthorizedAccessException("Invalid credentials");

        // TODO: Replace with a proper password verifier (BCrypt, PBKDF2, etc.)
        // if (!passwordHasher.Verify(request.Password, user.PasswordHash))
        //     throw new UnauthorizedAccessException("Invalid credentials");

        return new AuthResponse(jwtTokenService.GenerateToken(user), user.Email, user.FirstName);
    }
}
