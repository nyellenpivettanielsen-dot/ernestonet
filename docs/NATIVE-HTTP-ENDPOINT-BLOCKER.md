# Bloqueio técnico: portal dinâmico 100% nativo no RouterOS

## Resultado

A documentação do RouterOS distingue o HotSpot/web server (arquivos estáticos e funções nativas), REST API (wrapper JSON dos menus e comandos RouterOS) e scripting/Fetch (automação local e requisições HTTP(S) de saída). Fetch é cliente HTTP, não servidor HTTP de aplicação.

A prova JSON/HTTPS em routeros/31-native-primitives-probe.rsc confirma apenas essas primitivas. Não cria endpoints inbound, autenticação comercial, persistência transacional ou processamento de pagamentos.

Referências oficiais:
- Web server: https://manual.mikrotik.com/docs/cli-reference/ip/service/webserver/
- REST API: https://manual.mikrotik.com/docs/developer-guides/rest-api/
- Fetch: https://manual.mikrotik.com/docs/cli-reference/tool/fetch/
- Scripting: https://manual.mikrotik.com/docs/developer-guides/scripting/

## Consequência para o ErnestoNet

Não é seguro colocar credenciais RouterOS no JavaScript do cliente, expor a REST administrativa aos usuários do HotSpot ou confiar no redirecionamento do checkout como confirmação de pagamento.

Para manter cadastro, autenticação de contas, painel, Mercado Pago, InfinitePay, reconciliação e persistência, é necessário um componente de aplicação com endpoints dinâmicos e proteção dos segredos dos gateways.

A exigência de executar absolutamente tudo dentro dos serviços nativos do RouterOS não está tecnicamente demonstrada. Não se deve fingir paridade funcional usando HTML/JS e REST administrativa.

## Decisão pendente

A arquitetura anterior usa Container local. A exigência mais recente determina que USB/microSD seja apenas backup opcional. A execução de Container na NAND do E50UG não está homologada e não pode ser ativada por uma verificação simplista de espaço livre.

- Não migrar para RouterOS nativo como substituto do backend.
- Não habilitar Container na NAND sem medir espaço, memória, I/O, desgaste, reboot e recuperação.
- Não tornar USB obrigatório sem rever explicitamente o requisito.
- Manter a configuração atual do E50UG intacta até existir arquitetura viável e homologada.

## Próximos testes no E50UG

1. Executar a auditoria somente leitura routeros/30-native-capability-audit.rsc.
2. Executar a prova não destrutiva routeros/31-native-primitives-probe.rsc.
3. Registrar versão, memória, armazenamento e resultados sem publicar segredos ou topologia completa.
4. Não interpretar PASS de JSON/HTTPS como autorização para pagamentos ou produção.

A validação estática do GitHub não substitui execução física nem homologação do RouterOS 7.20.8.
