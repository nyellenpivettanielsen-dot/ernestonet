# ErnestoNet — Gerenciador do MikroTik

O ErnestoNet está sendo direcionado para ser um **painel local de gerenciamento do próprio roteador MikroTik**. A ideia é instalar o serviço no equipamento, abrir o painel pela rede local e administrar o RouterOS depois da instalação.

**Não é um provedor de internet, portal de assinantes ou sistema de cobrança.** Pix, Mercado Pago, InfinitePay, planos comerciais, clientes pagantes e venda de acesso estão fora do escopo do produto.

> **Estado desta refatoração:** a branch atual documenta a direção correta e preserva o código legado enquanto a migração é feita. O repositório ainda contém componentes antigos de captive portal/pagamentos. Não instale esta branch como se já fosse o gerenciador final.

## O que o produto deverá fazer

- Mostrar modelo, versão RouterOS, arquitetura, uptime, CPU, memória e armazenamento.
- Monitorar interfaces, endereços IP, rotas, DHCP, leases e sessões.
- Consultar regras de firewall/NAT e serviços administrativos.
- Permitir operações de gerenciamento por ações específicas, validadas e confirmadas.
- Gerar e verificar backups, com orientação para cópia externa e restauração.
- Exibir diagnóstico e relatório sanitizado.
- Permitir administração remota somente por VPN segura, sem expor WinBox/REST/painel na WAN.

## Instalação desejada

Um único fluxo de instalação deve detectar o modelo, RouterOS, arquitetura, Device Mode, configuração atual, portas e armazenamento; fazer backup; instalar o serviço local compatível; habilitar somente a comunicação administrativa necessária; iniciar o painel e validar o acesso.

A instalação deverá preservar a configuração de rede existente por padrão. Não deve presumir WAN DHCP, criar bridge, trocar endereços IP, formatar discos, resetar o roteador ou apagar arquivos sem análise e aprovação explícita.

## Equipamento-alvo inicial

- MikroTik hEX Refresh E50UG.
- RouterOS v7, com versão exata validada antes de cada implantação.
- Serviço local para arquitetura ARMv5 quando Container for necessário.

O uso de Container e armazenamento externo depende da versão instalada, Device Mode, filesystem, espaço, desempenho e persistência. O USB FAT32 anteriormente observado não está aprovado como armazenamento de runtime. Nenhum disco deve ser formatado automaticamente.

## Segurança obrigatória

- Acesso inicial restrito à LAN.
- HTTPS com certificado confiável.
- Credenciais administrativas exclusivas e definidas no provisionamento; nenhuma senha fixa no código.
- Usuário RouterOS com privilégios mínimos.
- API de operações tipadas e allowlist; nunca aceitar comandos RouterOS arbitrários vindos do navegador.
- Proteção CSRF/origin, sessões seguras, rate limiting e auditoria.
- Backup/checkpoint antes de mudanças críticas e verificação posterior.
- WireGuard/VPN para acesso remoto; nunca abrir administração amplamente na WAN.

## Estado atual e limitações

O repositório herdou um sistema antigo de captive portal e pagamentos. Existe código de serviço local Go, cliente RouterOS REST e uma rota de diagnóstico com consultas allowlisted. Isso não equivale a um gerenciador completo: a autenticação e inicialização ainda têm dependências do produto antigo, e as operações de configuração do roteador não estão completas.

Consulte [Direção do produto e critérios de aceite](docs/PRODUCT-SCOPE-ROUTER-MANAGER.md).

## Desenvolvimento

No diretório `local-service`, os testes existentes podem ser executados com:

```sh
go test -race -count=1 ./...
go vet ./...
CGO_ENABLED=0 GOOS=linux GOARCH=arm GOARM=5 go build -trimpath -o /tmp/ernestonet .
```

Os testes atuais cobrem partes do produto legado. Eles não comprovam que a refatoração de gerenciador esteja concluída nem que o serviço funcione no E50UG físico.

## Próximas entregas obrigatórias

1. Remover do runtime a dependência de telefone do proprietário e gateways de pagamento.
2. Implementar autenticação administrativa própria.
3. Substituir o painel de clientes/pagamentos por painel de gerenciamento do RouterOS.
4. Completar operações tipadas para interfaces, IP, DHCP, firewall, serviços, backup e sistema.
5. Criar instalador que implante o gerenciador sem reconfigurar a rede existente.
6. Implementar rollback/desinstalação e homologar no E50UG físico.

**Não está pronto para instalação final em produção.** A branch é uma refatoração de escopo e documentação; a implementação funcional e homologação ainda precisam ser concluídas.
