# Configura o Container LOCAL já importado no E50UG / RouterOS 7.20.8.
# Preserva TAR, root-dir=rootfs-v2, br-pix e veth-pix existentes.
# RouterOS 7.20.8: /ip service ainda usa address= (available-from= e posterior).
# Neste RouterOS, mounts usam name= e o Container usa mounts=.
# Preencha somente os 4 valores locais abaixo. Nunca commite segredos.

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

:local portalOrigin "https://hme0b2p34as.sn.mynetname.net"
:local encryptionKey "BASE64_DE_32_BYTES_ALEATORIOS"
:local ownerPhone "TELEFONE_DA_CONTA_OWNER_COM_DDI"
:local ownerUsername "ernestogm"
:local ownerBootstrapPassword "SENHA_INICIAL_OWNER_FORTE"
:local testUsername "Ernestoteste"
:local testPhone "TELEFONE_TESTE_COM_DDI"
:local testEmail "EMAIL_TESTE"
:local testPassword "SENHA_INICIAL_TESTE_FORTE"
:local adminCIDRs "10.77.77.0/24"
:local routerPassword "SENHA_REST_FORTE_COM_32_CARACTERES_OU_MAIS"
:local tlsKeyPassphrase "PREENCHER_LOCALMENTE"

:if ($portalOrigin = "https://hme0b2p34as.sn.mynetname.net" && [:len [/ip cloud get dns-name]] = 0) do={ :error "Configure IP Cloud antes." }
:if ($portalOrigin != ("https://" . [/ip cloud get dns-name])) do={ :error "portalOrigin deve corresponder exatamente ao DNS atual do IP Cloud." }
:if ($encryptionKey = "BASE64_DE_32_BYTES_ALEATORIOS" || [:len $encryptionKey] != 44) do={ :error "DATA_ENCRYPTION_KEY precisa ser Base64 de exatamente 32 bytes." }
:if ($ownerPhone = "TELEFONE_DA_CONTA_OWNER_COM_DDI" || [:len $ownerPhone] < 10) do={ :error "Preencha ADMIN_OWNER_PHONE com telefone normalizado incluindo DDI." }
:if ($ownerBootstrapPassword = "SENHA_INICIAL_OWNER_FORTE" || [:len $ownerBootstrapPassword] < 12) do={ :error "Defina senha inicial forte do owner (mínimo 12 caracteres)." }
:if ($testPhone = "TELEFONE_TESTE_COM_DDI" || [:len $testPhone] < 10 || $testPhone = $ownerPhone) do={ :error "Defina telefone de teste válido e diferente do owner." }
:if ($testEmail = "EMAIL_TESTE" || [:find $testEmail "@"] = nil) do={ :error "Defina e-mail de contato da conta de teste." }
:if ($testPassword = "SENHA_INICIAL_TESTE_FORTE" || [:len $testPassword] < 12) do={ :error "Defina senha inicial forte da conta de teste (mínimo 12 caracteres)." }
:if ($adminCIDRs = "" || $adminCIDRs = "0.0.0.0/0") do={ :error "ADMIN_ALLOWED_CIDRS precisa restringir o painel à VPN." }
:if ($tlsKeyPassphrase = "PREENCHER_LOCALMENTE" || [:len $tlsKeyPassphrase] < 8) do={ :error "Defina TLS_KEY_PASSPHRASE igual à usada no script 14." }
:if ($routerPassword = "SENHA_REST_FORTE_COM_32_CARACTERES_OU_MAIS" || [:len $routerPassword] < 24) do={ :error "Defina senha REST forte com pelo menos 24 caracteres." }

:local diskIDs [/disk find where mount-point=$mountPoint]
:if ([:len $diskIDs] = 0) do={ :error "usb1-part1 não está montado." }
:local diskID [:pick $diskIDs 0]
:if ([/disk get $diskID fs] != "ext4") do={ :error "O volume precisa ser ext4." }
:if ([/disk get $diskID free] < 1073741824) do={ :error "Menos de 1 GiB livre; configuração bloqueada." }
:if ([:len [/file find where name=$rootDir]] = 0) do={ :error "rootfs-v2 ausente; não será recriado." }
:if ([:len [/file find where name=($appRoot . "/hotspot-pix-armv5.tar")]] = 0) do={ :error "TAR local ausente; não será substituído." }
:foreach path in={$dataDir;$certDir;$tmpDir} do={
    :if ([:len [/file find where name=$path]] = 0) do={ :error ("Diretório ausente: " . $path . ". Execute 16 primeiro.") }
}
:foreach fileName in={"api.crt";"api.key";"router-ca.crt"} do={
    :if ([:len [/file find where name=($certDir . "/" . $fileName)]] = 0) do={ :error ("Certificado ausente: " . $certDir . "/" . $fileName) }
}
:if ([:len [/interface veth find where name=$vethName]] = 0) do={ :error "veth-pix ausente; não recrie a rede automaticamente." }
:if ([:len [/ip address find where address="172.31.255.1/29"]] = 0) do={ :error "Gateway 172.31.255.1/29 ausente." }
:if ([:len [/certificate find where name="hotspot-pix-rest-tls"]] = 0) do={ :error "Certificado REST hotspot-pix-rest-tls ausente; execute 09." }
:if ([:len [/ip hotspot user profile find where name="plano-30d"]] = 0) do={ :error "Perfil plano-30d ausente; execute 01." }

:local cids [/container find where name=$containerName]
:if ([:len $cids] != 1) do={ :error "Esperado exatamente um Container local ernestonet." }
:local cid [:pick $cids 0]
:if ([:len [/container find where name=$containerName and running]] > 0) do={ :error "Container está em execução; pare-o antes de alterar mounts/envs." }
:if ([/container get $cid root-dir] != $rootDir) do={ :error "root-dir diferente de rootfs-v2; abortando para preservar os dados." }
:if ([:len [/container envs find where list=$envList]] > 0) do={ :error "Envlist ERNESTONET_ENV já existe; revise antes de repetir." }
:if ([:len [/container mounts find where name=$dataMount]] > 0 || [:len [/container mounts find where name=$certMount]] > 0) do={ :error "Mounts já existem; revise antes de repetir." }

# Usuário REST dedicado. RouterOS não oferece política write granular por menu;
# o acesso é limitado ao IP /32 do Container, HTTPS e firewall.
:local restGroup "hotspot-pix-rest"
:local restUser "hotspot-pix-service"
:if ([:len [/user group find where name=$restGroup]] = 0) do={
    /user group add name=$restGroup policy=read,write,api,rest-api
} else={
    /user group set [/user group find where name=$restGroup] policy=read,write,api,rest-api
}
:if ([:len [/user find where name=$restUser]] = 0) do={
    /user add name=$restUser group=$restGroup address=172.31.255.2/32 password=$routerPassword comment="ErnestoNet local REST service"
} else={
    /user set [/user find where name=$restUser] group=$restGroup address=172.31.255.2/32 password=$routerPassword comment="ErnestoNet local REST service" disabled=no
}
# REST somente por HTTPS e somente do Container.
 /ip service set www-ssl certificate=hotspot-pix-rest-tls address=172.31.255.2/32 tls-version=only-1.2 disabled=no
/ip service set www disabled=yes
/ip service set api disabled=yes
/ip service set api-ssl disabled=yes
/ip service set ftp disabled=yes
/ip service set ssh disabled=yes
/ip service set telnet disabled=yes

# Volumes persistentes no USB externo.
 /container mounts add name=$dataMount src=$dataDir dst=/var/lib/hotspot
/container mounts add name=$certMount src=$certDir dst=/certs

# Credenciais de gateways são configuradas pelo painel owner, nunca neste envlist.
 /container envs add list=$envList key=PORTAL_ORIGIN value=$portalOrigin
/container envs add list=$envList key=DATA_ENCRYPTION_KEY value=$encryptionKey
/container envs add list=$envList key=ADMIN_OWNER_PHONE value=$ownerPhone
/container envs add list=$envList key=ADMIN_OWNER_USERNAME value=$ownerUsername
/container envs add list=$envList key=BOOTSTRAP_OWNER_PASSWORD value=$ownerBootstrapPassword
/container envs add list=$envList key=BOOTSTRAP_TEST_USERNAME value=$testUsername
/container envs add list=$envList key=BOOTSTRAP_TEST_PHONE value=$testPhone
/container envs add list=$envList key=BOOTSTRAP_TEST_EMAIL value=$testEmail
/container envs add list=$envList key=BOOTSTRAP_TEST_PASSWORD value=$testPassword
/container envs add list=$envList key=ADMIN_ALLOWED_CIDRS value=$adminCIDRs
/container envs add list=$envList key=ROUTEROS_REST_URL value="https://172.31.255.1/rest"
/container envs add list=$envList key=ROUTEROS_USERNAME value=$restUser
/container envs add list=$envList key=ROUTEROS_PASSWORD value=$routerPassword
/container envs add list=$envList key=ROUTEROS_CA_FILE value="/certs/router-ca.crt"
/container envs add list=$envList key=TLS_CERT_FILE value="/certs/api.crt"
/container envs add list=$envList key=TLS_KEY_FILE value="/certs/api.key"
/container envs add list=$envList key=TLS_KEY_PASSPHRASE value=$tlsKeyPassphrase
/container envs add list=$envList key=DATA_FILE value="/var/lib/hotspot/state.json"
/container envs add list=$envList key=LISTEN_ADDR value=":8443"
/container envs add list=$envList key=HOTSPOT_PROFILE value="plano-30d"
/container envs add list=$envList key=PRICE_CENTS value="1500"

/container config set tmpdir=$tmpDir
/container set $cid interface=$vethName mounts=($dataMount . "," . $certMount) envlists=$envList dns=1.1.1.1,1.0.0.1 start-on-boot=yes logging=yes

:put "Container local configurado; TAR e rootfs-v2 preservados. Ainda não foi iniciado."
:put "REST criado com HTTPS restrito a 172.31.255.2/32; WinBox permanece restrito à LAN."
:put "Confira /container print detail, /container envs print detail (sem compartilhar valores) e /container mounts print detail."
