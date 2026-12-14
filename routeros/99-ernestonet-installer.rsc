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
    # Atualiza cada template na pasta de suporte para evitar reutilizar versao antiga.
    :do {
        /tool fetch url=($rawBase . "/" . $f) dst-path=$dst check-certificate=yes
    } on-error={
        :error ("Falha ao atualizar " . $f . ". Download interrompido; nao execute templates desatualizados.")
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
# Checkpoint nao secreto para retomada apos interrupcao.
:local stateFile "ernestonet-installer-v1/state.txt"
:local stateInitial "version=1;profile=pending;ntp=pending;storage=pending;phase=preflight"
:if ([:len [/file find where name=$stateFile]] = 0) do={
    /file add name=$stateFile contents=$stateInitial
}
:local profileDone false
:local ntpDone false
:local storageDone false
:local savedState [/file get [/file find where name=$stateFile] contents]
:if ([:typeof [:find $savedState "profile=done"]] != "nil") do={ :set profileDone true }
:if ([:typeof [:find $savedState "ntp=done"]] != "nil") do={ :set ntpDone true }
:if ([:typeof [:find $savedState "storage=done"]] != "nil") do={ :set storageDone true }
:local markDone do={
    :local field $1
    :local current [/file get [/file find where name=$stateFile] contents]
    :local token ($field . "=pending")
    :local pos [:find $current $token]
    :if ([:typeof $pos] != "nil") do={
        :local replacement ($field . "=done")
        :set current ([:pick $current 0 $pos] . $replacement . [:pick $current ($pos + [:len $token]) [:len $current]])
    }
    /file set [/file find where name=$stateFile] contents=$current
}
:if ($profileDone = false) do={
    :do {
        /import file-name=($supportDir . "/01-hotspot-profile.rsc")
        $markDone "profile"
        :set profileDone true
    } on-error={ :put "ERRO: perfil nao concluido; reexecute o instalador para retomar." }
} else={ :put "Perfil: ja concluido no checkpoint." }
:if ($ntpDone = false) do={
    :do {
        /import file-name=($supportDir . "/11-time-sync-template.rsc")
        $markDone "ntp"
        :set ntpDone true
    } on-error={ :put "AVISO: NTP pendente; corrija WAN/DNS e reexecute." }
} else={ :put "NTP: ja concluido no checkpoint." }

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
    :if ($storageDone = false) do={
        :put "Criando/verificando diretorios ausentes no volume ext4..."
        :do {
            /import file-name=($supportDir . "/16-create-local-directories-template.rsc")
            $markDone "storage"
            :set storageDone true
        } on-error={ :put "ERRO: armazenamento pendente; checkpoint preservado para retomada." }
    } else={ :put "Armazenamento: ja concluido no checkpoint." }
} else={ :put "Armazenamento segue bloqueado; checkpoint nao sera alterado." }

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
:if ($profileDone = true && $ntpDone = true && $storageReady = true && $storageDone = true) do={
    /file set [/file find where name=$stateFile] contents="version=1;profile=done;ntp=done;storage=done;phase=ready-for-manual-homologation"
    :put "CHECKPOINT: etapas seguras concluidas; homologacao fisica continua obrigatoria."
} else={
    :put "CHECKPOINT: existem etapas pendentes/bloqueadas; reexecute apos corrigir pre-requisitos."
}
:put "PREPARACAO AUTOMATICA CONCLUIDA — NAO E HOMOLOGACAO DE PRODUCAO."
:put "Nenhum arquivo foi apagado, disco formatado ou Container existente substituido."
