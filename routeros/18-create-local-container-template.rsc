# DESCONTINUADO para o appliance com Container ernestonet importado de TAR local.
# Este arquivo documenta o fluxo remoto GHCR para novos appliances; nao execute neste E50UG.
# O container existente usa root-dir=usb1-part1/ernestonet/rootfs-v2.
# Nao cria container duplicado, nao faz pull e nao altera mounts/envs.
:local existing [/container find where name="ernestonet"]
:if ([:len $existing] = 0) do={ :error "Container local ernestonet nao encontrado; este template nao se aplica." }
:error "Fluxo de pull remoto desativado para este appliance. Configure mounts/envlist por procedimento validado para RouterOS 7.20.8 antes de iniciar."
