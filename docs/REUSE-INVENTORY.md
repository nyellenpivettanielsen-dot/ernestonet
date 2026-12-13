# Inventário de reaproveitamento — ErnestoNet

## Objetivo

A migração não deve recomeçar o produto do zero. A branch `main` contém a implementação anterior e permanece a referência funcional. Os componentes abaixo devem ser preservados, adaptados e testados; não se deve substituir regras já testadas por telas ou scripts simplificados.

## Portal e experiência do cliente

| Arquivo | O que já existe | Trabalho de adaptação |
|---|---|---|
| `hotspot/login.html` | Login CHAP, cadastro, área do cliente, compra/recuperação Pix, QR e trial link | Remover dependência direta do endpoint antigo somente quando houver substituto seguro; preservar campos e fluxo visual |
| `hotspot/account-portal.js` | Cadastro, login, painel, validade, dispositivos, renovação e retorno InfinitePay | Preservar contratos e estados; trocar transporte/API sem alterar semântica |
| `hotspot/pix-checkout.js` | Criação/recuperação, QR, polling e link de checkout | Preservar; nunca tornar o navegador autoridade de aprovação |
| `hotspot/device-registry.js` | Listar, renomear e remover aparelhos | Preservar limite de três e autorização por conta |
| `hotspot/status.html`, `trial.html`, `css/style.css` | Status, tela de trial e identidade visual | Reutilizar e adaptar ao Hotspot instalado |

## Backend e regras de negócio existentes

| Arquivo | Comportamento existente | Reuso necessário |
|---|---|---|
| `local-service/accounts.go` | Cadastro, validação de telefone/e-mail/senha, conta e dashboard | Preservar validações e estados; adaptar apenas camada de execução |
| `local-service/dashboard.go` | Dados do cliente, aparelhos e sessões | Preservar contrato funcional |
| `local-service/admin.go`, `admin.html` | Painel administrativo, preço, gateways, bloqueios e visão operacional | Preservar interface e permissões |
| `local-service/admin_sessions.go`, `admin_auth.go` | Sessões aleatórias, cookies protegidos, rate limit e verificação de senha | Reaproveitar desenho de segurança; não expor autenticação RouterOS ao cliente |
| `local-service/payment.go` | Mercado Pago Pix, consulta, referência, valor, moeda, idempotência e provisionamento | Preservar adaptador e validações |
| `local-service/infinitepay.go` | Checkout, order_nsu, webhook, payment_check e reconciliação | Preservar confirmação independente e limitações documentadas |
| `local-service/store.go` | Contas, pedidos, preço histórico, créditos, dispositivos, papéis e persistência | Preservar modelo de dados e invariantes; a persistência RouterOS ainda precisa prova de atomicidade |
| `local-service/crypto.go` | AES-256-GCM para segredos e credenciais que precisam ser recuperados | Reaproveitar o padrão conceitual; não substituir por cifra artesanal |
| `local-service/routeros.go` | Integração com Hotspot/RouterOS via REST | Reaproveitar operações e regras, mas não expor REST ao browser |
| `local-service/*_test.go` | Testes de contas, pagamentos, papéis, dispositivos, planos e integrações | Converter regras em testes de aceitação da migração; manter como referência de comportamento |

## Regras comerciais que devem continuar idênticas

- R$ 15,00 inicial por 30 dias/720 horas; preço editável pelo owner.
- Pedido criado conserva o preço contratado, mesmo após alteração do preço global.
- Até três MACs registrados e três sessões simultâneas; quarto aparelho não entra.
- Janela de 10 minutos por MAC é apenas para concluir pagamento.
- Acesso somente após consulta independente do provedor e validação de valor, moeda, referência e estado.
- Mercado Pago e InfinitePay são adaptadores separados; não compartilhar credenciais nem presumir contratos idênticos.
- Reboot/retry/retorno repetido não pode criar crédito ou provisionamento duplicado.
- Admin promovido tem acesso gratuito, sem pedido fictício, e permissões limitadas; só owner gerencia papéis, preço e gateways.
- WireGuard é para administração remota; não equivale ao painel comercial dos clientes.

## Limite importante da migração nativa

O código Go acima é uma implementação funcional de referência, mas depende de runtime Go/HTTP. Ele não se transforma em scripts RouterOS por cópia automática. O Hotspot entrega arquivos estáticos; a REST RouterOS executa comandos de gerenciamento e não permite registrar rotas HTTP próprias para reproduzir a API de contas/pagamentos.

Portanto:
- reaproveitar contratos, modelos, validações, fluxos e testes;
- não fingir que o código Go executa no RouterOS;
- não substituir o backend por JavaScript público;
- não marcar cadastro/pagamentos como concluídos sem um servidor de endpoints seguro;
- manter a versão Go/Container em `main` intacta enquanto a migração não tiver paridade.

## Sequência de reaproveitamento

1. Congelar contratos de API e regras de negócio existentes.
2. Transformar testes Go em casos de aceitação independentes do runtime.
3. Adaptar primeiro portal estático e Hotspot, preservando o comportamento visual.
4. Provar uma camada HTTP dinâmica segura antes de migrar qualquer endpoint.
5. Migrar contas, dispositivos, ledger, gateways e painel em blocos, cada qual com testes de regressão.
6. Comparar os resultados com a implementação de referência antes de qualquer instalação.
