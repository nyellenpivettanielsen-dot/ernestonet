# ErnestoNet — Hotspot de pagamentos para MikroTik hEX Refresh (E50UG)

Portal cativo com API Go ARMv5 e armazenamento persistente no MikroTik. Sem VPS nem banco de aplicacao remoto. Consulte `docs/DEPLOYMENT.md` antes de instalar.

**Status: software auditado; E50UG fisico ainda nao homologado. Nao aceitar pagamentos reais antes dos testes de aceitacao.**

## Requisitos funcionais

- Plano inicial R$15,00 por 30 dias corridos, preco editavel no painel owner.
- Tres dispositivos/MAC persistentes por conta e ate tres sessoes simultaneas.
- Trial RouterOS de 10 minutos por MAC para abrir portal e concluir pagamento; nao e plano gratuito.
- Mercado Pago Pix e InfinitePay Checkout; liberacao somente apos confirmacao server-side.
- Cadastro com nome, telefone, email e senha.
- Owner e admins promovidos com permissoes limitadas e acesso gratuito.

## Estado de hardware auditado

O Kingston do E50UG foi confirmado como ext4, mas e USB 2.0 e ainda nao passou por medicao de IOPS/desempenho/estabilidade. O container local chama-se `ernestonet`, usa `rootfs-v2` e esta parado sem mounts/envlist. Nao executar o template antigo de pull GHCR neste aparelho.

## Estrutura

- `hotspot/`: HTML/JS do portal.
- `local-service/`: API Go e pagamentos.
- `routeros/`: scripts RouterOS; revisar sequencia em `docs/DEPLOYMENT.md`.
- `docs/ACCEPTANCE-TESTS.md`: homologacao funcional.
- `docs/LOCAL-SERVICE-SECURITY.md`: segredos, TLS e REST.
- `docs/USB-RUNTIME-AND-BACKUP-PLAN.md`: estado real do Kingston e limites de USB2.

Nunca comite segredos, chaves, exports RouterOS ou dados de clientes.
