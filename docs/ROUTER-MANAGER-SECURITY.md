# Segurança do Router Manager

## Limites implementados
- Painel e API exigem HTTPS e origem dentro de CIDRs privados LAN/VPN.
- A lista vazia, redes públicas e rotas universais são rejeitadas.
- Login com sessão aleatória de 256 bits; cookie Secure, HttpOnly e SameSite=Strict.
- Token CSRF exigido em métodos não seguros, junto com validação estrita do cabeçalho Origin.
- Cinco falhas de login bloqueiam temporariamente o IP por cinco minutos.
- Sessões expiram após oito horas e são mantidas apenas em memória (reinício invalida todas).
- Cliente RouterOS usa HTTPS com validação de certificado e não segue redirecionamentos.
- URL REST exige o prefixo documentado `/rest`.
- Cliente só permite GET em caminhos constantes no código; não aceita path do usuário.
- Respostas REST limitadas a 1 MiB e filtradas por campos explicitamente selecionados.
- A UI escapa texto antes de inserir conteúdo no DOM.
- Healthcheck não fornece configuração nem dados do roteador.

## Limitações restantes
- Não há MFA nem gestão multiusuário.
- Limite de login é em memória e por IP; deve ser complementado por firewall e monitoramento.
- Sem auditoria persistente, backup binário, restauração ou alterações de configuração.
- A exportação textual `.rsc` é opcional e usa credenciais temporárias informadas no momento; requer um usuário separado com `read,write,ftp,test,api,rest-api`. Essa permissão `write` é ampla, por isso a senha não fica em ambiente nem é armazenada pelo app; restrinja a origem ao IP do Container e remova/desative o usuário temporário após o uso.
- O export textual omite senhas e chaves privadas, mas ainda contém topologia, endereços e regras e deve ser guardado como dado sensível.
- Sem instalador RouterOS, provisionamento de certificados ou criação automatizada do usuário REST.
- A credencial do usuário RouterOS é fornecida por ambiente; precisa ser guardada em arquivo de segredo com permissões restritas no runtime final.

## Regra para a próxima fase
Nenhuma escrita RouterOS deve ser habilitada até existir API de operações tipadas, usuário RouterOS com privilégio mínimo, backup/export verificado, confirmação explícita, checkpoint, auditoria sanitizada, verificação pós-ação e rollback testado. Não implementar endpoint de terminal, script genérico ou caminho REST fornecido pelo cliente.
