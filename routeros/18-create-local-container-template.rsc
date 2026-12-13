# CONFIGURA o Container LOCAL JA IMPORTADO do TAR no E50UG.
# RouterOS 7.20.8: usa envlists= e mounts= (sintaxe 7.20); nao faz pull GHCR.
# Nao cria Container, nao altera root-dir, nao remove nem substitui o TAR/rootfs existente.
# Exige backup externo verificado, ext4, certificados prontos e Container parado.
# Edite segredos somente localmente. Nunca commite este arquivo preenchido.

:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local rootDir ($appRoot . "/rootfs-v2")
:local dataDir ($appRoot . "/data")
:local certDir ($appRoot . "/certs")
:local tmpDir ($appRoot . "/tmp")
:local containerName "ernestonet"
:local vethName "veth-pix"
:local envList "ERNESTONET_ENV"
:local dataMount "ERNESTONET_DATA"
:local certMount "ERNESTONET_CERTS"

# Preencher localmente:
# portalOrigin: somente a origem HTTPS do DNS (sem :8443, :8444 ou caminho).
# routerPassword: use a MESMA senha criada no template 10; 32+ caracteres A-Z/a-z/0-9.
:local portalOrigin "https://SUBSTITUA-PELO-DNS-IP-CLOUD"
:local encryptionKey "BASE64_DE_32_BYTES_ALEATORIOS"
:local ownerPhone "TELEFONE_NORMALIZADO_DA_CONTA_OWNER"
:local adminCIDRs "10.77.77.0/24"
:local routerPassword "SUBSTITUA_POR_SENHA_REST_FORTE"

:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error "Volume usb1-part1 nao montado." }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "Volume precisa ser ext4." }
:if ([/disk get $diskId free] < 1073741824) do={ :error "Menos de 1 GiB livre; configuracao bloqueada." }

:if ([:len [/file find where name=$rootDir]] = 0) do={ :error "rootfs-v2 ausente; nao sera criado nem substituido." }
:if ([:len [/file find where name=($appRoot . "/hotspot-pix-armv5.tar")]] = 0) do={ :error "TAR local ausente; nao sera feita migracao remota." }
:foreach path in={$dataDir;$certDir;$tmpDir} do={
    :if ([:len [/file find where name=$path]] = 0) do={ :error ("Diretorio ausente; execute script 16: " . $path) }
}
:foreach fileName in={"api.crt";"api.key";"router-ca.crt"} do={
    :if ([:len [/file find where name=($certDir . "/" . $fileName)]] = 0) do={
        :error ("Certificado ausente: " . $certDir . "/" . $fileName)
    }
}
:if ([:len [/interface veth find where name=$vethName]] = 0) do={ :error "veth-pix ausente; rede existente precisa ser verificada." }
:if ([:len [/ip address find where address="172.31.255.1/29"]] = 0) do={ :error "Gateway 172.31.255.1/29 ausente; nao recrie a rede automaticamente." }
:if ([:len [/user find where name="hotspot-pix-service"]] = 0) do={ :error "Usuario REST hotspot-pix-service ausente; revise e execute template 10." }

:local cids [/container find where name=$containerName]
:if ([:len $cids] != 1) do={ :error "Esperado exatamente um Container local chamado ernestonet." }
:local cid [:pick $cids 0]
:if ([/container get $cid status] != "stopped") do={ :error "Container precisa estar stopped; nenhuma alteracao aplicada." }
:if ([/container get $cid root-dir] != $rootDir) do={ :error "root-dir atual diferente de rootfs-v2; abortando para preservar o Container." }
:if ([:len [/container envs find where list=$envList]] > 0) do={ :error "Envlist ERNESTONET_ENV ja existe; revise antes de repetir." }
:if ([:len [/container mounts find where name=$dataMount]] > 0 || [:len [/container mounts find where name=$certMount]] > 0) do={
    :error "Mount list ja existe; revise antes de repetir."
}
:if ([:len [/ip hotspot user profile find where name="plano-30d"]] = 0) do={
    :error "Perfil de usuario plano-30d ausente; execute routeros/01-hotspot-profile.rsc."
}
:if ($portalOrigin = "https://SUBSTITUA-PELO-DNS-IP-CLOUD" || [:pick $portalOrigin 0 8] != "https://") do={
    :error "Preencha portalOrigin com HTTPS valido do IP Cloud."
}
:if ($encryptionKey = "BASE64_DE_32_BYTES_ALEATORIOS" || [:len $encryptionKey] != 44) do={ :error "DATA_ENCRYPTION_KEY deve ser Base64 de exatamente 32 bytes (44 caracteres)." }
:if ($ownerPhone = "TELEFONE_NORMALIZADO_DA_CONTA_OWNER" || [:len $ownerPhone] < 10) do={ :error "Preencha ADMIN_OWNER_PHONE com o telefone normalizado da conta owner." }
:if ($adminCIDRs = "" || $adminCIDRs = "0.0.0.0/0") do={ :error "ADMIN_ALLOWED_CIDRS precisa restringir o painel a VPN administrativa." }
:if ($routerPassword = "SUBSTITUA_POR_SENHA_REST_FORTE" || [:len $routerPassword] < 24) do={ :error "Defina senha REST aleatoria com pelo menos 24 caracteres." }

# Criar os mounts no formato RouterOS 7.20; manter o root-dir local ja existente.
/container mounts add name=$dataMount src=$dataDir dst=/var/lib/hotspot
/container mounts add name=$certMount src=$certDir dst=/certs

# Credenciais de gateway NAO entram no envlist; configurar pelo painel owner.
/container envs add list=$envList key=PORTAL_ORIGIN value=$portalOrigin
/container envs add list=$envList key=DATA_ENCRYPTION_KEY value=$encryptionKey
/container envs add list=$envList key=ADMIN_OWNER_PHONE value=$ownerPhone
/container envs add list=$envList key=ADMIN_ALLOWED_CIDRS value=$adminCIDRs
/container envs add list=$envList key=ROUTEROS_REST_URL value="https://172.31.255.1/rest"
/container envs add list=$envList key=ROUTEROS_USERNAME value="hotspot-pix-service"
/container envs add list=$envList key=ROUTEROS_PASSWORD value=$routerPassword
/container envs add list=$envList key=ROUTEROS_CA_FILE value="/certs/router-ca.crt"
/container envs add list=$envList key=TLS_CERT_FILE value="/certs/api.crt"
/container envs add list=$envList key=TLS_KEY_FILE value="/certs/api.key"
/container envs add list=$envList key=DATA_FILE value="/var/lib/hotspot/state.json"
/container envs add list=$envList key=LISTEN_ADDR value=":8443"
/container envs add list=$envList key=HOTSPOT_PROFILE value="plano-30d"
/container envs add list=$envList key=PRICE_CENTS value="1500"

# tmpdir global aponta para o volume externo existente. O root-dir nao e alterado.
/container config set tmpdir=$tmpDir
/container set $cid interface=$vethName mounts=($dataMount . "," . $certMount) envlists=$envList dns=1.1.1.1,1.0.0.1 start-on-boot=yes logging=yes

:put "Container ernestonet configurado com TAR local e rootfs-v2 preservado."
:put "Nao foi iniciado. Revise /container print detail e envlists/mounts; depois execute script 19."
:put "Acesso admin permanece restrito a ADMIN_ALLOWED_CIDRS (VPN WireGuard)."
