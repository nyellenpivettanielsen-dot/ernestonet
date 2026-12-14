using System.Reflection;
using System.Security.Cryptography;
using System.Text.Json;

namespace ErnestoNet.Setup;

public sealed record ContainerPayloadManifest(
    string Version,
    string Platform,
    string ArchiveFile,
    string Sha256,
    string SourceCommit);

/// <summary>
/// Verifies and stages the ARMv5 Docker archive embedded in the Setup executable.
/// It does not contact or modify a MikroTik.
/// </summary>
public static class ContainerBundle
{
    private const string ArchiveResource = "ErnestoNet.Setup.Payload.ernestonet-container-armv5.tar";
    private const string ManifestResource = "ErnestoNet.Setup.Payload.ernestonet-container.json";

    public static ContainerPayloadManifest ReadManifest(Assembly? assembly = null)
    {
        assembly ??= Assembly.GetExecutingAssembly();
        using var stream = assembly.GetManifestResourceStream(ManifestResource)
            ?? throw new InvalidOperationException("O manifesto do Container não está incluído neste instalador.");
        return JsonSerializer.Deserialize<ContainerPayloadManifest>(stream)
            ?? throw new InvalidDataException("Manifesto do Container inválido.");
    }

    public static string VerifyAndStage(string destinationDirectory, Assembly? assembly = null)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(destinationDirectory);
        assembly ??= Assembly.GetExecutingAssembly();
        var manifest = ReadManifest(assembly);

        if (!string.Equals(manifest.Platform, "linux/arm/v5", StringComparison.Ordinal))
            throw new InvalidDataException("A arquitetura do Container não corresponde ao E50UG ARMv5.");
        if (!string.Equals(manifest.ArchiveFile, "ernestonet-container-armv5.tar", StringComparison.Ordinal))
            throw new InvalidDataException("Nome de pacote inesperado no manifesto.");
        if (manifest.Sha256.Length != 64 || !manifest.Sha256.All(Uri.IsHexDigit))
            throw new InvalidDataException("SHA-256 ausente ou inválido.");

        Directory.CreateDirectory(destinationDirectory);
        var destination = Path.Combine(destinationDirectory, manifest.ArchiveFile);
        var temporary = destination + ".partial-" + Guid.NewGuid().ToString("N");

        try
        {
            using var source = assembly.GetManifestResourceStream(ArchiveResource)
                ?? throw new InvalidOperationException("A imagem Container ARMv5 não está incluída neste instalador.");
            using (var output = new FileStream(temporary, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                source.CopyTo(output);

            using var verify = File.OpenRead(temporary);
            var actual = Convert.ToHexString(SHA256.HashData(verify)).ToLowerInvariant();
            if (!CryptographicOperations.FixedTimeEquals(
                    Convert.FromHexString(actual), Convert.FromHexString(manifest.Sha256)))
                throw new InvalidDataException("SHA-256 da imagem Container não corresponde ao manifesto.");

            File.Move(temporary, destination, overwrite: true);
            return destination;
        }
        finally
        {
            if (File.Exists(temporary))
                File.Delete(temporary);
        }
    }
}
