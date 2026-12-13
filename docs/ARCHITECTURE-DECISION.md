# Decisão de arquitetura — ErnestoNet

## Requisito aprovado

O usuário exige manter 100% das funcionalidades e executar o ErnestoNet diretamente no MikroTik E50UG / RouterOS 7.20.x, sem Container Linux, VPS, servidor de aplicação externo ou armazenamento USB/SSD para runtime. GitHub será apenas versionamento e distribuição. Gateways de pagamento, DNS, NTP e emissão de certificados são serviços externos necessários, mas não hospedam a aplicação.

## Funcionalidades que devem permanecer

- Cadastro com nome completo, telefone, e-mail e senha.
- Login e painel do cliente.
- Plano inicial R$ 15,00 por 30 dias; preço editável pelo owner, mantendo preço histórico por pedido.
- Até três MACs por conta e três sessões simultâneas.
- Janela temporária de 10 minutos por MAC para concluir pagamento.
- Mercado Pago Pix e InfinitePay, com confirmação independente no provedor.
- Renovação, expiração, bloqueio, reconciliação e proteção contra duplicidade.
- Painel administrativo de clientes, aparelhos, sessões, pagamentos, preço e gateway.
- Owner pode promover/rebaixar admins; admins promovidos têm acesso gratuito e permissões limitadas.
- WireGuard e firewall restritivo para administração remota.

## Arquitetura-alvo

- HTML/CSS/JavaScript estático servido pelo Hotspot.
- Hotspot e scripts RouterOS para controle de rede e automações.
- Persistência local no roteador, sujeita a prova de consistência, capacidade e recuperação.
- Chamadas HTTPS diretas aos gateways, se TLS/JSON/segredos forem suportados com segurança.
- WireGuard nativo para acesso remoto.

## Limites que precisam ser resolvidos

RouterOS não é um servidor de aplicação geral. HTML/JS estático não substitui endpoints dinâmicos nem pode guardar credenciais. A migração precisa demonstrar:
- cadastro próprio e autenticação segura;
- armazenamento de senhas e tokens com primitivas criptográficas adequadas;
- endpoints dinâmicos para operações do portal e painel sem expor a API administrativa;
- HTTPS/TLS, JSON, timeouts e tratamento de erros;
- persistência consistente e recuperação após queda de energia;
- concorrência, idempotência e reconciliação de pagamentos;
- autorização de owner/admin no lado confiável.

Não usar senha em texto puro, criptografia artesanal ou credenciais de gateway no browser. Não confiar em retorno do navegador ou webhook sem autenticação como prova de pagamento.

## Estado

Decisão aprovada; migração em andamento apenas na documentação. A implementação anterior em Go/Container permanece na branch principal. Nenhuma implementação nativa completa foi concluída ou homologada. Não instalar a branch de migração nem aceitar pagamentos reais.

## Critério de aceite

Somente declarar pronto após todas as funcionalidades passarem na matriz de paridade e nos testes físicos no E50UG, incluindo reinicialização, falha de energia, backup, restauração, VPN e segurança. Se uma função não puder ser implementada com segurança em RouterOS nativo, documentar o bloqueio sem removê-la do requisito.
