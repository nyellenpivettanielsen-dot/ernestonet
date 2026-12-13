# Estado de implementação — ErnestoNet

## Diretriz atual

Em 13/12/2026 foi aprovada a migração para execução integral no MikroTik E50UG usando recursos nativos do RouterOS 7.20.x. O requisito exclui Container Linux, backend Go em execução, VPS, servidor de aplicação externo e armazenamento USB para runtime.

**A migração ainda não foi implementada.** A branch principal contém a implementação anterior com backend Go/Container e armazenamento externo ext4. Essa implementação permanece preservada como referência; não atende ao novo requisito.

## Requisitos funcionais a preservar

- E50UG / RouterOS 7.20.x.
- Portal, lógica, dados e administração executados no próprio roteador.
- R$ 15,00 por 30 dias como preço inicial, editável pelo owner; pedidos existentes preservam o preço contratado.
- Até três MACs registrados por conta e até três sessões simultâneas.
- Sem limite artificial de banda ou franquia.
- Cadastro com nome completo, telefone, e-mail e senha; cadastro não libera internet.
- Janela temporária de 10 minutos por MAC exclusivamente para concluir pagamento.
- Liberação somente após confirmação independente e server-side do gateway.
- Mercado Pago Pix e InfinitePay, condicionados à viabilidade segura de HTTPS, JSON e criptografia no RouterOS.
- Painel do cliente e administrativo.
- Owner promove/rebaixa admins; admins promovidos têm acesso gratuito e permissões limitadas.
- Acesso remoto por WireGuard, com firewall restritivo.

## Implementação anterior preservada

A branch principal contém portal, backend Go ARMv5, Container, integrações Mercado Pago/InfinitePay, ledger de 30 dias, limite de dispositivos, painéis e scripts de implantação. CI aprovado e imagem construída não equivalem a homologação física. Não instalar essa versão como se fosse a arquitetura nativa aprovada.

## Plano de migração nativa

- [x] Decisão arquitetural registrada.
- [x] Branch isolada `architecture/native-routeros-only` criada.
- [ ] Inventário das funções nativas disponíveis no RouterOS 7.20.x.
- [ ] Prova de conceito HTTPS/TLS, JSON, timeouts e tratamento de erros.
- [ ] Prova de persistência consistente, backup e recuperação após reboot.
- [ ] Projeto de autenticação, hash de senhas e proteção de segredos.
- [ ] Prova de integração Mercado Pago e InfinitePay com confirmação server-side.
- [ ] Controle idempotente de pagamentos, renovações e expiração.
- [ ] Gestão de três MACs e três sessões.
- [ ] Janela de 10 minutos por MAC.
- [ ] Painel cliente/admin e papéis owner/admin.
- [ ] WireGuard, firewall e validação remota.
- [ ] Testes de carga, consumo de RAM/NAND, falha de energia e restauração.

## Limitações e segurança

RouterOS scripting não é equivalente a um backend Go. Não assumir que criptografia, JSON, concorrência, persistência atômica ou interface administrativa complexa estão resolvidos. Cada capacidade deve ser demonstrada no RouterOS 7.20.x. Não armazenar senhas em texto puro, não criar criptografia própria e não confiar no navegador ou em webhook sem autenticação como prova de pagamento.

## Estado do equipamento

O espaço livre, a configuração de rede, a versão exata e a integridade do armazenamento precisam ser medidos novamente no equipamento antes de qualquer implantação. Nenhum disco deve ser formatado, nenhum arquivo removido e nenhuma configuração de rede/device-mode alterada nesta fase.

## Critério de produção

A migração só será considerada pronta após testes físicos no E50UG: execução integral sem Container/USB runtime, pagamentos confirmados com segurança, regras de acesso, VPN/firewall, persistência, reboot, falha de energia, backup e restauração. Não aceitar pagamentos reais antes da homologação completa.
