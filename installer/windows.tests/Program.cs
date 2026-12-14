using ErnestoNet.Setup;

static void Assert(bool condition, string message)
{
    if (!condition)
        throw new InvalidOperationException(message);
}

var requirements = new StorageRequirements(
    ExpandedPackageBytes: 100,
    PersistentDataBytes: 100,
    LogBudgetBytes: 50,
    TemporaryBytes: 25,
    UpdateStagingBytes: 100,
    RouterOsSafetyReserveBytes: 125);

var passingProbe = new StorageProbe(
    Profile: StorageProfileKind.External,
    TotalBytes: 10_000,
    FreeBytes: 1_000,
    FileSystem: "ext4",
    FileSystemSupported: true,
    ReadWriteProbePassed: true,
    PersistenceVerified: true,
    RebootPersistenceVerified: true,
    StabilityProbePassed: true,
    SequentialReadMBps: 120,
    SequentialWriteMBps: 110,
    Iops: 12_000);

var passing = StorageAssessment.Evaluate(passingProbe, requirements);
Assert(passing.Status == StorageAssessmentStatus.Pass, "Expected a fully measured profile to pass.");
Assert(passing.CanInstall, "CanInstall must be true only for PASS.");
Assert(passing.RequiredFreeBytes == 500, "Required free space calculation is incorrect.");

var insufficient = StorageAssessment.Evaluate(
    passingProbe with { FreeBytes = 499 },
    requirements);
Assert(insufficient.Status == StorageAssessmentStatus.Fail, "Insufficient free space must fail.");
Assert(!insufficient.CanInstall, "A failed profile must never be installable.");

var unknownReboot = StorageAssessment.Evaluate(
    passingProbe with { RebootPersistenceVerified = null },
    requirements);
Assert(unknownReboot.Status == StorageAssessmentStatus.Inconclusive, "Missing reboot evidence must be inconclusive.");
Assert(!unknownReboot.CanInstall, "An inconclusive profile must never be installable.");

var unsupportedFileSystem = StorageAssessment.Evaluate(
    passingProbe with { FileSystemSupported = false },
    requirements);
Assert(unsupportedFileSystem.Status == StorageAssessmentStatus.Fail, "Unsupported filesystem must fail.");

var belowConfiguredPerformance = StorageAssessment.Evaluate(
    passingProbe,
    requirements with { MinimumIops = 15_000 });
Assert(belowConfiguredPerformance.Status == StorageAssessmentStatus.Fail, "A configured performance minimum must be enforced.");

var missingConfiguredMetric = StorageAssessment.Evaluate(
    passingProbe with { SequentialWriteMBps = null },
    requirements with { MinimumSequentialWriteMBps = 100 });
Assert(missingConfiguredMetric.Status == StorageAssessmentStatus.Inconclusive, "A missing required benchmark must be inconclusive.");

Console.WriteLine("PASS: storage assessment pass/fail/inconclusive, capacity, reboot evidence, filesystem and configured performance thresholds.");
