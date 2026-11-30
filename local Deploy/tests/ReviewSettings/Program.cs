using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Text.Json;
using Bicep.Local.Rpc;
using EntitlementManagement.AccessPackageAssignment;
using EntitlementManagement.AccessPackageAssignmentPolicy;
using EntitlementManagement.GroupPimEligibility;

await VerifyReviewSettings(isUpdate: false, isEnabled: true);
await VerifyReviewSettings(isUpdate: true, isEnabled: true);
await VerifyReviewSettings(isUpdate: false, isEnabled: false);
await VerifyReviewSettings(isUpdate: true, isEnabled: false);
await VerifyReviewSettings(isUpdate: true, isEnabled: null);
await VerifyEnabledReviewRequiresStartDateTime();
await VerifyAssignmentLookupAcrossPages();
await VerifyAssignmentPolicyMismatch();
await VerifyPimEligibilityExpirationMismatch();
Console.WriteLine("Review settings, assignment, and PIM reconciliation checks passed.");

static async Task VerifyReviewSettings(bool isUpdate, bool? isEnabled)
{
    using var portReservation = new TcpListener(IPAddress.Loopback, 0);
    portReservation.Start();
    var port = ((IPEndPoint)portReservation.LocalEndpoint).Port;
    portReservation.Stop();

    using var listener = new HttpListener();
    var baseUrl = $"http://127.0.0.1:{port}/";
    listener.Prefixes.Add(baseUrl);
    listener.Start();

    var server = Task.Run(async () =>
    {
        var lookup = await listener.GetContextAsync().WaitAsync(TimeSpan.FromSeconds(15));
        Check(lookup.Request.HttpMethod == "GET", "Expected policy lookup.");
        await Respond(lookup, isUpdate
            ? """{"value":[{"id":"policy-id","createdDateTime":"2026-01-01T00:00:00Z","accessPackage":{"id":"package-id"}}]}"""
            : """{"value":[]}""");

        var write = await listener.GetContextAsync().WaitAsync(TimeSpan.FromSeconds(15));
        Check(write.Request.HttpMethod == (isUpdate ? "PUT" : "POST"), "Unexpected policy write method.");
        using var reader = new StreamReader(write.Request.InputStream);
        var body = await reader.ReadToEndAsync();
        await Respond(write, """{"id":"policy-id"}""");
        return body;
    });

    var review = isEnabled == true
        ? new
        {
            isEnabled = true,
            recurrenceType = "quarterly",
            reviewerType = "Reviewers",
            startDateTime = "2030-01-01T00:00:00Z",
            durationInDays = 14,
            isAccessRecommendationEnabled = false,
            isApprovalJustificationRequired = false,
            accessReviewTimeoutBehavior = "removeAccess",
            reviewers = new object[]
            {
                new { oDataType = "#microsoft.graph.groupMembers", groupId = "group-id" },
                new { oDataType = "#microsoft.graph.singleUser", userId = "user-id" },
            },
        }
        : (object)new { isEnabled = false };
    var properties = new Dictionary<string, object>
    {
        ["accessPackageId"] = "package-id",
        ["displayName"] = "Test policy",
        ["durationInDays"] = 365,
        ["canExtend"] = false,
        ["requestApprovalSettings"] = new
        {
            isApprovalRequired = true,
            isApprovalRequiredForExtension = false,
            isRequestorJustificationRequired = false,
            approvalMode = "SingleStage",
            approvalStages = new[]
            {
                new
                {
                    isApproverJustificationRequired = false,
                    isEscalationEnabled = false,
                    primaryApprovers = new[]
                    {
                        new { oDataType = "#microsoft.graph.groupMembers", groupId = "approver-group-id" },
                    },
                },
            },
        },
    };
    if (isEnabled is not null)
    {
        properties["reviewSettings"] = review;
    }

    var request = new ResourceSpecification
    {
        Type = "accessPackageAssignmentPolicy",
        Config = JsonSerializer.Serialize(new { graphApiBaseUrl = baseUrl, entitlementToken = "test-token" }),
        Properties = JsonSerializer.Serialize(properties),
    };

    var response = await new AccessPackageAssignmentPolicyHandler().CreateOrUpdate(request, CancellationToken.None);
    Check(response.ErrorData is null, $"Handler failed: {response.ErrorData?.Error?.Message}");
    using var payload = JsonDocument.Parse(await server);
    var root = payload.RootElement;
    Check(root.GetProperty("accessPackageId").GetString() == "package-id", "Access package ID missing.");
    Check(!root.GetProperty("canExtend").GetBoolean(), "False canExtend was omitted.");
    Check(!root.GetProperty("isCustomAssignmentScheduleAllowed").GetBoolean(), "False custom schedule setting was omitted.");
    var approval = root.GetProperty("requestApprovalSettings");
    Check(approval.GetProperty("isApprovalRequired").GetBoolean(), "Approval-required setting was lost.");
    Check(!approval.GetProperty("isApprovalRequiredForExtension").GetBoolean(), "False extension approval setting was omitted.");
    Check(!approval.GetProperty("isRequestorJustificationRequired").GetBoolean(), "False requestor justification setting was omitted.");
    var stage = approval.GetProperty("approvalStages")[0];
    Check(!stage.GetProperty("isApproverJustificationRequired").GetBoolean(), "False approver justification setting was omitted.");
    Check(!stage.GetProperty("isEscalationEnabled").GetBoolean(), "False escalation setting was omitted.");
    Check(stage.GetProperty("escalationApprovers").GetArrayLength() == 0, "Disabled escalation must serialize an empty approver collection.");
    Check(stage.GetProperty("primaryApprovers")[0].GetProperty("id").GetString() == "approver-group-id", "Approver group ID was not mapped.");
    var settings = root.GetProperty("accessReviewSettings");
    if (isEnabled != true)
    {
        Check(settings.ValueKind == JsonValueKind.Null, "Disabled reviews must be null.");
        return;
    }

    Check(settings.GetProperty("isEnabled").GetBoolean(), "Review was not enabled.");
    Check(settings.GetProperty("reviewerType").GetString() == "Reviewers", "Reviewer type was lost.");
    Check(settings.GetProperty("recurrenceType").GetString() == "quarterly", "Recurrence was lost.");
    Check(settings.GetProperty("durationInDays").GetInt32() == 14, "Duration was lost.");
    Check(settings.GetProperty("startDateTime").GetString() == "2030-01-01T00:00:00Z", "Start date was lost.");
    Check(!settings.GetProperty("isAccessRecommendationEnabled").GetBoolean(), "False recommendation setting was lost.");
    Check(!settings.GetProperty("isApprovalJustificationRequired").GetBoolean(), "False justification setting was lost.");
    Check(settings.GetProperty("accessReviewTimeoutBehavior").GetString() == "removeAccess", "Timeout behavior was lost.");
    var reviewers = settings.GetProperty("reviewers");
    Check(reviewers[0].GetProperty("@odata.type").GetString() == "#microsoft.graph.groupMembers", "Group reviewer type was lost.");
    Check(reviewers[0].GetProperty("id").GetString() == "group-id", "Group reviewer ID was not mapped.");
    Check(!reviewers[0].TryGetProperty("groupId", out _), "Group helper field was sent to Graph.");
    Check(reviewers[1].GetProperty("id").GetString() == "user-id", "User reviewer ID was not mapped.");
    Check(!reviewers[1].TryGetProperty("userId", out _), "User helper field was sent to Graph.");
}

static async Task VerifyAssignmentLookupAcrossPages()
{
    using var portReservation = new TcpListener(IPAddress.Loopback, 0);
    portReservation.Start();
    var port = ((IPEndPoint)portReservation.LocalEndpoint).Port;
    portReservation.Stop();

    using var listener = new HttpListener();
    var baseUrl = $"http://127.0.0.1:{port}/";
    listener.Prefixes.Add(baseUrl);
    listener.Start();

    var server = Task.Run(async () =>
    {
        var firstPage = await listener.GetContextAsync().WaitAsync(TimeSpan.FromSeconds(15));
        Check(firstPage.Request.HttpMethod == "GET", "Expected first assignment lookup page.");
        await Respond(firstPage, $$"""{"value":[],"@odata.nextLink":"{{baseUrl}}page2"}""");

        var secondPage = await listener.GetContextAsync().WaitAsync(TimeSpan.FromSeconds(15));
        Check(secondPage.Request.Url?.AbsolutePath == "/page2", "Expected the assignment lookup to follow @odata.nextLink.");
        await Respond(secondPage, """
            {"value":[{"id":"assignment-id","state":"delivered","target":{"email":"person@example.com"},"accessPackage":{"id":"package-id"},"assignmentPolicy":{"id":"policy-id"}}]}
            """);
    });

    var request = NewAssignmentRequest(baseUrl, targetUserEmail: "person@example.com");
    var response = await new AccessPackageAssignmentHandler().CreateOrUpdate(request, CancellationToken.None);
    await server;
    Check(response.ErrorData is null, $"Assignment lookup failed: {response.ErrorData?.Error?.Message}");
}

static async Task VerifyEnabledReviewRequiresStartDateTime()
{
    using var portReservation = new TcpListener(IPAddress.Loopback, 0);
    portReservation.Start();
    var port = ((IPEndPoint)portReservation.LocalEndpoint).Port;
    portReservation.Stop();

    using var listener = new HttpListener();
    var baseUrl = $"http://127.0.0.1:{port}/";
    listener.Prefixes.Add(baseUrl);
    listener.Start();

    var server = Task.Run(async () =>
    {
        var lookup = await listener.GetContextAsync().WaitAsync(TimeSpan.FromSeconds(15));
        await Respond(lookup, """{"value":[]}""");
    });

    var request = new ResourceSpecification
    {
        Type = "accessPackageAssignmentPolicy",
        Config = JsonSerializer.Serialize(new { graphApiBaseUrl = baseUrl, entitlementToken = "test-token" }),
        Properties = JsonSerializer.Serialize(new
        {
            accessPackageId = "package-id",
            displayName = "Test policy",
            reviewSettings = new { isEnabled = true, reviewerType = "Self" },
        }),
    };

    var response = await new AccessPackageAssignmentPolicyHandler().CreateOrUpdate(request, CancellationToken.None);
    await server;
    Check(response.ErrorData is not null, "Enabled reviews without an explicit UTC startDateTime must fail.");
}

static async Task VerifyAssignmentPolicyMismatch()
{
    using var portReservation = new TcpListener(IPAddress.Loopback, 0);
    portReservation.Start();
    var port = ((IPEndPoint)portReservation.LocalEndpoint).Port;
    portReservation.Stop();

    using var listener = new HttpListener();
    var baseUrl = $"http://127.0.0.1:{port}/";
    listener.Prefixes.Add(baseUrl);
    listener.Start();

    var server = Task.Run(async () =>
    {
        var lookup = await listener.GetContextAsync().WaitAsync(TimeSpan.FromSeconds(15));
        await Respond(lookup, """
            {"value":[{"id":"assignment-id","state":"delivered","target":{"email":"person@example.com"},"accessPackage":{"id":"package-id"},"assignmentPolicy":{"id":"other-policy-id"}}]}
            """);
    });

    var request = NewAssignmentRequest(baseUrl, targetUserEmail: "person@example.com");
    var response = await new AccessPackageAssignmentHandler().CreateOrUpdate(request, CancellationToken.None);
    await server;
    Check(response.ErrorData is not null, "A policy mismatch must fail instead of reporting an existing assignment as reconciled.");
}

static async Task VerifyPimEligibilityExpirationMismatch()
{
    using var portReservation = new TcpListener(IPAddress.Loopback, 0);
    portReservation.Start();
    var port = ((IPEndPoint)portReservation.LocalEndpoint).Port;
    portReservation.Stop();

    using var listener = new HttpListener();
    var baseUrl = $"http://127.0.0.1:{port}/";
    listener.Prefixes.Add(baseUrl);
    listener.Start();

    var server = Task.Run(async () =>
    {
        var lookup = await listener.GetContextAsync().WaitAsync(TimeSpan.FromSeconds(15));
        Check(lookup.Request.HttpMethod == "GET", "Expected an eligibility lookup.");
        await Respond(lookup, """
            {"value":[{"id":"eligibility-instance-id","eligibilityScheduleId":"schedule-id","principalId":"eligible-group-id","groupId":"activated-group-id","accessId":"member","endDateTime":"2030-01-01T00:00:00Z"}]}
            """);
    });

    var request = new ResourceSpecification
    {
        Type = "groupPimEligibility",
        Config = JsonSerializer.Serialize(new { graphApiBaseUrl = baseUrl, groupUserToken = "test-token" }),
        Properties = JsonSerializer.Serialize(new
        {
            eligibleGroupId = "eligible-group-id",
            activatedGroupId = "activated-group-id",
            accessId = "member",
            expirationDateTime = "2031-01-01T00:00:00Z",
        }),
    };

    var response = await new GroupPimEligibilityHandler().CreateOrUpdate(request, CancellationToken.None);
    await server;
    Check(response.ErrorData is not null, "An existing eligibility with a different expiration must fail explicitly.");
}

static ResourceSpecification NewAssignmentRequest(string baseUrl, string targetUserEmail) => new()
{
    Type = "accessPackageAssignment",
    Config = JsonSerializer.Serialize(new { graphApiBaseUrl = baseUrl, entitlementToken = "test-token" }),
    Properties = JsonSerializer.Serialize(new
    {
        accessPackageId = "package-id",
        assignmentPolicyId = "policy-id",
        targetUserEmail,
    }),
};

static async Task Respond(HttpListenerContext context, string body)
{
    var bytes = Encoding.UTF8.GetBytes(body);
    context.Response.ContentType = "application/json";
    context.Response.ContentLength64 = bytes.Length;
    await context.Response.OutputStream.WriteAsync(bytes);
    context.Response.Close();
}

static void Check(bool condition, string message)
{
    if (!condition)
    {
        throw new InvalidOperationException(message);
    }
}
