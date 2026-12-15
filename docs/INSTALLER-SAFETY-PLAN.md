# Plano do instalador seguro — ErnestoNet Router Manager

## Alvo inicial: MikroTik hEX Refresh E50UG

- CPU EN7562CT; RouterOS reporta arquitetura ARM 32-bit.
- O Container para processadores EN7562CT exige imagens Linux arm32/v5; compilar o binário de serviço com GOARCH=arm e GOARM=5.
- 512 MB RAM e 128 MB NAND não significam que a NAND seja armazenamento adequado para runtime de container.
- A documentação MikroTik recomenda disco externo de alto desempenho para containers (100 MB/s sequencial e 10K IOPS como referência).
- A ativação do Container exige acesso físico ao equipamento e confirmação no Device Mode.
- Não pressupor que qualquer pendrive USB FAT32 seja adequado como armazenamento de produção. Detectar filesystem, espaço e desempenho; não formatar automaticamente.
- Imagens de terceiros aumentam a superfície de ataque; fixar digest, validar origem e manter atualização/revogação.

Fontes oficiais:
- [E50UG / hEX refresh](https://mikrotik.com/product/hex_2024)
- [Container — RouterOS](https://help.mikrotik.com/docs/spaces/ROS/pages/84901929/Container)
- [REST API — RouterOS](https://help.mikrotik.com/docs/spaces/ROS/pages/47579162/REST+API)
- [Backup — RouterOS](https://help.mikrotik.com/docs/spaces/ROS/pages/40992852/Backup)

## Sequência obrigatória do instalador

1. **Identificação read-only:** modelo, architecture-name, versão RouterOS, uptime, CPU/RAM, packages, Device Mode, disks/filesystems, interfaces, endereços, rotas, DHCP, bridges e serviços.
2. **Compatibilidade:** interromper se modelo/arquitetura/RouterOS não estiver na matriz testada; não inferir capacidade a partir de nome comercial.
3. **Armazenamento:** medir espaço e filesystem; exigir mídia validada para o runtime; jamais formatar ou particionar automaticamente.
4. **Acesso físico:** se Device Mode exigir confirmação física para Container, parar e instruir o operador; não tentar contornar.
5. **Backup prévio:** export legível e backup binário protegido, com cópia externa e verificação de integridade antes de qualquer mudança.
6. **Plano de mudanças:** mostrar exatamente serviços, portas, endereços e regras que seriam criados; detectar conflito com configuração existente.
7. **Instalação isolada:** adicionar somente o serviço do painel; preservar WAN, bridge, DHCP, NAT, firewall, Wi-Fi/AP externo, DNS e rotas existentes.
8. **Firewall:** permitir o painel apenas de CIDRs LAN/VPN detectados e aprovados; nunca expor REST ou painel na WAN.
9. **Validação pós-instalação:** testar TLS, autenticação, sessão, comunicação REST e reinicialização do serviço.
10. **Rollback:** remover apenas os objetos criados pelo ErnestoNet e restaurar o backup quando explicitamente solicitado; nunca executar reset de fábrica como recuperação padrão.

## Operações de gerenciamento futuras

Cada operação deve ser um endpoint tipado e fechado. Para qualquer mutação:
- validar os parâmetros no servidor;
- verificar o impacto sobre a interface e a rota da sessão administrativa;
- criar checkpoint/backup;
- apresentar resumo e exigir confirmação explícita;
- executar somente a operação predefinida;
- verificar o estado final;
- registrar auditoria sem segredos;
- oferecer rollback seguro.

Não disponibilizar terminal RouterOS, scripts livres, comandos fornecidos pelo browser, nem uma API genérica que encaminhe POST para qualquer caminho. A REST API RouterOS também pode executar comandos de console via POST; por isso a aplicação não deve expor esse poder diretamente.

## Preflight disponível

`routeros/ROUTER-MANAGER-PREFLIGHT-READONLY.rsc` apenas imprime informações de diagnóstico. A validação automatizada `scripts/validate-router-manager-preflight.py` falha se comandos fora da allowlist forem adicionados.

## Estado

Este documento é uma especificação de segurança, não uma declaração de instalador pronto. Backup/restauração e operações de escrita ainda precisam de implementação e testes com roteador real. Não executar no equipamento até concluir a homologação.
