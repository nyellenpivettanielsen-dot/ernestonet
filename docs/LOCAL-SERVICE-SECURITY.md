# Segurança do serviço local ErnestoNet

O serviço roda no próprio E50UG; não há backend de aplicação externo. Runtime, root-dir, tmpdir, state JSON, credenciais cifradas e certificados ficam em volume externo ext4 aprovado. A NAND observada tinha cerca de 104 MiB livres e não é destino aprovado para root-dir. O USB atual é ext4/USB 2.0, com aproximadamente 3,51 GiB livres; desempenho/estabilidade ainda não homologados. Mantenha uma segunda cópia de backup em outro dispositivo físico.

## Segredos

- Mercado Pago Access Token e InfinitePay API Key são mantidos somente no backend e cifrados com AES-256-GCM no state.json.
- Cada pedido guarda a credencial cifrada usada para criar a cobrança, para que troca de provedor/credencial não altere pedidos históricos.
- Senhas das contas e credenciais Hotspot são cifradas; DATA_ENCRYPTION_KEY deve ser 32 bytes aleatórios em Base64 e ter backup protegido.
- Não inserir token, API Key, senha, CPF ou dados de clientes no GitHub, HTML, JavaScript, URL ou logs.
- A API Key InfinitePay começa com inchk_, é enviada apenas no header X-Api-Key do backend e nunca vai para o navegador.

## Painel administrativo

/admin exige:
- HTTPS confiável;
- login individual com telefone e senha de conta cujo papel seja owner ou admin;
- sessão aleatória de 256 bits em cookie Secure, HttpOnly, SameSite=Strict, com validade de oito horas e hash do token armazenado no servidor;
- ADMIN_OWNER_PHONE configurado com o telefone normalizado da conta principal, que deve ser cadastrada antes da primeira inicialização;
- rate limit, CSP, no-store, validação Origin nos POSTs e firewall/VPN para limitar a superfície de rede;
- o middleware `adminAuthenticated` exige `Origin` exatamente igual à origem HTTPS do serviço em todo POST/PUT/PATCH/DELETE autenticado, centralizando a proteção CSRF também para rotas administrativas futuras;
- ADMIN_ALLOWED_CIDRS pode restringir IPs. Se vazio, o código não restringe por IP; nesse caso o firewall deve permitir 8443 somente pela VPN/rede administrativa;
- validação do Access Token Mercado Pago em /users/me;
- gravação cifrada da credencial e ausência de segredo na resposta.

O painel mostra dados reais de cadastro e sessões RouterOS. Nome de dispositivo vem do nome salvo pelo cliente ou hostname DHCP. Se não houver informação, mostra “Não identificado pelo roteador”. Nunca inventa marca/modelo ou atribui dispositivo sem correspondência de sessão/conta.

## REST RouterOS

A conta REST dedicada requer read,write,api,rest-api; write é ampla e não limita a conta a Hotspot. Por isso:
- não usar grupo full nem a conta principal;
- restringir origem ao IP /32 do Container;
- habilitar somente www-ssl com certificado confiável;
- restringir www-ssl available-from e firewall ao Container;
- não expor REST, Winbox, SSH ou API à WAN ou à rede Hotspot;
- validar certificado TLS sempre.

## Portal e API local

O portal usa HTTPS do hostname IP Cloud/ACME. A API de clientes/admin usa HTTPS TCP/8443. O script routeros/25-existing-network-api-forwarding.rsc encaminha a API para o Container somente a partir da LAN/VPN e libera o endpoint local no Walled Garden para cadastro/consulta. O script não publica 8443 na WAN. O webhook WAN TCP/8444 permanece fechado por padrão e só é encaminhado ao listener isolado quando enableInfinitePayWebhook=true, após confirmar InfinitePay ativa e IP público/port-forward. O Walled Garden libera o checkout hospedado *.infinitepay.io para o comprador concluir pagamento após a janela temporária de 10 minutos. Nenhum domínio genérico de navegação ou banco é liberado.

## Confirmação de pagamentos

### Mercado Pago
O backend consulta a API diretamente e valida ID do pagamento, referência externa, valor original e moeda BRL. O status enviado pelo navegador não é aceito como prova.

### InfinitePay
O Checkout gera link no servidor. O webhook não tem assinatura; portanto, o JSON recebido nunca libera acesso sozinho. O backend salva order_nsu, invoice_slug e transaction_nsu e confirma a transação no endpoint oficial /payment_check, validando success, paid e amount contra o pedido local. paid_amount pode incluir taxas e não substitui o valor original.

O listener HTTPS TCP/8444 expõe somente POST /api/v1/webhooks/infinitepay, separado da API geral 8443 e do painel administrativo. O template 25 encaminha somente essa porta para o listener isolado. Se houver CGNAT ou ausência de IP público alcançável, o webhook não chega; o retorno do comprador ao portal envia os identificadores e o backend consulta /payment_check.

O Checkout InfinitePay não oferece sandbox. O primeiro teste exige compra real de baixo valor e autorização explícita. Cartão permanece habilitado mesmo quando Pix é habilitado. Quando um evento refunded é identificado, o pedido é sinalizado para revisão; eventos canceled/payment_failed não liberam acesso. A API Checkout não fornece consulta documentada que permita inferir com segurança o estorno a partir de um webhook unsigned. Não bloquear/liberar apenas por essa notificação.

Outros provedores exigem adaptadores específicos. Nunca tratar uma credencial genérica ou retorno de browser como confirmação universal.

## Persistência e backup

O JSON é gravado em arquivo temporário, sincronizado e renomeado atomicamente. Isso reduz corrupção parcial, mas não é banco transacional multi-arquivo. Backup deve incluir:
- backup binário RouterOS criptografado;
- state.json;
- certificados e chave privada TLS;
- cópia segura de DATA_ENCRYPTION_KEY;
- TAR local hotspot-pix-armv5.tar para reimportar a imagem.

O script routeros/06-usb-backup-template.rsc é manual e precisa de cópia física independente. Não copiar rootfs-v2; preservar o TAR local.

## Riscos e validações restantes

- Container roda como root no ambiente Linux.
- Compatibilidade do pacote, espaço após extração, desempenho e estabilidade do volume externo precisam ser medidos.
- Domínio/certificados, VETH, firewall, webhook público, allowlist e backup/restore precisam de homologação no E50UG físico.
- Testar Mercado Pago sandbox e InfinitePay com transação real de baixo valor somente após autorização.

## Login individual e acesso remoto

O proprietário é configurado por ADMIN_OWNER_PHONE, com o telefone da conta cadastrada no portal. O servidor concede papel owner somente para essa identidade configurada. Não há endpoint de autoelevação. Contas comuns só recebem admin por ação autenticada do owner. A promoção provisiona o usuário Hotspot sem expiração e preserva créditos pagos. O rebaixamento desativa/desconecta a conta quando não há plano pago vigente ou restaura o prazo pago restante.

Após login por telefone/senha, o serviço cria um token aleatório de 256 bits, guarda apenas o hash do token e envia cookie Secure, HttpOnly, SameSite=Strict, Path=/admin, com validade de 8 horas. Cada requisição confere novamente o papel atual no armazenamento; promoção/rebaixamento invalida a sessão anterior no acesso seguinte.

Acesso remoto pelo celular deve atravessar VPN privada WireGuard até a rede administrativa e usar o hostname/certificado HTTPS do serviço. O template routeros/24-wireguard-admin-template.rsc cria interface/peer; o template 25 encaminha a API local para LAN/VPN. A chave privada do celular permanece no celular. Configure ADMIN_ALLOWED_CIDRS com a sub-rede VPN correspondente (padrão: 10.77.77.0/24). O IP WAN observado é privado; port-forward upstream ou endpoint VPN público é necessário. Se ADMIN_ALLOWED_CIDRS ficar vazio, o firewall deve restringir 8443 exclusivamente à VPN. Nunca exponha REST, WinBox, SSH ou API RouterOS na WAN.
