# ErnestoNet — serviço local de pagamentos e Hotspot

Backend Go para o Container ARMv5 do MikroTik E50UG. Portal, backend, cadastro e estado ficam no próprio MikroTik; não há VPS nem banco de aplicação externo. O estado persistente atual é `state.json` local com gravação atômica. O perfil de runtime/armazenamento precisa ser aprovado pelo instalador; no E50UG, o USB ext4 observado ainda depende de benchmark e teste de reboot/restauração.

**Status: código em integração e ainda não homologado no E50UG físico. Não ativar cobranças reais antes de concluir os testes de aceitação.**

## Funcionalidades no código

- Plano inicial de R$ 15,00 por 30 dias corridos; o administrador altera o preço pelo painel e o valor fica persistido no `state.json`.
- Cadastro atual exige nome de usuário único, nome completo, telefone, e-mail e senha; cadastro não libera internet. **Telefone/e-mail ainda não são opcionais nesta versão** e o desacoplamento do telefone da identidade Hotspot está registrado como bloqueador antes da produção.
- Login de clientes e administradores por telefone cadastrado **ou** nome de usuário, com a mesma senha. O telefone continua válido mesmo depois da criação/migração do username; o RouterOS ainda usa o telefone como identidade técnica do Hotspot nesta versão.
- Até três MACs persistentes por conta e até três sessões simultâneas; o MAC e o IP vêm da sessão ativa observada no RouterOS.
- Painel do cliente com validade, tempo restante e aparelhos; painel administrativo com clientes, pagamentos e sessões atuais.
- Identificação do dispositivo por nome escolhido pelo cliente ou hostname DHCP real. Se o RouterOS não fornecer nome, o painel informa que não foi identificado; nunca inventa fabricante/modelo.
- Mercado Pago: cria cobrança Pix, apresenta QR/copia e cola e consulta o pagamento pela API server-side, conferindo referência, valor e moeda.
- InfinitePay Checkout Integrado: cria link de pagamento, recebe webhook em listener HTTPS isolado e confirma cada aviso no `/payment_check` da InfinitePay antes de provisionar. O retorno do checkout também pode disparar a confirmação.
- Seleção do provedor ativo pelo painel administrativo. Credenciais ficam cifradas com AES-256-GCM no estado local e cada pedido preserva a credencial usada.
- Provisionamento no RouterOS somente após confirmação server-side; pagamento pendente, recusado, vencido ou não confirmado não libera usuário Hotspot.
- Ledger de créditos de 30 dias, renovação, expiração automática, reconciliação do Mercado Pago e tratamento de estorno conforme capacidade de cada provedor.
- Janela de acesso temporário de 10 minutos por MAC para o cliente abrir o portal e concluir o pagamento. Não é degustação, plano gratuito nem comprovante de pagamento.
- Painel administrativo com login individual por telefone ou nome de usuário e senha, sessão aleatória em cookie Secure/HttpOnly/SameSite=Strict por oito horas, rate limit e allowlist CIDR opcional. Acesso remoto deve usar WireGuard e HTTPS; admins promovidos têm permissões limitadas e acesso gratuito.

## Provedores e limites de confirmação

### Mercado Pago
A configuração é validada no painel por `/users/me`. O backend consulta o pagamento no servidor e confere ID, referência externa, BRL e valor original. O browser nunca define o status.

### InfinitePay
Na conta InfinitePay, ative “Habilitar checkout integrado” em Configurações do Checkout. Depois configure a InfiniteTag/handle e a API Key `inchk_...` no painel. O link usa pedido único e validade de 35 minutos. O webhook não possui assinatura; por isso, o backend não confia no JSON recebido e exige confirmação no endpoint oficial `/payment_check`, conferindo `success`, `paid` e `amount` com o pedido local. `paid_amount` pode ser maior por taxas e não substitui a conferência de `amount`.

O Checkout Integrado InfinitePay não oferece sandbox e não permite desligar totalmente cartão: o Pix pode ser habilitado, mas o cartão permanece disponível segundo a documentação do provedor. O primeiro teste precisa ser uma transação real de baixo valor. O webhook usa HTTPS público na porta 8444 e um listener isolado que só expõe a rota de notificação. Se a conexão do roteador estiver sob CGNAT ou sem encaminhamento público, o webhook não chegará; nesse caso, o cliente precisa retornar ao portal após pagar para que o backend confirme a transação. Quando o provedor envia um evento `refunded`, o pedido é sinalizado para revisão administrativa. Eventos `canceled`/`payment_failed` não liberam acesso. A API Checkout não oferece consulta documentada que diferencie com segurança estorno de pagamento pendente; não há reversão automática InfinitePay.

Outros gateways não são intercambiáveis por uma chave genérica: cada um exige um adaptador específico de criação, consulta e reversão. O código atual inclui Mercado Pago e InfinitePay; novos provedores precisam de implementação e testes próprios.

## Variáveis do Container

Use `config.example.env` como referência. Segredos reais são configurados no WinBox ou no painel; nunca os commite no GitHub.

- `DATA_ENCRYPTION_KEY`: Base64 de exatamente 32 bytes aleatórios para AES-256-GCM. Sem essa chave, senhas e tokens cifrados não podem ser recuperados.
- `PORTAL_ORIGIN`: origem HTTPS exata do portal, sem barra final.
- `TLS_CERT_FILE` / `TLS_KEY_FILE`: certificado e chave TLS do serviço.
- `TLS_KEY_PASSPHRASE`: senha usada pelo RouterOS para exportar a chave PKCS#8 cifrada; o serviço a decifra somente em memória na inicialização. Nunca grave essa senha no GitHub público.
- `ROUTEROS_REST_URL`, `ROUTEROS_USERNAME`, `ROUTEROS_PASSWORD`, `ROUTEROS_CA_FILE`: acesso REST HTTPS dedicado ao RouterOS.
- `HOTSPOT_PROFILE`: perfil Hotspot existente, padrão `plano-30d`.
- `PRICE_CENTS`: preço inicial usado somente na primeira inicialização (padrão 1500 centavos); depois, o preço persistido no `state.json` é a fonte de verdade.
- `DATA_FILE`: padrão `/var/lib/hotspot/state.json`.
- `LISTEN_ADDR`: API local em `:8443`.
- `INFINITEPAY_WEBHOOK_URL`: opcional; padrão `PORTAL_ORIGIN:8444/api/v1/webhooks/infinitepay`. Deve ser HTTPS público e encaminhado ao listener isolado.
- `ADMIN_OWNER_PHONE`: telefone normalizado da conta principal cadastrada no portal; continua obrigatório enquanto o RouterOS usa esse valor como usuário técnico do Hotspot.
- `ADMIN_OWNER_USERNAME`: nome de usuário da conta proprietária; o login administrativo aceita também o telefone cadastrado.
- `BOOTSTRAP_OWNER_PASSWORD`: senha temporária de primeiro provisionamento; usada apenas quando o registro owner ainda não existe.
- `BOOTSTRAP_TEST_USERNAME`, `BOOTSTRAP_TEST_PHONE`, `BOOTSTRAP_TEST_EMAIL`, `BOOTSTRAP_TEST_PASSWORD`: criam `Ernestoteste` como cliente bloqueado, sem plano e protegido contra promoção/liberação gratuita. Configure dados de contato válidos localmente.
- Após confirmar as duas contas no painel, execute `routeros/28-remove-bootstrap-secrets.rsc`: ele remove as variáveis temporárias do envlist e apaga as cópias editadas dos templates 18 e 14, que podem conter segredos. As senhas cifradas e os dados permanecem em `state.json`; não remova `DATA_ENCRYPTION_KEY` nem `state.json.key`.
- `ADMIN_ALLOWED_CIDRS`: lista opcional de IPs/CIDRs administrativos. Se vazia, a proteção depende obrigatoriamente do firewall/VPN; não exponha a porta 8443 à WAN.

## Rotas

- `GET /healthz`
- `GET /api/v1/config`
- `POST /api/v1/accounts/register`, `POST /api/v1/accounts/dashboard` (telefone ou username) e `POST /api/v1/accounts/username` (migração única de contas antigas; o telefone permanece aceito depois dela).
- `POST /api/v1/payments`, `POST /api/v1/payments/recover`, `GET /api/v1/payments/{id}`
- `POST /api/v1/payments/infinitepay/confirm` (retorno do checkout)
- Listener HTTPS isolado `:8444`: `POST /api/v1/webhooks/infinitepay` somente
- `GET /admin` e APIs protegidas de status, configuração, clientes, sessões e pagamentos.

CPF é exigido pelo fluxo Mercado Pago, validado no servidor e não persistido. InfinitePay Checkout usa o nome, telefone e e-mail do cadastro.

## Build e limites

Build fora do roteador:

```sh
docker buildx build --platform linux/arm/v5 -t ernestonet:dev --load .
```

A imagem é `scratch`, binário estático e CA bundle; sem shell ou gerenciador de pacotes. O CI verifica sintaxe JS, testes Go, race detector, go vet, cross-build ARMv5 e construção do TAR Docker.

- E50UG/EN7562CT aceita imagens arm32v5.
- A MikroTik recomenda armazenamento externo para volumes Container. O projeto exige volume externo ext4 aprovado; o Kingston ext4/USB 2.0 atual ainda precisa de testes de desempenho e estabilidade.
- O serviço Container usa REST com permissões amplas de escrita; restringir por IP, firewall e certificado.
- `ADMIN_OWNER_PHONE` identifica o usuário técnico do Hotspot. `ADMIN_OWNER_USERNAME` é uma segunda forma de login humano; telefone e username continuam aceitos para a mesma conta.
- O JSON local usa gravação atômica, mas não é banco transacional multi-arquivo.
- O webhook InfinitePay depende de conectividade pública de entrada; CGNAT impede esse caminho.
- Nenhum teste automatizado substitui teste real do E50UG, certificados, operadora, DHCP, Hotspot, pagamento e restauração USB.

Consulte `docs/DEPLOYMENT.md`, `docs/ACCEPTANCE-TESTS.md`, `docs/LOCAL-SERVICE-SECURITY.md` e `docs/USB-BACKUP-RESTORE.md`.
