# BACKUP MANUAL — destino no volume externo montado.
# Copia config RouterOS, data, certs, portal e Hotspot original.
# NAO copia rootfs: a imagem deve ser recuperada do GHCR por tag imutavel/versionada.
# Nao agendar antes de testar backup e restauracao. Nao incluir segredos neste arquivo.
# Edite backupLabel e backupPassword LOCALMENTE. Nao commitar o arquivo preenchido.
# O backup na mesma unidade do runtime NAO substitui uma segunda copia offline.

:local mountPoint "usb1-part1"
:global enMountPoint
:if ([:typeof $enMountPoint] != "nil") do={ :set mountPoint $enMountPoint }
:local appRoot ($mountPoint . "/ernestonet")
:local backupLabel "backup-AAAA-MM-DD"
:local backupPassword "SUBSTITUA-POR-SENHA-FORTE-LOCAL"
:global enBackupLabel
:global enBackupPassword
:if ([:typeof $enBackupLabel] != "nil") do={ :set backupLabel $enBackupLabel }
:if ([:typeof $enBackupPassword] != "nil") do={ :set backupPassword $enBackupPassword }

:if ($backupLabel = "" || $backupLabel = "backup-AAAA-MM-DD") do={ :error "Edite backupLabel localmente." }
:if ($backupPassword = "" || $backupPassword = "SUBSTITUA-POR-SENHA-FORTE-LOCAL") do={ :error "Defina senha forte localmente." }
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error ("Disco nao montado em " . $mountPoint) }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "Backup/runtime combinado requer volume ext4 aprovado." }
:if ([:len [/file find where name=($appRoot . "/data")]] = 0) do={ :error "Diretorio data ausente." }
:if ([:len [/file find where name=($appRoot . "/certs")]] = 0) do={ :error "Diretorio certs ausente." }
:if ([:len [/file find where name=($appRoot . "/portal")]] = 0) do={ :error "Diretorio portal ausente." }

:local backupRoot ($mountPoint . "/backups")
:if ([:len [/file find where name=$backupRoot]] = 0) do={ /file add name=$backupRoot type=directory }
:local backupDir ($backupRoot . "/" . $backupLabel)
:if ([:len [/file find where name=$backupDir]] > 0) do={ :error ("Backup ja existe: " . $backupDir) }
/file add name=$backupDir type=directory

# Backup binario protegido por senha; especifico deste equipamento.
/system backup save name=($backupDir . "/router-config") password=$backupPassword

# Diretorios sao copiados recursivamente pelo RouterOS.
/file copy ($appRoot . "/data") name=($backupDir . "/data")
/file copy ($appRoot . "/certs") name=($backupDir . "/certs")
/file copy ($appRoot . "/portal") name=($backupDir . "/portal")
:if ([:len [/file find where name="hotspot"]] > 0) do={
    /file copy "hotspot" name=($backupDir . "/hotspot-original")
}
:if ([:len [/file find where name=($appRoot . "/refresh-api-cert.rsc")]] > 0) do={
    /file copy ($appRoot . "/refresh-api-cert.rsc") name=($backupDir . "/refresh-api-cert.rsc")
}
:if ([:len [/file find where name="login.html"]] > 0) do={
    /file copy "login.html" name=($backupDir . "/login.html")
}

:put ("Backup local criado em " . $backupDir)
:put "Confira tamanhos e datas em /file print detail."
:put "COPIE a pasta completa para outro dispositivo/computador e verifique hashes fora do roteador."
:put "A pasta data inclui state.json.key quando a chave foi gerada automaticamente. Preserve esse arquivo junto de state.json."
