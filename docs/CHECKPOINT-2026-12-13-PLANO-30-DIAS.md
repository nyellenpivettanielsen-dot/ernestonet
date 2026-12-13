# Checkpoint ErnestoNet — plano de 30 dias e preço administrável

Data: 13/12/2026

## Estado deste checkpoint

As regras comerciais e o painel foram atualizados na branch `feature/ernestonet-device-registry`.

- Plano inicial: R$ 15,00 por 30 dias corridos (720 horas).
- O preço é configurável pelo administrador em `/admin`.
- A configuração do preço é persistida no `state.json` local; após reinício, o preço salvo prevalece sobre `PRICE_CENTS`, que serve apenas como valor inicial de uma instalação sem preço salvo.
- O preço atual é servido pelo endpoint público de configuração e exibido no portal do cliente.
- Novas cobranças Mercado Pago e InfinitePay usam o preço capturado ao criar o pedido.
- Pedidos existentes preservam o preço original mesmo após uma alteração administrativa.
- Histórico das últimas 50 alterações de preço, com data/hora, exibido no painel.
- Novos pagamentos confirmados e liberações administrativas concedem 30 dias. Créditos legados sem duração explícita continuam com a validade histórica de 24 horas.
- O painel administrativo e suas APIs continuam protegidos por usuário/senha Basic Auth, allowlist CIDR e rate limit. A rota de alteração do preço está sob o mesmo middleware.

## Arquivos principais alterados

- `local-service/main.go`: validade de 30 dias, snapshot do preço por pedido, rota administrativa autenticada.
- `local-service/payment.go` e `local-service/infinitepay.go`: preço reservado e validação de valor em cada gateway.
- `local-service/store.go`: preço persistente, histórico e duração individual dos créditos.
- `local-service/admin.go` e `local-service/admin.html`: API e interface para editar preço, exibir histórico e mostrar duração.
- `hotspot/login.html` e `hotspot/pix-checkout.js`: preço atual e plano de 30 dias no portal.
- `routeros/01-hotspot-profile.rsc`, `local-service/config.example.env` e `local-service/env.example`: perfil padrão `plano-30d`.
- Documentação de implantação, testes, requisitos e painel administrativo atualizada.

## Testes automatizados adicionados

- Expiração de 30 dias para novo crédito.
- Preservação de créditos legados de 24 horas.
- Persistência do preço após reabrir o arquivo de estado.
- Proteção da alteração de preço por autenticação administrativa.
- Uso do preço reservado em novas cobranças Mercado Pago e na recuperação por referência.
- Teste InfinitePay ajustado para validar preço reservado pelo backend.

## Limitações e próximos passos obrigatórios

- CI do commit de código `8964f18a89934f4ee7362afd2411b12c1f2a0f88` concluído com sucesso: sintaxe JS, testes Go com race detector, go vet, cross-build ARMv5 e build Docker ARMv5. Os commits posteriores foram apenas documentação.
- A suíte automatizada não substitui a instalação e homologação no MikroTik E50UG físico.
- Confirmar WAN/LAN/PPPoE/VLAN, device-mode, espaço NAND, certificados, VETH/REST, sessão MAC/IP, trial de 10 minutos, três dispositivos, Mercado Pago, InfinitePay, webhook/CGNAT, renovação, expiração, backup e restauração.
- A InfinitePay Checkout não oferece sandbox; só realizar transação real de baixo valor depois de proteger e homologar o ambiente.
- Não aceitar pagamentos reais de clientes até todos os testes físicos e de aceitação passarem.

PR: https://github.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/pull/2
