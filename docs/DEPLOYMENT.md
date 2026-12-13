# Implantação controlada — ErnestoNet / E50UG / RouterOS 7.20.8

## Estado real conhecido em 13/12/2026

Este guia substitui instruções antigas que presumiam FAT32, NAND, Container remoto GHCR ou uma rede ainda não criada. Leia docs/E50UG-CURRENT-STATE.md antes de executar qualquer script.

- Router: MikroTik E50UG / hEX Refresh, RouterOS 7.20.8 Long-term, CPU ARM, 512 MB RAM e 128 MB NAND.
- WAN: ether1, IP privado DHCP 192.168.1.178/24, gateway 192.168.1.1; há NAT a montante. IP público/CGNAT ainda precisa ser confirmado.
- LAN: bridge, 192.168.88.1/24, DHCP .10–.254.
- USB: usb1-part1, ext4, USB 2.0, aproximadamente 3,51 GiB livres no último diagnóstico. O filesystem é ext4 — referências antigas a FAT32 estão incorretas. O desempenho/estabilidade do USB 2.0 ainda não foi homologado.
- Já existem br-pix, veth-pix, rede 172.31.255.0/29, gateway 172.31.255.1 e NAT de saída.
- Container local ernestonet, imagem ARMv5 importada do TAR usb1-part1/ernestonet/hotspot-pix-armv5.tar, parado, root-dir usb1-part1/ernestonet/rootfs-v2. Ainda sem envlists e mounts.
- Diretórios existentes: certs, portal, rootfs-v2, tmp, data.
- Ainda não há servidor Hotspot criado. Perfil de servidor default existe; perfil de usuário plano-30d deve ser criado pelo script 01.
- Não há DNAT de 8443/8444. Não há certificado REST/API confirmado; API e API-SSL do RouterOS estão desativadas. O WWW HTTP existente está limitado à LAN.
- Não executar script 08: ele recriaria bridge/VETH/NAT que já existem.

## Regras de segurança

1. Não resetar, formatar, particionar ou apagar arquivos do roteador/USB.
2. Não executar scripts antigos que presumam hotspot-pix-service, flash/hotspot-pix, rootfs ou pull GHCR no E50UG atual.
3. Não executar script 08 (rede já existe).
4. Não expor WinBox, SSH, RouterOS REST, API ou TCP/8443 à WAN.
5. Segredos são preenchidos localmente no RouterOS; nunca enviar para chat ou GitHub.
6. Não aceitar pagamentos reais antes dos testes completos. InfinitePay não possui sandbox; primeiro teste real só após autorização e homologação.
7. USB 2.0 ext4 está reconhecido, mas precisa teste de desempenho, integridade, reboot e recuperação. Manter backup independente em outro dispositivo.

## Etapa 0 — backup e diagnóstico somente leitura

Antes de mudar qualquer configuração, confirmar backup externo verificado. Os comandos abaixo são somente leitura:

~~~routeros
/container print detail
/container mounts print detail
/container envs print detail
/certificate print
/file print detail where name~"usb1-part1/ernestonet"
/disk print detail
/ip cloud print
/ip hotspot print detail
/ip hotspot profile print detail
/ip firewall nat print detail
/ip firewall filter print detail
~~~

Antes de compartilhar resultados, ocultar MACs, números de série, certificados, chaves, IP público e quaisquer credenciais. Ainda precisamos dos resultados de container mounts, certificate, file-list e IP Cloud para fechar a sequência com os certificados e caminhos reais.

## Etapa 1 — armazenamento e diretórios

O USB já está em ext4 e montado como usb1-part1; não formatar. A unidade é USB 2.0, portanto não está homologada para produção até medir desempenho e estabilidade. A NAND tem pouca margem livre e não deve receber root-dir/tmpdir.

1. Confirmar que há backup externo, independente e verificável.
2. Executar routeros/23-usb-storage-preflight.rsc (somente leitura).
3. Executar routeros/16-create-local-directories-template.rsc. O script preserva rootfs-v2 e o TAR local; apenas verifica/cria tmp, data, certs e portal.
4. Enviar os arquivos do diretório hotspot/ do repositório para usb1-part1/ernestonet/portal/, incluindo CSS/JS/imagens. Copiar também o alogin.html da raiz do repositório para usb1-part1/ernestonet/portal/alogin.html. Não copiar a antiga pasta Hotspot do roteador sobre esses arquivos: o login.html antigo foi observado vazio.
5. Executar routeros/17-hotspot-html-directory-template.rsc; ele só aponta o perfil default depois de confirmar login.html, alogin.html, status.html e error.html.

## Etapa 2 — certificados e acesso REST interno

1. Confirmar NTP sincronizado; executar routeros/11-time-sync-template.rsc somente se necessário.
2. Configurar IP Cloud/ACME e emitir certificado público com routeros/12-public-acme-certificate-template.rsc. O DNS/IP Cloud e a emissão precisam ser confirmados no aparelho.
3. Executar routeros/09-rest-certificate-template.rsc. Ele cria a CA interna e exporta somente router-ca.crt para usb1-part1/ernestonet/certs.
4. Revisar routeros/10-rest-user-template.rsc e executar com senha REST aleatória forte. A política write do RouterOS é ampla; a proteção depende de IP /32, firewall e HTTPS. Não é privilégio granular.
5. Executar routeros/13-hotspot-https-profile-template.rsc para associar o certificado público ao perfil Hotspot default.
6. Executar routeros/14-export-api-cert-template.rsc para exportar api.crt e api.key para o volume externo. Salvar uma cópia do script no roteador como usb1-part1/ernestonet/refresh-api-cert.rsc; executar routeros/15-schedule-cert-refresh-template.rsc somente depois de confirmar o caminho e o device-mode scheduler.

## Etapa 3 — VPN administrativa

O IP WAN observado é privado (192.168.1.178) atrás de outro roteador/NAT. Para WireGuard de entrada, configurar encaminhamento UDP/13231 no equipamento upstream se ele tiver IP público. Se a operadora usar CGNAT, conexão inbound direta não funciona e será necessário um endpoint VPN público externo.

1. Confirmar WAN e ausência de conflito com 10.77.77.0/24.
2. Gerar as chaves no app WireGuard do celular; colar somente a chave pública do celular no peerPublicKey de routeros/24-wireguard-admin-template.rsc.
3. Executar o template 24 somente depois de revisar firewall, WAN, DNS e certificado.
4. Confirmar handshake e acesso a https://<dns-ip-cloud>:8443/admin/login pela VPN. Verificar externamente que 8443 e serviços administrativos não estão expostos na WAN.

## Etapa 4 — configurar o Container local existente

A imagem já foi importada do TAR e o Container ernestonet já existe com root-dir rootfs-v2. O template 18 foi adaptado para RouterOS 7.20.8 e para esse Container: configura envlist e mounts persistentes sem recriar ou substituir o root-dir/TAR. RouterOS 7.20 usa mounts=; não copiar sintaxe mountlists= de versões 7.21+.

1. Criar perfil de usuário com routeros/01-hotspot-profile.rsc.
2. Confirmar que existem api.crt, api.key e router-ca.crt em usb1-part1/ernestonet/certs.
3. Confirmar que usuário REST hotspot-pix-service existe e que firewall limita o acesso a partir de 172.31.255.2.
4. Abrir routeros/18-create-local-container-template.rsc e preencher localmente: portalOrigin (origem HTTPS do DNS, sem porta/caminho), encryptionKey (Base64 de 32 bytes), ownerPhone, adminCIDRs (VPN) e routerPassword (a mesma senha criada no template 10; 32+ caracteres alfanuméricos).
5. Executar o script 18 apenas com Container parado. Ele valida ext4, rootfs-v2, TAR local, certificados, perfil e VETH; cria mounts data e certs, envlist e associa ao Container existente.
6. Revisar /container print detail, /container envs print detail e /container mounts print detail; não compartilhar valores secretos.
7. Executar routeros/19-start-local-container-template.rsc. Confirmar status=running, https://<dns-ip-cloud>:8443/healthz e acesso administrativo somente pela VPN.\n8. Executar routeros/25-existing-network-api-forwarding.rsc. Esse script acrescenta somente o encaminhamento local 8443, a regra REST interna e o Walled Garden; não recria bridge/VETH/NAT de saída. O webhook 8444 fica fechado por padrão.\n9. Revisar NAT/firewall e confirmar que TCP/8443 não está publicado na WAN. Se InfinitePay estiver ativa e houver IP público/port-forward upstream, habilite enableInfinitePayWebhook=true no template 25 e execute-o novamente. Sob CGNAT, mantenha false; o retorno do comprador ainda permite confirmação server-side.
8. Não executar routeros/22-update-container-template.rsc: esse atualizador é exclusivamente para futura migração a uma imagem GHCR e bloqueia Containers criados por TAR local.

## Etapa 5 — Hotspot e janela temporária

1. Confirmar LAN bridge, IP 192.168.88.1/24, DHCP ativo e AP ainda desconectado. O template 25 já deve ter liberado a API local no Walled Garden.
2. Executar routeros/20-hotspot-server-template.rsc somente depois de revisar a configuração da LAN. Ele cria o Hotspot na bridge.
3. Executar routeros/21-trial-10min-template.rsc. A janela temporária é de 10 minutos por MAC (trial-uptime 10m/3650d); não é plano gratuito.
4. Confirmar que o portal está no perfil default, HTTPS válido e o login CHAP funciona.
5. O plano pago é R$ 15,00 por 30 dias inicialmente. O owner pode alterar o preço no painel; novas cobranças usam o valor atualizado e pedidos existentes preservam o preço contratado. Três MACs persistentes e três sessões simultâneas por conta; sem limite artificial de banda.

## Etapa 6 — pagamentos e homologação

1. Cadastrar a conta principal com o telefone configurado em ADMIN_OWNER_PHONE; esse telefone define o owner na primeira inicialização.
2. Acessar /admin/login pela VPN. Configurar Mercado Pago com credenciais de teste e confirmar Pix via consulta server-side.
3. Administradores promovidos pelo owner têm acesso gratuito e permissões limitadas; apenas owner altera preço e credenciais de gateway.
4. InfinitePay exige Checkout Integrado ativado, InfiniteTag e API Key no painel. Não há sandbox; não realizar teste real sem autorização. Webhook exige TCP/8444 público e encaminhamento no upstream; CGNAT impede webhook inbound, mas o retorno do comprador pode disparar consulta server-side.
5. Testar cadastro, login, três dispositivos, rejeição do quarto, remoção de dispositivo, pagamento pendente, confirmação, renovação, preço alterado, expiração, bloqueio, reativação, reboot, perda de energia, backup e restauração.
6. Testar Android, iOS e Windows; MAC privado/aleatório, hostname DHCP, captive portal, certificado e retorno do checkout.
7. Conectar o AP em modo Bridge somente depois dos testes por cabo.

## Backup e atualização

- Backup manual: routeros/06-usb-backup-template.rsc; inclui estado, certificados, portal e TAR local. Copiar também para outro dispositivo físico.
- Não apagar rootfs-v2 nem TAR local.
- O atualizador 22 é somente para futura migração GHCR. A troca da imagem deve ter procedimento separado, backup verificado e plano de rollback.
- CI verde não prova que o E50UG físico, certificados, operadora, webhook ou pagamentos estão homologados.
