using MediatR;
using Template.Application.Features.Auth.Dtos;

namespace Template.Application.Features.Auth.Commands.Login;

public record LoginCommand(string Email, string Password) : IRequest<AuthResponse>;
