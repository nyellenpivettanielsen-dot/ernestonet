namespace ErnestoNet.Setup;

public enum PlannedAction
{
    Create,
    Reuse,
    Adjust,
    Preserve,
    Block
}

public sealed record RouterResource(
    string Kind,
    string Name,
    IReadOnlyDictionary<string, string> Properties);

public sealed record RequiredResource(
    string Kind,
    string Name,
    IReadOnlyDictionary<string, string> RequiredProperties,
    bool MayAdjust,
    bool IsDestructive = false);

public sealed record PlanItem(
    PlannedAction Action,
    string Kind,
    string Name,
    string Explanation);

public sealed record RouterInventory(
    string BoardName,
    string Architecture,
    string RouterOsVersion,
    IReadOnlyList<RouterResource> Resources,
    bool BackupVerified,
    bool StorageApproved,
    bool TlsValidated,
    bool ContainerHealthy);

public sealed record InstallationPlan(
    IReadOnlyList<PlanItem> Items,
    bool CanApply,
    IReadOnlyList<string> Blockers);

/// <summary>
/// Pure, side-effect-free planner. It never sends RouterOS commands.
/// Existing resources are reused only when every required property matches.
/// Unknown or conflicting resources are blocked rather than overwritten.
/// </summary>
public static class InstallationPlanner
{
    public static InstallationPlan Build(
        RouterInventory inventory,
        IReadOnlyList<RequiredResource> requirements)
    {
        ArgumentNullException.ThrowIfNull(inventory);
        ArgumentNullException.ThrowIfNull(requirements);

        var items = new List<PlanItem>();
        var blockers = new List<string>();

        if (!string.Equals(inventory.BoardName, "hEX Refresh", StringComparison.OrdinalIgnoreCase) &&
            !string.Equals(inventory.BoardName, "E50UG", StringComparison.OrdinalIgnoreCase))
            blockers.Add("Modelo fora da matriz homologada: " + inventory.BoardName);

        if (!string.Equals(inventory.Architecture, "arm", StringComparison.OrdinalIgnoreCase))
            blockers.Add("Arquitetura incompatível com o pacote ARMv5: " + inventory.Architecture);

        if (string.IsNullOrWhiteSpace(inventory.RouterOsVersion))
            blockers.Add("Versão RouterOS não identificada.");

        if (!inventory.TlsValidated)
            blockers.Add("Canal HTTPS/TLS não validado.");

        if (!inventory.BackupVerified)
            blockers.Add("Backup independente ainda não foi verificado.");

        if (!inventory.StorageApproved)
            blockers.Add("Nenhum perfil de armazenamento foi aprovado por medições.");

        if (!inventory.ContainerHealthy)
            blockers.Add("Container existente não passou no health check. O instalador não irá recriá-lo.");

        foreach (var required in requirements)
        {
            var matches = inventory.Resources
                .Where(x => string.Equals(x.Kind, required.Kind, StringComparison.OrdinalIgnoreCase) &&
                            string.Equals(x.Name, required.Name, StringComparison.OrdinalIgnoreCase))
                .ToArray();

            if (matches.Length == 0)
            {
                if (required.IsDestructive)
                {
                    items.Add(new(PlannedAction.Block, required.Kind, required.Name,
                        "Recurso exige operação destrutiva; bloqueado para revisão manual."));
                    blockers.Add(required.Kind + "/" + required.Name + " exige operação destrutiva.");
                }
                else
                {
                    items.Add(new(PlannedAction.Create, required.Kind, required.Name,
                        "Recurso ausente; pode ser criado após aprovação do plano."));
                }
                continue;
            }

            if (matches.Length > 1)
            {
                items.Add(new(PlannedAction.Block, required.Kind, required.Name,
                    "Mais de um recurso com a mesma identidade; não é seguro escolher automaticamente."));
                blockers.Add("Identidade duplicada: " + required.Kind + "/" + required.Name);
                continue;
            }

            var existing = matches[0];
            var differences = required.RequiredProperties
                .Where(pair => !existing.Properties.TryGetValue(pair.Key, out var value) ||
                               !string.Equals(value, pair.Value, StringComparison.Ordinal))
                .Select(pair => pair.Key)
                .ToArray();

            if (differences.Length == 0)
            {
                items.Add(new(PlannedAction.Reuse, required.Kind, required.Name,
                    "Recurso existente corresponde aos requisitos e será preservado."));
            }
            else if (required.MayAdjust && !required.IsDestructive)
            {
                items.Add(new(PlannedAction.Adjust, required.Kind, required.Name,
                    "Diferenças detectadas em: " + string.Join(", ", differences) +
                    ". Ajuste exige backup, confirmação e validação posterior."));
                blockers.Add("Ajuste pendente de confirmação: " + required.Kind + "/" + required.Name);
            }
            else
            {
                items.Add(new(PlannedAction.Preserve, required.Kind, required.Name,
                    "Divergência detectada em: " + string.Join(", ", differences) +
                    ". Recurso será preservado sem alteração automática."));
                blockers.Add("Conflito preservado: " + required.Kind + "/" + required.Name);
            }
        }

        // Container is always treated as an existing asset in this product's current
        // E50UG workflow. It must never be recreated by the generic resource planner.
        if (requirements.Any(x => x.Kind.Equals("container", StringComparison.OrdinalIgnoreCase) &&
                                  x.Name.Equals("ernestonet", StringComparison.OrdinalIgnoreCase) &&
                                  !inventory.Resources.Any(r => r.Kind.Equals("container", StringComparison.OrdinalIgnoreCase) &&
                                                                r.Name.Equals("ernestonet", StringComparison.OrdinalIgnoreCase))))
        {
            blockers.Add("Container ernestonet ausente: esta instalação preserva e reutiliza o Container existente; não o cria.");
        }

        return new InstallationPlan(items, blockers.Count == 0, blockers);
    }
}
