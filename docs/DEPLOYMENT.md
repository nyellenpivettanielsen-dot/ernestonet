# Implantação controlada no E50UG — RouterOS 7.20.8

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

Portal, backend, estado, credenciais cifradas e certificados ficam no MikroTik. O runtime, root-dir, tmpdir, dados e certificados são planejados em `flash/ernestonet` na NAND interna do E50UG. Pendrive/microSD é opcional e serve apenas para backup/exportação; nunca é requisito de funcionamento. Atenção: a MikroTik recomenda disco anexado e desaconselha Containers na memória interna. A execução no E50UG só será liberada após medir espaço livre, extração, I/O, desgaste e estabilidade. Consulte `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`. Mercado Pago/InfinitePay, IP Cloud/Let's Encrypt, DNS e NTP são serviços externos inevitáveis; não existe VPS ou banco de aplicação externo.

## Etapa 0 — preservar e diagnosticar

Para o fluxo assistido de uma importação, consulte [docs/ONE-CLICK-INSTALLER.md](ONE-CLICK-INSTALLER.md). O bootstrap automatiza apenas diagnóstico e tarefas seguras; não substitui as etapas de homologação descritas abaixo.

1. Não resetar o MikroTik.
2. Preservar o conteúdo atual do Kingston e obter uma cópia externa verificada antes de qualquer operação destrutiva. Consultar `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`.
3. Executar somente routeros/00-preflight.rsc.
4. Inspecionar ether ports, bridge ports, interface lists, DHCP client/server, pools, rotas, DNS, serviços, firewall, arquivos e discos.
5. Confirmar com o provedor DHCP, PPPoE, IP estático, VLAN ou vínculo de MAC.
6. Redigir números de série, MACs e IPs públicos antes de compartilhar o diagnóstico.

## Etapa 1 — preparar flash interna e device-mode

1. O alvo é `flash/ernestonet` na NAND interna. O instalador exige pelo menos 64 MiB livres como guarda inicial; o valor não substitui homologação.
2. Executar `routeros/23-usb-storage-preflight.rsc` (somente leitura) apenas para detectar mídia removível opcional para backup.
3. Antes de qualquer conversão destrutiva, copiar o conteúdo do Kingston para outro dispositivo/computador e verificar os arquivos por tamanho/hash.
4. FAT32 não será usado para rootfs de Container. Não há conversão ou formatação prevista.
5. O uso da NAND interna também é uma exceção a ser homologada: a documentação MikroTik recomenda disco anexado e evita flash interna para Containers.
6. O objetivo comercial não depende de mídia externa. Se a NAND não suportar o runtime com segurança, será necessário rever a arquitetura do backend, não obrigar o cliente a comprar USB.
7. Revisar template 16, espaço disponível e pacote Container compatível com RouterOS 7.20.8/ARM.
8. Habilitar `hotspot=yes`, `container=yes` e `scheduler=yes` com `routeros/07`; seguir a confirmação física do device-mode (toque breve no RESET, sem segurar para reset de fábrica).

## Etapa 2 — diretórios e portal

1. Depois de confirmar pelo menos 64 MiB livres na flash interna e realizar backup independente, executar `routeros/16-create-local-directories-template.rsc`. Ele prepara `flash/ernestonet/{rootfs,tmp,data,certs,portal,backups}` sem depender de USB/microSD.
2. Enviar para `flash/ernestonet/portal` os arquivos do diretório `hotspot` do GitHub, incluindo `login.html`, `account-portal.js`, `status.html`, `trial.html`, `pix-config.js`, `pix-checkout.js`, `device-registry.js`, `css/` e demais recursos locais. Copiar também `alogin.html` para `flash/ernestonet/portal/alogin.html`. Preserve páginas padrão não incluídas no repositório.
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
2. Executar routeros/09-rest-certificate-template.rsc. Cria ou reutiliza CA/certificado interno para Container → RouterOS REST e exporta somente a CA pública para `flash/ernestonet/certs/router-ca.crt`. O template exige diretório interno existente.
3. Executar routeros/10-rest-user-template.rsc. Usuário dedicado e serviço www-ssl limitado ao VETH; API, API-SSL, FTP, Telnet e WWW desativados.
4. Executar routeros/14-export-api-cert-template.rsc. Exporta `api.crt`/`api.key` para `flash/ernestonet/certs`. Só reinicia hotspot-pix-service se ele já estiver running e o fingerprint mudar; se o Container ainda não existir ou estiver parado, apenas exporta os arquivos.
5. Salvar uma cópia de routeros/14-export-api-cert-template.rsc como `flash/ernestonet/refresh-api-cert.rsc` e executar routeros/15-schedule-cert-refresh-template.rsc. O scheduler é atualizado sem duplicar entradas e requer scheduler=yes.

## Etapa 5 — VPN administrativa WireGuard

1. Configure IP Cloud e confirme que a conexão do provedor possui IP público alcançável ou encaminhamento UDP no modem upstream. CGNAT impede conexão WireGuard de entrada direta; nesse caso será necessário endpoint VPN público externo, ainda não incluído neste projeto.
2. No celular, instale o app WireGuard e gere um par de chaves. Cole somente a chave pública do celular no placeholder `peerPublicKey` de `routeros/24-wireguard-admin-template.rsc`; nunca copie a chave privada para o roteador/GitHub/chat.
3. Revise WAN e LAN, sub-rede `10.77.77.0/24` e ausência de conflito. Execute o template 24 somente depois dos templates 08 e 13. Ele abre apenas UDP/13231 para handshake, permite DNS pela VPN e encaminha TCP/8443 da VPN à API local; não publica painel/REST na WAN.
4. Copie a chave pública do servidor exibida pelo RouterOS para o peer do celular. Configure no app: Address `10.77.77.2/32`, DNS `192.168.88.1`, Endpoint `<IP público ou hostname IP Cloud>:13231`, AllowedIPs `192.168.88.1/32` e PersistentKeepalive `25`.
5. No template 18, mantenha `ADMIN_ALLOWED_CIDRS=10.77.77.0/24` (ou ajuste para a sub-rede VPN escolhida). Teste primeiro o handshake e depois `https://<dns-name-ip-cloud>:8443/admin/login` pelo celular com VPN ativa. Confirme que TCP/8443 não está acessível pela WAN.

## Etapa 6 — Container remoto GHCR na flash interna

1. Ainda não há release/imagem GHCR publicada para instalação no roteador. Primeiro auditar e validar o código; depois publicar uma versão criando e enviando uma tag Git `vMAJOR.MINOR.PATCH`. O workflow `.github/workflows/release-container.yml` testa o serviço e publica a imagem ARMv5 no GHCR.
2. Depois da primeira publicação, configure o pacote `ernestonet` como Public em GitHub Packages. Sem isso o MikroTik não conseguirá baixar a imagem sem credenciais.
3. Confirme filesystem compatível e margem suficiente no armazenamento externo aprovado para pull, extração, dados e temporários. O Kingston não será runtime; mídia removível fica reservada a backup opcional.
4. O template `routeros/18-create-local-container-template.rsc` exige pelo menos 64 MiB livres e opt-in explícito `enableInternalRuntime=YES`; não habilite esse opt-in para produção no Kingston USB 2.0. Preencha os placeholders apenas localmente, incluindo `ADMIN_OWNER_PHONE` com o telefone normalizado da conta principal cadastrada e `ADMIN_ALLOWED_CIDRS` conforme o desenho de VPN/firewall. Não existe `ADMIN_PASSWORD` global no modelo atual: cada pessoa usa sua própria conta e papel. Ele configura `registry-url=https://ghcr.io`, `tmpdir` e `root-dir` no volume externo e cria o Container com uma tag versionada publicada.
5. O template usa a sintaxe de mounts adotada para RouterOS 7.20.8 (`/container/mounts`, `mountlists=` e `envlists=`); validar por importação de teste no aparelho antes de implantação. A documentação atual do RouterOS pode refletir sintaxe de versões posteriores.
6. O serviço usa mounts persistentes appRoot/data → /var/lib/hotspot e appRoot/certs → /certs. Tokens e API Keys não ficam no envlist; configurar o provedor ativo pelo painel /admin depois do primeiro start.
7. A senha REST, DATA_ENCRYPTION_KEY, ADMIN_OWNER_PHONE e ADMIN_ALLOWED_CIDRS são configurações locais; nunca enviar credenciais reais ao GitHub ou chat. ADMIN_ALLOWED_CIDRS deve corresponder à sub-rede VPN administrativa.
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

Procedimento de restauração: `docs/USB-BACKUP-RESTORE.md` (mídia removível opcional).

## Webhook InfinitePay e CGNAT

O Container escuta o webhook em HTTPS TCP/8444 com um handler isolado que não expõe /admin nem as APIs de cliente. O template 08 encaminha somente essa porta da WAN. A URL padrão é `https://<dns-name-ip-cloud>:8444/api/v1/webhooks/infinitepay`; pode ser substituída por `INFINITEPAY_WEBHOOK_URL`. Confirme de uma rede externa que a porta está alcançável. Se a operadora usar CGNAT, a notificação de entrada não chegará; o comprador precisa retornar ao portal depois de pagar para que o backend consulte `/payment_check`. O aviso de estorno InfinitePay é unsigned e fica para revisão administrativa, não deve ser tratado como prova isolada.

## Backup USB

`routeros/06-usb-backup-template.rsc` cria um backup opcional na mídia removível detectada, com backup binário RouterOS criptografado e cópias recursivas dos diretórios de dados, certificados e portal. Não copia `rootfs`: a imagem é recuperada do GHCR por tag versionada. Defina label e senha localmente. Sem mídia removível, o runtime continua independente; copie o backup para outro dispositivo e valide sua integridade. A mesma unidade física não é uma segunda cópia de segurança.

## Bloqueios que exigem hardware

- tipo real de WAN e portas WAN/LAN;
- pacote Container compatível e espaço após extração;
- confirmação física device-mode;
- certificado IP Cloud emitido e exportado;
- IP administrativo separado dos clientes;
- restauração do backup USB;
- testes reais de queda de energia, reboot, NTP, Mercado Pago, InfinitePay, webhook público/CGNAT e chargeback.

USB/microSD não é requisito de runtime. A mídia removível, quando presente, serve apenas a backup/exportação. O uso de Container na flash interna é uma exceção não recomendada pelo fabricante e depende de homologação; se não for viável, redesenhar o backend sem impor USB ao cliente. Alimentação estável/UPS é recomendada.

**A PR #2 foi integrada à branch `main`. Isso consolida o código, não declara produção: não aceitar pagamentos reais antes de homologar o E50UG físico e concluir todos os testes de aceitação.**
