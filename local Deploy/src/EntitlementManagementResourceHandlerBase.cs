using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.Json.Serialization;
using Bicep.Local.Extension.Host.Handlers;

namespace EntitlementManagement;

/// <summary>
/// Base handler for Entitlement Management resources (catalogs, access packages, assignments, policies).
/// Uses EntitlementToken (requires EntitlementManagement.ReadWrite.All permission).
/// </summary>
public abstract class EntitlementManagementResourceHandlerBase<TProps, TIdentifiers>
    : TypedResourceHandler<TProps, TIdentifiers, Configuration>
    where TProps : class
    where TIdentifiers : class
{
    protected HttpClient CreateGraphClient(Configuration config, bool useBeta = false, bool useGroupUserToken = false)
    {
        var baseUrl = useBeta
            ? "https://graph.microsoft.com/beta/"
            : "https://graph.microsoft.com/v1.0/";

        var client = new HttpClient
        {
            BaseAddress = new Uri(config.GraphApiBaseUrl ?? baseUrl),
            Timeout = TimeSpan.FromSeconds(120)  // Increased to 120s for PIM policy patching workflows
        };

        client.DefaultRequestHeaders.Accept.Add(
            new MediaTypeWithQualityHeaderValue("application/json"));

        // Allow switching between EntitlementToken and GroupUserToken
        string? token;
        if (useGroupUserToken)
        {
            token = config.GroupUserToken ?? Environment.GetEnvironmentVariable("GROUP_USER_TOKEN");
            if (string.IsNullOrWhiteSpace(token))
            {
                throw new Exception("Group/User token is required. Set via 'groupUserToken' in extension configuration or GROUP_USER_TOKEN environment variable.");
            }
        }
        else
        {
            token = config.EntitlementToken ?? Environment.GetEnvironmentVariable("ENTITLEMENT_TOKEN");
            if (string.IsNullOrWhiteSpace(token))
            {
                throw new Exception("Entitlement Management token is required. Set via 'entitlementToken' in extension configuration or ENTITLEMENT_TOKEN environment variable.");
            }
        }

        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", token);

        return client;
    }

    /// <summary>
    /// POSTs a create request, retrying on transient Graph errors (429/5xx). Entitlement management
    /// intermittently returns 500 InternalServiceError for valid create requests.
    /// </summary>
    /// <param name="alreadyCreated">Checked before each retry, because a failed POST may still have created the resource.</param>
    protected static async Task PostCreateWithRetryAsync(
        HttpClient client,
        string path,
        object body,
        string resourceDescription,
        Func<Task<bool>> alreadyCreated,
        CancellationToken ct)
    {
        const int maxAttempts = 6;
        var json = JsonSerializer.Serialize(body);

        for (var attempt = 1; ; attempt++)
        {
            using var content = new StringContent(json, System.Text.Encoding.UTF8, "application/json");
            using var resp = await client.PostAsync(path, content, ct);
            if (resp.IsSuccessStatusCode)
            {
                return;
            }

            var err = await resp.Content.ReadAsStringAsync(ct);
            var status = (int)resp.StatusCode;

            // An earlier attempt failed with 5xx but still created the resource; Graph may not list it yet.
            if (attempt > 1 && IsDuplicateError(status, err))
            {
                Console.WriteLine($"Create {resourceDescription} reported a duplicate on attempt {attempt}; treating the earlier attempt as successful.");
                return;
            }

            var isTransient = status == 429 || status >= 500;
            if (!isTransient || attempt == maxAttempts)
            {
                throw new InvalidOperationException($"Failed to create {resourceDescription} after {attempt} attempt(s): {status} {resp.ReasonPhrase} {err}");
            }

            var delay = resp.Headers.RetryAfter?.Delta ?? TimeSpan.FromSeconds(Math.Min(5 * Math.Pow(2, attempt - 1), 60));
            Console.WriteLine($"Create {resourceDescription} returned {status} (attempt {attempt}/{maxAttempts}) - retrying in {delay.TotalSeconds}s...");
            await Task.Delay(delay, ct);

            if (await alreadyCreated())
            {
                return;
            }
        }
    }

    /// <summary>
    /// GETs a Graph path, retrying on transient errors (429/5xx). The caller owns the returned response.
    /// </summary>
    protected static async Task<HttpResponseMessage> GetWithRetryAsync(HttpClient client, string path, CancellationToken ct)
    {
        const int maxAttempts = 5;
        for (var attempt = 1; ; attempt++)
        {
            var resp = await client.GetAsync(path, ct);
            var status = (int)resp.StatusCode;
            if ((status != 429 && status < 500) || attempt == maxAttempts)
            {
                return resp;
            }

            var delay = resp.Headers.RetryAfter?.Delta ?? TimeSpan.FromSeconds(Math.Min(2 * Math.Pow(2, attempt - 1), 30));
            Console.WriteLine($"GET {path} returned {status} (attempt {attempt}/{maxAttempts}) - retrying in {delay.TotalSeconds}s...");
            resp.Dispose();
            await Task.Delay(delay, ct);
        }
    }

    /// <summary>
    /// Throws for a failed lookup. Lookups must not silently return "not found" on errors,
    /// otherwise the handler tries to create a resource that already exists.
    /// </summary>
    protected static async Task ThrowLookupFailedAsync(HttpResponseMessage resp, string resourceDescription, CancellationToken ct)
    {
        var body = await resp.Content.ReadAsStringAsync(ct);
        throw new InvalidOperationException($"Failed to look up {resourceDescription}: {(int)resp.StatusCode} {resp.ReasonPhrase} {body}");
    }

    protected static string ODataLiteral(string value) => value.Replace("'", "''");

    private static bool IsDuplicateError(int status, string errorBody)
    {
        if (status == 409)
        {
            return true;
        }
        if (status != 400)
        {
            return false;
        }
        try
        {
            using var doc = JsonDocument.Parse(errorBody);
            var code = doc.RootElement.GetProperty("error").GetProperty("code").GetString() ?? string.Empty;
            return code.StartsWith("Duplicate", StringComparison.OrdinalIgnoreCase)
                || code.Contains("AlreadyExists", StringComparison.OrdinalIgnoreCase);
        }
        catch (Exception)
        {
            return false;
        }
    }

    /// <summary>
    /// Polls a lookup until it returns a value, because newly created entitlement management
    /// resources can take several seconds to appear in Graph list/filter queries.
    /// </summary>
    protected static async Task<T?> WaitForResourceAsync<T>(Func<Task<T?>> lookup, CancellationToken ct, int maxAttempts = 12)
        where T : class
    {
        for (var attempt = 1; ; attempt++)
        {
            var result = await lookup();
            if (result is not null || attempt == maxAttempts)
            {
                return result;
            }
            await Task.Delay(TimeSpan.FromSeconds(5), ct);
        }
    }

    protected static async Task<T?> HandleGraphApiCall<T>(
        Func<Task<HttpResponseMessage>> apiCall,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await apiCall();

            if (response.StatusCode == HttpStatusCode.NotFound)
            {
                return default; // Resource doesn't exist (OK for GET operations)
            }

            if (!response.IsSuccessStatusCode)
            {
                // Read the error response body for detailed error information
                var errorBody = await response.Content.ReadAsStringAsync(cancellationToken);

                Console.WriteLine($"Graph API Error Response:");
                Console.WriteLine($"   Status Code: {(int)response.StatusCode} ({response.StatusCode})");
                Console.WriteLine($"   Response Body: {errorBody}");

                // Try to parse Graph API error format
                try
                {
                    var errorJson = JsonDocument.Parse(errorBody);
                    if (errorJson.RootElement.TryGetProperty("error", out var errorElement))
                    {
                        var code = errorElement.TryGetProperty("code", out var codeElement) ? codeElement.GetString() : "Unknown";
                        var message = errorElement.TryGetProperty("message", out var msgElement) ? msgElement.GetString() : errorBody;

                        Console.WriteLine($"   Error Code: {code}");
                        Console.WriteLine($"   Error Message: {message}");

                        if (errorElement.TryGetProperty("innerError", out var innerError))
                        {
                            Console.WriteLine($"   Inner Error: {innerError}");
                        }

                        throw new Exception($"Graph API Error [{code}]: {message}");
                    }
                }
                catch (JsonException)
                {
                    // If JSON parsing fails, just throw with the raw body
                }

                throw new Exception($"Graph API request failed with status {response.StatusCode}: {errorBody}");
            }

            response.EnsureSuccessStatusCode();
            return await response.Content.ReadFromJsonAsync<T>(cancellationToken: cancellationToken);
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.Unauthorized)
        {
            throw new Exception("Graph API authentication failed. Verify token is valid and not expired.");
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.Forbidden)
        {
            throw new Exception("Access denied. Verify the service principal has 'EntitlementManagement.ReadWrite.All' permission granted and admin consent is given.");
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.BadRequest)
        {
            var errorContent = ex.Message;
            throw new Exception($"Graph API request validation failed: {errorContent}");
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.Conflict)
        {
            throw new Exception("Resource already exists with conflicting properties. Check displayName or other unique identifiers.");
        }
        catch (HttpRequestException ex) when (ex.StatusCode == (HttpStatusCode)429)
        {
            throw new Exception("Graph API rate limit exceeded. Implement retry with exponential backoff.");
        }
        catch (HttpRequestException ex)
        {
            throw new Exception($"Graph API call failed with status {ex.StatusCode}: {ex.Message}");
        }
    }
}

internal static class GraphApiPageReader
{
    private static readonly JsonSerializerOptions SerializerOptions = new()
    {
        PropertyNameCaseInsensitive = true,
    };

    internal static async Task<List<T>> GetAllPagesAsync<T>(HttpClient client, string path, CancellationToken ct)
    {
        var items = new List<T>();
        string? nextPage = path;

        while (nextPage is not null)
        {
            using var response = await client.GetAsync(nextPage, ct);
            if (!response.IsSuccessStatusCode)
            {
                var error = await response.Content.ReadAsStringAsync(ct);
                throw new InvalidOperationException($"Graph list request failed: {(int)response.StatusCode} {response.ReasonPhrase} {error}");
            }

            using var document = await JsonDocument.ParseAsync(
                await response.Content.ReadAsStreamAsync(ct),
                cancellationToken: ct);
            var root = document.RootElement;
            if (!root.TryGetProperty("value", out var value) || value.ValueKind != JsonValueKind.Array)
            {
                throw new InvalidOperationException("Graph list response did not contain a value array.");
            }

            foreach (var item in value.EnumerateArray())
            {
                items.Add(item.Deserialize<T>(SerializerOptions)
                    ?? throw new InvalidOperationException("Graph list response contained an invalid item."));
            }

            nextPage = root.TryGetProperty("@odata.nextLink", out var nextLink)
                ? GetNextPageUri(client, nextLink.GetString())
                : null;
        }

        return items;
    }

    private static string? GetNextPageUri(HttpClient client, string? nextLink)
    {
        if (string.IsNullOrWhiteSpace(nextLink))
        {
            return null;
        }

        var nextUri = new Uri(client.BaseAddress!, nextLink);
        if (!string.Equals(nextUri.Authority, client.BaseAddress!.Authority, StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException("Graph pagination returned a nextLink from a different host.");
        }

        return nextUri.ToString();
    }
}

/// <summary>
/// Base handler for Group and User resources.
/// Uses GroupUserToken (requires Group.ReadWrite.All and User.Read.All permissions).
/// </summary>
public abstract class GroupUserResourceHandlerBase<TProps, TIdentifiers>
    : TypedResourceHandler<TProps, TIdentifiers, Configuration>
    where TProps : class
    where TIdentifiers : class
{
    protected HttpClient CreateGraphClient(Configuration config, bool useBeta = false)
    {
        var baseUrl = useBeta
            ? "https://graph.microsoft.com/beta/"
            : "https://graph.microsoft.com/v1.0/";

        var client = new HttpClient
        {
            BaseAddress = new Uri(config.GraphApiBaseUrl ?? baseUrl),
            Timeout = TimeSpan.FromSeconds(120)  // Increased to 120s for PIM policy patching workflows
        };

        client.DefaultRequestHeaders.Accept.Add(
            new MediaTypeWithQualityHeaderValue("application/json"));

        // Use GroupUserToken for group/user operations
        var token = config.GroupUserToken ?? Environment.GetEnvironmentVariable("GROUP_USER_TOKEN");
        if (string.IsNullOrWhiteSpace(token))
        {
            throw new Exception("Group/User token is required. Set via 'groupUserToken' in extension configuration or GROUP_USER_TOKEN environment variable.");
        }

        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", token);

        return client;
    }

    protected static async Task<T?> HandleGraphApiCall<T>(
        Func<Task<HttpResponseMessage>> apiCall,
        CancellationToken cancellationToken)
    {
        try
        {
            var response = await apiCall();

            if (response.StatusCode == HttpStatusCode.NotFound)
            {
                return default; // Resource doesn't exist (OK for GET operations)
            }

            if (!response.IsSuccessStatusCode)
            {
                var errorBody = await response.Content.ReadAsStringAsync(cancellationToken);

                Console.WriteLine($"Graph API Error Response:");
                Console.WriteLine($"   Status Code: {(int)response.StatusCode} ({response.StatusCode})");
                Console.WriteLine($"   Response Body: {errorBody}");

                try
                {
                    var errorJson = JsonDocument.Parse(errorBody);
                    if (errorJson.RootElement.TryGetProperty("error", out var errorElement))
                    {
                        var code = errorElement.TryGetProperty("code", out var codeElement) ? codeElement.GetString() : "Unknown";
                        var message = errorElement.TryGetProperty("message", out var msgElement) ? msgElement.GetString() : errorBody;

                        Console.WriteLine($"   Error Code: {code}");
                        Console.WriteLine($"   Error Message: {message}");

                        if (errorElement.TryGetProperty("innerError", out var innerError))
                        {
                            Console.WriteLine($"   Inner Error: {innerError}");
                        }

                        throw new Exception($"Graph API Error [{code}]: {message}");
                    }
                }
                catch (JsonException)
                {
                    // If JSON parsing fails, just throw with the raw body
                }

                throw new Exception($"Graph API request failed with status {response.StatusCode}: {errorBody}");
            }

            response.EnsureSuccessStatusCode();
            return await response.Content.ReadFromJsonAsync<T>(cancellationToken: cancellationToken);
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.Unauthorized)
        {
            throw new Exception("Graph API authentication failed. Verify token is valid and not expired.");
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.Forbidden)
        {
            throw new Exception("Access denied. Verify the service principal has 'Group.ReadWrite.All' and 'User.Read.All' permissions granted and admin consent is given.");
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.BadRequest)
        {
            var errorContent = ex.Message;
            throw new Exception($"Graph API request validation failed: {errorContent}");
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.Conflict)
        {
            throw new Exception("Resource already exists with conflicting properties. Check unique identifiers.");
        }
        catch (HttpRequestException ex) when (ex.StatusCode == (HttpStatusCode)429)
        {
            throw new Exception("Graph API rate limit exceeded. Implement retry with exponential backoff.");
        }
        catch (HttpRequestException ex)
        {
            throw new Exception($"Graph API call failed with status {ex.StatusCode}: {ex.Message}");
        }
    }
}
