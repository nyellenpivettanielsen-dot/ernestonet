# Painel administrativo ErnestoNet

## Estado

Painel implementado no backend local e embutido no binário Go. Rota: `/admin`; não é hospedado fora do E50UG.

## Proteções

- HTTPS obrigatório.
- Login individual por telefone/senha da conta; sessão aleatória de 256 bits, cookie Secure/HttpOnly/SameSite=Strict por oito horas e hash da sessão armazenado no servidor.
- Allowlist `ADMIN_ALLOWED_CIDRS`, limitada à rede administrativa; nunca incluir a rede de clientes.
- Rate limit, CSP, X-Frame-Options, no-store e no-referrer.
- POST exige Origin igual à origem HTTPS do próprio painel.
- Credenciais de pagamento cifradas com AES-256-GCM; segredos nunca retornam ao navegador ou logs.

## Dados reais exibidos

- Clientes: nome completo informado no cadastro, telefone, e-mail, situação, vencimento e número de aparelhos.
- Conectados: nome do aparelho salvo pelo cliente ou hostname DHCP real; conta responsável, e-mail, IP, MAC, tempo conectado e método de autenticação.
- Se o roteador não fornecer hostname e o cliente não tiver nomeado o aparelho, o painel mostra “Não identificado pelo roteador”. Não infere marca/modelo nem inventa proprietário.
- Pagamentos: cliente, telefone, provedor, status, valor, criação, aprovação e provisionamento.
- Sessões temporárias de pagamento são identificadas como temporárias e não são atribuídas a uma conta paga.

## Provedores de pagamento

- Mercado Pago: Access Token validado no endpoint `/users/me`, cifrado e persistido; seleção ativa pelo painel.
- InfinitePay: InfiniteTag e API Key `inchk_` cifradas e persistidas; o Checkout é selecionado como provedor ativo após salvar.
- O provedor salvo por último fica ativo para novas cobranças; cada pedido mantém sua própria credencial cifrada para a reconciliação histórica.
- InfinitePay não oferece sandbox para o Checkout. O painel salva a chave sem criar cobrança; a validação real exige transação baixa.
- InfinitePay webhook é unsigned: o backend consulta `/payment_check` antes de liberar. Avisos de estorno/cancelamento são sinalizados para revisão e não alteram acesso sozinhos.

## Rotas

- GET /admin — interface HTML embutida.
- GET /admin/api/status — valida credencial Mercado Pago e retorna ID/apelido da conta.
- GET /admin/api/payment-config — provedor ativo, estado das configurações, preço e duração do plano.
- POST /admin/api/plan — altera e persiste o preço para novas cobranças; exige sessão owner e validação de origem.
- GET /admin/api/overview — clientes, conexões ativas e pagamentos.
- POST /admin/api/token — valida, cifra e ativa Mercado Pago.
- POST /admin/api/infinitepay — cifra e ativa InfinitePay.
- POST /admin/api/accounts/block — bloqueia usuário RouterOS e desconecta sessões.
- POST /admin/api/accounts/release — reativa conta; se vencida, concede 30 dias administrativos.

## Plano comercial

- Preço inicial: R$ 15,00 por 30 dias corridos.
- O administrador pode alterar o preço em `/admin`; o valor é salvo no `state.json` local e aplicado a novas cobranças nos dois provedores.
- Pedidos já criados mantêm o valor original registrado; renovações usam o preço vigente no momento da nova compra.
- Créditos novos duram 720 horas. Créditos legados sem duração registrada mantêm sua validade original de 24 horas.

## Configuração obrigatória

- `ADMIN_OWNER_PHONE`: telefone normalizado da conta principal, obrigatório e cadastrado antes de conceder acesso owner.
- `ADMIN_ALLOWED_CIDRS`: allowlist opcional; se vazia, o firewall deve restringir a porta 8443 exclusivamente à VPN/rede administrativa.
- ADMIN_ALLOWED_CIDRS: IP /32 ou segmento de gestão dedicado.
- DATA_ENCRYPTION_KEY: backup protegido obrigatório; sem ela, credenciais e senhas cifradas não podem ser recuperadas.
- Certificado TLS confiável.
- Para InfinitePay, porta TCP/8444 pública encaminhada ao listener exclusivo do webhook. CGNAT impede notificação de entrada; retorno do comprador ao portal continua sendo alternativa de confirmação.

## Validação restante

Homologar fisicamente no E50UG: IP visto pelo Container após NAT, HTTPS, login por sessão, VPN/allowlist/firewall, leitura de sessões RouterOS, bloqueio/liberação, rotação de credenciais, Mercado Pago sandbox, InfinitePay com compra real baixa, webhook/CGNAT e restauração.


## Papéis, acesso gratuito e administração remota

- Cada cadastro recebe papel "customer"; registros antigos sem papel são interpretados como "customer".
- "ADMIN_OWNER_PHONE" identifica a conta principal. Cadastre essa conta com o telefone configurado; ela recebe "owner" no ato do cadastro. Esse valor é configuração protegida do serviço, nunca um campo editável do painel.
- O proprietário pode promover/rebaixar contas. A promoção cria/atualiza o usuário Hotspot no RouterOS com acesso gratuito sem expiração; a conta não recebe pedido fictício nem cobrança.
- A promoção preserva créditos e vencimento pagos existentes. Ao rebaixar, o serviço desativa/desconecta a conta se não houver plano pago vigente; se houver, restaura o acesso somente até o vencimento pago preservado.
- Administradores promovidos podem consultar o painel e executar operações de cliente autorizadas, mas não podem promover/rebaixar usuários, alterar preço, trocar gateway ou inserir credenciais de pagamento. Não podem alterar contas administrativas.
- Login individual por telefone e senha da própria conta. Sessões aleatórias no servidor, cookie "Secure", "HttpOnly", "SameSite=Strict", escopo "/admin", prazo de 8 horas. A mudança de papel invalida a sessão na próxima requisição.
- Para celular fora da LAN: VPN privada (WireGuard) conectada à rede de administração e endereço HTTPS com certificado confiável. A allowlist por IP pode ficar vazia para clientes móveis dinâmicos, mas firewall deve aceitar o painel apenas pela VPN.
- A API REST RouterOS continua disponível somente para o Container local; não abrir REST, Winbox, SSH ou API na WAN.


## Papéis e acesso remoto
- Cada conta começa como customer; registros antigos sem papel continuam customer.
- ADMIN_OWNER_PHONE identifica a conta principal cadastrada, que recebe papel owner.
- Somente owner pode promover/rebaixar usuários ou alterar preço, gateway e credenciais de pagamento.
- Admin promovido tem acesso gratuito permanente no painel e no Hotspot RouterOS, sem cobrança ou pagamento fictício, e só pode operar recursos limitados do painel.
- Login individual por telefone/senha; token de sessão aleatório guardado no servidor, cookie Secure/HttpOnly/SameSite Strict e validade de oito horas.
- Para acesso pelo celular fora da LAN, conectar pela VPN WireGuard à rede administrativa e acessar o painel HTTPS. Não publicar a API REST/Winbox/SSH do MikroTik na internet.
