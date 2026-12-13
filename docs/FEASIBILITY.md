# ErnestoNet — viabilidade da arquitetura nativa

## Objetivo

Executar a aplicação diretamente no MikroTik E50UG / RouterOS 7.20.x, sem Container Linux, VPS, servidor externo de aplicação ou armazenamento USB/SSD para runtime. O GitHub é apenas versionamento e distribuição. Gateways de pagamento, DNS, NTP e autoridade certificadora continuam externos por natureza.

## O que é simples e viável em princípio

- Hospedar HTML, CSS, JavaScript e imagens no diretório do Hotspot.
- Usar Hotspot para autenticação de rede, perfis, sessões, MAC e desconexão.
- Usar scripts e scheduler para tarefas administrativas compatíveis.
- Usar WireGuard e firewall nativos para acesso remoto.

## O que não pode ser presumido

O projeto atual usa um backend Go para cadastro, autenticação, painel, estado, integração de pagamento e ledger. Retirar o Container não substitui essas funções automaticamente.

Pontos críticos que exigem prova de conceito:
- endpoints HTTP dinâmicos para formulários e painel;
- cadastro de contas e armazenamento de senhas com hash forte;
- proteção de tokens de pagamento e chaves;
- chamadas HTTPS com validação TLS, timeouts e tratamento de erros;
- parsing JSON robusto;
- armazenamento transacional e recuperação após queda de energia;
- concorrência, idempotência e prevenção de pagamentos duplicados;
- reconciliação de pagamentos e webhook;
- autorização de owner/admin sem expor credenciais RouterOS no JavaScript.

Arquivos HTML/JS estáticos não são backend. Não colocar Access Token, API Key, senha de administrador ou chave de criptografia em JavaScript, arquivos públicos do Hotspot ou parâmetros enviados pelo navegador.

## Requisitos comerciais a preservar integralmente

- Cadastro: nome completo, telefone, e-mail e senha.
- Login e painel do cliente.
- R$ 15,00 por 30 dias inicialmente; preço alterável pelo owner e preço histórico preservado por pedido.
- Três MACs por conta e até três sessões simultâneas.
- Janela de 10 minutos por MAC para concluir pagamento.
- Mercado Pago Pix e InfinitePay.
- Confirmação independente no provedor antes de liberar acesso.
- Renovação, expiração, reconciliação, bloqueio e remoção de dispositivos.
- Painel administrativo com clientes, aparelhos, sessões, pagamentos, preço e gateway.
- Owner pode promover/rebaixar administradores; administradores promovidos acessam gratuitamente com permissões limitadas.
- WireGuard para administração remota, com firewall restritivo.

## Critério de decisão

A arquitetura nativa só é aprovada se todas as funções tiverem implementação segura e testável no RouterOS 7.20.x. Uma função que não possa ser implementada com os recursos nativos deve ser marcada como bloqueio, nunca simulada no navegador nem declarada pronta.

Não apagar o backend Go anterior até que a versão nativa tenha paridade comprovada. Não instalar scripts de migração, alterar rede, formatar mídia ou remover arquivos durante a fase de estudo.
