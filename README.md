# ErnestoNet — MikroTik E50UG

Portal cativo para vender acesso à internet, com meta de executar diretamente no MikroTik E50UG / RouterOS 7.20.x.

## Requisito obrigatório

A versão final deve funcionar no próprio roteador, sem VPS, sem Container Linux e sem unidade USB/SSD para executar a aplicação. O GitHub é apenas repositório de código e distribuição. Mercado Pago/InfinitePay continuam sendo serviços externos de pagamento; DNS, NTP e emissão de certificado são serviços auxiliares.

**Não confundir a meta com o estado atual:** a implementação existente em `main` usa backend Go em Container. A branch `architecture/native-routeros-only` é uma migração em andamento. Ainda não existe uma versão nativa completa nem homologada.

## Funcionalidades que não podem ser perdidas

- Cadastro com nome, telefone, e-mail e senha.
- Login e painel do cliente.
- Plano inicial de R$ 15,00 por 30 dias, com preço alterável pelo owner; pedidos já criados mantêm o preço original.
- Até três aparelhos/MACs por conta e até três sessões simultâneas.
- Janela temporária de 10 minutos por MAC para concluir pagamento.
- Mercado Pago Pix e InfinitePay, com confirmação feita pelo próprio roteador consultando o provedor; navegador e webhook isolado nunca aprovam pagamento.
- Renovação, expiração, bloqueio, remoção de aparelhos e reconciliação de cobranças.
- Painel administrativo com clientes, dispositivos, sessões, pagamentos e preço.
- Owner pode promover/rebaixar administradores; administradores promovidos têm acesso gratuito e permissões limitadas.
- Acesso administrativo remoto por WireGuard, com firewall restritivo.

## Implementação e honestidade do estado

HTML/CSS/JavaScript podem ser hospedados no Hotspot. RouterOS oferece Hotspot, scripts, scheduler, ferramentas HTTPS e armazenamento local, mas não é um servidor de aplicação geral. As limitações para autenticação de contas próprias, persistência transacional, criptografia de segredos, APIs web administrativas e processamento concorrente precisam ser provadas no RouterOS 7.20.x.

**Não remover o backend atual nem publicar uma versão como funcional enquanto cada requisito acima não tiver substituto nativo testado.** Se uma função não puder ser implementada com segurança apenas no RouterOS, registrar o bloqueio em vez de simular a função no navegador.

## Estado

- [x] Requisito de execução local sem Container/USB runtime registrado.
- [x] Implementação antiga preservada na branch principal.
- [x] Auditoria somente leitura do equipamento adicionada em `routeros/30-native-capability-audit.rsc`.
- [x] Bloqueio de endpoints HTTP dinâmicos documentado em `docs/NATIVE-HTTP-ENDPOINT-BLOCKER.md`.
- [x] Script de prova nao destrutiva para JSON e HTTPS outbound criado em `routeros/31-native-primitives-probe.rsc` (execucao fisica pendente).
- [x] Template de trial corrigido para `trial-uptime=10m/3650d` (sintaxe do RouterOS 7.20.x); nao sobrescreve `login-by` e exige ativacao manual preservando os metodos existentes.
- [x] CI nativo separado criado em `.github/workflows/routeros-native-ci.yml`.
- [x] CI legado impedido de construir/publicar imagem Container em pull requests; publicacao restrita a push em `main`.
- [ ] Executar a prova no E50UG e registrar resultado; isso ainda nao valida credenciais, persistencia transacional ou gateways.
- [ ] Implementação nativa de cadastro/autenticação e dados.
- [ ] Implementação nativa de pagamentos e confirmação.
- [ ] Painéis, papéis e gerenciamento remoto.
- [ ] Testes de aceitação completos no E50UG físico.

Consulte [inventário do que já existe para reaproveitar](docs/REUSE-INVENTORY.md), [relatório de exposição de credenciais](docs/SECRET-EXPOSURE-REPORT.md), [plano de migração](docs/NATIVE-ROUTEROS-MIGRATION.md), [matriz de paridade](docs/NATIVE-FEATURE-PARITY.md), [estado](docs/IMPLEMENTATION-STATUS.md), [bloqueio de endpoints dinâmicos](docs/NATIVE-HTTP-ENDPOINT-BLOCKER.md), [auditoria RouterOS](routeros/30-native-capability-audit.rsc), [prova JSON/HTTPS outbound](routeros/31-native-primitives-probe.rsc), [CI nativo](.github/workflows/routeros-native-ci.yml) e [testes](docs/ACCEPTANCE-TESTS.md).

**Não instalar a branch de migração nem aceitar pagamentos reais antes da homologação completa.**
