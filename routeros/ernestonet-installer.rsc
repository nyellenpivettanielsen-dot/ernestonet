# Arquivo de entrada: routeros/ernestonet-installer.rsc.
# ErnestoNet — ponto unico de entrada para instalacao e manutencao.
# Fonte padrao: branch main deste repositorio (RouterOS 7.24.8 / E50UG / ARM).
# Execute por fase; nenhuma fase continua automaticamente para a seguinte.
# O instalador baixa somente os templates da fase escolhida para armazenamento interno.
# Preencha configuracoes/segredos localmente; nunca envie este arquivo com segredos ao GitHub.

:global enPhase
:if ([:typeof $enPhase] = "nil") do={ :set enPhase "preflight" }
:global enMountPoint
:if ([:typeof $enMountPoint] = "nil") do={ :set enMountPoint "usb1-part1" }
:global enExternalRuntime
:if ([:typeof $enExternalRuntime] = "nil") do={ :set enExternalRuntime "NO" }
:global enContainerImage
:if ([:typeof $enContainerImage] = "nil") do={ :set enContainerImage "ghcr.io/nyellenpivettanielsen-dot/ernestonet:SUBSTITUA_POR_TAG_PUBLICADA" }
:global enPortalOrigin
:if ([:typeof $enPortalOrigin] = "nil") do={ :set enPortalOrigin "https://NOME-DNS-IP-CLOUD.sn.mynetname.net" }
:global enOwnerPhone
:if ([:typeof $enOwnerPhone] = "nil") do={ :set enOwnerPhone "TELEFONE_NORMALIZADO_DA_CONTA_OWNER" }
:global enAdminCIDRs
:if ([:typeof $enAdminCIDRs] = "nil") do={ :set enAdminCIDRs "10.77.77.0/24" }
:global enRouterPassword
:if ([:typeof $enRouterPassword] = "nil") do={ :set enRouterPassword "SUBSTITUA_POR_SENHA_REST_FORTE" }
:global enTLSKeyPassphrase
:if ([:typeof $enTLSKeyPassphrase] = "nil") do={ :set enTLSKeyPassphrase "SUBSTITUA_PELA_NOVA_SENHA_DA_CHAVE_TLS" }
:global enBackupLabel
:if ([:typeof $enBackupLabel] = "nil") do={ :set enBackupLabel "backup-AAAA-MM-DD" }
:global enBackupPassword
:if ([:typeof $enBackupPassword] = "nil") do={ :set enBackupPassword "SUBSTITUA-POR-SENHA-FORTE-LOCAL" }
:global enUpdateImage
:if ([:typeof $enUpdateImage] = "nil") do={ :set enUpdateImage "ghcr.io/nyellenpivettanielsen-dot/ernestonet:stable" }
:global enWireGuardPeerPublicKey
:if ([:typeof $enWireGuardPeerPublicKey] = "nil") do={ :set enWireGuardPeerPublicKey "COLE_A_CHAVE_PUBLICA_DO_CELULAR" }

:local phase $enPhase
:local sourceRef "main"
:local board [/system routerboard get model]
:local version [/system resource get version]
:local architecture [/system resource get architecture-name]
:local modules ""
:local rawBase ("https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/" . $sourceRef . "/routeros")
:local moduleDir "ernestonet-installer-modules"
:if ([:len [/file find where name="flash"]] > 0) do={ :set moduleDir "flash/ernestonet-installer-modules" }

:put "=================================================="
:put " ERNESTONET — INSTALADOR POR FASE"
:put "=================================================="
:put ("Fase: " . $phase)
:put ("Modelo/RouterOS/arquitetura: " . $board . " / " . $version . " / " . $architecture)
:put ("Mount point configurado: " . $enMountPoint)
:if ($phase = "security") do={ :put "O template de seguranca e somente orientativo; abra-o no cache e revise manualmente antes de alterar usuarios." }

:if ($phase = "preflight") do={ :set modules {"00-preflight.rsc";"23-usb-storage-preflight.rsc"} }
:if ($phase = "device-mode") do={ :set modules {"07-enable-required-device-mode.rsc"} }
:if ($phase = "storage") do={ :set modules {"16-create-local-directories-template.rsc"} }
:if ($phase = "network") do={ :set modules {"08-container-network-template.rsc"} }
:if ($phase = "time") do={ :set modules {"11-time-sync-template.rsc"} }
:if ($phase = "acme") do={ :set modules {"11-time-sync-template.rsc";"12-public-acme-certificate-template.rsc"} }
:if ($phase = "profile") do={ :set modules {"01-hotspot-profile.rsc"} }
:if ($phase = "security") do={ :set modules {"04-admin-security-template.rsc"} }
:if ($phase = "rest") do={ :set modules {"09-rest-certificate-template.rsc";"10-rest-user-template.rsc";"14-export-api-cert-template.rsc";"15-schedule-cert-refresh-template.rsc"} }
:if ($phase = "container") do={ :set modules {"18-create-local-container-template.rsc"} }
:if ($phase = "start") do={ :set modules {"19-start-local-container-template.rsc"} }
:if ($phase = "portal") do={ :set modules {"13-hotspot-https-profile-template.rsc";"17-hotspot-html-directory-template.rsc";"20-hotspot-server-template.rsc";"03-walled-garden-mercadopago.rsc";"21-trial-10min-template.rsc"} }
:if ($phase = "backup") do={ :set modules {"06-usb-backup-template.rsc"} }
:if ($phase = "update") do={ :set modules {"22-update-container-template.rsc"} }
:if ($phase = "wireguard") do={ :set modules {"24-wireguard-admin-template.rsc"} }
:if ($phase = "cleanup") do={ :set modules {"25-cleanup-installer-secrets.rsc"} }

:if ([:len $modules] = 0) do={
    :error "Fase invalida. Use: preflight, device-mode, storage, network, time, acme, profile, security, rest, container, start, portal, backup, update, wireguard ou cleanup."
}
:if ($phase != "preflight") do={
    :if ($board != "E50UG") do={ :error "Alteracoes bloqueadas: este instalador foi preparado para E50UG. Nenhuma fase foi executada." }
    :if ($architecture != "arm") do={ :error "Alteracoes bloqueadas: arquitetura diferente de ARM. Nenhuma fase foi executada." }
    :if ([:pick $version 0 6] != "7.24.8") do={ :error "Alteracoes bloqueadas: RouterOS fora da versao-alvo 7.24.8. Revise compatibilidade antes de prosseguir." }
}

:if ([:len [/file find where name=$moduleDir]] = 0) do={ /file add name=$moduleDir type=directory }
:foreach moduleName in=$modules do={
    :local modulePath ($moduleDir . "/" . $moduleName)
    :foreach oldFile in=[/file find where name=$modulePath] do={ /file remove $oldFile }
    :put ("Baixando template da fase: " . $moduleName)
    :do {
        /tool fetch url=($rawBase . "/" . $moduleName) dst-path=$modulePath check-certificate=yes
    } on-error={
        :error ("Download falhou: " . $moduleName . ". Verifique internet, DNS, NTP e certificados.")
    }
    :local downloaded [/file find where name=$modulePath]
    :if ([:len $downloaded] = 0) do={ :error ("Arquivo baixado ausente: " . $modulePath) }
    :local downloadedId [:pick $downloaded 0]
    :if ([/file get $downloadedId size] = 0) do={ :error ("Arquivo baixado vazio: " . $modulePath) }

    :put ("Executando: " . $moduleName)
    :do {
        /import file-name=$modulePath
    } on-error={
        :error ("Fase interrompida em " . $moduleName . ". Corrija o erro antes de repetir.")
    }

    :if ($moduleName = "14-export-api-cert-template.rsc") do={
        :local refreshSource ($moduleDir . "/" . $moduleName)
        :local refreshTarget ($enMountPoint . "/ernestonet/refresh-api-cert.rsc")
        :if ([:len [/file find where name=($enMountPoint . "/ernestonet")]] = 0) do={
            :error "Diretorio externo ausente. Execute a fase storage apos aprovar o volume."
        }
        :foreach oldRefresh in=[/file find where name=$refreshTarget] do={ /file remove $oldRefresh }
        /file copy $refreshSource name=$refreshTarget
        :if ([:len [/file find where name=$refreshTarget]] = 0) do={ :error "Nao foi possivel salvar refresh-api-cert.rsc no volume." }
    }
}

:put "=================================================="
:put ("Fase " . $phase . " concluida. Revise as mensagens e siga somente apos cumprir os bloqueios.")
:put "Os templates permanecem disponiveis no cache interno; remova manualmente quando nao forem mais necessarios."
