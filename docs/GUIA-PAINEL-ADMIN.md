# Guia do painel administrativo ErnestoNet

Este guia descreve o painel administrativo existente no código e separa as funções atuais das melhorias planejadas. A disponibilidade em produção depende da instalação e homologação do serviço no MikroTik.

## Acesso

- O acesso é feito por conta individual, usando telefone e senha.
- A conta principal (owner) é identificada pelo telefone definido na configuração inicial do serviço (`ADMIN_OWNER_PHONE`).
- O painel deve ser acessado por HTTPS e, para gerenciamento remoto, pela VPN WireGuard.
- Não publique a porta administrativa 8443 diretamente na internet.

## Áreas do painel atual

### Visão geral
Apresenta o estado da comunicação com o MikroTik, quantidade de clientes, sessões conectadas, cobranças registradas e situação da configuração de pagamento.

### Clientes
Permite consultar clientes, situação do plano, vencimento e dispositivos cadastrados. O administrador pode bloquear ou liberar um cliente. A liberação de uma conta vencida pode conceder 30 dias de cortesia, conforme a regra exibida no painel; use com atenção.

### Conectados
Mostra os dispositivos/sessões HotSpot ativos no momento.

### Pagamentos
Mostra o histórico das cobranças e seus estados.

### Meio de pagamento
O painel atual permite:
- cadastrar e validar Access Token do Mercado Pago;
- cadastrar InfiniteTag/handle e API Key da InfinitePay;
- selecionar o provedor ativo;
- consultar a situação de configuração;
- alterar o preço comercial do plano e consultar histórico de preços.

As credenciais são enviadas ao backend e armazenadas cifradas no estado local do serviço. Não envie credenciais por mensagens, issues ou commits.

**Mercado Pago:** prefira credenciais de teste durante a homologação.

**InfinitePay:** o Checkout Integrado não oferece sandbox. A primeira validação exige uma transação real de baixo valor, somente depois da homologação e com autorização do proprietário.

### Administradores
Somente o owner pode promover ou rebaixar contas. Administradores promovidos:
- recebem acesso gratuito ao serviço;
- usam sua própria conta;
- têm permissões limitadas;
- não podem assumir as funções exclusivas do owner, como alterar preço e credenciais dos gateways.

## Regras comerciais atuais

| Configuração | Regra atual |
|---|---|
| Preço inicial | R$ 15,00 |
| Duração | 30 dias corridos |
| Dispositivos por conta | Até 3 |
| Sessões simultâneas | Até 3 |
| Acesso temporário | 10 minutos para concluir pagamento |

O preço pode ser alterado no painel. A nova quantia vale para novas cobranças; cobranças já criadas preservam o valor original.

A duração de 30 dias e o limite de três dispositivos/sessões ainda são fixos no código e não são campos editáveis pelo painel nesta versão.

## Melhorias planejadas para simplificar a administração

A experiência desejada para o proprietário é controlar as operações comuns sem abrir o WinBox ou editar arquivos:

1. Assistente inicial para nome do serviço, preço, duração e limites.
2. Configuração guiada dos provedores de pagamento, com validação e instruções.
3. Tela de planos para ajustar preço, duração e número de dispositivos, com validação de impacto em pedidos existentes.
4. Gestão de administradores com explicação visual das permissões.
5. Diagnóstico da rede com mensagens compreensíveis e ações seguras.
6. Atualização e backup/restauração iniciados pelo painel, com confirmação e rollback.
7. Estado claro: conectado, atenção necessária, configuração pendente ou falha.

Esses itens não devem ser apresentados como concluídos até estarem implementados, testados e documentados.

## Segurança e operação

- Nunca reutilize a conta owner para operadores do dia a dia.
- Promova apenas pessoas que realmente precisam administrar o serviço.
- Use senha forte e acesso remoto por WireGuard.
- Não compartilhe tokens nem exportações sensíveis do RouterOS.
- Confirme o recebimento no backend/provedor antes de liberar acesso; uma tela de sucesso do navegador não comprova pagamento.
- Faça backup externo antes de atualização ou alteração de rede.

## Documentação relacionada

- [Instalação para usuário](../INSTALAR.md)
- [Implantação técnica](DEPLOYMENT.md)
- [Segurança do serviço local](LOCAL-SERVICE-SECURITY.md)
- [Testes de aceitação](ACCEPTANCE-TESTS.md)
