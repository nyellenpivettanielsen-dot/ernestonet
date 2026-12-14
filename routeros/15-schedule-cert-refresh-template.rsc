# Agenda exportacao diaria do certificado quando o IP Cloud/ACME renovar.
# Requer device-mode scheduler=yes e o script salvo no volume externo conforme template 14.

:local schedulerName "hotspot-pix-cert-refresh"
:local mountPoint "usb1-part1"
:global enMountPoint
:if ([:typeof $enMountPoint] != "nil") do={ :set mountPoint $enMountPoint }
:local appRoot ($mountPoint . "/ernestonet")
:local scriptPath ($appRoot . "/refresh-api-cert.rsc")
:if ([:len [/file find where name=$scriptPath]] = 0) do={ :error ("Arquivo de refresh nao encontrado: " . $scriptPath) }
:if ([:len [/system scheduler find where name=$schedulerName]] > 0) do={ :error "Scheduler ja existe; revise antes de executar novamente." }
/system scheduler add name=$schedulerName start-time=startup interval=1d on-event=("/import file-name=" . $scriptPath) policy=read,write,policy,test,sensitive
:put ("Scheduler diario criado para " . $scriptPath)
