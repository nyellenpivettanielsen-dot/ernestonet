# Agenda verificacao diaria do certificado publico.
# O arquivo precisa estar salvo em usb1-part1/ernestonet/refresh-api-cert.rsc.
# Requer scheduler=yes no device-mode.

:local schedulerName "ernestonet-cert-refresh"
:local scriptPath "usb1-part1/ernestonet/refresh-api-cert.rsc"
:if ([:len [/file find where name=$scriptPath]] = 0) do={ :error ("Script de renovacao ausente: " . $scriptPath) }
:if ([:len [/system scheduler find where name=$schedulerName]] > 0) do={ :error "Scheduler ja existe; revise antes de repetir." }
/system scheduler add name=$schedulerName start-time=startup interval=1d on-event=("/import file-name=" . $scriptPath) policy=read,write,policy,test,sensitive
:put "Scheduler diario criado; o certificado so causa restart se o fingerprint mudar."
