using System.Security.Cryptography;
using System.Net;
using System.Text;
using System.Text.Json;
using ErnestoNet.Setup;

static void Assert(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}

var payload = System.Text.Encoding.UTF8.GetBytes("test-container-archive");
var expected = Convert.ToHexString(SHA256.HashData(payload)).ToLowerInvariant();
using var payloadStream = new MemoryStream(payload);
var actual = Convert.ToHexString(SHA256.HashData(payloadStream)).ToLowerInvariant();
Assert(actual == expected && expected.Length == 64, "Container SHA-256 test fixture failed.");

var storageRequirements = new StorageRequirements(100, 100, 50, 25, 100, 125);
var passingProbe = new StorageProbe(StorageProfileKind.External, 10_000, 1_000, "ext4",
    true, true, true, true, true, 120, 110, 12_000);
var passing = StorageAssessment.Evaluate(passingProbe, storageRequirements);
Assert(passing.Status == StorageAssessmentStatus.Pass && passing.CanInstall, "Expected storage PASS.");
Assert(passing.RequiredFreeBytes == 500, "Storage requirement sum incorrect.");
Assert(StorageAssessment.Evaluate(passingProbe with { FreeBytes = 499 }, storageRequirements).Status == StorageAssessmentStatus.Fail, "Insufficient free space must fail.");
Assert(StorageAssessment.Evaluate(passingProbe with { RebootPersistenceVerified = null }, storageRequirements).Status == StorageAssessmentStatus.Inconclusive, "Missing reboot evidence must be inconclusive.");
Assert(StorageAssessment.Evaluate(passingProbe with { FileSystemSupported = false }, storageRequirements).Status == StorageAssessmentStatus.Fail, "Unsupported filesystem must fail.");
Assert(StorageAssessment.Evaluate(passingProbe, storageRequirements with { MinimumIops = 15_000 }).Status == StorageAssessmentStatus.Fail, "Configured performance minimum must fail.");
Assert(StorageAssessment.Evaluate(passingProbe with { SequentialWriteMBps = null }, storageRequirements with { MinimumSequentialWriteMBps = 100 }).Status == StorageAssessmentStatus.Inconclusive, "Missing required benchmark must be inconclusive.");

var inventory = new RouterInventory("hEX Refresh", "arm", "7.20.8",
    new[] { new RouterResource("address", "ernestonet-gateway",
        new Dictionary<string, string> { ["address"] = "172.31.255.1/29" }) },
    BackupVerified: true, StorageApproved: true, TlsValidated: true, ContainerHealthy: true);
var requirements = new[]
{
    new RequiredResource("address", "ernestonet-gateway",
        new Dictionary<string, string> { ["address"] = "172.31.255.1/29" }, MayAdjust: false),
    new RequiredResource("hotspot", "ernestonet", new Dictionary<string, string>(), MayAdjust: false)
};
var plan = InstallationPlanner.Build(inventory, requirements);
Assert(plan.Items[0].Action == PlannedAction.Reuse && plan.Items[1].Action == PlannedAction.Create && plan.CanApply, "Planner basic path failed.");
var conflict = InstallationPlanner.Build(inventory with
{
    Resources = new[] { new RouterResource("address", "ernestonet-gateway",
        new Dictionary<string, string> { ["address"] = "10.0.0.1/24" }) }
}, requirements);
Assert(!conflict.CanApply && conflict.Items[0].Action == PlannedAction.Preserve, "Conflicting resource must be preserved and block.");
Assert(!InstallationPlanner.Build(inventory with { BackupVerified = false }, requirements).CanApply, "Backup gate failed.");
Assert(!InstallationPlanner.Build(inventory with { ContainerHealthy = false }, requirements).CanApply, "Unhealthy Container must block.");
Assert(!InstallationPlanner.Build(inventory with { Architecture = "arm64" }, requirements).CanApply, "Wrong architecture must block.");

var fakeRouter = new FakeRouterOsHandler();
using (var http = new HttpClient(fakeRouter))
{
    var backup = await RouterOsBackupService.CreateExportAsync(http, new Uri("https://router.example/rest/"));
    Assert(Encoding.UTF8.GetString(backup.Content) == "# test export\\n", "RouterOS export content was not reconstructed.");
    Assert(backup.Sha256 == Convert.ToHexString(SHA256.HashData(backup.Content)).ToLowerInvariant(), "RouterOS export SHA-256 mismatch.");
    Assert(fakeRouter.DeleteSeen, "Temporary RouterOS export file must be deleted.");
}
var rejectedHttp = false;
try
{
    using var http = new HttpClient(new FakeRouterOsHandler());
    await RouterOsBackupService.CreateExportAsync(http, new Uri("http://router.example/rest/"));
}
catch (InvalidOperationException) { rejectedHttp = true; }
Assert(rejectedHttp, "Backup service must reject non-HTTPS endpoints.");

Console.WriteLine("PASS: storage assessment, safe planner, Container payload hash and RouterOS export backup fixtures.");

sealed class FakeRouterOsHandler : HttpMessageHandler
{
    private int readCount;
    public bool DeleteSeen { get; private set; }

    protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
    {
        var path = request.RequestUri!.AbsolutePath;
        if (request.Method == HttpMethod.Post && path.EndsWith("/export", StringComparison.Ordinal))
            return new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent("[]") };
        if (request.Method == HttpMethod.Post && path.EndsWith("/file/read", StringComparison.Ordinal))
        {
            readCount++;
            var data = readCount == 1 ? "# test export\\n" : "";
            return new HttpResponseMessage(HttpStatusCode.OK)
            {
                Content = new StringContent(JsonSerializer.Serialize(new[] { new { data } }), Encoding.UTF8, "application/json")
            };
        }
        if (request.Method == HttpMethod.Delete && path.Contains("/file/", StringComparison.Ordinal))
        {
            DeleteSeen = true;
            return new HttpResponseMessage(HttpStatusCode.NoContent);
        }
        return new HttpResponseMessage(HttpStatusCode.NotFound);
    }
}
