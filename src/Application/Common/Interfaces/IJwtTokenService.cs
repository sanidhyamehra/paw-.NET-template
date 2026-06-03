using Template.Domain.Entities;

namespace Template.Application.Common.Interfaces;

public interface IJwtTokenService
{
    string GenerateToken(User user);
}
