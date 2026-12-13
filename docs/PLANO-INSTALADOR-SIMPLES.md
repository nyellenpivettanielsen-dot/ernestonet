# Plano do instalador simples ErnestoNet

## Objetivo do produto

Uma pessoa que compra um MikroTik compatível para vender internet via Pix deve conseguir instalar e administrar o ErnestoNet sem precisar conhecer Docker, scripts RouterOS, certificados, firewall ou programação.

O GitHub é a origem oficial dos pacotes, checksums, notas de versão e atualizações. O serviço e os dados dos clientes continuam no próprio MikroTik; o GitHub não é servidor de execução nem banco de dados do negócio.

## Experiência de instalação desejada

1. Abrir a página principal do repositório.
2. Escolher uma Release estável compatível com o modelo.
3. Baixar um único pacote de instalação e conferir sua integridade.
4. Enviar o pacote ao MikroTik pelo WinBox ou pelo método suportado.
5. Executar um único comando de instalação.
6. Acompanhar o progresso e receber mensagens simples, em português.
7. Abrir o painel e concluir o assistente inicial.

## Comportamento obrigatório do instalador

### Pré-verificação, antes de alterar qualquer coisa
- Identificar modelo, arquitetura e versão do RouterOS.
- Verificar suporte a Container e device-mode.
- Identificar armazenamento, sistema de arquivos, espaço livre e permissões.
- Verificar conectividade, DNS, horário/NTP e certificados.
- Inventariar interfaces, bridges, veth, rotas, DHCP, HotSpot, firewall, NAT e serviços.
- Detectar instalações anteriores do ErnestoNet.
- Exibir incompatibilidades e interromper com explicação clara.

### Segurança e preservação
- Nunca formatar USB, resetar o roteador ou apagar configurações do usuário.
- Nunca duplicar bridge, veth, NAT, DHCP, HotSpot ou regras já existentes.
- Nunca substituir rootfs ou estado de clientes sem backup verificado e autorização explícita.
- Criar backup e instruir cópia externa antes de mudanças.
- Gerar segredos localmente com fonte criptograficamente segura.
- Não imprimir nem registrar senhas, tokens, chaves privadas ou dados de clientes.
- Aplicar mudanças em etapas idempotentes, com validação e rollback quando possível.
- Se detectar conflito ou estado desconhecido, parar em vez de tentar adivinhar.

### Instalação e validação
- Baixar o pacote correto para a arquitetura suportada.
- Verificar SHA-256 antes de importar ou atualizar.
- Preparar diretórios e mounts no armazenamento aprovado.
- Configurar certificados e integração REST de forma restrita.
- Configurar Container, portal, HotSpot, DNS/Walled Garden e VPN conforme o cenário detectado.
- Iniciar o serviço somente após validar os pré-requisitos.
- Testar health check, conectividade e acesso ao painel.
- Apresentar o endereço local/seguro do painel e próximos passos.

## Experiência de administração desejada

O painel deve concentrar as operações usuais:
- configurar nome do serviço e identidade visual;
- alterar preço, duração e limites de dispositivos;
- configurar e validar Mercado Pago e InfinitePay;
- consultar clientes, pagamentos e sessões;
- bloquear/desbloquear clientes;
- promover/rebaixar administradores com permissões claramente explicadas;
- verificar saúde do MikroTik e do serviço;
- criar e validar backups;
- verificar e instalar atualizações com changelog e rollback;
- configurar acesso remoto por WireGuard sem expor a administração na WAN.

As permissões devem seguir menor privilégio. O owner mantém controle de preço, credenciais de gateways e promoção/revogação de administradores. Administradores promovidos têm acesso gratuito, mas permissões limitadas.

## Distribuição e atualização pelo GitHub

- Cada build de candidato deve gerar pacote, checksum e notas de instalação.
- Releases candidatas devem permanecer marcadas como pré-release.
- Somente versões homologadas em hardware podem ser marcadas estáveis.
- O pacote deve informar modelos/arquiteturas e versões RouterOS suportadas.
- O painel deve consultar uma fonte de atualização autenticada/HTTPS, validar assinatura ou checksum e exibir a versão antes de atualizar.
- Atualização nunca deve apagar estado, contas, pagamentos, credenciais ou configurações do roteador.
- Manter procedimento de rollback e backup restaurável.

## Critérios mínimos para declarar pronto

- Instalação limpa em um equipamento compatível.
- Reinstalação/atualização sem duplicar recursos.
- Detecção de equipamento incompatível sem mudanças.
- Recuperação após interrupção durante download/instalação.
- Persistência após reboot e falta de energia simulada.
- Backup e restauração demonstrados.
- HotSpot validado em Android, iOS e Windows.
- Pagamentos de teste e confirmação server-side validados.
- WireGuard e HTTPS validados sem exposição da administração na WAN.
- Proprietário consegue configurar e operar o painel sem comandos após a instalação.

## Estado atual

O repositório já possui:
- build ARMv5 e publicação automática de pré-releases;
- pacote TAR, checksum e notas de instalação;
- scripts RouterOS de implantação e diagnóstico;
- painel administrativo com clientes, sessões, pagamentos, configuração de gateways, preço e gestão de administradores.

Ainda falta:
- instalador completo de um único comando, seguro e idempotente;
- matriz de compatibilidade de modelos e versões;
- homologação física do E50UG e de cenários de rede;
- assistente de primeira configuração;
- controles no painel para duração e limite de dispositivos;
- atualização pelo painel com backup, validação e rollback;
- testes de aceitação completos antes da primeira versão estável.

**Não tratar a Candidate 993 como versão de produção.**
