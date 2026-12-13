# Bloqueio técnico: portal dinâmico 100% nativo no RouterOS

## Resultado da investigação

O Hotspot consegue servir arquivos estáticos e autenticar sessões. Scripts e scheduler executam tarefas no roteador. A REST API do RouterOS, por sua vez, é um wrapper HTTP/JSON para os menus e comandos do RouterOS — não um framework para registrar rotas HTTP próprias como `POST /api/register`, `POST /api/login`, `POST /api/payments` ou `GET /api/account`.

A REST autentica com HTTP Basic usando uma conta do próprio RouterOS e executa comandos com as permissões dessa conta. A documentação oficial também informa que a REST não envia cabeçalhos CORS e responde a preflight `OPTIONS` com erro. Portanto, o JavaScript do Hotspot não pode chamar a REST diretamente de forma segura e interoperável.

Referência oficial:
- https://manual.mikrotik.com/docs/developer-guides/rest-api/

## Consequências para o ErnestoNet

Não é seguro nem tecnicamente correto:
- colocar usuário/senha RouterOS em HTML, JavaScript, query string ou armazenamento do navegador;
- expor a REST/API RouterOS aos clientes do Hotspot;
- usar scripts do navegador como autoridade de confirmação Pix;
- tratar o redirecionamento do checkout ou webhook sem autenticação como comprovante de pagamento;
- armazenar senha de cliente em comentário de Hotspot user ou em arquivo texto e chamar isso de hash seguro;
- declarar painel/cadastro/pagamento implementados apenas porque existe uma tela HTML.

## O que continua viável no roteador

- arquivos estáticos do Hotspot;
- autenticação e controle de sessões Hotspot;
- perfis e regras de acesso;
- scripts administrativos acionados localmente ou por REST restrita à VPN;
- WireGuard para acesso remoto ao próprio roteador;
- firewall para limitar WebFig/WinBox/REST à rede VPN;
- chamadas HTTPS de saída do roteador aos gateways, sujeitas à validação TLS, parsing, limites e testes específicos.

## Decisão de arquitetura necessária

Para manter todas as funcionalidades comerciais (cadastro, autenticação de conta, painel cliente/admin, Mercado Pago, InfinitePay, reconciliação e persistência transacional), é necessário um componente que aceite requisições HTTP dinâmicas e proteja os segredos dos gateways.

A exigência simultânea de:
1. nenhum servidor/container/runtime de aplicação fora do RouterOS; e
2. portal público com endpoints dinâmicos, autenticação de contas e pagamentos robustos;

não está demonstrada como realizável com os serviços nativos documentados do RouterOS.

Não há implementação substituta segura a ser fingida com HTML/JS ou REST administrativa. A migração nativa permanece bloqueada até que uma prova técnica independente demonstre um servidor de aplicação customizável dentro do RouterOS, ou até que a arquitetura seja revista. Isso não autoriza automaticamente VPS/Container: qualquer alternativa exige decisão explícita do proprietário.

## Administração remota

O gerenciamento remoto do MikroTik pode ser feito por WireGuard e, dentro da VPN, por WebFig/WinBox/REST com usuário de privilégio mínimo. Isso gerencia o roteador; não cria por si só um backend do portal nem um painel comercial para clientes.

## Testes necessários no E50UG

- executar `routeros/30-native-capability-audit.rsc` (somente leitura);
- validar WireGuard com chave pública real e firewall atual;
- validar acesso WebFig/WinBox somente pela VPN;
- não habilitar REST na WAN;
- não declarar paridade funcional enquanto o endpoint dinâmico seguro não existir.
