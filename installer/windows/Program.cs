using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Drawing;
using System.Windows.Forms;

namespace ErnestoNet.Setup;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        ApplicationConfiguration.Initialize();
        Application.Run(new SetupForm());
    }
}

internal sealed class SetupForm : Form
{
    private readonly TextBox host = new() { PlaceholderText = "ex.: 192.168.88.1 ou roteador.exemplo.com", Width = 330 };
    private readonly TextBox username = new() { Text = "admin", Width = 150 };
    private readonly TextBox password = new() { UseSystemPasswordChar = true, Width = 150 };
    private readonly ComboBox storagePreference = new() { DropDownStyle = ComboBoxStyle.DropDownList, Width = 300 };
    private readonly Label storageNote = new() { AutoSize = true, MaximumSize = new Size(820, 0), ForeColor = Color.DimGray };
    private readonly Button diagnose = new() { Text = "Conectar e diagnosticar", AutoSize = true };
    private readonly Button saveReport = new() { Text = "Salvar relatório", AutoSize = true, Enabled = false };
    private readonly Button createBackup = new() { Text = "Exportar configuração (sem senhas)", AutoSize = true };
    private readonly Label status = new() { AutoSize = true, ForeColor = Color.DarkSlateGray, Text = "Aguardando conexão. Nenhuma alteração será feita no roteador." };
    private readonly TextBox output = new()
    {
        Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical,
        Dock = DockStyle.Fill, Font = new Font("Consolas", 9), WordWrap = true
    };

    public SetupForm()
    {
        Text = "ErnestoNet — Assistente de instalação";
        StartPosition = FormStartPosition.CenterScreen;
        MinimumSize = new Size(760, 560);
        Size = new Size(900, 680);
        BuildLayout();
        diagnose.Click += async (_, _) => await DiagnoseAsync();
        saveReport.Click += (_, _) => SaveReport();
        createBackup.Click += async (_, _) => await CreateBackupAsync();
    }

    private void BuildLayout()
    {
        var root = new TableLayoutPanel { Dock = DockStyle.Fill, Padding = new Padding(18), ColumnCount = 1, RowCount = 5 };
        root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        root.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        Controls.Add(root);

        var heading = new Label
        {
            Text = "ErnestoNet Setup\r\nDiagnóstico seguro do MikroTik",
            AutoSize = true, Font = new Font("Segoe UI", 18, FontStyle.Bold), Padding = new Padding(0, 0, 0, 12)
        };
        root.Controls.Add(heading, 0, 0);

        var fields = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, WrapContents = true };
        fields.Controls.Add(Field("Endereço HTTPS", host));
        fields.Controls.Add(Field("Usuário", username));
        fields.Controls.Add(Field("Senha", password));
        root.Controls.Add(fields, 0, 1);

        storagePreference.Items.AddRange(new object[]
        {
            "Automático — escolher após medir o roteador",
            "Somente armazenamento interno — sem USB",
            "Armazenamento externo — USB/SSD"
        });
        storagePreference.SelectedIndex = 0;
        storageNote.Text = "Preferência registrada apenas para planejamento. Esta prévia não instala nem altera o armazenamento.";
        var storagePanel = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, FlowDirection = FlowDirection.TopDown, WrapContents = false, Padding = new Padding(0, 8, 0, 4) };
        storagePanel.Controls.Add(Field("Preferência de armazenamento (não aplicada nesta prévia)", storagePreference));
        storagePanel.Controls.Add(storageNote);
        root.Controls.Add(storagePanel, 0, 2);

        var actions = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, Padding = new Padding(0, 12, 0, 12) };
        actions.Controls.Add(diagnose);
        actions.Controls.Add(saveReport);
        actions.Controls.Add(createBackup);
        actions.Controls.Add(status);
        root.Controls.Add(actions, 0, 3);
        root.Controls.Add(output, 0, 4);

        output.Text =
            "Bem-vindo ao ErnestoNet Setup.\r\n\r\n" +
            "Esta versão inicial executa somente diagnóstico de leitura pela API REST HTTPS do RouterOS.\r\n" +
            "Ela não altera configurações persistentes, não instala Container e não inicia pagamentos.\r\n" +\r\n            "A exportação opcional cria e remove um arquivo temporário de configuração sem senhas.\r\n" +
            "O produto terá perfis interno e externo; a escolha nesta prévia é somente informativa.\r\n\r\n" +
            "Use o nome DNS coberto por um certificado TLS confiável no roteador. " +
            "Certificados inválidos ou nomes divergentes serão rejeitados; a validação TLS nunca é desativada.";
    }

    private static Control Field(string label, Control control)
    {
        var panel = new FlowLayoutPanel { FlowDirection = FlowDirection.TopDown, AutoSize = true, WrapContents = false, Padding = new Padding(0, 0, 12, 0) };
        panel.Controls.Add(new Label { Text = label, AutoSize = true });
        panel.Controls.Add(control);
        return panel;
    }

    private async Task DiagnoseAsync()
    {
        var address = host.Text.Trim();
        var user = username.Text.Trim();
        var secret = password.Text;
        if (string.IsNullOrWhiteSpace(address) || string.IsNullOrWhiteSpace(user) || string.IsNullOrEmpty(secret))
        {
            MessageBox.Show(this, "Informe endereço, usuário e senha.", "Dados necessários", MessageBoxButtons.OK, MessageBoxIcon.Information);
            return;
        }

        if (address.Contains("://", StringComparison.Ordinal) || address.Contains('/') || address.Contains('@'))
        {
            MessageBox.Show(this, "Informe somente o nome DNS ou IP. O assistente usa HTTPS obrigatoriamente.", "Endereço inválido", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return;
        }

        diagnose.Enabled = false;
        status.Text = "Conectando com TLS validado…";
        output.Clear();
        try
        {
            var selectedStorage = storagePreference.SelectedItem?.ToString() ?? "Automático";
            var report = await Task.Run(() => RunReadOnlyAudit(address, user, secret));
            output.Text = "PREFERÊNCIA DE ARMAZENAMENTO (NÃO APLICADA): " + selectedStorage + Environment.NewLine + Environment.NewLine + report;
            saveReport.Enabled = true;
            status.Text = "Diagnóstico concluído — nenhuma configuração foi alterada.";
        }
        catch (Exception ex)
        {
            output.Text = "Não foi possível concluir o diagnóstico.\r\n\r\n" + SafeMessage(ex) +
                "\r\n\r\nVerifique se a API REST está habilitada sobre HTTPS, se o certificado é confiável " +
                "e se o usuário possui permissão de leitura. Não desative a validação TLS.";
            status.Text = "Conexão não validada.";
        }
        finally
        {
            password.Clear();
            diagnose.Enabled = true;
        }
    }


    private async Task CreateBackupAsync()
    {
        var address = host.Text.Trim();
        var user = username.Text.Trim();
        var secret = password.Text;
        if (string.IsNullOrWhiteSpace(address) || string.IsNullOrWhiteSpace(user) || string.IsNullOrEmpty(secret))
        {
            MessageBox.Show(this, "Informe endereço, usuário e senha. O usuário precisa de permissões REST de leitura, escrita, FTP e teste para exportar e ler o arquivo temporário.", "Dados necessários", MessageBoxButtons.OK, MessageBoxIcon.Information);
            return;
        }
        if (address.Contains("://", StringComparison.Ordinal) || address.Contains('/') || address.Contains('@'))
        {
            MessageBox.Show(this, "Informe somente o nome DNS ou IP. O assistente usa HTTPS obrigatoriamente.", "Endereço inválido", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return;
        }

        using var dialog = new SaveFileDialog
        {
            Title = "Salvar export de configuração do MikroTik",
            Filter = "Export RouterOS (*.rsc)|*.rsc",
            FileName = "ErnestoNet-router-export-" + DateTime.Now.ToString("yyyyMMdd-HHmm") + ".rsc",
            AddExtension = true,
            DefaultExt = "rsc"
        };
        if (dialog.ShowDialog(this) != DialogResult.OK) return;

        createBackup.Enabled = false;
        status.Text = "Gerando export de configuração não sensível…";
        try
        {
            var baseUri = new UriBuilder(Uri.UriSchemeHttps, address, 443, "rest/").Uri;
            using var handler = new HttpClientHandler();
            using var client = new HttpClient(handler) { Timeout = TimeSpan.FromSeconds(45) };
            var token = Convert.ToBase64String(Encoding.UTF8.GetBytes(user + ":" + secret));
            client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Basic", token);
            var backup = await RouterOsBackupService.CreateExportAsync(client, baseUri);
            backup.SaveTo(dialog.FileName);
            output.AppendText(Environment.NewLine + Environment.NewLine +
                "EXPORT DE CONFIGURAÇÃO SALVO: " + Path.GetFileName(dialog.FileName) + Environment.NewLine +
                "SHA-256: " + backup.Sha256 + Environment.NewLine +
                "Atenção: este arquivo .rsc não é backup binário e não contém senhas/chaves privadas.");
            status.Text = "Export salvo e arquivo temporário removido do roteador.";
        }
        catch (Exception ex)
        {
            status.Text = "Falha ao exportar configuração.";
            MessageBox.Show(this, SafeMessage(ex) + Environment.NewLine +
                "Se o arquivo temporário não pôde ser removido, confira a pasta Files do MikroTik e remova somente o arquivo ernestonet-export-*.rsc correspondente a esta tentativa.",
                "Falha no export", MessageBoxButtons.OK, MessageBoxIcon.Warning);
        }
        finally
        {
            password.Clear();
            createBackup.Enabled = true;
        }
    }

    private void SaveReport()
    {
        if (string.IsNullOrWhiteSpace(output.Text)) return;
        using var dialog = new SaveFileDialog
        {
            Title = "Salvar relatório de diagnóstico",
            Filter = "Relatório de texto (*.txt)|*.txt",
            FileName = "ErnestoNet-diagnostico-" + DateTime.Now.ToString("yyyyMMdd-HHmm") + ".txt",
            AddExtension = true,
            DefaultExt = "txt"
        };
        if (dialog.ShowDialog(this) != DialogResult.OK) return;
        try
        {
            // The report contains only allow-listed inventory fields and status codes, never credentials.
            File.WriteAllText(dialog.FileName, output.Text, new UTF8Encoding(false));
            status.Text = "Relatório salvo no computador.";
        }
        catch (IOException)
        {
            MessageBox.Show(this, "Não foi possível salvar o relatório neste local.", "Falha ao salvar", MessageBoxButtons.OK, MessageBoxIcon.Warning);
        }
        catch (UnauthorizedAccessException)
        {
            MessageBox.Show(this, "Sem permissão para salvar neste local.", "Acesso negado", MessageBoxButtons.OK, MessageBoxIcon.Warning);
        }
    }
    private static string RunReadOnlyAudit(string address, string user, string secret)
    {
        var baseUri = new UriBuilder(Uri.UriSchemeHttps, address, 443, "rest/").Uri;
        using var handler = new HttpClientHandler(); // Default certificate and hostname validation remain enabled.
        using var client = new HttpClient(handler) { BaseAddress = baseUri, Timeout = TimeSpan.FromSeconds(12) };
        var token = Convert.ToBase64String(Encoding.UTF8.GetBytes(user + ":" + secret));
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Basic", token);
        client.DefaultRequestHeaders.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));

        var checks = new (string Path, string Label)[]
        {
            ("system/identity", "Identidade"),
            ("system/resource", "Recursos e versão"),
            ("system/routerboard", "Placa / hardware"),
            ("system/package", "Pacotes instalados"),
            ("system/device-mode", "Modo do dispositivo"),
            ("system/clock", "Relógio do roteador"),
            ("system/ntp/client", "Sincronização NTP"),
            ("disk", "Discos e armazenamento"),
            ("container/config", "Configuração global de Container"),
            ("container", "Containers"),
            ("interface", "Interfaces"),
            ("interface/bridge", "Bridges"),
            ("interface/bridge/port", "Portas das bridges"),
            ("ip/address", "Endereços IP"),
            ("ip/route", "Rotas"),
            ("ip/dhcp-client", "Clientes DHCP"),
            ("ip/dhcp-server", "Servidores DHCP"),
            ("ip/dhcp-server/network", "Redes DHCP"),
            ("ip/dns", "Configuração DNS"),
            ("ip/firewall/nat", "Regras NAT"),
            ("ip/firewall/filter", "Firewall"),
            ("ip/hotspot", "HotSpot"),
            ("ip/hotspot/profile", "Perfis HotSpot"),
            ("certificate", "Certificados (metadados)"),
            ("interface/wireguard", "Interfaces WireGuard"),
            ("interface/wireguard/peers", "Peers WireGuard"),
            ("ip/cloud", "IP Cloud"),
            ("ip/service", "Serviços de gerenciamento")
        };

        var sb = new StringBuilder();
        sb.AppendLine("ERNESTONET — RELATÓRIO DE DIAGNÓSTICO");
        sb.AppendLine("Modo: somente leitura | Transporte: REST sobre HTTPS com validação TLS");
        sb.AppendLine("Data local: " + DateTimeOffset.Now.ToString("yyyy-MM-dd HH:mm:ss zzz"));
        sb.AppendLine("Destino: " + address);
        sb.AppendLine(new string('-', 68));

        foreach (var check in checks)
        {
            try
            {
                using var response = client.GetAsync(check.Path).GetAwaiter().GetResult();
                var body = response.Content.ReadAsStringAsync().GetAwaiter().GetResult();
                if (!response.IsSuccessStatusCode)
                {
                    sb.AppendLine($"[INDISPONÍVEL] {check.Label}: HTTP {(int)response.StatusCode}");
                    continue;
                }

                var summary = Summarize(body);
                sb.AppendLine($"[OK] {check.Label}: {summary}");
            }
            catch (TaskCanceledException)
            {
                sb.AppendLine($"[TIMEOUT] {check.Label}");
            }
            catch (HttpRequestException)
            {
                sb.AppendLine($"[FALHA] {check.Label}: endpoint indisponível ou acesso negado");
            }
            catch (JsonException)
            {
                sb.AppendLine($"[AVISO] {check.Label}: resposta não reconhecida como JSON");
            }
        }

        sb.AppendLine(new string('-', 68));
        sb.AppendLine("RESULTADO DO PRÉ-DIAGNÓSTICO");
        sb.AppendLine("O inventário acima é somente leitura; endpoints indisponíveis devem ser avaliados conforme a versão e os recursos instalados.");
        sb.AppendLine("DECISÃO: instalação de produção BLOQUEADA nesta versão.");
        sb.AppendLine("Motivo: runtime local sem dependência obrigatória de USB ainda não foi aprovado e homologado no E50UG.");
        sb.AppendLine("Nenhuma configuração foi criada, removida ou modificada. Nenhum comando foi enviado ao roteador.");
        sb.AppendLine("Este relatório prepara a avaliação física; não autoriza instalar Container na NAND nem usar USB como runtime.");
        sb.AppendLine("Próxima etapa: avaliar os dados reais de armazenamento, topologia, serviços e runtime e resolver a arquitetura USB-opcional.");
        return sb.ToString();
    }

    private static string Summarize(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var root = doc.RootElement;
        if (root.ValueKind == JsonValueKind.Array)
        {
            var items = root.EnumerateArray().Take(8).Select(SummarizeObject).Where(x => x.Length > 0).ToArray();
            var suffix = root.GetArrayLength() > 8 ? "; …" : "";
            return $"{root.GetArrayLength()} registro(s)" + (items.Length == 0 ? "" : ": " + string.Join(" | ", items) + suffix);
        }

        if (root.ValueKind == JsonValueKind.Object)
            return SummarizeObject(root);

        return root.ValueKind.ToString();
    }

    private static string SummarizeObject(JsonElement element)
    {
        if (element.ValueKind != JsonValueKind.Object) return "";
        // Strict allow-list: never display env values, passwords, tokens, certificate material or arbitrary API fields.
        var parts = new List<string>();
        foreach (var key in new[] { "name", "version", "board-name", "architecture-name", "uptime", "total-memory", "free-memory", "type", "file-system", "free", "total", "address", "interface", "status", "root-dir", "mount-point", "disabled", "running", "gateway", "dst-address", "network", "servers", "dynamic-servers", "allow-remote-requests", "chain", "action", "protocol", "src-address", "dst-port", "in-interface", "out-interface", "trusted", "expired", "common-name", "listen-port", "use-peer-dns", "mode" })
            if (element.TryGetProperty(key, out var value) && value.ValueKind is JsonValueKind.String or JsonValueKind.Number or JsonValueKind.True or JsonValueKind.False)
                parts.Add(key + "=" + value.ToString());
        return string.Join(", ", parts);
    }

    private static string SafeMessage(Exception ex)
    {
        // Do not expose request headers, credentials, or raw response bodies in the UI.
        return ex switch
        {
            HttpRequestException => "Falha de rede/TLS ou autenticação. Detalhes sensíveis foram omitidos.",
            UriFormatException => "Endereço do roteador inválido.",
            _ => "Erro inesperado durante a comunicação. Detalhes sensíveis foram omitidos."
        };
    }
}
