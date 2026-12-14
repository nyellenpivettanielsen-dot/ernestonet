# CRIA mounts, envlist e Container remoto GHCR para RouterOS 7.24.8 (observado).
# Destino externo: usb1-part1/ernestonet (ext4). Nao usa NAND para rootfs/tmpdir/dados.
# O Kingston observado e EXT4/USB 2.0; filesystem correto, mas runtime NAO aprovado.
# Este template permanece bloqueado por padrao. So habilite o opt-in local apos:
# (1) backup externo verificado e segunda copia fisica; (2) volume ext4 aprovado;
# (3) teste de leitura/escrita/desempenho e estabilidade; (4) homologacao do hardware.
# Kingston EXT4/USB 2.0 observado ainda nao esta aprovado. Nao formata nem apaga arquivos.

:local mountPoint "usb1-part1"
:global enMountPoint
:if ([:typeof $enMountPoint] != "nil") do={ :set mountPoint $enMountPoint }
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
:global enContainerImage
:global enExternalRuntime
:if ([:typeof $enContainerImage] != "nil") do={ :set image $enContainerImage }
:if ([:typeof $enExternalRuntime] != "nil") do={ :set enableExternalRuntime $enExternalRuntime }

# Segredos preenchidos localmente; nunca commitar ou enviar ao chat.
:local portalOrigin "https://NOME-DNS-IP-CLOUD.sn.mynetname.net"
:local ownerPhone "TELEFONE_NORMALIZADO_DA_CONTA_OWNER"
:local adminCIDRs "10.77.77.0/24" # manter igual a sub-rede VPN do template 24
:local routerPassword "SUBSTITUA_POR_SENHA_REST_FORTE"
:local tlsKeyPassphrase "SUBSTITUA_PELA_NOVA_SENHA_DA_CHAVE_TLS"
:global enPortalOrigin
:global enOwnerPhone
:global enAdminCIDRs
:global enRouterPassword
:global enTLSKeyPassphrase
:if ([:typeof $enPortalOrigin] != "nil") do={ :set portalOrigin $enPortalOrigin }
:if ([:typeof $enOwnerPhone] != "nil") do={ :set ownerPhone $enOwnerPhone }
:if ([:typeof $enAdminCIDRs] != "nil") do={ :set adminCIDRs $enAdminCIDRs }
:if ([:typeof $enRouterPassword] != "nil") do={ :set routerPassword $enRouterPassword }
:if ([:typeof $enTLSKeyPassphrase] != "nil") do={ :set tlsKeyPassphrase $enTLSKeyPassphrase }

:if ($enableExternalRuntime != "YES") do={ :error "Bloqueado por padrao. Habilite somente apos volume externo ext4, desempenho, backup independente e homologacao aprovados." }
:local diskIds [/disk find where mount-point=$mountPoint]
:if ([:len $diskIds] = 0) do={ :error ("Armazenamento nao montado: " . $mountPoint) }
:local diskId [:pick $diskIds 0]
:if ([/disk get $diskId fs] != "ext4") do={ :error "Filesystem deve ser ext4. FAT32/exFAT nao aprovados para rootfs Linux." }
:if ([/disk get $diskId free] < 1073741824) do={ :error "Menos de 1 GiB livre; pull bloqueado para preservar margem." }

:if ($image = "" || $image = "ghcr.io/nyellenpivettanielsen-dot/ernestonet:SUBSTITUA_POR_TAG_PUBLICADA") do={ :error "Defina uma tag versionada ja publicada no GHCR; nao use stable." }
:if ($portalOrigin = "" || $portalOrigin = "https://NOME-DNS-IP-CLOUD.sn.mynetname.net") do={ :error "Defina PORTAL_ORIGIN localmente." }
:if ($ownerPhone = "" || $ownerPhone = "TELEFONE_NORMALIZADO_DA_CONTA_OWNER") do={ :error "Defina ADMIN_OWNER_PHONE localmente com o telefone normalizado da conta owner cadastrada." }
:if ($adminCIDRs = "") do={ :error "Defina ADMIN_ALLOWED_CIDRS com a sub-rede WireGuard administrativa." }
:if ($routerPassword = "" || $routerPassword = "SUBSTITUA_POR_SENHA_REST_FORTE") do={ :error "Defina a senha REST localmente." }
:if ($tlsKeyPassphrase = "" || $tlsKeyPassphrase = "SUBSTITUA_PELA_NOVA_SENHA_DA_CHAVE_TLS") do={ :error "Defina localmente a nova senha da chave TLS exportada." }

:foreach path in={$rootDir;$dataDir;$certDir;$tmpDir} do={
    :if ([:len [/file find where name=$path]] = 0) do={ :error ("Diretorio ausente: " . $path . ". Execute script 16 depois da validacao.") }
}
:if ([:len [/file find where name=($certDir . "/api.crt")]] = 0) do={ :error "api.crt ausente; execute script 14." }
:if ([:len [/file find where name=($certDir . "/api.key")]] = 0) do={ :error "api.key ausente; execute script 14." }
:if ([:len [/file find where name=($certDir . "/router-ca.crt")]] = 0) do={ :error "router-ca.crt ausente; execute script 09." }
:if ([:len [/interface veth find where name="veth-pix"]] = 0) do={ :error "VETH veth-pix ausente; execute template 08." }
:if ([:len [/container find where interface="veth-pix"]] > 0) do={ :error "veth-pix ja esta associado a um Container. Nao crie outro; valide o Container existente e use um fluxo de atualizacao compativel." }
:if ([:len [/user find where name="hotspot-pix-service"]] = 0) do={ :error "Usuario REST hotspot-pix-service ausente; execute template 10." }
:if ([:len [/ip hotspot user profile find where name="plano-30d"]] = 0) do={ :error "Perfil plano-30d ausente; execute template 01." }
:if ([:len [/container find where name=$containerName]] > 0) do={ :error "Container ja existe; nao execute novamente." }
:if ([:len [/container envs find where list=$envList]] > 0) do={ :error "Envlist ja existe; revise manualmente." }

# Bind mounts persistentes no volume externo ext4.
/container mounts add name=$dataMount src=$dataDir dst=/var/lib/hotspot
/container mounts add name=$certMount src=$certDir dst=/certs

/container envs add list=$envList key=PORTAL_ORIGIN value=$portalOrigin
/container envs add list=$envList key=ADMIN_OWNER_PHONE value=$ownerPhone
/container envs add list=$envList key=ADMIN_ALLOWED_CIDRS value=$adminCIDRs
/container envs add list=$envList key=ROUTEROS_REST_URL value="https://172.31.255.1/rest"
/container envs add list=$envList key=ROUTEROS_USERNAME value="hotspot-pix-service"
/container envs add list=$envList key=ROUTEROS_PASSWORD value=$routerPassword
/container envs add list=$envList key=ROUTEROS_CA_FILE value="/certs/router-ca.crt"
/container envs add list=$envList key=TLS_CERT_FILE value="/certs/api.crt"
/container envs add list=$envList key=TLS_KEY_FILE value="/certs/api.key"
/container envs add list=$envList key=TLS_KEY_PASSPHRASE value=$tlsKeyPassphrase
/container envs add list=$envList key=DATA_FILE value="/var/lib/hotspot/state.json"
/container envs add list=$envList key=LISTEN_ADDR value=":8443"
/container envs add list=$envList key=HOTSPOT_PROFILE value="plano-30d"
/container envs add list=$envList key=PRICE_CENTS value="1500"

# RouterOS 7.24.8 observado: validar a sintaxe mounts= em homologacao antes do uso.
# tmpdir e root-dir ficam no mesmo volume ext4 externo.
/container/config set registry-url=https://ghcr.io tmpdir=$tmpDir
/container add remote-image=$image interface=veth-pix root-dir=$rootDir mounts=($dataMount . "," . $certMount) envlists=$envList dns=1.1.1.1,1.0.0.1 name=$containerName start-on-boot=yes auto-restart-interval=10s

:put "Pull iniciado. Aguarde status=stopped; execute script 19 para iniciar."
:put "A imagem precisa existir no GHCR e ser publica. Use tag versionada validada."
:put "Configure o provedor no painel /admin; nunca coloque tokens no envlist."
