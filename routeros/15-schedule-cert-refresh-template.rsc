# Agenda verificacao diaria do certificado ACME.
# Salve refresh-api-cert.rsc na NAND, por exemplo flash/hotspot-pix/.
# O script exporta os arquivos para usb1-part1/ernestonet/certs (volume ext4).
# Requer device-mode scheduler=yes. Nao agenda execucao se o script nao existir.

:local schedulerName "hotspot-pix-cert-refresh"
:local scriptPath "hotspot-pix/refresh-api-cert.rsc"
:if ([:len [/file find where name="flash"]] > 0) do={ :set scriptPath "flash/hotspot-pix/refresh-api-cert.rsc" }
:if ([:len [/file find where name=$scriptPath]] = 0) do={ :error ("Arquivo de refresh nao encontrado: " . $scriptPath) }
:if ([:len [/system scheduler find where name=$schedulerName]] > 0) do={ :error "Scheduler ja existe; revise antes de executar novamente." }
/system scheduler add name=$schedulerName start-time=startup interval=1d on-event=("/import file-name=" . $scriptPath) policy=read,write,policy,test,sensitive
:put "Scheduler diario criado; certificado e chave exportados para o volume ext4 somente quando o fingerprint mudar."
