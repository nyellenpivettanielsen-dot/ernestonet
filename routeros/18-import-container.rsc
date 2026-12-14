# Importa a imagem OCI/Docker TAR em um novo root-dir, preservando rootfs-v2.
# Executar somente apos criar veth-pix com script 08 e verificar o TAR da release.
:local mountPoint "usb1-part1"
:local appRoot ($mountPoint . "/ernestonet")
:local tarPath ($appRoot . "/hotspot-pix-armv5.tar")
:local rootDir ($appRoot . "/rootfs-v3")
:local containerName "ernestonet"
:if ([:len [/disk find where mount-point=$mountPoint and fs=ext4]] != 1) do={ :error "USB ext4 nao encontrado." }
:if ([:len [/file find where name=$tarPath]] != 1) do={ :error "TAR de imagem ausente. Nao use o arquivo candidato sem validar SHA-256." }
:if ([:len [/interface veth find where name="veth-pix"]] != 1) do={ :error "veth-pix ausente; execute o script 08 primeiro." }
:if ([:len [/container find where name=$containerName]] > 0) do={ :error "Container ernestonet ja existe; nao substitua." }
:if ([:len [/file find where name=$rootDir]] > 0) do={ :error "rootfs-v3 ja existe; nao reutilize nem apague automaticamente." }
/container add file=$tarPath interface=veth-pix root-dir=$rootDir name=$containerName logging=yes
:delay 3s
/container print detail where name=$containerName
:put "Importacao solicitada. Aguarde status=stopped (extracao concluida) antes do script 18."
:put "rootfs-v2 e o TAR original permanecem preservados.";
