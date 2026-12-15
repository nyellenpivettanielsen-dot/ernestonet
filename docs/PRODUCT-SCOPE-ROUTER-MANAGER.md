# Direção do produto — ErnestoNet Router Manager

Atualizado em 15/12/2026.

## Objetivo correto

O ErnestoNet é um **gerenciador local do MikroTik**. O usuário instala o pacote no próprio equipamento, acessa um painel administrativo e consulta/gerencia o RouterOS posteriormente.

Não é um provedor de internet, SaaS, portal de assinantes ou plataforma de cobrança.

## Fora do escopo

Não fazem parte do produto:
- venda de acesso à internet;
- cadastro de clientes/assinantes;
- planos comerciais, validade de assinaturas ou limite de dispositivos por pagante;
- Hotspot para cobrança;
- Pix, Mercado Pago, InfinitePay, checkout, webhook ou reconciliação financeira;
- configuração de APs de terceiros como se fossem gerenciáveis pelo RouterOS.

Os módulos antigos de captive portal e pagamentos devem ser removidos/depreciados em uma migração controlada. Não apagar dados nem sobrescrever a configuração existente do roteador durante a instalação.

## Escopo funcional do gerenciador

### Primeira versão
1. Inventário do roteador: modelo, RouterOS, arquitetura, uptime, CPU, memória e armazenamento.
2. Interfaces: estado, tráfego, habilitar/desabilitar interface com confirmação.
3. Rede: endereços IP, rotas, DHCP clients/servers e leases.
4. Firewall: visualizar filtros e NAT; alterações somente por operações tipadas e com confirmação.
5. Serviços administrativos: visualizar estado/portas e permitir endurecimento de acesso sem expor administração na WAN.
6. Sistema: identidade, relógio/NTP, DNS, certificados e logs resumidos.
7. Backup: export e backup binário, verificação de existência/tamanho/hash e instruções de cópia externa/restauração.
8. Ações críticas: reboot e reset devem ser separados, com confirmação explícita e aviso de perda de acesso/dados. Reset não deve fazer parte da instalação padrão.
9. Diagnóstico: relatório exportável, sanitizado, sem senhas, tokens, chaves privadas ou dados pessoais desnecessários.

### Administração e segurança
- Painel acessível inicialmente somente pela LAN.
- Acesso remoto somente por WireGuard ou VPN equivalente, nunca por abertura ampla da WAN.
- HTTPS com validação real de certificado.
- Conta administrativa criada no primeiro provisionamento; segredo exclusivo, nunca hardcoded ou publicado no Git.
- Permissões mínimas no usuário RouterOS REST/API.
- Lista fechada de operações RouterOS; proibir execução de comandos arbitrários enviados pelo navegador.
- CSRF/origin validation, sessão segura, rate limiting, auditoria de ações e redaction de segredos.
- Leitura primeiro; toda mutação deve ter validação, confirmação, checkpoint/backup quando aplicável e verificação pós-ação.

## Instalação

O instalador deve:
1. detectar modelo, RouterOS, arquitetura, Device Mode, portas e configuração atual;
2. apresentar preflight e bloquear alvos não suportados;
3. fazer backup/export antes de qualquer alteração;
4. verificar espaço e filesystem sem formatar discos automaticamente;
5. instalar o serviço local compatível com ARMv5 e configurar persistência;
6. habilitar apenas o mínimo necessário para comunicação local segura;
7. iniciar o painel e validar healthcheck e acesso RouterOS;
8. deixar a configuração de rede existente intacta por padrão;
9. emitir relatório e fornecer procedimento de desinstalação/rollback.

A instalação não deve presumir WAN DHCP, bridge LAN, endereços IP, interfaces livres, reset de fábrica ou armazenamento ext4 sem detectar e obter aprovação.

## Estado real herdado do repositório

O código atual ainda contém um produto antigo de captive portal e pagamentos. Existe um endpoint de diagnóstico RouterOS com leituras allowlisted, mas ainda não existe um gerenciador completo com operações de configuração genéricas. O wizard de provedor não atende ao objetivo e deve ser substituído por um assistente de instalação do gerenciador.

A mudança de escopo exige:
- separar/remover o domínio de pagamentos/assinantes do binário e do painel;
- eliminar a exigência de telefone do proprietário e credenciais de gateway no startup;
- criar autenticação administrativa independente do modelo de cliente;
- completar a API tipada para operações de gerenciamento;
- criar UI de gerenciamento do RouterOS;
- refazer o instalador para apenas implantar o serviço e proteger o acesso, sem reconstruir a rede do usuário;
- atualizar testes, CI, documentação e artefatos.

## Critérios de aceite

- [ ] Serviço inicia sem telefone de proprietário, token de pagamento ou gateway.
- [ ] Nenhum fluxo de cliente, cobrança, checkout ou portal comercial aparece na UI.
- [ ] Diagnóstico mostra dados reais do RouterOS e mascara informações sensíveis.
- [ ] Operações de escrita são tipadas, autenticadas, auditadas e confirmadas.
- [ ] Não há endpoint de execução arbitrária de comandos.
- [ ] Instalação preserva configuração de rede existente e faz backup antes de mudanças.
- [ ] Desinstalação/rollback documentados e testados.
- [ ] Testes Go, vet, build ARMv5 e validações RouterOS passam.
- [ ] Homologação física no E50UG comprova instalação, reboot, acesso local, VPN opcional e restauração.

**Não declarar pronto para produção enquanto os critérios acima e a homologação física não forem concluídos.**
