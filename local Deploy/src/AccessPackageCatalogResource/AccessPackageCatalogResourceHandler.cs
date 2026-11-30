using System.Net.Http.Json;
using System.Text;
using System.Text.Json;

namespace EntitlementManagement.AccessPackageCatalogResource;

public class AccessPackageCatalogResourceHandler : EntitlementManagementResourceHandlerBase<AccessPackageCatalogResource, AccessPackageCatalogResourceIdentifiers>
{
    protected override async Task<ResourceResponse> Preview(ResourceRequest request, CancellationToken cancellationToken)
    {
        // Fast check - no retry needed (404 = resource doesn't exist yet, that's OK in preview)
        var existing = await TryGetCatalogResourceAsync(request.Config, request.Properties, cancellationToken);

        var props = request.Properties;

        if (existing != null)
        {
            // Resource exists in catalog - populate outputs from existing resource
            props.Id = existing.id;
            props.RequestState = "Delivered";
            props.RequestStatus = "Fulfilled";
            props.DisplayName = existing.displayName;
            props.Description = existing.description;
            props.ResourceType = existing.resourceType;
            props.CreatedDateTime = existing.createdDateTime;
        }

        return GetResponse(request);
    }

    protected override async Task<ResourceResponse> CreateOrUpdate(ResourceRequest request, CancellationToken cancellationToken)
    {
        var props = request.Properties;
        // Fast check - no retry needed
        var existing = await TryGetCatalogResourceAsync(request.Config, request.Properties, cancellationToken);

        if (existing == null)
        {
            var created = await AddResourceToCatalogAsync(request.Config, props, cancellationToken);

            // The v1.0 resource request doesn't return the catalog resource ID, so read it back from the catalog.
            var resource = await GetCatalogResourceWithRetryAsync(request.Config, props, cancellationToken)
                ?? throw new InvalidOperationException($"Resource '{props.OriginId}' was added to catalog '{props.CatalogId}' but could not be found in Graph after waiting.");

            props.Id = resource.id;
            props.RequestState = created?.state ?? "delivered";
            props.RequestStatus = "Fulfilled";
            props.DisplayName = resource.displayName;
            props.Description = resource.description;
            props.ResourceType = resource.resourceType ?? resource.originSystem;
            props.CreatedDateTime = resource.createdDateTime;
            Console.WriteLine($"Resource added to catalog: ID={resource.id}");
        }
        else
        {
            // Resource already exists in catalog - no update operation needed
            // (Resources can't be updated, only added or removed)
            Console.WriteLine($"DEBUG: Resource already exists - ID: '{existing.id ?? "(null)"}'");

            props.Id = existing.id;
            props.RequestState = "Delivered";
            props.RequestStatus = "Fulfilled";
            props.DisplayName = existing.displayName;
            props.Description = existing.description;
            props.ResourceType = existing.resourceType ?? existing.originSystem;
            props.CreatedDateTime = existing.createdDateTime;

            Console.WriteLine($"DEBUG: props.Id set from existing: '{props.Id ?? "(null)"}'");
        }

        Console.WriteLine($"DEBUG: Before GetResponse - props.Id = '{props.Id ?? "(null)"}'");
        var response = GetResponse(request);
        Console.WriteLine($"DEBUG: After GetResponse - returning response");

        return response;
    }

    protected override AccessPackageCatalogResourceIdentifiers GetIdentifiers(AccessPackageCatalogResource properties) => new()
    {
        CatalogId = properties.CatalogId,
        OriginId = properties.OriginId
    };

    /// <summary>
    /// Looks up the resource in the catalog by originId. Returns null when it isn't in the catalog.
    /// </summary>
    private async Task<CatalogResourceResponse?> TryGetCatalogResourceAsync(
        Configuration config,
        AccessPackageCatalogResource properties,
        CancellationToken cancellationToken)
    {
        using var client = CreateGraphClient(config);
        var filter = Uri.EscapeDataString($"originId eq '{ODataLiteral(properties.OriginId)}'");
        using var response = await GetWithRetryAsync(
            client,
            $"identityGovernance/entitlementManagement/catalogs/{properties.CatalogId}/resources?$filter={filter}",
            cancellationToken);

        if (response.StatusCode == System.Net.HttpStatusCode.NotFound)
        {
            return null;
        }
        if (!response.IsSuccessStatusCode)
        {
            await ThrowLookupFailedAsync(response, $"resource '{properties.OriginId}' in catalog '{properties.CatalogId}'", cancellationToken);
        }

        var result = await response.Content.ReadFromJsonAsync<GraphListResponse<CatalogResourceResponse>>(cancellationToken: cancellationToken);
        return result?.value?.FirstOrDefault();
    }

    /// <summary>
    /// Waits for a newly added resource to appear in the catalog.
    /// </summary>
    private Task<CatalogResourceResponse?> GetCatalogResourceWithRetryAsync(
        Configuration config,
        AccessPackageCatalogResource properties,
        CancellationToken cancellationToken)
        => WaitForResourceAsync(() => TryGetCatalogResourceAsync(config, properties, cancellationToken), cancellationToken, maxAttempts: 24);

    private async Task<ResourceRequestResponse?> AddResourceToCatalogAsync(
        Configuration config,
        AccessPackageCatalogResource properties,
        CancellationToken cancellationToken)
    {
        // Groups created earlier in the same deployment take time to replicate into entitlement management.
        await Task.Delay(20000, cancellationToken);

        using var client = CreateGraphClient(config);
        var json = JsonSerializer.Serialize(new
        {
            requestType = "adminAdd",
            justification = properties.Justification ?? "Added via Bicep local-deploy",
            resource = new
            {
                originId = properties.OriginId,
                originSystem = properties.OriginSystem,
                displayName = properties.DisplayName,
                description = properties.Description,
            },
            catalog = new
            {
                id = properties.CatalogId
            }
        });

        const int maxAttempts = 10;
        var delayMs = 2000;
        for (var attempt = 1; ; attempt++)
        {
            // An earlier attempt may have added the resource despite returning an error.
            if (attempt > 1 && await TryGetCatalogResourceAsync(config, properties, cancellationToken) is not null)
            {
                return null;
            }

            using var content = new StringContent(json, Encoding.UTF8, "application/json");
            using var response = await client.PostAsync("identityGovernance/entitlementManagement/resourceRequests", content, cancellationToken);
            if (response.IsSuccessStatusCode)
            {
                return await response.Content.ReadFromJsonAsync<ResourceRequestResponse>(cancellationToken: cancellationToken);
            }

            var status = (int)response.StatusCode;
            var errorBody = await response.Content.ReadAsStringAsync(cancellationToken);
            var isRetryable = status == 429 || status >= 500 || IsReplicationError(errorBody);
            if (!isRetryable || attempt == maxAttempts)
            {
                throw new InvalidOperationException($"Failed to add resource '{properties.OriginId}' to catalog '{properties.CatalogId}' after {attempt} attempt(s): {status} {response.ReasonPhrase} {errorBody}");
            }

            Console.WriteLine($"Add resource to catalog returned {status} (attempt {attempt}/{maxAttempts}) - retrying in {delayMs}ms...");
            await Task.Delay(delayMs, cancellationToken);
            delayMs = Math.Min(delayMs * 2, 16000);
        }
    }

    private static bool IsReplicationError(string errorBody) =>
        errorBody.Contains("ResourceNotFoundInOriginSystem", StringComparison.OrdinalIgnoreCase) ||
        errorBody.Contains("does not exist", StringComparison.OrdinalIgnoreCase) ||
        errorBody.Contains("not found", StringComparison.OrdinalIgnoreCase) ||
        errorBody.Contains("not present", StringComparison.OrdinalIgnoreCase) ||
        errorBody.Contains("replication", StringComparison.OrdinalIgnoreCase) ||
        errorBody.Contains("unavailable", StringComparison.OrdinalIgnoreCase);

    private async Task RemoveResourceFromCatalogAsync(
        Configuration config,
        string catalogId,
        string resourceId,
        CancellationToken cancellationToken)
    {
        using var client = CreateGraphClient(config);

        var requestBody = new
        {
            requestType = "adminRemove",
            resource = new
            {
                id = resourceId
            },
            catalog = new
            {
                id = catalogId
            }
        };

        var json = JsonSerializer.Serialize(requestBody);
        using var content = new StringContent(json, Encoding.UTF8, "application/json");

        using var response = await client.PostAsync(
            "identityGovernance/entitlementManagement/resourceRequests",
            content,
            cancellationToken
        );

        if (!response.IsSuccessStatusCode)
        {
            var err = await response.Content.ReadAsStringAsync(cancellationToken);
            throw new InvalidOperationException($"Failed to remove resource '{resourceId}' from catalog '{catalogId}': {(int)response.StatusCode} {response.ReasonPhrase} {err}");
        }
    }

    /// <summary>
    /// Verifies that a group exists in Entra ID before attempting to add it to a catalog.
    /// Retries with exponential backoff since groups might not be immediately available after creation.
    /// </summary>
    private async Task VerifyGroupExistsAsync(
        Configuration config,
        string groupId,
        CancellationToken cancellationToken)
    {
        using var groupClient = CreateGraphClient(config, useBeta: false, useGroupUserToken: true);

        int maxRetries = 15; // Increased from 5 to handle slow replication
        int delayMs = 2000; // Start with 2 seconds instead of 1

        for (int attempt = 1; attempt <= maxRetries; attempt++)
        {
            try
            {
                Console.WriteLine($"Attempt {attempt}/{maxRetries}: Checking if group {groupId} exists...");

                var response = await groupClient.GetAsync($"groups/{groupId}", cancellationToken);

                if (response.IsSuccessStatusCode)
                {
                    var group = await response.Content.ReadFromJsonAsync<GroupVerifyResponse>(cancellationToken: cancellationToken);

                    // CRITICAL: Even after group is found, wait additional time for catalog API replication
                    // 20 seconds ensures Entitlement Management API has DEFINITELY replicated the group from Groups API
                    await Task.Delay(20000, cancellationToken);
                    return;
                }

                if (response.StatusCode == System.Net.HttpStatusCode.NotFound)
                {
                    if (attempt < maxRetries)
                    {
                        Console.WriteLine($"Group not found yet, waiting {delayMs}ms before retry...");
                        await Task.Delay(delayMs, cancellationToken);
                        delayMs = Math.Min(delayMs * 2, 8000); // Exponential backoff, max 8s
                        continue;
                    }

                    throw new Exception($"Group {groupId} does not exist in Entra ID. Ensure the security group was created successfully before adding it to the catalog.");
                }

                response.EnsureSuccessStatusCode();
            }
            catch (HttpRequestException ex) when (ex.StatusCode == System.Net.HttpStatusCode.NotFound)
            {
                if (attempt < maxRetries)
                {
                    Console.WriteLine($"Group not found (HTTP exception), waiting {delayMs}ms before retry...");
                    await Task.Delay(delayMs, cancellationToken);
                    delayMs = Math.Min(delayMs * 2, 8000);
                    continue;
                }

                throw new Exception($"Group {groupId} does not exist in Entra ID after {maxRetries} attempts. Ensure the security group was created successfully.", ex);
            }
        }

        throw new Exception($"Failed to verify group {groupId} exists after {maxRetries} attempts");
    }

    // Response models for Graph API
    private class GroupVerifyResponse
    {
        public string? id { get; set; }
        public string? displayName { get; set; }
    }

    private class CatalogResourceResponse
    {
        public string? id { get; set; }
        public string? displayName { get; set; }
        public string? description { get; set; }
        public string? originId { get; set; }
        public string? originSystem { get; set; }
        public string? resourceType { get; set; }
        public string? createdDateTime { get; set; }
    }

    private class ResourceRequestResponse
    {
        public string? id { get; set; }
        public string? requestType { get; set; }
        public string? state { get; set; }
    }

    private class GraphListResponse<T>
    {
        public List<T>? value { get; set; }
    }
}
