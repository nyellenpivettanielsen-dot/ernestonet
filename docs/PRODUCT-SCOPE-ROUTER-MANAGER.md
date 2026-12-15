# Direção do produto — ErnestoNet Router Manager

Atualizado em 15/12/2026.

## Objetivo correto

O ErnestoNet é um **gerenciador local do MikroTik**. O usuário instala o serviço no próprio equipamento, acessa um painel administrativo e consulta/gerencia o RouterOS posteriormente.

Não é um provedor de internet, SaaS, portal de assinantes ou plataforma de cobrança.

## Fora do escopo

- Venda de acesso à internet, cadastro de clientes/assinantes ou planos comerciais.
- Hotspot para cobrança, Pix, Mercado Pago, InfinitePay, checkout ou webhooks.
- Configuração de APs de terceiros como se fossem gerenciáveis pelo RouterOS.

O runtime antigo de captive portal/pagamentos permanece temporariamente no repositório, mas não é a nova aplicação. A migração deve ser controlada, sem apagar dados ou alterar o roteador do usuário.

## Implementação disponível agora

O módulo independente `router-manager/` inicia sem telefone do proprietário, gateway de pagamento ou cadastro de assinantes. Inclui painel HTTPS, sessões seguras com cookies protegidos, token CSRF para métodos não seguros, bloqueio temporário após falhas de login, allowlist de CIDRs privados, cliente REST com validação TLS e prefixo `/rest`, diagnóstico com propriedades explicitamente permitidas e preflight RouterOS somente leitura. Há Dockerfile ARM32/v5 e build de artefato no CI, ainda sem instalador RouterOS.

A entrega continua sem alterações de configuração. O login por sessão e uma exportação textual `.rsc` temporária foram implementados; ainda não há backup binário, restauração, auditoria persistente, instalador ou homologação física. As credenciais ainda são configuradas por ambiente; o provisionamento inicial e a gestão multiusuário não existem.

## Escopo funcional do produto

1. Inventário: modelo, versão RouterOS, arquitetura, uptime, CPU, memória e armazenamento.
2. Interfaces: estado e tráfego; habilitar/desabilitar somente com confirmação e proteção contra perda de acesso.
3. Rede: endereços IP, rotas, DHCP clients/servers e leases.
4. Firewall/NAT: leitura e alterações por operações tipadas.
5. Serviços administrativos: estado/portas e hardening sem expor administração na WAN.
6. Sistema: identidade, relógio/NTP, DNS, certificados e logs resumidos.
7. Backup: export e backup binário, integridade e procedimento de restauração.
8. Ações críticas: reboot e reset separados, confirmação forte; reset nunca na instalação padrão.
9. Diagnóstico exportável, sanitizado.

## Segurança obrigatória

- Painel inicialmente LAN-only; remoto somente por WireGuard/VPN.
- HTTPS com validação de certificado no cliente e servidor.
- Credenciais exclusivas, provisionadas no primeiro uso; nunca hardcoded.
- Usuário RouterOS REST separado, com privilégios mínimos.
- Lista fechada de operações; nunca executar comandos arbitrários enviados pelo navegador.
- CSRF/origin, sessões seguras, rate limit e auditoria.
- Leitura primeiro; cada mutação exige validação, confirmação, checkpoint/backup e verificação pós-ação.
- Não registrar senhas, tokens, chaves privadas ou dados pessoais desnecessários.

## Instalação

O instalador deve detectar modelo, RouterOS, arquitetura, Device Mode, portas e configuração atual; apresentar preflight; fazer backup; validar espaço/filesystem; instalar o serviço compatível; habilitar apenas comunicação local necessária; validar o painel e fornecer rollback.

Não presumir WAN DHCP, bridge LAN, endereços IP, interfaces livres, reset de fábrica ou armazenamento ext4. Não formatar discos nem reconfigurar a rede automaticamente.

## Critérios de aceite

- [x] Novo módulo inicia sem dependência do fluxo de pagamentos/assinantes.
- [x] API de diagnóstico usa apenas GET em caminhos allowlisted.
- [x] Resposta de diagnóstico seleciona campos explicitamente.
- [x] Painel HTTPS com autenticação e restrição de CIDR.
- [x] Sessões seguras, CSRF e rate limit em memória.
- [ ] Provisionamento inicial e gestão de usuários.
- [ ] Testes de integração com RouterOS real (testes REST com servidor HTTPS simulado já existem).
- [x] Exportação textual `.rsc` com credencial temporária, leitura em blocos e remoção do arquivo temporário.
- [ ] Backup binário, verificação, restauração e rollback testados.
- [ ] Operações de escrita tipadas, confirmadas e auditadas.
- [x] Preflight RouterOS somente leitura e validador CI.
- [x] Dockerfile e build de imagem ARM32/v5 em CI.
- [ ] Validar leitura de certificados/volumes e rede no Container real.
- [ ] Instalador seguro e desinstalador/rollback.
- [ ] Remoção controlada do legado comercial.
- [ ] Homologação física no E50UG e versão RouterOS suportada.

**Não declarar pronto para produção enquanto os itens pendentes e a homologação física não forem concluídos.**
