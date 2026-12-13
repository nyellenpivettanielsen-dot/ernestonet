# Bloqueio técnico: portal dinâmico 100% nativo no RouterOS

## Resultado da investigação documental

A documentação oficial descreve três recursos distintos, que não devem ser confundidos:

1. **Hotspot/web server:** hospeda os arquivos do portal e oferece as funções web nativas do RouterOS.
2. **REST API:** expõe os menus e comandos do RouterOS em URLs sob `/rest`; não documenta um mecanismo para registrar handlers próprios, como `POST /api/register`, `POST /api/login`, `POST /api/payments` ou `GET /api/account`.
3. **Scripting e Fetch:** scripts executam tarefas acionadas por eventos/scheduler; `/tool fetch` faz requisições HTTP(S) de saída. Fetch é cliente HTTP, não servidor HTTP.

A referência oficial de `/ip/service/webserver` enumera as partes do servidor web: página inicial/arquivos estáticos, WebFig, gráficos, REST, CRL, SCEP e ACME. Não descreve CGI, FastCGI, plug-ins, handlers de aplicação ou rotas HTTP arbitrárias. Quando os recursos de página/WebFig/gráficos são desativados, a documentação diz que caminhos desconhecidos respondem 403, enquanto a REST continua separada.

A REST é explicitamente um wrapper JSON da API/CLI: cada URL corresponde a um menu RouterOS e as operações são executadas com as permissões do usuário autenticado. A autenticação é HTTP Basic, com usuário e senha RouterOS enviados em cada requisição. A documentação não a define como runtime de aplicações web.

O Fetch suporta métodos HTTP e corpos de requisição, mas a documentação o define como ferramenta para baixar/enviar arquivos e fazer requisições **a partir do console ou de scripts**. A resposta armazenada em memória tem limites documentados (63 KiB para `output=user`; 20 KiB para `user-with-headers`). Isso permite integração outbound com gateways, não cria endpoints inbound para o browser.

O scripting é descrito como linguagem de automação e manutenção vinculada a eventos/scheduler. Ter `:serialize`, `:deserialize`, `:execute` ou `/tool fetch` não transforma o servidor web em um servidor de aplicação customizável.

Referências oficiais consultadas:
- Web server e partes expostas: https://manual.mikrotik.com/docs/cli-reference/ip/service/webserver/
- REST API, mapeamento de menus e autenticação Basic: https://manual.mikrotik.com/docs/developer-guides/rest-api/
- Fetch, métodos HTTP e limites de resposta: https://manual.mikrotik.com/docs/cli-reference/tool/fetch/
- Scripting e execução acionada por eventos: https://manual.mikrotik.com/docs/developer-guides/scripting/

**Nota de versão:** a documentação online consultada identifica a versão 7.26. O equipamento-alvo está em RouterOS 7.20.x. Antes de homologar qualquer comando, recurso ou parâmetro no projeto, deve-se conferir sua disponibilidade na versão exata instalada. A conclusão acima se limita ao conjunto de interfaces oficialmente documentadas; não é uma afirmação de que nenhum recurso experimental ou externo jamais possa existir.

## Consequências para o ErnestoNet

Não é seguro nem tecnicamente correto:
- colocar usuário/senha RouterOS em HTML, JavaScript, query string ou armazenamento do navegador;
- expor a REST/API RouterOS aos clientes do Hotspot;
- usar scripts do navegador como autoridade de confirmação Pix;
- tratar o redirecionamento do checkout ou webhook sem autenticação como comprovante de pagamento;
- armazenar senha de cliente em comentário de Hotspot user ou em arquivo texto e chamar isso de hash seguro;
- declarar painel/cadastro/pagamento implementados apenas porque existe uma tela HTML;
- chamar uma chamada HTTP outbound de endpoint público inbound.

## O que continua viável no roteador

- arquivos estáticos do Hotspot;
- autenticação e controle de sessões Hotspot;
- perfis e regras de acesso;
- scripts administrativos acionados localmente ou por REST restrita à VPN;
- WireGuard para acesso remoto ao próprio roteador;
- firewall para limitar WebFig/WinBox/REST à rede VPN;
- chamadas HTTPS de saída do roteador aos gateways, sujeitas à validação TLS, parsing, limites e testes específicos;
- tarefas de reconciliação outbound agendadas, desde que haja armazenamento e proteção contra duplicidade demonstrados.

## Decisão de arquitetura necessária

Para manter todas as funcionalidades comerciais (cadastro, autenticação de conta, painel cliente/admin, Mercado Pago, InfinitePay, reconciliação e persistência transacional), é necessário um componente que aceite requisições HTTP dinâmicas e proteja os segredos dos gateways.

A exigência simultânea de:
1. nenhum servidor/container/runtime de aplicação fora do RouterOS; e
2. portal público com endpoints dinâmicos, autenticação de contas e pagamentos robustos;

não está demonstrada como realizável com os serviços nativos documentados do RouterOS.

Não há implementação substituta segura a ser fingida com HTML/JS ou REST administrativa. A migração nativa permanece bloqueada até que uma prova técnica independente demonstre um servidor de aplicação customizável dentro do RouterOS, ou até que a arquitetura seja revista. Isso não autoriza automaticamente VPS/Container: qualquer alternativa exige decisão explícita do proprietário.

## Administração remota

O gerenciamento remoto do MikroTik pode ser feito por WireGuard e, dentro da VPN, por WebFig/WinBox/REST com usuário de privilégio mínimo. Isso gerencia o roteador; não cria por si só um backend do portal nem um painel comercial para clientes.

## Compatibilidade do parâmetro de trial

O alvo deste projeto é RouterOS 7.20.x. Nessa linha, a configuração documentada usa o parâmetro combinado `trial-uptime=limite/reset` (por exemplo, `10m/3650d`). A documentação atual do RouterOS 7.26 apresenta os campos separados `trial-uptime-limit` e `trial-uptime-reset`. Não misturar a sintaxe da documentação mais nova com o equipamento 7.20.x sem confirmar a versão instalada. O template mantém a forma combinada e não altera automaticamente o `login-by` existente.

## Testes estáticos automatizados

O workflow `.github/workflows/routeros-native-ci.yml` verifica a presença dos scripts, UTF-8 e invariantes básicas: auditoria/prova sem comandos de mutação, nomes documentados dos parâmetros de trial e ausência de chave privada no template WireGuard. É uma verificação estática; não valida sintaxe completa do RouterOS nem substitui execução no E50UG.

O workflow legado `local-service-ci` foi ajustado para executar publicação de imagem Docker e atualização de release somente em `push` para `main`. Um run anterior disparado pelo PR ainda concluiu a publicação da imagem legada; não é artefato nativo e não deve ser usado como pacote de instalação do requisito atual.

## Próximos testes no E50UG

- executar `routeros/30-native-capability-audit.rsc` (somente leitura);
- verificar versão exata e os comandos disponíveis no RouterOS instalado;
- executar `routeros/31-native-primitives-probe.rsc`: prova nao destrutiva de JSON e HTTPS outbound com TLS validado (GET publico, sem credenciais); registrar a saida do E50UG;
- provar `/tool fetch` com os endpoints oficiais de cada gateway somente depois, em etapa separada e sem pagamento real;
- provar parsing/serialização JSON e comportamento de arquivos com dados sintéticos;
- medir limites de memória, tamanho, concorrência e recuperação após reboot;
- validar WireGuard com chave pública real e firewall atual;
- validar acesso WebFig/WinBox somente pela VPN;
- não habilitar REST na WAN;
- não declarar paridade funcional enquanto o endpoint dinâmico seguro não existir.

## Critério de decisão

Uma prova de conceito de outbound HTTPS/JSON e persistência local é útil, mas **não** fecha o bloqueio do cadastro/login/painel web. O script `routeros/31-native-primitives-probe.rsc` testa apenas JSON e HTTPS outbound; ainda precisa ser executado no E50UG e não é teste de gateway. O bloqueio só pode ser removido se for demonstrado um mecanismo suportado para receber requisições HTTP customizadas, autenticar usuários do portal e responder sem expor credenciais administrativas nem segredos de gateway.
