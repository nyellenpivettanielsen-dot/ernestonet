# Estado de implementação — ErnestoNet

Atualizado em 15/12/2026 (código + diagnóstico físico informado pelo operador).

## O que existe no código

- Portal Hotspot com cadastro, login por telefone **ou** nome de usuário (mesma senha), painel de cliente, consulta e gestão de dispositivos. O telefone continua aceito após a criação do username e segue como identificador técnico do Hotspot/RouterOS.
- Serviço local Go, preparado para `linux/arm/v5`; cadastro verifica unicidade de username sem diferenciar maiúsculas/minúsculas e mantém compatibilidade com contas antigas que só possuem telefone.
- Mercado Pago Pix com confirmação server-side e validação de identidade/valor.
- InfinitePay Checkout com retorno do comprador e webhook HTTPS isolado; confirmação server-side via consulta ao provedor.
- Plano padrão de R$ 15,00 por 30 dias, preço editável e persistido.
- Até três dispositivos por conta e até três sessões simultâneas.
- Janela RouterOS de 10 minutos por MAC para acesso ao portal e pagamento.
- Painel administrativo, bloqueio/liberação, promoção/rebaixamento de administradores e acesso remoto planejado via WireGuard.
- Backup/restauração e workflows GitHub Actions.

## Simplificação da instalação

- Criado `routeros/BOOTSTRAP-ONLINE.rsc` e `docs/ONE-COMMAND-INSTALL.md`: um comando no Terminal do WinBox baixa por HTTPS validado 37 arquivos RouterOS e do portal, incluindo `alogin.html`, `api.json` e o orquestrador. Ao final, importa o orquestrador automaticamente para executar somente o preflight seguro e salvar `INSTALL-STATE.txt`; não aplica configuração de rede/serviços nem apaga dados.
- O bootstrap baixa arquivos operacionais de um commit fixo (`ff33b4eb2f2ca50165a93cb64b3656125ffd6efb`) para tornar o pacote reprodutível.
- `routeros/INSTALAR-ERNESTONET.rsc` agora é o ponto de entrada do orquestrador: valida o staging/alvo, coleta contagens de configuração, classifica rede existente versus candidata limpa e grava checkpoint persistente. Continua sendo somente preflight; ainda não aplica as fases de instalação.
- Criado `routeros/modules/01-rede-base-limpa.rsc`, primeiro módulo interno para a topologia definida: WAN DHCP em ether1 e LAN ether2–ether5 em bridge.
- O módulo de rede exige configuração limpa, configura DHCP/DNS/NAT e firewall básico e restringe administração IP à LAN. Agora permite preparar a LAN sem lease WAN: cria o DHCP client em `ether1`, continua com a LAN enquanto a WAN está desconectada e verifica conflito `192.168.88.0/24` se já houver lease. Se a WAN estiver offline, a verificação de conflito deverá ser repetida após conectá-la. Ele ainda não está integrado ao arquivo de entrada e não foi executado em hardware.
- A inicialização do serviço falha se `ADMIN_ALLOWED_CIDRS` estiver vazio, e a verificação de IP administrativo também nega acesso quando a allowlist está ausente. Antes, a lista vazia permitia acesso administrativo de qualquer IP. Há testes automatizados para ambas as proteções fail-closed.
- O template 20 cria um perfil de servidor dedicado (`ernestonet-server-profile`), separado do perfil de usuários `plano-30d`, valida IP LAN e DHCP ativo e não presume o perfil `default`. Os templates 13, 17 e 21 identificam o perfil realmente associado ao servidor Hotspot da bridge, em vez de presumir o nome `default`; interrompem se não houver exatamente um servidor nessa interface. O template 17 também consulta o filesystem com `/disk get ... fs` e bloqueia se não for ext4.
- O validador estático de paths foi ampliado para verificar esses dois contratos de segurança; ele não é um parser RouterOS.
- Corrigida a divergência de diretórios: os templates 09, 14, 15, 16, 17 e 18 agora apontam para `usb1-part1/ernestonet` e suas subpastas persistentes. Isso corrige a inconsistência anterior entre NAND e USB; ainda requer validação de sintaxe e execução no RouterOS.
- README e guia de implantação foram alinhados à topologia e deixam explícito que o módulo não é um instalador completo. A preparação de rede pode ocorrer offline, mas o bootstrap que baixa os arquivos do GitHub continua exigindo internet em algum momento.
- **Instalação automática completa em um único comando ainda não implementada.** A próxima entrega deve implementar etapas idempotentes com retomada, mas só após validação da sintaxe RouterOS e da segurança de cada módulo.

## Padrão de conta principal solicitado

- Requisito de configuração: o nome de usuário da conta proprietária/administradora principal deve ser **`ernesto`**. O assistente de instalação deverá criar ou reservar esse usuário e solicitar a definição/alteração da senha de forma privada. Não gravar senha padrão universal, senha real ou segredo no repositório público. A conta owner deve continuar vinculada ao mecanismo `ADMIN_OWNER_PHONE` exigido pelo serviço até que a implementação seja alterada e testada para suportar username como identificador primário.

## Diagnóstico físico atualizado — 15/12/2026

Coleta feita no E50UG com RouterOS 7.24.8:

- USB Kingston `usb1-part1` agora confirmado como ext4, montado gravável, ~3,93 GB totais/~3,77 GB livres. Desempenho e estabilidade ainda não homologados.
- Pacote `container` 7.24.8 instalado.
- `hotspot-pix-service` está parado, com `start-on-boot=no`, `restart-policy=no`, `remote-image` vazio e `image-id` vazio. O TAR local existe (~6,5 MiB), mas a imagem ainda não foi validada/importada de forma comprovada.
- `root-dir`, `tmpdir`, envlist e mountlists estão referenciados no Container; os dois volumes nomeados apontam para `/certs` e `/var/lib/hotspot`.
- Rede privada `br-pix`/`veth-pix` configurada em `172.31.255.0/29`; o VETH está inativo enquanto o Container permanece parado.
- CA REST interna aparece confiável; certificado de servidor tem SAN IP `172.31.255.1`. Falta verificar o serviço `www-ssl`, o certificado efetivamente associado e a validação TLS pelo Container.
- Certificado ACME público cobre `hme0b2p34as.sn.mynetname.net`, mas `PORTAL_ORIGIN` está definido como `https://login.ernestonet.local`; corrigir a divergência de hostname/SAN antes da ativação.
- DHCP client `client1` está associado à bridge `bridge` e permanece `searching...`; não há lease WAN. DNS não mostra servidores estáticos ou dinâmicos, e a tabela de rotas apresentada não contém rota padrão ativa.
- IP `192.168.88.1/24` da bridge está desabilitado; a bridge `bridge` contém `ether1` junto com `ether2`–`ether5`. A topologia atual não fornece WAN DHCP funcional na coleta.
- `ether1` está incluída na bridge `bridge`, e o DHCP client está rodando sobre essa bridge, mas sem lease. A topologia planejada é WAN DHCP em `ether1` separada da LAN `ether2`–`ether5`. Não alterar remotamente sem preservar o acesso administrativo.
- O usuário REST dedicado ainda recebe `write` amplo no RouterOS; o limite é aplicado por IP de origem, TLS, firewall e isolamento da VETH. Isso não equivale a privilégio restrito ao Hotspot e permanece risco residual.
- `www-ssl` está habilitado na porta 443 com certificado `ernestonet-rest-server`, limitado a `172.31.255.2/32`; serviço `www` HTTP porta 80 também aparece habilitado sem restrição de origem na saída. O grupo `hotspot-pix-rest` possui `read,write,api,rest-api` e não possui políticas administrativas como `!sensitive`? A coleta mostra `!sensitive`; revisar o princípio do menor privilégio. Firewall permite explicitamente `172.31.255.2` para `172.31.255.1:443`, e o NAT possui masquerade para a lista WAN, mas a lista WAN/saída ainda depende de corrigir a topologia.
- `DATA_ENCRYPTION_KEY` vazia: o comportamento documentado do serviço é gerar e persistir chave em `state.json.key`; preservar esse arquivo junto com `state.json`. Não concluir falha apenas pelo valor vazio.
- A passphrase TLS foi exposta na saída enviada; rotacionar o segredo no equipamento e evitar copiá-lo para issues, logs ou Git.

Os itens acima são observações, não homologação. Nenhum teste de rede, TLS, REST, imagem, pagamento ou persistência foi aprovado por essa coleta.

## Próximos blocos necessários

- O login por telefone ou username está implementado na branch `feature/phone-or-username-login`, com testes automatizados. O checkout continua usando telefone como identificador de cobrança/Hotspot; o painel aceita username e traduz a conta para o telefone técnico do RouterOS.

1. Integrar a rede base ao orquestrador de entrada e validar detecção de conflito WAN/LAN.
2. Automatizar Device Mode com pausa e instrução para confirmação física.
3. Selecionar/baixar pacote Container correto para RouterOS e arquitetura.
4. Validar armazenamento e preparar diretórios sem formatar ou apagar dados.
5. Validar a sequência de certificados, REST, imagem ARMv5, variáveis e volumes persistentes (os caminhos foram alinhados, mas a execução ainda não foi homologada).
6. Instalar portal, Hotspot, trial, Walled Garden e WireGuard.
7. Criar fluxo seguro para inserir credenciais e dados do proprietário.
8. Implementar testes por fase, recuperação e relatório final.

## Ainda não comprovado no E50UG físico

- Sintaxe de todos os comandos do módulo de rede na versão RouterOS instalada.
- Obtenção de lease DHCP na WAN, rota padrão, DNS funcional e saída para internet.
- Separação segura de `ether1` (WAN) da bridge LAN e recuperação de acesso WinBox.
- Login owner com username `ernesto` e fluxo de senha privada no assistente.
- Device Mode e confirmação física.
- Adequação da NAND/USB (espaço, I/O/IOPS, estabilidade e persistência).
- WAN DHCP real, bridge, DHCP, NAT e firewall.
- Certificado IP Cloud/ACME e renovação.
- TLS do Container para RouterOS REST.
- Captive portal em Android/iOS/Windows.
- Limite real de três dispositivos.
- Pagamentos com credenciais e confirmação real.
- Persistência após reboot/queda de energia e restauração independente.
- VPN/CGNAT e acesso remoto.

## Condição de produção

Não aceitar pagamentos reais até concluir a homologação física e todos os itens de `docs/ACCEPTANCE-TESTS.md`. Não formatar discos nem habilitar gateways reais automaticamente.


## Assistente de configuração do provedor — primeira interface

- Criada página autenticada `/admin/setup`, servida pelo próprio serviço local.
- Painel administrativo inclui link “Configurar provedor”.
- Fluxo guiado em seis etapas: identidade comercial, internet/WAN/LAN/Wi-Fi, planos, proprietário, pagamentos/acesso remoto/backup e revisão.
- Permite gerar arquivo JSON de planejamento sem incluir senhas, tokens ou chaves.
- Valores iniciais editáveis: provedor ErnestoNet, usuário sugerido `ernestogm`, R$ 15,00, 30 dias, 3 dispositivos e janela temporária de 10 minutos.
- O formulário não persiste credenciais nem aplica mudanças no RouterOS. O arquivo exportado define `mode=planning_only` e `apply_changes=false`.
- O SSID é tratado como configuração do AP externo quando o AP está em bridge; não se promete alterar rádios/APs sem integração suportada.
- A rota é protegida pela autenticação administrativa e pelas restrições de IP já aplicadas ao painel.
- Teste automatizado verifica conteúdo essencial, cabeçalhos no-store e ausência de senha fixa.
- **Limite atual:** ainda faltam leitura de inventário ao vivo integrada ao wizard, salvamento seguro do rascunho, análise automática de conflitos, execução dos módulos RouterOS, credenciais secretas por canal protegido, backup verificado e rollback. Esta entrega é a primeira interface funcional de planejamento, não o instalador completo.
