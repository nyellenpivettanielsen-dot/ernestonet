# ErnestoNet — servico local de pagamentos e Hotspot

Backend Go ARMv5 para MikroTik E50UG. Portal, API, cadastro e estado persistente ficam no RouterOS Container e volumes externos; nao requer VPS nem banco de aplicacao remoto. O appliance auditado tem USB ext4 em USB 2.0: filesystem reconhecido, desempenho ainda nao homologado.

## Funcionalidades e invariantes

- Cadastro com nome, telefone, email e senha; cadastro nao libera internet.
- Primeiro cadastro com telefone igual a `ADMIN_OWNER_PHONE` recebe role owner. O startup exige esta variavel; nao cria owner sem cadastro/password.
- Plano inicial R$15,00 por 30 dias corridos; preco editavel por owner e guardado no state file.
- Pagamento libera acesso somente depois de consulta server-side ao provedor e validacao de ID/referencia/valor/moeda.
- Renovacoes adicionam credito de 30 dias ao vencimento atual ou ao instante de aprovacao, o que for posterior.
- Limite persistente de tres MACs por conta; RouterOS user profile `shared-users=3` limita sessoes simultaneas a tres.
- `alogin.html` chama `POST /api/v1/devices/register-session`; o backend confirma user/IP/MAC via `/ip/hotspot/active`, registra MAC e desconecta quarto aparelho.
- Worker Go reconcilia pagamentos e vencimentos a cada ~30s; ao expirar desativa user RouterOS e encerra sessoes.
- Janela temporaria e RouterOS trial `10m/3650d`, uma vez por MAC, apenas para abrir portal e checkout. Nao e acesso gratuito pago.
- Mercado Pago e server-side; nao liberar `api.mercadopago.com` no Walled Garden.
- InfinitePay webhook usa :8444 separado e recebe so POST da rota especifica; handler confirma no endpoint /payment_check.
- Painel owner/admin tem autenticacao individual; promoted admins sao limitados e gratuitos; owner apenas altera gateways/preco/promove/rebaixa.

## Rotas API e portas

- :8443 HTTPS: /healthz; /api/v1/config; /api/v1/accounts/register; /api/v1/accounts/dashboard; /api/v1/dashboard/session; /api/v1/devices/register-session; /api/v1/devices/list; PATCH/DELETE /api/v1/devices; /api/v1/payments; /api/v1/payments/recover; GET /api/v1/payments/{id}; POST /api/v1/payments/infinitepay/confirm; /admin.
- :8444 HTTPS isolado: POST /api/v1/webhooks/infinitepay somente.

## Owner bootstrap

Defina `ADMIN_OWNER_PHONE` com telefone normalizado. Inicie o servico apos montar state/certs e validar RouterOS REST. Em seguida, registre esta conta no formulario do portal com nome, telefone, email e senha. O handler de cadastro atribui role owner a esse telefone; depois entre no painel administrativo. Se conta ja existe com role diferente de owner, o startup encerra: confirme a identidade antes de alterar estado.

## Persistencia e segredos

- Mount `data` em `/var/lib/hotspot`; `DATA_FILE=/var/lib/hotspot/state.json`.
- Mount `certs` em `/certs`; usar `api.crt`, `api.key`, `router-ca.crt`.
- `DATA_ENCRYPTION_KEY`: base64 de 32 bytes aleatorios; nao pode perder ou trocar depois de armazenar credenciais.
- Nao colocar tokens Mercado Pago, InfinitePay API key, senha RouterOS ou encryption key no GitHub/chat.
- RouterOS REST usa TLS interno e usuario dedicado com acesso apenas do container IP. A policy atual e ampla `write`; manter firewall e service allowlist.
- ADMIN_ALLOWED_CIDRS deve ser WireGuard CIDR; nao deixe vazio com porta admin roteavel por interfaces nao confiaveis.

## Limitacoes reais

- USB 2.0 esta abaixo do alvo de desempenho; homologar antes de venda. Preferir SSD USB para producao.
- InfinitePay webhook depende de inbound publico; NAT upstream/CGNAT pode impedir.
- CI ARMv5 nao substitui teste E50UG/RouterOS 7.20.8.
- JSON file store grava atomicamente, mas nao e banco transacional multi-arquivo.
- Invalidate admin sessions after restart (in-memory); users precisam autenticar novamente.

