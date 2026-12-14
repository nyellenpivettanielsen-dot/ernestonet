# Implantação controlada no E50UG — RouterOS 7.24.8 (ambiente observado)

## Estado

O código contém portal Hotspot com cadastro e painel do cliente, serviço Go ARMv5, painel administrativo com identidade real de clientes/dispositivos/sessões/pagamentos, Mercado Pago Pix, InfinitePay Checkout, confirmação server-side, provisionamento e ledger de 30 dias. **Nada foi instalado nem homologado no E50UG físico.** Não aceitar pagamentos reais.

## Instalação por um único arquivo

Use `routeros/ernestonet-installer.rsc` como único ponto de entrada. Ele baixa da branch `main` somente os templates da fase pedida, guarda uma cópia no armazenamento interno e interrompe no fim da fase; não executa a instalação inteira de uma vez. Não usa os branches de instalação antigos, que miram RouterOS 7.20.8 e um runtime TAR local incompatíveis com o desenho atual (RouterOS 7.24.8 e imagem remota GHCR).

1. Baixe o arquivo do instalador no computador, revise-o e preencha localmente os valores de configuração/segredos marcados no início do arquivo. Não envie a cópia preenchida ao GitHub ou chat. O código precisa de internet, DNS funcional e relógio correto para baixar templates por HTTPS.
2. Envie somente `ernestonet-installer.rsc` ao MikroTik usando WinBox/WebFig. A primeira importação executa somente diagnóstico e grava os dois templates de diagnóstico no cache interno:

   ```routeros
   /import file-name=ernestonet-installer.rsc
   ```

3. Após revisar o diagnóstico, escolha cada fase explicitamente no terminal e importe novamente o mesmo arquivo:

   ```routeros
   :global enPhase "device-mode"
   /import file-name=ernestonet-installer.rsc
   ```

   Use nesta ordem, respeitando os bloqueios das seções seguintes:

   | Fase | Ação |
   | --- | --- |
   | `preflight` | Diagnósticos somente leitura |
   | `device-mode` | Solicita a ativação com confirmação física obrigatória |
   | `storage` | Cria diretórios depois da aprovação do volume e do backup |
   | `network` | Configura VETH, bridge, NAT e firewall após revisão da topologia |
   | `time` | Configura NTP |
   | `acme` | Sincroniza o horário e solicita o certificado público; aguarde emissão antes de avançar |
   | `profile` | Cria o perfil Hotspot necessário ao Container |
   | `rest` | Configura REST/certificados e agenda renovação |
   | `container` | Inicia o pull somente com GHCR publicado e runtime explicitamente aprovado |
   | `start` | Inicia o Container depois que o pull terminar |
   | `portal` | Ativa HTTPS, caminho do portal, servidor Hotspot, checkout e trial após copiar os arquivos e homologar a API |
   | `security` | Mostra as orientações manuais de segurança administrativa (não altera usuários) |
   | `backup`, `update`, `wireguard` | Operações opcionais de manutenção/acesso remoto |
   | `cleanup` | Redefine segredos em memória; depois remova manualmente o instalador do roteador |

   Para qualquer fase, troque `"device-mode"` pelo nome correspondente. O padrão ao iniciar sem variável é `preflight`. Use `:global enPhase "preflight"` para voltar ao diagnóstico. O instalador bloqueia fases que alteram o roteador fora de E50UG/ARM/RouterOS 7.24.8. Se uma fase falhar, corrija a causa antes de repeti-la; revise o conteúdo de `ernestonet-installer-modules` se precisar auditar o template baixado.

   As configurações são globais do RouterOS. Para valores ainda desconhecidos no primeiro uso (por exemplo, depois que a imagem for publicada), defina-os localmente antes da fase necessária; o opt-in de runtime só deve ser habilitado após aprovação:

   ```routeros
   :global enContainerImage "ghcr.io/nyellenpivettanielsen-dot/ernestonet:vMAJOR.MINOR.PATCH"
   :global enExternalRuntime "YES"
   :global enPhase "container"
   /import file-name=ernestonet-installer.rsc
   ```

   Senhas e dados pessoais devem ser preparados localmente, nunca colados no chat. Para evitar histórico do terminal, prefira definir esses valores no arquivo antes da primeira importação; globals já inicializados não são substituídos por uma nova edição do arquivo durante a mesma sessão.

   As instruções individuais dos templates nas etapas abaixo explicam o que cada fase faz; operacionalmente, execute a fase correspondente pelo instalador, não importe cada template separado.

**O instalador não aprova o armazenamento, não contorna a confirmação física, não publica a imagem, não migra Containers existentes e não substitui os testes no aparelho.** O opt-in para runtime externo começa como `NO`; só mude para `YES` depois de cumprir todos os pré-requisitos abaixo. Valores preenchidos ficam no arquivo enviado ao roteador até removê-lo; execute `cleanup` e apague o arquivo após concluir.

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

Portal, backend, estado, credenciais cifradas e certificados ficam no MikroTik. **Os templates atuais implementam somente runtime externo ext4; o perfil interno não está implementado.** Diagnóstico físico de 2026-12-14: Kingston DataTraveler G3 montado em `usb1-part1`, EXT4, USB 2.0 e aproximadamente 3,77 GB livres. EXT4 e espaço são pré-requisitos iniciais, não aprovação de runtime: faltam medição de desempenho/IOPS, estabilidade, persistência após reboot e restauração independente. A instalação deve parar enquanto nenhum volume externo for aprovado. Mercado Pago/InfinitePay, IP Cloud/Let's Encrypt, DNS e NTP são serviços externos inevitáveis; não existe VPS ou banco de aplicação externo.

## Etapa 0 — preservar e diagnosticar

1. Não resetar o MikroTik.
2. Preservar o conteúdo atual do Kingston e obter uma cópia externa verificada antes de qualquer operação destrutiva. Consultar `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`.
3. Executar somente a fase `preflight` pelo instalador por arquivo único.
4. Inspecionar ether ports, bridge ports, interface lists, DHCP client/server, pools, rotas, DNS, serviços, firewall, arquivos e discos.
5. Confirmar com o provedor DHCP, PPPoE, IP estático, VLAN ou vínculo de MAC.
6. Se já existir Container ou VETH em uso, interromper a instalação e validar o fluxo de atualização correspondente. O template 18 cria um Container novo e recusa uma VETH já associada.
7. Redigir números de série, MACs e IPs públicos antes de compartilhar o diagnóstico.

## Etapa 1 — avaliar armazenamento opcional e device-mode

1. Não presumir que a NAND interna seja suficiente nem impossível. O diagnóstico encontrou aproximadamente 104 MiB livres; comparar com rootfs extraído, dados, logs, temporários, staging e reserva RouterOS.
2. Se não houver unidade externa ext4 aprovada, parar. O runtime interno/NAND ainda não está implementado nos templates atuais.
3. Se houver unidade externa, avaliar filesystem ext4, capacidade, desempenho, estabilidade e persistência. O Kingston atualmente observado está em EXT4/USB 2.0. Não liberar runtime até medir desempenho/IOPS, validar estabilidade e persistência após reboot e testar restauração a partir de backup independente.
4. Qualquer reformatação ou conversão de filesystem é destrutiva, exige cópia externa verificada e autorização explícita. O instalador nunca formata automaticamente.
5. Se nenhum perfil passar, interromper antes de alterar o roteador e explicar o requisito pendente. Não fazer fallback silencioso.
6. Depois de um perfil aprovado, revisar o template de diretórios e instalar o pacote Container compatível com RouterOS 7.24.8/ARM.
7. Habilitar `hotspot=yes`, `container=yes` e `scheduler=yes` pela fase `device-mode`; seguir a confirmação física do device-mode.

## Etapa 2 — diretórios e portal

1. Depois de ext4 aprovado e backup externo verificado, executar a fase `storage`. Ela cria `<mountPoint>/ernestonet/{rootfs,tmp,data,certs,portal}` e copia a pasta Hotspot original sem alterar a origem.
2. Enviar para usb1-part1/ernestonet/portal os arquivos do diretório hotspot do GitHub, incluindo `login.html`, `account-portal.js`, `status.html`, `trial.html`, `pix-config.js`, `pix-checkout.js`, `device-registry.js`, `css/` e demais recursos locais. Copiar também o `alogin.html` da raiz do repositório para usb1-part1/ernestonet/portal/alogin.html. Preserve páginas padrão não incluídas no repositório.
3. Executar a fase `profile` para criar o perfil plano-30d com shared-users=3; session-timeout=0s, sem rate-limit. A validade absoluta vem do backend. O backend mantém no máximo três MACs registrados por conta; o quarto login é desconectado até que o cliente remova um aparelho antigo no painel da conta.
4. Não habilitar `trial` manualmente nesta etapa. Depois que o Container e o portal forem testados, a fase `portal` configura o caminho Hotspot/HTTPS, cria o servidor Hotspot e ativa a janela de pagamento de 10 minutos por MAC com reset de 3650 dias. Não é degustação nem crédito de 30 dias.

## Etapa 3 — relógio e certificado público

1. Configurar WAN/DNS.
2. Executar a fase `time` e confirmar NTP sincronizado.
3. Executar a fase `acme` para IP Cloud DDNS e Let's Encrypt ACME DNS-01. Não exige domínio comprado nem porta 80 aberta para sn.mynetname.net.
4. Aguardar certificado válido.
5. A fase `portal` associa hostname/certificado e acrescenta login-by=https preservando métodos existentes. Mantém https-redirect=no para evitar interceptação TLS de sites externos; o Hotspot anuncia captive portal por DHCP quando certificado e hostname estão válidos.

## Etapa 4 — rede privada e REST

1. Conferir LAN, WAN e endereços antes da fase `network`. Ela cria VETH/bridge privada 172.31.255.0/29, NAT, encaminhamento da API local 8443 e encaminhamento WAN isolado da porta 8444 para o webhook InfinitePay.
2. Depois do ACME válido e dos diretórios, executar a fase `rest`. Ela cria CA/certificado interno para Container → RouterOS REST, limita o serviço ao VETH, configura o usuário dedicado, exporta certificados para `<mountPoint>/ernestonet/certs` e agenda a renovação. O instalador salva automaticamente `refresh-api-cert.rsc` no volume aprovado; API, API-SSL, FTP, Telnet e WWW ficam desativados.

## Etapa 5 — VPN administrativa WireGuard

1. Configure IP Cloud e confirme que a conexão do provedor possui IP público alcançável ou encaminhamento UDP no modem upstream. CGNAT impede conexão WireGuard de entrada direta; nesse caso será necessário endpoint VPN público externo, ainda não incluído neste projeto.
2. No celular, instale o app WireGuard e gere um par de chaves. Configure somente a chave pública localmente no valor `enWireGuardPeerPublicKey` do instalador; nunca copie a chave privada para o roteador/GitHub/chat.
3. Revise WAN e LAN, sub-rede `10.77.77.0/24` e ausência de conflito. Execute a fase `wireguard` somente depois das fases `network` e `portal`. Ela abre apenas UDP/13231 para handshake, permite DNS pela VPN e encaminha TCP/8443 da VPN à API local; não publica painel/REST na WAN.
4. Copie a chave pública do servidor exibida pelo RouterOS para o peer do celular. Configure no app: Address `10.77.77.2/32`, DNS `192.168.88.1`, Endpoint `<IP público ou hostname IP Cloud>:13231`, AllowedIPs `192.168.88.1/32` e PersistentKeepalive `25`.
5. No template 18, mantenha `ADMIN_ALLOWED_CIDRS=10.77.77.0/24` (ou ajuste para a sub-rede VPN escolhida). Teste primeiro o handshake e depois `https://<dns-name-ip-cloud>:8443/admin/login` pelo celular com VPN ativa. Confirme que TCP/8443 não está acessível pela WAN.

## Etapa 6 — Container remoto GHCR em armazenamento externo

1. Ainda não há release/imagem GHCR publicada para instalação no roteador. Primeiro auditar e validar o código; depois publicar uma versão criando e enviando uma tag Git `vMAJOR.MINOR.PATCH`. O workflow `.github/workflows/release-container.yml` testa o serviço e publica a imagem ARMv5 no GHCR.
2. Depois da primeira publicação, configure o pacote `ernestonet` como Public em GitHub Packages. Sem isso o MikroTik não conseguirá baixar a imagem sem credenciais.
3. Confirme filesystem compatível e margem suficiente no armazenamento externo aprovado para pull, extração, dados e temporários. O Kingston EXT4 atual ainda não está aprovado: a interface USB 2.0 tem limite teórico de 60 MB/s, abaixo da referência de 100 MB/s sequenciais da documentação MikroTik; também faltam medições de IOPS, estabilidade, persistência e restauração.
4. A fase `container` exige ext4, 1 GiB livre e opt-in explícito `enExternalRuntime=YES`; não habilite esse opt-in para produção no Kingston USB 2.0. Preencha localmente no instalador a imagem/tag, `enOwnerPhone` com o telefone normalizado da conta principal e `enAdminCIDRs` conforme o desenho de VPN/firewall. Não existe `ADMIN_PASSWORD` global no modelo atual: cada pessoa usa sua própria conta e papel. A fase configura `registry-url=https://ghcr.io`, `tmpdir` e `root-dir` no volume externo e cria o Container com uma tag versionada publicada.
5. O template usa a sintaxe de mounts adotada para RouterOS observado 7.24.8 (`/container/mounts`, `mounts=` e `envlists=`; ainda requer validação por importação controlada); validar por importação de teste no aparelho antes de implantação. A documentação atual do RouterOS pode refletir sintaxe de versões posteriores.
6. O serviço usa mounts persistentes appRoot/data → /var/lib/hotspot e appRoot/certs → /certs. Tokens e API Keys não ficam no envlist; configurar o provedor ativo pelo painel /admin depois do primeiro start.
7. A senha REST, ADMIN_OWNER_PHONE e ADMIN_ALLOWED_CIDRS são configurações locais; nunca enviar credenciais reais ao GitHub ou chat. Se DATA_ENCRYPTION_KEY ficar vazia, o serviço gera uma chave aleatória e persiste em `state.json.key` no mesmo mount de dados; inclua esse arquivo em todos os backups junto com `state.json`. ADMIN_ALLOWED_CIDRS deve corresponder à sub-rede VPN administrativa.
8. Aguardar o pull/extract terminar com status=stopped e executar a fase `start`.
9. Confirmar status=running e https://<dns-name-ip-cloud>:8443/healthz.

Atualizações posteriores da imagem: seguir `docs/UPDATES.md` e executar a fase `update`. Esse mecanismo atualiza apenas a aplicação; RouterOS, pacote Container e configuração do Hotspot permanecem separados.

## Etapa 7 — configuração e teste

1. Configurar PORTAL_ORIGIN como https:// seguido do dns-name do IP Cloud.
2. Acessar /admin/login via HTTPS pela VPN WireGuard com a conta owner cadastrada e configurar Mercado Pago (Access Token) ou InfinitePay (ativar Checkout Integrado na conta e informar InfiniteTag e API Key). O provedor salvo por último fica ativo.
3. Executar a fase `portal` para criar o servidor Hotspot somente depois de confirmar IP e DHCP na LAN.
4. A fase `portal` libera apenas o checkout hospedado InfinitePay após o fim da janela temporária, sem liberar navegação geral, e ativa o trial de 10 minutos por MAC.
6. Conectar notebook por cabo à LAN e testar certificado, CORS, API, REST, cadastro com nome, painel do cliente, identificação de MAC/IP/hostname, login pago, janela de pagamento, Mercado Pago em sandbox e, se escolhido, InfinitePay com transação real de baixo valor (não existe sandbox).
7. Aprovar todos os testes de aceitação.
8. Somente depois conectar roteador Wi-Fi em AP/Bridge.

Procedimento de restauração: `docs/USB-BACKUP-RESTORE.md`.

## Webhook InfinitePay e CGNAT

O Container escuta o webhook em HTTPS TCP/8444 com um handler isolado que não expõe /admin nem as APIs de cliente. O template 08 encaminha somente essa porta da WAN. A URL padrão é `https://<dns-name-ip-cloud>:8444/api/v1/webhooks/infinitepay`; pode ser substituída por `INFINITEPAY_WEBHOOK_URL`. Confirme de uma rede externa que a porta está alcançável. Se a operadora usar CGNAT, a notificação de entrada não chegará; o comprador precisa retornar ao portal depois de pagar para que o backend consulte `/payment_check`. O aviso de estorno InfinitePay é unsigned e fica para revisão administrativa, não deve ser tratado como prova isolada.

## Backup USB

A fase `backup` cria `<mountPoint>/backups/<backupLabel>` com backup binário RouterOS criptografado e cópias recursivas de `data`, `certs`, `portal`, Hotspot original e script de renovação. Não copia `rootfs`: a imagem é recuperada do GHCR por tag versionada. Exige ext4 e senha definida localmente. Copie a pasta de backup para outro dispositivo/computador e valide hashes fora do roteador. A mesma unidade física não é uma segunda cópia de segurança.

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
