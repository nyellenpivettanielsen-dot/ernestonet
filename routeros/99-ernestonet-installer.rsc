# ErnestoNet — instalador assistido e idempotente.
# Alvo inicial: E50UG / RouterOS 7.20.8 / ARM.
# Automatiza apenas tarefas seguras e preserva configuracoes existentes.
# NUNCA formata, apaga, substitui Container, recria rede existente ou abre portas WAN.

:local rawBase "https://raw.githubusercontent.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/feat/one-click-installer/routeros"
:local supportDir "ernestonet-installer-v1"
:local version [/system resource get version]
:local architecture [/system resource get architecture-name]
:local board [/system routerboard get model]
:local installerFiles {
    "00-preflight.rsc";
    "01-hotspot-profile.rsc";
    "03-walled-garden-mercadopago.rsc";
    "04-admin-security-template.rsc";
    "06-usb-backup-template.rsc";
    "07-enable-required-device-mode.rsc";
    "08-container-network-template.rsc";
    "09-rest-certificate-template.rsc";
    "10-rest-user-template.rsc";
    "11-time-sync-template.rsc";
    "12-public-acme-certificate-template.rsc";
    "13-hotspot-https-profile-template.rsc";
    "14-export-api-cert-template.rsc";
    "15-schedule-cert-refresh-template.rsc";
    "16-create-local-directories-template.rsc";
    "17-hotspot-html-directory-template.rsc";
    "18-create-local-container-template.rsc";
    "19-start-local-container-template.rsc";
    "20-hotspot-server-template.rsc";
    "21-trial-10min-template.rsc";
    "22-update-container-template.rsc";
    "23-usb-storage-preflight.rsc";
    "24-wireguard-admin-template.rsc"
}

:put "=================================================="
:put " ERNESTONET — INSTALADOR ASSISTIDO"
:put "=================================================="
:put ("Modelo: " . $board)
:put ("RouterOS: " . $version)
:put ("Arquitetura: " . $architecture)
:if ([:pick $version 0 6] != "7.20.8") do={ :error "Versao fora da matriz inicial 7.20.8. Nenhuma configuracao aplicada." }
:if ($architecture != "arm") do={ :error "Arquitetura diferente de ARM. Este instalador e destinado ao E50UG ARMv5." }
:if ($board != "E50UG") do={ :error "Modelo diferente de E50UG. Nao aplique automaticamente em outro roteador." }

:if ([:len [/file find where name=$supportDir]] = 0) do={ /file add name=$supportDir type=directory }
:put "Baixando templates publicos de apoio..."
:foreach f in=$installerFiles do={
    :local dst ($supportDir . "/" . $f)
    :if ([:len [/file find where name=$dst]] = 0) do={
        :do {
            /tool fetch url=($rawBase . "/" . $f) dst-path=$dst check-certificate=yes
        } on-error={
            :error ("Falha no download de " . $f . ". Verifique DNS, NTP e CA HTTPS.")
        }
    }
    :if ([:len [/file find where name=$dst]] = 0) do={ :error ("Template ausente: " . $dst) }
}
:put ("Templates disponiveis em " . $supportDir . "/")

:put "---- Recursos existentes (somente leitura) ----"
/system device-mode print
/system package print where name="container"
/interface bridge print detail where name="br-pix"
/interface veth print detail where name="veth-pix"
/ip address print detail where address~"172.31.255."
/container print detail
/certificate print detail where name~"hotspot-pix|ernestonet"
/user print detail where name="hotspot-pix-service"
/ip hotspot print detail
/ip hotspot user profile print detail where name="plano-30d"
/disk print detail

:put "---- Etapas idempotentes ----"
:do { /import file-name=($supportDir . "/01-hotspot-profile.rsc") } on-error={ :error "Falha ao preparar perfil plano-30d; interrompendo." }
:do { /import file-name=($supportDir . "/11-time-sync-template.rsc") } on-error={ :put "AVISO: NTP nao aplicado. Corrija WAN/DNS e execute o template 11 depois." }

:local mountPoint "usb1-part1"
:local diskIds [/disk find where mount-point=$mountPoint]
:local storageReady false
:if ([:len $diskIds] > 0) do={
    :local diskId [:pick $diskIds 0]
    :local fs [/disk get $diskId fs]
    :local freeBytes [/disk get $diskId free]
    :put ("Armazenamento " . $mountPoint . ": filesystem=" . $fs . " livre=" . $freeBytes)
    :if ($fs = "ext4" && $freeBytes >= 1073741824) do={ :set storageReady true } else={ :put "BLOQUEIO: requer ext4 e pelo menos 1 GiB livre. Runtime nao sera criado." }
} else={ :put ("BLOQUEIO: volume " . $mountPoint . " nao encontrado.") }

:if ($storageReady = true) do={
    :put "Criando somente diretorios ausentes no volume ext4..."
    :do { /import file-name=($supportDir . "/16-create-local-directories-template.rsc") } on-error={ :put "AVISO: diretorios nao preparados; revise o erro." }
}

:put "---- Resultado ----"
:if ([:len [/interface bridge find where name="br-pix"]] > 0 && [:len [/interface veth find where name="veth-pix"]] > 0) do={
    :put "REDE: br-pix/veth-pix existentes detectados e preservados."
} else={ :put "REDE: incompleta/ausente. Template 08 exige revisao de WAN, LAN, NAT e firewall; nao executado." }
:if ([:len [/container find where name="hotspot-pix-service"]] > 0 || [:len [/container find where name="ernestonet"]] > 0) do={
    :put "CONTAINER: existente detectado e preservado; nao houve restart, import ou substituicao."
} else={ :put "CONTAINER: ausente; depende de imagem GHCR versionada, ext4 aprovado, certificados e segredos locais." }
:if ($storageReady = false) do={ :put "ARMAZENAMENTO: BLOQUEADO para runtime. FAT32/USB 2.0 nao aprovado." } else={ :put "ARMAZENAMENTO: ext4/espaco preliminarmente aceitos; desempenho e restore ainda nao homologados." }
:put "PROXIMAS ETAPAS OBRIGATORIAS:"
:put "1) Confirmar device-mode e habilitar recursos com confirmacao fisica, se necessario."
:put "2) Validar WAN/LAN, backup independente e volume ext4 com desempenho adequado."
:put "3) Conferir/reutilizar certificados e configurar REST com senha local."
:put "4) Publicar imagem GHCR versionada e configurar segredos localmente."
:put "5) Configurar portal/HotSpot, WireGuard e credenciais do gateway."
:put "6) Aprovar docs/ACCEPTANCE-TESTS.md antes de receber clientes."
:put "PREPARACAO AUTOMATICA CONCLUIDA — NAO E HOMOLOGACAO DE PRODUCAO."
:put "Nenhum arquivo foi apagado, disco formatado ou Container existente substituido."
