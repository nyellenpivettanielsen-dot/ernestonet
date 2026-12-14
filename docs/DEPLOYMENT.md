# Implantação controlada no E50UG — RouterOS 7.24.8 (ambiente observado)

## Estado

O código contém portal Hotspot com cadastro e painel do cliente, serviço Go ARMv5, painel administrativo com identidade real de clientes/dispositivos/sessões/pagamentos, Mercado Pago Pix, InfinitePay Checkout, confirmação server-side, provisionamento e ledger de 30 dias. **Nada foi instalado nem homologado no E50UG físico.** Não aceitar pagamentos reais.

## Arquitetura

```text
Internet Ethernet do provedor
          |
          v
MikroTik E50UG — WAN, LAN, DHCP/DNS, firewall, Hotspot e Container Pix
          |
          v
Roteador Wi-Fi em AP/Bridge — sem DHCP/NAT próprios
          |
          v
Clientes
```

Portal, backend, estado, credenciais cifradas e certificados ficam no MikroTik. A unidade externa é opcional: avaliar o perfil interno mesmo sem mídia conectada e avaliar o perfil externo se USB/SSD estiver presente. O perfil interno só passa após comprovação de espaço, margem operacional, I/O, persistência e recuperação. O perfil externo exige ext4 e aprovação por medições. Diagnóstico físico de 2026-12-14: Kingston DataTraveler G3 montado em `usb1-part1`, EXT4, USB 2.0 e aproximadamente 3,77 GB livres. EXT4 e espaço são pré-requisitos iniciais, não aprovação de runtime: faltam medição de desempenho/IOPS, estabilidade, persistência após reboot e restauração independente. Mídia externa não é obrigatória se outro perfil de armazenamento for comprovadamente aprovado. Mercado Pago/InfinitePay, IP Cloud/Let's Encrypt, DNS e NTP são serviços externos inevitáveis; não existe VPS ou banco de aplicação externo.

## Etapa 0 — preservar e diagnosticar

1. Não resetar o MikroTik.
2. Preservar o conteúdo atual do Kingston e obter uma cópia externa verificada antes de qualquer operação destrutiva. Consultar `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`.
3. Executar somente routeros/00-preflight.rsc.
4. Inspecionar ether ports, bridge ports, interface lists, DHCP client/server, pools, rotas, DNS, serviços, firewall, arquivos e discos.
5. Confirmar com o provedor DHCP, PPPoE, IP estático, VLAN ou vínculo de MAC.
6. Redigir números de série, MACs e IPs públicos antes de compartilhar o diagnóstico.

## Etapa 1 — avaliar armazenamento opcional e device-mode

1. Não presumir que a NAND interna seja suficiente nem impossível. O diagnóstico encontrou aproximadamente 104 MiB livres; comparar com rootfs extraído, dados, logs, temporários, staging e reserva RouterOS.
2. Se não houver unidade externa, avaliar o perfil interno com testes de espaço, I/O, escrita, persistência, reboot e recuperação. Prosseguir somente com PASS.
3. Se houver unidade externa, avaliar filesystem ext4, capacidade, desempenho, estabilidade e persistência. O Kingston atualmente observado está em EXT4/USB 2.0. Não liberar runtime até medir desempenho/IOPS, validar estabilidade e persistência após reboot e testar restauração a partir de backup independente.
4. Qualquer reformatação ou conversão de filesystem é destrutiva, exige cópia externa verificada e autorização explícita. O instalador nunca formata automaticamente.
5. Se nenhum perfil passar, interromper antes de alterar o roteador e explicar o requisito pendente. Não fazer fallback silencioso.
6. Depois de um perfil aprovado, revisar o template de diretórios e instalar o pacote Container compatível com RouterOS 7.24.8/ARM.
7. Habilitar `hotspot=yes`, `container=yes` e `scheduler=yes` com `routeros/07`; seguir a confirmação física do device-mode.

## Etapa 2 — diretórios e portal

1. Depois de ext4 aprovado e backup externo verificado, executar `routeros/16-create-local-directories-template.rsc`. Ele cria `usb1-part1/ernestonet/{rootfs,tmp,data,certs,portal}` e copia a pasta Hotspot original sem alterar a origem.
2. Enviar para usb1-part1/ernestonet/portal os arquivos do diretório hotspot do GitHub, incluindo `login.html`, `account-portal.js`, `status.html`, `trial.html`, `pix-config.js`, `pix-checkout.js`, `device-registry.js`, `css/` e demais recursos locais. Copiar também o `alogin.html` da raiz do repositório para usb1-part1/ernestonet/portal/alogin.html. Preserve páginas padrão não incluídas no repositório.
3. Executar routeros/17-hotspot-html-directory-template.rsc para apontar o perfil Hotspot à cópia.
4. Criar o perfil plano-30d com shared-users=3; session-timeout=0s, sem rate-limit. A validade absoluta vem do backend. O backend mantém no máximo três MACs registrados por conta; o quarto login é desconectado até que o cliente remova um aparelho antigo no painel da conta.
5. Não habilitar `trial` manualmente nesta etapa. Depois de criar o servidor Hotspot na etapa 6, executar `routeros/21-trial-10min-template.rsc`; ele ativa a janela de pagamento de 10 minutos por MAC e reset de 3650 dias. Não é degustação nem crédito de 30 dias.

## Etapa 3 — relógio e certificado público

1. Configurar WAN/DNS.
2. Executar routeros/11-time-sync-template.rsc e confirmar NTP sincronizado.
3. Executar routeros/12-public-acme-certificate-template.rsc para IP Cloud DDNS e Let's Encrypt ACME DNS-01. Não exige domínio comprado nem porta 80 aberta para sn.mynetname.net.
4. Aguardar certificado válido.
5. Executar routeros/13-hotspot-https-profile-template.rsc. Associa hostname/certificado e acrescenta login-by=https preservando métodos existentes. Mantém https-redirect=no para evitar interceptação TLS de sites externos; o Hotspot anuncia captive portal por DHCP quando certificado e hostname estão válidos.

## Etapa 4 — rede privada e REST

1. Conferir LAN, WAN e endereços antes do template 08. Ele cria VETH/bridge privada 172.31.255.0/29, NAT, encaminhamento da API local 8443 e encaminhamento WAN isolado da porta 8444 para o webhook InfinitePay.
2. Executar routeros/09-rest-certificate-template.rsc. Cria CA/certificado interno para Container → RouterOS REST e exporta somente a CA pública para usb1-part1/ernestonet/certs/router-ca.crt.
3. Executar routeros/10-rest-user-template.rsc. Usuário dedicado e serviço www-ssl limitado ao VETH; API, API-SSL, FTP, Telnet e WWW desativados.
4. Executar routeros/14-export-api-cert-template.rsc. Exporta api.crt/api.key para usb1-part1/ernestonet/certs e reinicia Container somente quando fingerprint mudar.
5. Salvar esse script no RouterOS como usb1-part1/ernestonet/refresh-api-cert.rsc e executar routeros/15-schedule-cert-refresh-template.rsc. Requer scheduler=yes.

## Etapa 5 — VPN administrativa WireGuard

1. Configure IP Cloud e confirme que a conexão do provedor possui IP público alcançável ou encaminhamento UDP no modem upstream. CGNAT impede conexão WireGuard de entrada direta; nesse caso será necessário endpoint VPN público externo, ainda não incluído neste projeto.
2. No celular, instale o app WireGuard e gere um par de chaves. Cole somente a chave pública do celular no placeholder `peerPublicKey` de `routeros/24-wireguard-admin-template.rsc`; nunca copie a chave privada para o roteador/GitHub/chat.
3. Revise WAN e LAN, sub-rede `10.77.77.0/24` e ausência de conflito. Execute o template 24 somente depois dos templates 08 e 13. Ele abre apenas UDP/13231 para handshake, permite DNS pela VPN e encaminha TCP/8443 da VPN à API local; não publica painel/REST na WAN.
4. Copie a chave pública do servidor exibida pelo RouterOS para o peer do celular. Configure no app: Address `10.77.77.2/32`, DNS `192.168.88.1`, Endpoint `<IP público ou hostname IP Cloud>:13231`, AllowedIPs `192.168.88.1/32` e PersistentKeepalive `25`.
5. No template 18, mantenha `ADMIN_ALLOWED_CIDRS=10.77.77.0/24` (ou ajuste para a sub-rede VPN escolhida). Teste primeiro o handshake e depois `https://<dns-name-ip-cloud>:8443/admin/login` pelo celular com VPN ativa. Confirme que TCP/8443 não está acessível pela WAN.

## Etapa 6 — Container remoto GHCR em armazenamento externo

1. Ainda não há release/imagem GHCR publicada para instalação no roteador. Primeiro auditar e validar o código; depois publicar uma versão criando e enviando uma tag Git `vMAJOR.MINOR.PATCH`. O workflow `.github/workflows/release-container.yml` testa o serviço e publica a imagem ARMv5 no GHCR.
2. Depois da primeira publicação, configure o pacote `ernestonet` como Public em GitHub Packages. Sem isso o MikroTik não conseguirá baixar a imagem sem credenciais.
3. Confirme filesystem compatível e margem suficiente no armazenamento externo aprovado para pull, extração, dados e temporários. O Kingston EXT4 atual ainda não está aprovado: a interface USB 2.0 tem limite teórico de 60 MB/s, abaixo da referência de 100 MB/s sequenciais da documentação MikroTik; também faltam medições de IOPS, estabilidade, persistência e restauração.
4. O template `routeros/18-create-local-container-template.rsc` exige ext4, 1 GiB livre e opt-in explícito `enableExternalRuntime=YES`; não habilite esse opt-in para produção no Kingston USB 2.0. Preencha os placeholders apenas localmente, incluindo `ADMIN_OWNER_PHONE` com o telefone normalizado da conta principal cadastrada e `ADMIN_ALLOWED_CIDRS` conforme o desenho de VPN/firewall. Não existe `ADMIN_PASSWORD` global no modelo atual: cada pessoa usa sua própria conta e papel. Ele configura `registry-url=https://ghcr.io`, `tmpdir` e `root-dir` no volume externo e cria o Container com uma tag versionada publicada.
5. O template usa a sintaxe de mounts adotada para RouterOS observado 7.24.8 (`/container/mounts`, `mounts=` e `envlists=`; ainda requer validação por importação controlada); validar por importação de teste no aparelho antes de implantação. A documentação atual do RouterOS pode refletir sintaxe de versões posteriores.
6. O serviço usa mounts persistentes appRoot/data → /var/lib/hotspot e appRoot/certs → /certs. Tokens e API Keys não ficam no envlist; configurar o provedor ativo pelo painel /admin depois do primeiro start.
7. A senha REST, ADMIN_OWNER_PHONE e ADMIN_ALLOWED_CIDRS são configurações locais; nunca enviar credenciais reais ao GitHub ou chat. Se DATA_ENCRYPTION_KEY ficar vazia, o serviço gera uma chave aleatória e persiste em `state.json.key` no mesmo mount de dados; inclua esse arquivo em todos os backups junto com `state.json`. ADMIN_ALLOWED_CIDRS deve corresponder à sub-rede VPN administrativa.
8. Aguardar o pull/extract terminar com status=stopped e executar `routeros/19-start-local-container-template.rsc`.
9. Confirmar status=running e https://<dns-name-ip-cloud>:8443/healthz.

Atualizações posteriores da imagem: seguir `docs/UPDATES.md` e executar `routeros/22-update-container-template.rsc`. Esse mecanismo atualiza apenas a aplicação; RouterOS, pacote Container e configuração do Hotspot permanecem separados.

## Etapa 7 — configuração e teste

1. Configurar PORTAL_ORIGIN como https:// seguido do dns-name do IP Cloud.
2. Acessar /admin/login via HTTPS pela VPN WireGuard com a conta owner cadastrada e configurar Mercado Pago (Access Token) ou InfinitePay (ativar Checkout Integrado na conta e informar InfiniteTag e API Key). O provedor salvo por último fica ativo.
3. Criar o servidor Hotspot com routeros/20-hotspot-server-template.rsc somente depois de confirmar IP e DHCP na LAN.
4. Executar `routeros/03-walled-garden-mercadopago.rsc`; ele libera apenas o checkout hospedado InfinitePay após o fim da janela temporária, sem liberar navegação geral.
5. Executar `routeros/21-trial-10min-template.rsc` para ativar a janela temporária de pagamento de 10 minutos por MAC (aproximadamente uma vez por aparelho).
6. Conectar notebook por cabo à LAN e testar certificado, CORS, API, REST, cadastro com nome, painel do cliente, identificação de MAC/IP/hostname, login pago, janela de pagamento, Mercado Pago em sandbox e, se escolhido, InfinitePay com transação real de baixo valor (não existe sandbox).
7. Aprovar todos os testes de aceitação.
8. Somente depois conectar roteador Wi-Fi em AP/Bridge.

Procedimento de restauração: `docs/USB-BACKUP-RESTORE.md`.

## Webhook InfinitePay e CGNAT

O Container escuta o webhook em HTTPS TCP/8444 com um handler isolado que não expõe /admin nem as APIs de cliente. O template 08 encaminha somente essa porta da WAN. A URL padrão é `https://<dns-name-ip-cloud>:8444/api/v1/webhooks/infinitepay`; pode ser substituída por `INFINITEPAY_WEBHOOK_URL`. Confirme de uma rede externa que a porta está alcançável. Se a operadora usar CGNAT, a notificação de entrada não chegará; o comprador precisa retornar ao portal depois de pagar para que o backend consulte `/payment_check`. O aviso de estorno InfinitePay é unsigned e fica para revisão administrativa, não deve ser tratado como prova isolada.

## Backup USB

`routeros/06-usb-backup-template.rsc` cria `usb1-part1/backups/<backupLabel>` com backup binário RouterOS criptografado e cópias recursivas de `data`, `certs`, `portal`, Hotspot original e script de renovação. Não copia `rootfs`: a imagem é recuperada do GHCR por tag versionada. O script exige ext4 e senha definida localmente. Copie a pasta de backup para outro dispositivo/computador e valide hashes fora do roteador. A mesma unidade física não é uma segunda cópia de segurança.

## Bloqueios que exigem hardware

- tipo real de WAN e portas WAN/LAN;
- pacote Container compatível e espaço após extração;
- confirmação física device-mode;
- certificado IP Cloud emitido e exportado;
- IP administrativo separado dos clientes;
- restauração do backup USB;
- testes reais de queda de energia, reboot, NTP, Mercado Pago, InfinitePay, webhook público/CGNAT e chargeback.

O Kingston EXT4/USB 2.0 atual ainda não está aprovado para runtime. Conclua medições de desempenho/IOPS, estabilidade, persistência após reboot e teste de restauração independente antes de considerar seu uso. Alimentação estável/UPS é recomendada.

**A PR #2 foi integrada à branch `main`. Isso consolida o código, não declara produção: não aceitar pagamentos reais antes de homologar o E50UG físico e concluir todos os testes de aceitação.**
