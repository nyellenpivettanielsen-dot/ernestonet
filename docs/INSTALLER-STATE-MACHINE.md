# ErnestoNet — máquina de estados do instalador

Este documento define o contrato que o instalador executável deverá seguir. Ele não é, por si só, um instalador e não autoriza mudanças no RouterOS.

## Estados e transições

| Estado | Ação permitida | Saída persistente | Condição para avançar |
|---|---|---|---|
| NEW | Verificar alvo e pré-requisitos | relatório inicial | E50UG, RouterOS suportado, USB montado |
| PREFLIGHT_OK | Coletar inventário somente leitura | inventário sanitizado | dados mínimos completos |
| INVENTORY_REVIEW | Classificar recursos existentes | plano CREATE/REUSE/ADJUST/PRESERVE/BLOCK | nenhuma ambiguidade crítica |
| AWAITING_APPROVAL | Mostrar resumo de mudanças | aprovação registrada | aprovação explícita do operador |
| BACKUP_RUNNING | Criar backup/export/cópia de arquivos | manifesto de backup | todos os arquivos verificados |
| BACKUP_VERIFIED | Confirmar cópia externa | manifesto assinado/identificado | backup não vazio e cópia externa confirmada |
| STAGING | Baixar artefatos versionados | hashes e versões | TLS válido, hashes conferidos |
| APPLYING | Aplicar um módulo por vez | journal por operação | pré-condição e backup válidos |
| VERIFYING | Testar serviço e rede | relatório de health checks | todos os testes críticos aprovados |
| COMPLETE | Finalizar sem pendências críticas | resumo final | reinicialização e persistência aprovadas |
| ROLLBACK_REQUIRED | Parar e orientar recuperação | diagnóstico e passos de recuperação | intervenção aprovada |
| BLOCKED | Não alterar nada | motivo do bloqueio | correção e nova execução |

## Regras de implementação

1. **Fail closed:** campo ausente, erro REST, timeout, resposta parcial ou inventário inconsistente deve bloquear a aplicação.
2. **Idempotência por identidade:** antes de criar qualquer recurso, localizar pelo identificador gerenciado e comparar propriedades. Não deduzir propriedade apenas pelo nome.
3. **Preservação:** recurso preexistente sem marcador de propriedade ErnestoNet é PRESERVE por padrão; nunca apagar ou substituir automaticamente.
4. **Operação pequena:** uma alteração por etapa, com leitura de verificação após cada escrita.
5. **Journal:** registrar estado anterior, intenção, comando/API aplicado, resposta, verificação posterior e timestamp. Excluir segredos e dados pessoais desnecessários.
6. **Aprovação vinculada:** aprovação deve se referir ao hash do plano, expirar e ser consumida uma única vez.
7. **Backup antes da escrita:** nenhuma alteração de rede, firewall, HotSpot, Container, certificado ou usuário sem backup verificado.
8. **Rollback explícito:** não prometer rollback automático quando a operação pode cortar a conectividade ou exigir acesso físico. Indicar quais passos são reversíveis e quais exigem console local.
9. **Sem shell arbitrário:** o instalador deve usar operações tipadas e allowlist; nunca aceitar comandos RouterOS livres vindos do painel ou de MCP.
10. **Sem segredos no repositório:** credenciais, chaves WireGuard, tokens de pagamento, senhas REST e material privado ficam no equipamento ou em canal seguro de provisionamento.

## Contrato do inventário

O inventário mínimo precisa identificar:
- modelo, board-name, RouterOS, arquitetura e recursos;
- disks, filesystem, mount-point, espaço livre e permissões;
- interfaces, bridge, endereços, rotas, DHCP client/server;
- firewall filter/NAT e interface lists;
- HotSpot servers, profiles, users profiles relevantes e walled garden;
- Containers, imagens, root-dir, mounts, VETH, bridges e portas;
- certificados por metadados (sem exportar private keys);
- serviços administrativos e seus endereços de escuta.

A coleta deve ser somente leitura e sanitizada. Não registrar MAC/telefone/usuário de clientes no relatório de implantação, salvo se indispensável e aprovado.

## Plano de aplicação modular

A sequência de alto nível é:

1. pré-condições;
2. inventário e classificação;
3. plano e aprovação;
4. backup e verificação;
5. staging com versão e hash;
6. rede/Container somente após revisão de topologia;
7. serviço local e TLS;
8. HotSpot e portal;
9. pagamentos em sandbox;
10. WireGuard;
11. health checks, reboot e persistência.

Cada módulo deve ter seu próprio preflight, função de aplicação, verificação pós-aplicação e estratégia de recuperação. O módulo de rede limpa não pode ser selecionado automaticamente se qualquer configuração existente for detectada.

## Eventos de bloqueio obrigatórios

- modelo ou versão fora da matriz homologada;
- armazenamento não montado, somente leitura ou insuficiente;
- backup incompleto ou sem cópia externa;
- Container existente cuja origem/propriedade não foi confirmada;
- rota padrão, WAN/LAN ou bridge ambígua;
- conflito de subnet, DHCP, NAT ou firewall;
- certificado expirado ou validação TLS indisponível;
- API REST indisponível ou autenticação inesperada;
- tentativa de expor administração na WAN;
- artefato sem hash/versionamento esperado;
- falha em health check ou reboot.

## Relação com o instalador atual

O bootstrap atual continua restrito a staging e preflight. A implementação da máquina de estados precisa ser feita em código, testada com mocks e depois homologada em equipamento de laboratório. Não importar este documento nem qualquer template como se fosse um script RouterOS.
