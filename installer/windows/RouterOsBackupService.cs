using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace ErnestoNet.Setup;

public sealed record RouterOsExportBackup(byte[] Content, string Sha256, string RouterFileName)
{
    public string SaveTo(string destinationPath)
    {
        ArgumentException.ThrowIfNullOrWhiteSpace(destinationPath);
        File.WriteAllBytes(destinationPath, Content);
        return destinationPath;
    }
}

/// <summary>
/// Creates a temporary, non-sensitive RouterOS text export and retrieves it in
/// bounded chunks over the already TLS-validated REST client. This is not a
/// binary backup and does not include passwords/private keys.
/// </summary>
public static class RouterOsBackupService
{
    private const int ChunkSize = 32 * 1024;
    private const int MaximumBackupBytes = 10 * 1024 * 1024;

    public static async Task<RouterOsExportBackup> CreateExportAsync(
        HttpClient client,
        Uri restBaseUri,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(client);
        ArgumentNullException.ThrowIfNull(restBaseUri);
        if (restBaseUri.Scheme != Uri.UriSchemeHttps)
            throw new InvalidOperationException("Backup exige HTTPS validado.");
        if (!restBaseUri.AbsoluteUri.EndsWith("/rest/", StringComparison.OrdinalIgnoreCase))
            throw new ArgumentException("A URL REST deve terminar em /rest/.", nameof(restBaseUri));

        var routerFileName = "ernestonet-export-" + Guid.NewGuid().ToString("N") + ".rsc";
        Exception? operationError = null;
        try
        {
            using (var exportRequest = JsonRequest(HttpMethod.Post, new Uri(restBaseUri, "export"),
                       new Dictionary<string, string> { ["file"] = routerFileName[..^4] }))
            using (var exportResponse = await client.SendAsync(exportRequest, cancellationToken))
            {
                await EnsureSuccess(exportResponse, "Não foi possível gerar o export de configuração.");
            }

            using var collected = new MemoryStream();
            var offset = 0;
            while (true)
            {
                using var readRequest = JsonRequest(HttpMethod.Post, new Uri(restBaseUri, "file/read"),
                    new Dictionary<string, string>
                    {
                        ["file"] = routerFileName,
                        ["chunk-size"] = ChunkSize.ToString(System.Globalization.CultureInfo.InvariantCulture),
                        ["offset"] = offset.ToString(System.Globalization.CultureInfo.InvariantCulture)
                    });
                using var readResponse = await client.SendAsync(readRequest, cancellationToken);
                await EnsureSuccess(readResponse, "Não foi possível ler o export temporário do roteador.");
                var json = await readResponse.Content.ReadAsStringAsync(cancellationToken);
                var chunk = ReadDataChunk(json);
                if (chunk.Length == 0) break;

                var bytes = Encoding.UTF8.GetBytes(chunk);
                if (collected.Length + bytes.Length > MaximumBackupBytes)
                    throw new InvalidDataException("Export excedeu o limite de segurança de 10 MiB.");
                await collected.WriteAsync(bytes, cancellationToken);
                offset = checked(offset + bytes.Length);
                if (bytes.Length < ChunkSize) continue; // Request once more to verify the end-of-file.
            }

            if (collected.Length == 0)
                throw new InvalidDataException("O export retornou vazio; backup não pode ser considerado válido.");

            var content = collected.ToArray();
            var sha256 = Convert.ToHexString(SHA256.HashData(content)).ToLowerInvariant();
            return new RouterOsExportBackup(content, sha256, routerFileName);
        }
        catch (Exception ex)
        {
            operationError = ex;
            throw;
        }
        finally
        {
            try
            {
                using var deleteRequest = new HttpRequestMessage(HttpMethod.Delete,
                    new Uri(restBaseUri, "file/" + Uri.EscapeDataString(routerFileName)));
                using var deleteResponse = await client.SendAsync(deleteRequest, cancellationToken);
                if (deleteResponse.StatusCode != HttpStatusCode.NoContent && !deleteResponse.IsSuccessStatusCode)
                    throw new InvalidOperationException("O arquivo temporário do export permaneceu no MikroTik; remova-o manualmente após conferir o nome: " + routerFileName);
            }
            catch when (operationError is not null)
            {
                // Preserve the original failure; the UI/log should still be able to report the primary cause.
            }
        }
    }

    private static HttpRequestMessage JsonRequest(HttpMethod method, Uri uri, object body)
    {
        var request = new HttpRequestMessage(method, uri);
        request.Content = new StringContent(JsonSerializer.Serialize(body), Encoding.UTF8, "application/json");
        return request;
    }

    private static async Task EnsureSuccess(HttpResponseMessage response, string message)
    {
        if (response.IsSuccessStatusCode) return;
        var status = (int)response.StatusCode;
        throw new HttpRequestException(message + " HTTP " + status.ToString(System.Globalization.CultureInfo.InvariantCulture) + ".", null, response.StatusCode);
    }

    private static string ReadDataChunk(string json)
    {
        using var document = JsonDocument.Parse(json);
        var root = document.RootElement;
        JsonElement record;
        if (root.ValueKind == JsonValueKind.Array)
        {
            if (root.GetArrayLength() == 0) return "";
            record = root[0];
        }
        else if (root.ValueKind == JsonValueKind.Object)
        {
            record = root;
        }
        else
        {
            throw new InvalidDataException("Resposta inesperada do endpoint file/read.");
        }

        if (!record.TryGetProperty("data", out var data) || data.ValueKind != JsonValueKind.String)
            throw new InvalidDataException("Resposta file/read sem campo data.");
        return data.GetString() ?? "";
    }
}
