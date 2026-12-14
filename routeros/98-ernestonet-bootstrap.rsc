# ErnestoNet — bootstrap de instalacao em uma unica importacao.
# Execute em RouterOS 7.20.x com acesso de administrador e internet funcional.
# Baixa o instalador da branch de integracao; nao altera WAN, firewall, HotSpot,
# certificados, Container ou armazenamento.

:local rawBase "https://raw.githubusercontent.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/feat/resumable-install-orchestrator/routeros"
:local installerName "ernestonet-installer-v1.rsc"
:local installerUrl ($rawBase . "/99-ernestonet-installer.rsc")

:put "ErnestoNet — baixando instalador..."
:do {
    /tool fetch url=$installerUrl dst-path=$installerName check-certificate=yes
} on-error={
    :error "Falha ao baixar. Verifique internet, DNS, data/hora e CA HTTPS. Nenhuma configuracao foi alterada."
}
:if ([:len [/file find where name=$installerName]] = 0) do={ :error "Instalador nao encontrado apos download." }
:put "Download concluido. Iniciando verificacao..."
/import file-name=$installerName
