# Segurança do Router Manager

## Limites implementados
- O painel e a API de diagnóstico exigem HTTPS, autenticação e CIDR de origem permitido.
- A lista vazia de CIDRs bloqueia a inicialização; redes universais IPv4/IPv6 são rejeitadas.
- O cliente REST usa HTTPS com verificação de certificado; não há modo insecure.
- O cliente só permite GET para caminhos constantes no código.
- A resposta do diagnóstico inclui somente campos explicitamente selecionados.
- A UI escapa conteúdo exibido antes de inseri-lo no DOM.
- O healthcheck não fornece configuração nem dados do roteador.

## Não implementado ainda
- Sessões web com cookies, MFA e gestão de usuários.
- Operações de escrita, backup automático, rollback e auditoria persistente.
- Instalador RouterOS, provisionamento de certificados e criação automatizada do usuário REST.
- Rate limit por conta e política de rotação de credenciais.

## Regra para a próxima fase
Nenhuma escrita RouterOS deve ser habilitada até existir API de operações tipadas, verificação de permissões, confirmação explícita, checkpoint, auditoria sanitizada e testes de falha/rollback. Não implementar endpoint de terminal, script genérico ou caminho REST fornecido pelo cliente.
