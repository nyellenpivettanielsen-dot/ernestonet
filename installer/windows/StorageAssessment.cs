namespace ErnestoNet.Setup;

public enum StorageProfileKind
{
    Internal,
    External
}

public enum StorageAssessmentStatus
{
    Pass,
    Fail,
    Inconclusive
}

public sealed record StorageRequirements(
    long ExpandedPackageBytes,
    long PersistentDataBytes,
    long LogBudgetBytes,
    long TemporaryBytes,
    long UpdateStagingBytes,
    long RouterOsSafetyReserveBytes,
    double? MinimumSequentialReadMBps = null,
    double? MinimumSequentialWriteMBps = null,
    int? MinimumIops = null)
{
    public long RequiredFreeBytes => checked(
        ExpandedPackageBytes +
        PersistentDataBytes +
        LogBudgetBytes +
        TemporaryBytes +
        UpdateStagingBytes +
        RouterOsSafetyReserveBytes);
}

public sealed record StorageProbe(
    StorageProfileKind Profile,
    long TotalBytes,
    long FreeBytes,
    string FileSystem,
    bool? FileSystemSupported,
    bool? ReadWriteProbePassed,
    bool? PersistenceVerified,
    bool? RebootPersistenceVerified,
    bool? StabilityProbePassed,
    double? SequentialReadMBps = null,
    double? SequentialWriteMBps = null,
    int? Iops = null);

public sealed record StorageAssessmentResult(
    StorageAssessmentStatus Status,
    long RequiredFreeBytes,
    long MeasuredFreeBytes,
    IReadOnlyList<string> Findings)
{
    // Installation is permitted only when every required measurement is present and passes.
    public bool CanInstall => Status == StorageAssessmentStatus.Pass;
}

public static class StorageAssessment
{
    public static StorageAssessmentResult Evaluate(
        StorageProbe probe,
        StorageRequirements requirements)
    {
        ArgumentNullException.ThrowIfNull(probe);
        ArgumentNullException.ThrowIfNull(requirements);

        var findings = new List<string>();
        var failed = false;
        var inconclusive = false;

        if (requirements.ExpandedPackageBytes < 0 ||
            requirements.PersistentDataBytes < 0 ||
            requirements.LogBudgetBytes < 0 ||
            requirements.TemporaryBytes < 0 ||
            requirements.UpdateStagingBytes < 0 ||
            requirements.RouterOsSafetyReserveBytes < 0)
        {
            findings.Add("Requisitos de espaço inválidos: valores negativos não são aceitos.");
            failed = true;
        }

        if ((requirements.MinimumSequentialReadMBps ?? 0) < 0 ||
            (requirements.MinimumSequentialWriteMBps ?? 0) < 0 ||
            (requirements.MinimumIops ?? 0) < 0)
        {
            findings.Add("Limites mínimos de desempenho inválidos: valores negativos não são aceitos.");
            failed = true;
        }

        if (!Enum.IsDefined(probe.Profile))
        {
            findings.Add("Perfil de armazenamento desconhecido.");
            failed = true;
        }

        if (string.IsNullOrWhiteSpace(probe.FileSystem))
        {
            findings.Add("Identificação do filesystem ausente.");
            inconclusive = true;
        }

        long requiredBytes;
        try
        {
            requiredBytes = requirements.RequiredFreeBytes;
        }
        catch (OverflowException)
        {
            requiredBytes = long.MaxValue;
            findings.Add("A soma dos requisitos de armazenamento excedeu o limite numérico.");
            failed = true;
        }

        if (probe.TotalBytes <= 0 || probe.FreeBytes < 0 || probe.FreeBytes > probe.TotalBytes)
        {
            findings.Add("Medição de capacidade ausente ou inconsistente.");
            inconclusive = true;
        }
        else if (probe.FreeBytes < requiredBytes)
        {
            findings.Add($"Espaço insuficiente: requer {requiredBytes} bytes livres, medidos {probe.FreeBytes} bytes.");
            failed = true;
        }
        else
        {
            findings.Add($"Espaço suficiente: {probe.FreeBytes} bytes livres para {requiredBytes} bytes requeridos.");
        }

        Check(probe.FileSystemSupported, "Filesystem não suportado ou ainda não validado.", findings, ref failed, ref inconclusive);
        Check(probe.ReadWriteProbePassed, "Teste controlado de leitura/escrita não aprovado ou não executado.", findings, ref failed, ref inconclusive);
        Check(probe.PersistenceVerified, "Persistência após gravação não comprovada.", findings, ref failed, ref inconclusive);
        Check(probe.RebootPersistenceVerified, "Persistência após reinicialização não comprovada.", findings, ref failed, ref inconclusive);
        Check(probe.StabilityProbePassed, "Estabilidade durante a janela de teste não comprovada.", findings, ref failed, ref inconclusive);

        CheckMetric(probe.SequentialReadMBps, requirements.MinimumSequentialReadMBps, "Leitura sequencial", "MB/s", findings, ref failed, ref inconclusive);
        CheckMetric(probe.SequentialWriteMBps, requirements.MinimumSequentialWriteMBps, "Gravação sequencial", "MB/s", findings, ref failed, ref inconclusive);
        CheckMetric(probe.Iops, requirements.MinimumIops, "IOPS", "IOPS", findings, ref failed, ref inconclusive);

        var status = failed
            ? StorageAssessmentStatus.Fail
            : inconclusive
                ? StorageAssessmentStatus.Inconclusive
                : StorageAssessmentStatus.Pass;

        findings.Add(status switch
        {
            StorageAssessmentStatus.Pass => "Perfil aprovado somente para os requisitos e medições informados.",
            StorageAssessmentStatus.Fail => "Perfil reprovado. Não instalar nem formatar a unidade.",
            _ => "Resultado inconclusivo. Obter as medições ausentes antes de permitir instalação."
        });

        return new StorageAssessmentResult(status, requiredBytes, probe.FreeBytes, findings);
    }

    private static void Check(
        bool? value,
        string description,
        List<string> findings,
        ref bool failed,
        ref bool inconclusive)
    {
        if (value == true)
            findings.Add(description.Replace("não suportado ou ainda não validado.", "validado.")
                .Replace("não aprovado ou não executado.", "aprovado.")
                .Replace("não comprovada.", "comprovada.")
                .Replace("não comprovado.", "comprovado."));
        else if (value == false)
        {
            findings.Add(description);
            failed = true;
        }
        else
        {
            findings.Add(description);
            inconclusive = true;
        }
    }

    private static void CheckMetric(
        double? measured,
        double? minimum,
        string name,
        string unit,
        List<string> findings,
        ref bool failed,
        ref bool inconclusive)
    {
        if (minimum is null)
            return;

        if (measured is null || double.IsNaN(measured.Value) || double.IsInfinity(measured.Value))
        {
            findings.Add($"{name}: medição ausente; mínimo configurado de {minimum.Value} {unit}.");
            inconclusive = true;
        }
        else if (measured.Value < minimum.Value)
        {
            findings.Add($"{name}: {measured.Value} {unit}, abaixo do mínimo configurado de {minimum.Value} {unit}.");
            failed = true;
        }
        else
        {
            findings.Add($"{name}: {measured.Value} {unit}, mínimo configurado atendido.");
        }
    }

    private static void CheckMetric(
        int? measured,
        int? minimum,
        string name,
        string unit,
        List<string> findings,
        ref bool failed,
        ref bool inconclusive)
    {
        if (minimum is null)
            return;

        if (measured is null)
        {
            findings.Add($"{name}: medição ausente; mínimo configurado de {minimum.Value} {unit}.");
            inconclusive = true;
        }
        else if (measured.Value < minimum.Value)
        {
            findings.Add($"{name}: {measured.Value} {unit}, abaixo do mínimo configurado de {minimum.Value} {unit}.");
            failed = true;
        }
        else
        {
            findings.Add($"{name}: {measured.Value} {unit}, mínimo configurado atendido.");
        }
    }
}
