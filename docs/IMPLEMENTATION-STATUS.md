# Estado de implementação — ErnestoNet

## Decisão atual

O requisito do usuário é manter 100% das funcionalidades e executar tudo diretamente no MikroTik E50UG / RouterOS 7.20.x, sem Container, VPS ou armazenamento USB/SSD para runtime.

A branch `architecture/native-routeros-only` contém a documentação da migração. **Ela ainda não contém uma implementação nativa funcional.** A branch `main` preserva o sistema anterior baseado em Go/Container e armazenamento externo.

## Funcionalidades obrigatórias

1. Cadastro com nome completo, telefone, e-mail e senha.
2. Login e painel do cliente.
3. Plano de R$ 15,00 por 30 dias inicialmente; owner pode alterar o preço e pedidos existentes mantêm o valor original.
4. Até três MACs por conta e três sessões simultâneas.
5. Janela temporária de 10 minutos por MAC para concluir pagamento.
6. Mercado Pago Pix e InfinitePay; aprovação somente após consulta server-side independente.
7. Renovação, expiração, bloqueio, reconciliação e proteção contra cobrança/liberação duplicada.
8. Painel administrativo com clientes, dispositivos, sessões, pagamentos, configuração de preço e gateway.
9. Owner promove/rebaixa administradores; admins promovidos têm acesso gratuito e permissões limitadas.
10. Acesso remoto administrativo por WireGuard e firewall restritivo.

## Estado por componente

- HTML/CSS/JavaScript: arquivos estáticos existentes podem ser reutilizados/adaptados para o Hotspot.
- Hotspot, perfis, sessões, MAC e regras básicas: recursos nativos disponíveis, mas a integração completa ainda precisa ser testada.
- Cadastro próprio e autenticação segura: não implementados nativamente.
- Banco/estado transacional e recuperação após falha: não implementados nativamente.
- Mercado Pago e InfinitePay sem backend Go: não implementados; HTTPS/JSON/TLS e proteção de credenciais precisam de prova de conceito.
- Painel administrativo dinâmico e controle de papéis: não implementados nativamente.
- WireGuard: template revisado para administração do próprio roteador via VPN; requer chave pública real, conferência do firewall e validação física.
- Auditoria RouterOS: script somente leitura adicionado para coletar versão, recursos, serviços, Hotspot, VPN e certificados.
- Prova JSON/HTTPS outbound: script não destrutivo criado; ainda não executado no E50UG.
- Trial de 10 minutos: template corrigido para os nomes documentados `trial-uptime-limit` e `trial-uptime-reset`; cria/valida apenas o User Profile e não altera `login-by` nem o Server Profile. A ativação do trial no Server Profile é manual e pendente.
- CI nativo: workflow separado valida invariantes estáticas dos scripts; não é parser RouterOS nem homologação.
- CI legado: build de Container e atualização da release foram restringidos a push em `main`; pull requests não devem publicar artefatos Container.
- Endpoints HTTP dinâmicos: bloqueio técnico identificado; REST RouterOS não permite criar rotas customizadas e não fornece CORS para o portal.
- Testes de aceitação da arquitetura nativa: pendentes.

## Bloqueios técnicos obrigatórios

RouterOS scripting não equivale a um backend web. Um HTML/JS estático não pode guardar tokens de gateway nem decidir que um pagamento foi aprovado. Não expor credenciais administrativas ou API do roteador ao navegador. Não armazenar senhas em texto puro e não inventar criptografia.

O bloqueio específico de endpoints HTTP está detalhado em `docs/NATIVE-HTTP-ENDPOINT-BLOCKER.md`. Administração remota do roteador via WireGuard não equivale a um backend comercial para os clientes.

Antes de implementar os fluxos completos, demonstrar no RouterOS 7.20.x:
- HTTPS com validação de certificado, timeouts e respostas grandes;
- parsing e geração JSON seguros;
- primitivas criptográficas adequadas para senhas e segredos;
- gravação consistente, concorrência, idempotência e recuperação após reboot;
- forma segura de servir operações dinâmicas ao painel sem entregar credenciais ao browser.

Se uma prova falhar, não marcar o requisito como concluído nem reduzir silenciosamente a funcionalidade.

## Plano de trabalho

- [x] Requisito de execução nativa registrado.
- [x] Matriz de paridade criada.
- [x] Auditoria inicial somente leitura e análise do modelo REST.
- [x] Criar prova de conceito RouterOS 7.20.x para HTTPS/JSON (execução no E50UG pendente).
- [ ] Prova de criptografia de senha/segredos e persistência transacional.
- [ ] Núcleo de contas e autenticação.
- [ ] Ledger de 30 dias, preço e renovação.
- [ ] Limite de dispositivos e janela temporária.
- [ ] Mercado Pago e InfinitePay com confirmação independente.
- [ ] Painel cliente e administrativo.
- [ ] Papéis owner/admin e acesso gratuito administrativo.
- [ ] WireGuard, firewall e auditoria.
- [ ] Testes de reboot, falha de energia, backup, restauração, carga e segurança.

## Regra de liberação

A versão só será declarada funcional quando todos os requisitos passarem nos testes no E50UG físico. Até lá, não instalar a migração em produção nem aceitar pagamentos reais.
