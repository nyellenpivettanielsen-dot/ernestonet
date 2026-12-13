# ErnestoNet — validação e preparação para produção

Atualizado em 13/12/2026. Branch: `feat/production-readiness-audit`.

## Controles de software
| Controle | Estado | Limite |
|---|---|---|
| Confirmação de pagamento | Consulta server-side e valida referência, valor e moeda | Credenciais e transação real ainda precisam ser homologadas |
| Retorno do navegador | Não é fonte de verdade para aprovação | Testar retorno interrompido e webhook |
| Duplicidade | Mutex de criação, bloqueio de pedido pendente por telefone e recuperação de pedidos `creating` | Não substitui idempotência do provedor; testar timeout após criação remota |
| Provisionamento | Pedido aprovado provisiona HotSpot via RouterOS REST; worker a cada 30 s | Exige Container, REST/TLS e perfil corretos |
| Expiração | Worker desabilita usuário e desconecta sessão vencida | Validar NTP e reboot |
| Auditoria | JSONL local de mutações administrativas, permissão 0600, consulta owner-only | Mesmo armazenamento; exportar em backups |
| Saúde operacional | Painel mostra RouterOS, sessões, pagamentos e gateway | Sem alerta externo automático |
| Backup | Scripts e procedimento documentados | Só é válido após restauração testada |
| Acesso remoto | WireGuard recomendado; gestão não deve ficar aberta na WAN | Túnel e regras exigem teste físico |

## Auditoria
Arquivo padrão: `DATA_FILE` + `.audit.jsonl`; variável opcional `AUDIT_FILE`. Registra data/hora UTC, operador, papel, método, rota, status HTTP e IP remoto. Não grava corpo da requisição, tokens, senhas ou payload de pagamento. Owner consulta a aba **Auditoria** ou `GET /admin/api/audit`. Inclua o arquivo no backup; não é trilha inviolável contra quem controla o sistema.

## Política de backup
1. Backup diário do estado, configuração RouterOS e arquivos necessários.
2. Manter sete cópias diárias e quatro semanais fora do MikroTik.
3. Criptografar e restringir acesso.
4. Nunca manter a única cópia no mesmo USB do runtime.
5. Testar restauração mensal em mídia/ambiente separado.
6. Incluir `DATA_FILE`, auditoria, certificados e scripts; manter segredos fora do Git.
7. Verificar espaço livre e resultado. Preservar o último backup válido em caso de falha.

Exports RouterOS podem conter segredos: não os envie ao GitHub sem sanitização.

## Matriz de homologação física
- [ ] Confirmar modelo, RouterOS, arquitetura e espaço livre.
- [ ] Confirmar USB ext4 e persistência após reboot.
- [ ] Validar TLS em Android, iOS e Windows.
- [ ] Iniciar Container sem substituir rootfs existente.
- [ ] Confirmar `/healthz` e RouterOS REST HTTPS.
- [ ] Confirmar HotSpot e perfil `plano-30d`.
- [ ] Cadastrar e autenticar em Android, iOS e Windows.
- [ ] Validar janela de 10 minutos.
- [ ] Usar credenciais de teste Mercado Pago; testar aprovado/recusado/pendente.
- [ ] Confirmar provisionamento somente após aprovação server-side.
- [ ] Interromper rede durante criação e validar recuperação sem cobrança duplicada.
- [ ] Testar webhook InfinitePay porta 8444, se selecionado.
- [ ] Testar CGNAT e reconciliação alternativa.
- [ ] Validar renovação, snapshot de preço/duração e limite de dispositivos.
- [ ] Validar expiração, bloqueio e desconexão.
- [ ] Validar bloqueio/liberação e promoção/rebaixamento de administradores.
- [ ] Confirmar eventos na aba Auditoria.
- [ ] Reiniciar roteador e confirmar recuperação do Container e estado.
- [ ] Criar backup externo e restaurar em ambiente separado.
- [ ] Confirmar gestão remota somente por WireGuard.
- [ ] Observar CPU, RAM, USB e logs em teste prolongado.

## Critério de produção
Só liberar após aprovação dos itens críticos, teste controlado dos gateways, restauração demonstrada e gestão remota protegida. CI verde isoladamente não autoriza produção.

## Resposta a falhas
- Pagamento pendente: não criar nova cobrança antes de reconciliar a existente.
- Débito sem acesso: recuperar pedido e conferir provedor/provisionamento; não solicitar novo pagamento sem investigar.
- RouterOS indisponível: não considerar provisionado só porque o provedor aprovou; corrigir conectividade e aguardar reconciliação.
- Webhook indisponível: verificar porta, DNS, certificado, firewall e CGNAT.
- Backup falhou: corrigir mídia/espaço/permissões; preservar a última cópia válida.
- Acesso suspeito: restringir gestão, trocar credenciais comprometidas, preservar logs/backups e revisar auditoria.
