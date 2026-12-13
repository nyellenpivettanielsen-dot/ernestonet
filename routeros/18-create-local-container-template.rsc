# CRIA mounts, envlist e Container remoto GHCR para RouterOS 7.20.8.
# Destino externo: usb1-part1/ernestonet (ext4). Nao usa NAND para rootfs/tmpdir/dados.
# O Kingston observado e USB 2.0 e esta FAT32; NAO esta aprovado para producao.
# Este template permanece bloqueado por padrao. So habilite o opt-in local apos:
# (1) backup externo verificado e segunda copia fisica; (2) volume ext4 aprovado;
# (3) teste de leitura/escrita/desempenho e estabilidade; (4) homologacao do hardware.
# Kingston FAT32/USB 2.0 observado nao esta aprovado. Nao formata nem apaga arquivos.

:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local rootDir ($appRoot . "/rootfs")
:local dataDir ($appRoot . "/data")
:local certDir ($appRoot . "/certs")
:local tmpDir ($appRoot . "/tmp")
:local image "ghcr.io/nyellenpivettanielsen-dot/ernestonet:SUBSTITUA_POR_TAG_PUBLICADA"
:local envList "HOTSPOT_PIX_ENV"
:local dataMount "HOTSPOT_PIX_DATA"
:local certMount "HOTSPOT_PIX_CERTS"
:local containerName "hotspot-pix-service"

# Mude para YES somente para homologacao apos todos os pre-requisitos.
:local enableExternalRuntime "NO"

# Segredos preenchidos localmente; nunca commitar ou enviar ao chat.
:local portalOrigin "https://NOME-DNS-IP-CLOUD.sn.mynetname.net"
:local encryptionKey "BASE64_DE_32_BYTES_ALEATORIOS"
:local ownerPhone "TELEFONE_NORMALIZADO_DA_CONTA_OWNER"
:local adminCIDRs "10.77.77.0/24" # manter igual a sub-rede VPN do template 24
:local routerPassword "SUBSTITUA_POR_SENHA_REST_FORTE"
:local mpWebhookSecret "SEGREDO_WEBHOOK_MERCADOPAGO"

:if ($enableExternalRuntime != "YES") do={ :error "Bloqueado por padrao. Habilite somente apos volume externo ext4, desempenho, backup independente e homologacao aprovados." }
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error ("Armazenamento nao montado: " . $mountPoint) }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "Filesystem deve ser ext4. FAT32/exFAT nao aprovados para rootfs Linux." }
:if ([/disk get $diskId free] < 1073741824) do={ :error "Menos de 1 GiB livre; pull bloqueado para preservar margem." }

:if ($image = "ghcr.io/nyellenpivettanielsen-dot/ernestonet:SUBSTITUA_POR_TAG_PUBLICADA") do={ :error "Defina uma tag versionada ja publicada no GHCR; nao use stable." }
:if ($portalOrigin = "https://NOME-DNS-IP-CLOUD.sn.mynetname.net") do={ :error "Defina PORTAL_ORIGIN localmente." }
:if ($encryptionKey = "BASE64_DE_32_BYTES_ALEATORIOS") do={ :error "Defina DATA_ENCRYPTION_KEY localmente." }
:if ($ownerPhone = "TELEFONE_NORMALIZADO_DA_CONTA_OWNER") do={ :error "Defina ADMIN_OWNER_PHONE localmente com o telefone normalizado da conta owner cadastrada." }
:if ($adminCIDRs = "") do={ :error "Defina ADMIN_ALLOWED_CIDRS com a sub-rede WireGuard administrativa." }
:if ($routerPassword = "SUBSTITUA_POR_SENHA_REST_FORTE") do={ :error "Defina a senha REST localmente." }
:if ($mpWebhookSecret = "SEGREDO_WEBHOOK_MERCADOPAGO") do={ :error "Defina localmente o segredo HMAC do webhook Mercado Pago; nao o commite." }

:foreach path in={$rootDir;$dataDir;$certDir;$tmpDir} do={
    :if ([:len [/file find where name=$path]] = 0) do={ :error ("Diretorio ausente: " . $path . ". Execute script 16 depois da validacao.") }
}
:if ([:len [/file find where name=($certDir . "/api.crt")]] = 0) do={ :error "api.crt ausente; execute script 14." }
:if ([:len [/file find where name=($certDir . "/api.key")]] = 0) do={ :error "api.key ausente; execute script 14." }
:if ([:len [/file find where name=($certDir . "/router-ca.crt")]] = 0) do={ :error "router-ca.crt ausente; execute script 09." }
:if ([:len [/interface veth find where name="veth-pix"]] = 0) do={ :error "VETH veth-pix ausente; execute template 08." }
:if ([:len [/user find where name="hotspot-pix-service"]] = 0) do={ :error "Usuario REST hotspot-pix-service ausente; execute template 10." }
:if ([:len [/ip hotspot user profile find where name="plano-30d"]] = 0) do={ :error "Perfil plano-30d ausente; execute template 01." }
:if ([:len [/container find where name=$containerName]] > 0) do={ :error "Container ja existe; nao execute novamente." }
:if ([:len [/container envs find where list=$envList]] > 0) do={ :error "Envlist ja existe; revise manualmente." }

# Bind mounts persistentes no volume externo ext4.
/container mounts add name=$dataMount src=$dataDir dst=/var/lib/hotspot
/container mounts add name=$certMount src=$certDir dst=/certs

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
/container envs add list=$envList key=MERCADOPAGO_WEBHOOK_SECRET value=$mpWebhookSecret

# RouterOS 7.20.8: validar sintaxe mounts= na homologacao desta versao.
# tmpdir e root-dir ficam no mesmo volume ext4 externo.
/container/config set registry-url=https://ghcr.io tmpdir=$tmpDir
/container add remote-image=$image interface=veth-pix root-dir=$rootDir mounts=($dataMount . "," . $certMount) envlists=$envList dns=1.1.1.1,1.0.0.1 name=$containerName start-on-boot=yes auto-restart-interval=10s

:put "Pull iniciado. Aguarde status=stopped; execute script 19 para iniciar."
:put "A imagem precisa existir no GHCR e ser publica. Use tag versionada validada."
:put "Configure o provedor no painel /admin; nunca coloque tokens no envlist."
