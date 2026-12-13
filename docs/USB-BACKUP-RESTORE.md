> **Revisão necessária antes de executar:** este procedimento foi escrito para USB exclusivamente como backup e ainda não está alinhado ao plano de reavaliação do Kingston como possível armazenamento de runtime. O Kingston observado está em FAT32 e montado como `usb1-part1`; não está aprovado para rootfs de Container. Não execute o script 06 nem formate a unidade até concluir `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`, obter uma cópia externa verificada e autorizar explicitamente qualquer operação destrutiva. Se runtime e backup ficarem na mesma unidade física, isso não substitui uma segunda cópia desconectada.

# Backup e restauração pelo USB

## O que o backup contém

O template `routeros/06-usb-backup-template.rsc` salva no volume externo ext4 em `backups/<backupLabel>/`:
- backup binário criptografado do RouterOS (inclui configuração, device-mode, Container, envlists e certificados no RouterOS);
- A imagem do Container **não é copiada**: deve ser recuperada do GHCR usando a tag versionada registrada no procedimento de implantação. Isso evita duplicar camadas grandes e evita confundir backup de imagem com backup de dados.
- data/state.json;
- certs (certificado público da API, chave privada TLS e CA pública REST);
- portal Hotspot do projeto e cópia da pasta Hotspot original;
- script refresh-api-cert.rsc;
- login.html raiz, se existir.

O USB contém arquivos sensíveis. Guarde-o fisicamente protegido. O backup binário é protegido por senha; os diretórios copiados são arquivos comuns, então não compartilhe o USB nem o deixe conectado permanentemente.

## Antes de fazer backup

**Backup inicial antes da instalação:** faça backup binário criptografado e copie-o para um computador/outro dispositivo, confirmando tamanho e hash. Não dependa do mesmo pendrive para a única cópia. O template 06 só pode ser executado em volume ext4 aprovado e depois que `data`, `certs` e `portal` existirem.

1. Executar `routeros/23-usb-storage-preflight.rsc` e confirmar `filesystem=ext4`, pelo menos 1 GiB livre e mount-point correto.
2. Confirmar que `usb1-part1/ernestonet/data`, `certs` e `portal` existem.
3. Editar localmente `mountPoint`, `backupLabel` exclusivo e senha forte do template 06.
4. Executar manualmente e conferir se `router-config.backup`, `data/`, `certs/`, `portal/` e `hotspot-original/` foram copiados.\n5. Copiar a pasta completa para outra mídia/computador e validar hashes fora do roteador.
6. Apagar do RouterOS as cópias editadas dos templates 06, 10 e 18 após execução, pois podem conter senhas. Guardar a DATA_ENCRYPTION_KEY e senhas de recuperação em local seguro separado. O backup binário contém envlists criptografados pelo backup; sem a senha de backup não restaura.

## Restauração — mesmo E50UG

1. Desconectar o roteador Wi-Fi e manter um computador ligado por cabo ao MikroTik.
2. Conectar o volume ext4 e confirmar que a pasta de backup existe e contém `router-config.backup`, `data/`, `certs/`, `portal/` e `hotspot-original/`.
3. No WinBox, abrir Files e confirmar que o backup binário e os diretórios são legíveis.
4. Restaurar o backup binário pelo WinBox (System → Backup → Load), informando a senha. O equipamento reinicia e a configuração volta ao estado do backup.
5. Reconectar pelo WinBox e confirmar /system device-mode print, pacote Container, VETH, bridge, IPs e Hotspot.
6. Copiar do volume para `usb1-part1/ernestonet` os diretórios `data`, `certs`, `portal` e `refresh-api-cert.rsc`. Recriar `rootfs` por novo pull da tag GHCR validada; não restaurar uma cópia antiga de rootfs.
7. Confirmar que envlists contém DATA_ENCRYPTION_KEY, ADMIN_PASSWORD, ADMIN_ALLOWED_CIDRS e ROUTEROS_PASSWORD corretos. Nunca gerar uma nova DATA_ENCRYPTION_KEY para um state.json antigo.
8. Confirmar certificado IP Cloud/ACME válido; se necessário executar script 14 para exportar a chave/certificado e reiniciar Container.
9. Confirmar que o scheduler hotspot-pix-cert-refresh existe e aponta para o arquivo correto.
10. Conferir `/container print detail`; se não existir, recriar a partir da tag versionada no GHCR usando o template 18 após revisar segredos e mounts. Se estiver `stopped`, iniciar com `/container start hotspot-pix-service`.
11. Testar /healthz, /admin, login Hotspot, status de usuários e consulta de pagamento antes de liberar clientes.

## Restauração em outro roteador

Não carregar backup binário de um E50UG em outro modelo/dispositivo sem procedimento de migração validado. Certificados, identidade, endereços, interface lists, MAC binding, VETH, DHCP e WAN podem divergir. Use somente a restauração de arquivos após reconfigurar a topologia e emitir novo certificado.

## Limitações

- Este procedimento e os templates ainda precisam ser testados em RouterOS 7.20.8 com armazenamento ext4 e restauração de laboratório.
- O backup de diretórios contém chave privada TLS e dados pessoais; proteja o USB.
- A DATA_ENCRYPTION_KEY é indispensável para decifrar senhas e tokens do state.json.
- Não desligar o roteador imediatamente após uma transação; RouterOS pode atrasar gravações na NAND.
