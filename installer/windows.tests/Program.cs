using ErnestoNet.Setup;

static void Assert(bool condition, string message)
{
    if (!condition) throw new InvalidOperationException(message);
}

// Storage evaluator regression tests.
var storageRequirements = new StorageRequirements(100, 100, 50, 25, 100, 125);
var passingProbe = new StorageProbe(StorageProfileKind.External, 10_000, 1_000, "ext4",
    true, true, true, true, true, 120, 110, 12_000);
var passing = StorageAssessment.Evaluate(passingProbe, storageRequirements);
Assert(passing.Status == StorageAssessmentStatus.Pass && passing.CanInstall, "Expected storage PASS.");
Assert(passing.RequiredFreeBytes == 500, "Storage requirement sum incorrect.");
Assert(StorageAssessment.Evaluate(passingProbe with { FreeBytes = 499 }, storageRequirements).Status == StorageAssessmentStatus.Fail, "Insufficient storage must fail.");
Assert(StorageAssessment.Evaluate(passingProbe with { RebootPersistenceVerified = null }, storageRequirements).Status == StorageAssessmentStatus.Inconclusive, "Missing reboot evidence must be inconclusive.");
Assert(StorageAssessment.Evaluate(passingProbe with { FileSystemSupported = false }, storageRequirements).Status == StorageAssessmentStatus.Fail, "Unsupported filesystem must fail.");
Assert(StorageAssessment.Evaluate(passingProbe, storageRequirements with { MinimumIops = 15_000 }).Status == StorageAssessmentStatus.Fail, "Low IOPS must fail.");
Assert(StorageAssessment.Evaluate(passingProbe with { SequentialWriteMBps = null }, storageRequirements with { MinimumSequentialWriteMBps = 100 }).Status == StorageAssessmentStatus.Inconclusive, "Missing required metric must be inconclusive.");

// Side-effect-free installation planner tests.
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
Assert(plan.Items[0].Action == PlannedAction.Reuse, "Matching resource must be reused.");
Assert(plan.Items[1].Action == PlannedAction.Create, "Missing resource should be planned for creation.");
Assert(plan.CanApply, "Qualified inventory should produce an applicable plan.");

var conflict = InstallationPlanner.Build(inventory with
{
    Resources = new[] { new RouterResource("address", "ernestonet-gateway",
        new Dictionary<string, string> { ["address"] = "10.0.0.1/24" }) }
}, requirements);
Assert(!conflict.CanApply && conflict.Items[0].Action == PlannedAction.Preserve, "Conflicting resource must be preserved and block.");

Assert(!InstallationPlanner.Build(inventory with { BackupVerified = false }, requirements).CanApply, "Backup gate failed.");
Assert(!InstallationPlanner.Build(inventory with { ContainerHealthy = false }, requirements).CanApply, "Unhealthy Container must block, not recreate.");
Assert(!InstallationPlanner.Build(inventory with { Architecture = "arm64" }, requirements).CanApply, "Wrong architecture must block.");

Console.WriteLine("PASS: storage assessment and installation planner safety tests.");
