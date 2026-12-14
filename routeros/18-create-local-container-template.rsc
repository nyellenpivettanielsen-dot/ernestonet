# CRIA o Container ErnestoNet usando somente NAND interna do E50UG.
# USB/microSD nao e requisito e nunca sera usado como root-dir/tmpdir.
# Container interno exige homologacao: RouterOS recomenda disco anexado e desaconselha flash interna.
:local appRoot "flash/ernestonet"
:local rootDir ($appRoot . "/rootfs")
:local dataDir ($appRoot . "/data")
:local certDir ($appRoot . "/certs")
:local tmpDir ($appRoot . "/tmp")
:local image "ghcr.io/nyellenpivettanielsen-dot/ernestonet:SUBSTITUA_POR_TAG_PUBLICADA"
:local envList "HOTSPOT_PIX_ENV"
:local dataMount "HOTSPOT_PIX_DATA"
:local certMount "HOTSPOT_PIX_CERTS"
:local containerName "hotspot-pix-service"
:local enableInternalRuntime "NO"
:local dnsName [/ip cloud get dns-name]
:local portalOrigin ("https://" . $dnsName)
:local encryptionKey "BASE64_DE_32_BYTES_ALEATORIOS"
:local ownerPhone "TELEFONE_NORMALIZADO_DA_CONTA_OWNER"
:local adminCIDRs "10.77.77.0/24"
:local routerPassword "SUBSTITUA_POR_SENHA_REST_FORTE"
:if ($enableInternalRuntime != "YES") do={ :error "Runtime interno bloqueado por padrao. Habilite YES somente apos revisar espaco, desgaste NAND, backup e homologacao." }
:if ([:len $dnsName] = 0) do={ :error "Configure IP Cloud/DDNS antes de criar Container." }
:if ([:len [/file find where name="flash"]] = 0) do={ :error "Flash interna nao encontrada." }
:if ([/system resource get free-hdd-space] < 67108864) do={ :error "Menos de 64 MiB livres na NAND; pull bloqueado para preservar margem." }
:if ($image = "ghcr.io/nyellenpivettanielsen-dot/ernestonet:SUBSTITUA_POR_TAG_PUBLICADA") do={ :error "Defina tag GHCR versionada." }
:if ($encryptionKey = "BASE64_DE_32_BYTES_ALEATORIOS" || $ownerPhone = "TELEFONE_NORMALIZADO_DA_CONTA_OWNER" || $routerPassword = "SUBSTITUA_POR_SENHA_REST_FORTE") do={ :error "Preencha os segredos localmente pelo assistente." }
:foreach path in={$rootDir;$dataDir;$certDir;$tmpDir} do={ :if ([:len [/file find where name=$path]] = 0) do={ :error ("Diretorio ausente: " . $path . ". Execute template 16.") } }
:if ([:len [/file find where name=($certDir . "/api.crt")]] = 0 || [:len [/file find where name=($certDir . "/api.key")]] = 0 || [:len [/file find where name=($certDir . "/router-ca.crt")]] = 0) do={ :error "Certificados obrigatorios ausentes." }
:if ([:len [/interface veth find where name="veth-pix"]] = 0) do={ :error "VETH ausente; rede ainda nao homologada." }
:if ([:len [/user find where name="hotspot-pix-service"]] = 0) do={ :error "Usuario REST ausente." }
:if ([:len [/ip hotspot user profile find where name="plano-30d"]] = 0) do={ :error "Perfil plano-30d ausente." }
:if ([:len [/container find where name=$containerName]] > 0) do={ :error "Container existente detectado; migracao manual obrigatoria. Nada foi alterado." }
:if ([:len [/container envs find where list=$envList]] > 0) do={ :error "Envlist existente; revise antes de continuar." }
/container mounts add list=$dataMount src=$dataDir dst=/var/lib/hotspot
/container mounts add list=$certMount src=$certDir dst=/certs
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
/container/config set registry-url=https://ghcr.io tmpdir=$tmpDir
/container add remote-image=$image interface=veth-pix root-dir=$rootDir mountlists=($dataMount . "," . $certMount) envlists=$envList dns=1.1.1.1,1.0.0.1 name=$containerName start-on-boot=yes restart-policy=always
:put "Pull interno iniciado. Acompanhe espaco NAND e status do Container."
:put "AVISO: uso de NAND para Container nao e recomendado pela MikroTik; homologacao fisica obrigatoria."
