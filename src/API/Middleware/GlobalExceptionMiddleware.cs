using FluentValidation;
using System.Net;
using System.Text.Json;

namespace Template.API.Middleware;

public class GlobalExceptionMiddleware(RequestDelegate next, ILogger<GlobalExceptionMiddleware> logger)
{
    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await next(context);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Unhandled exception");
            await HandleExceptionAsync(context, ex);
        }
    }

    private static async Task HandleExceptionAsync(HttpContext context, Exception exception)
    {
        context.Response.ContentType = "application/json";

        var (statusCode, message, errors) = exception switch
        {
            ValidationException validationEx => (
                HttpStatusCode.BadRequest,
                "Validation failed",
                validationEx.Errors.Select(e => e.ErrorMessage).ToArray()
            ),
            KeyNotFoundException => (HttpStatusCode.NotFound, "Resource not found", Array.Empty<string>()),
            UnauthorizedAccessException => (HttpStatusCode.Unauthorized, "Unauthorized", Array.Empty<string>()),
            _ => (HttpStatusCode.InternalServerError, "An error occurred", Array.Empty<string>())
        };

        context.Response.StatusCode = (int)statusCode;

        await context.Response.WriteAsync(JsonSerializer.Serialize(new
        {
            StatusCode = (int)statusCode,
            Message = message,
            Errors = errors
        }));
    }
}
