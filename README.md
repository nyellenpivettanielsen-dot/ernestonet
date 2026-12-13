# ErnestoNet

**Venda de acesso Wi-Fi via Pix em MikroTik compatível.** O ErnestoNet reúne portal cativo, cadastro, pagamentos, controle de acesso e painel administrativo. O serviço e os dados ficam no próprio MikroTik; o GitHub distribui versões e atualizações.

> **Status — 13/12/2026:** backend local, portal, painel, reconciliação de pagamentos, provisionamento HotSpot e pipeline ARMv5 estão na branch de integração. A Candidate 1016 passou no CI. O E50UG físico ainda não foi homologado. **Não receba pagamentos reais antes dos testes de aceitação.**

## Comece aqui
- [Instalação](INSTALAR.md)
- [Guia do painel](docs/GUIA-PAINEL-ADMIN.md)
- [Releases](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases)
- [Preparação para produção](docs/PRODUCTION-READINESS.md)

## Funcionalidades
- Portal cativo, cadastro e painel do cliente.
- Plano configurável pelo owner (padrão R$ 15,00 por 30 dias).
- Até três dispositivos por conta.
- Janela temporária de 10 minutos.
- Mercado Pago Pix e InfinitePay Checkout.
- Confirmação server-side; retorno do navegador não concede acesso.
- Prevenção de cobranças simultâneas por telefone e recuperação de pedidos incertos.
- Reconciliação periódica, provisionamento após aprovação e bloqueio após vencimento.
- Painel de clientes, sessões, pagamentos, gateways, preço e administradores.
- Auditoria local de mutações administrativas na aba Auditoria (owner).
- Credenciais de gateway cifradas no armazenamento local.
- Scripts e procedimento de backup/restauração documentados.

## Instalação e compatibilidade
Alvo inicial: hEX Refresh E50UG, RouterOS 7.20.8, Container ARMv5 e armazenamento ext4. O fluxo de instalação em um comando ainda não está homologado. Siga [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) e não sobrescreva Container/rootfs existentes.

## Branch e candidata anterior
Branch de integração: `fix/e50ug-local-tar-routeros-7208`.
Candidate 1016, commit `e22de6cb2c0e90e27ade9a41711c246c594e5327`:
- [Release](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/tag/candidate-1016-e22de6c)
- [TAR ARMv5](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/releases/download/candidate-1016-e22de6c/hotspot-pix-armv5.tar)
- [CI](https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/actions/runs/49178821422)

Essa candidata antecede a auditoria adicionada nesta branch. Aguarde o novo CI e a nova candidata.

## Segurança
- Não commite tokens, senhas, chaves privadas, exports ou dados de clientes.
- Não exponha painel, API REST, WinBox ou SSH diretamente na WAN.
- Use WireGuard para gestão remota.
- Mantenha backup externo criptografado e teste a restauração.
- Inclua o arquivo de auditoria no backup; ele está no mesmo equipamento e não é inviolável.

## Homologação
CI verde não valida hardware nem credenciais reais. Conclua [docs/PRODUCTION-READINESS.md](docs/PRODUCTION-READINESS.md): Container/TLS, HotSpot, cadastro, gateways, aprovação/provisionamento, recuperação de falhas, dispositivos, expiração, backup/restauração e WireGuard.

**Não aceite pagamentos reais até concluir os testes físicos no MikroTik.**
