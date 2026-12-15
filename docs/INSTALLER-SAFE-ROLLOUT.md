# Plano de conclusão segura do instalador

Este documento separa o que pode ser automatizado sem conhecer a configuração do roteador do que exige inventário, decisão ou homologação física.

## Estado confirmado no repositório

O bootstrap atual baixa arquivos por HTTPS validado, verifica E50UG/RouterOS 7.x/USB e grava um preflight. Ele **não instala** rede, firewall, HotSpot, Container, certificados, VPN ou pagamentos. Não chamar essa etapa de instalação completa.

## Sequência obrigatória para o instalador final

1. **Pré-verificação somente leitura** — identificar modelo, RouterOS, arquitetura, interfaces, bridges, endereços, rotas, DHCP client/server, pools, DNS, firewall, HotSpot, containers, discos e espaço.
2. **Relatório de conflitos** — comparar o inventário com o perfil pretendido sem assumir que ether1 é WAN ou ether2–ether5 estão livres. Qualquer ambiguidade interrompe a automação.
3. **Backup e confirmação** — gerar export textual e backup binário com nome único, verificar presença/tamanho e instruir cópia externa. Exports podem conter informações sensíveis; nunca enviar para logs públicos.
4. **Plano de mudanças** — produzir uma lista explícita do que será criado/alterado. Não remover nem substituir objetos que não tenham sido criados pelo ErnestoNet.
5. **Aplicação por fases** — uma fase por vez, com pré-condições, checkpoint e teste de saúde após cada mudança. Nunca executar um lote cego de scripts.
6. **Serviço local** — validar armazenamento persistente, Container ARMv5, imagem versionada, health check e recuperação após reinicialização.
7. **HotSpot e portal** — instalar arquivos, configurar Walled Garden estritamente necessário e validar login, trial e sessão paga.
8. **TLS e administração remota** — certificados, permissões mínimas e WireGuard; nenhum serviço administrativo exposto na WAN.
9. **Pagamentos** — credenciais configuradas localmente, sandbox, verificação server-side, idempotência, expiração e reconciliação de webhooks.
10. **Aceitação e rollback** — teste físico, restauração comprovada e procedimento de retorno antes de habilitar clientes reais.

## Barreiras de segurança

- Não formatar, particionar ou apagar USB automaticamente.
- Não resetar o roteador nem substituir bridge, DHCP, firewall ou endereçamento existente.
- Não alterar Device Mode automaticamente: pode exigir confirmação física.
- Não publicar tokens, senhas, chaves privadas, exports ou dados de clientes.
- Se não houver backup verificável, não aplicar mudanças.
- Se houver conflito ou falha de health check, parar e preservar a configuração atual.
- A instalação deve retomar de checkpoints idempotentes; não repetir cobranças nem criar objetos duplicados após reboot.

## Critérios para declarar pronto

Apenas CI verde não basta. Exigir execução no E50UG/RouterOS exato, persistência e restauração testadas, cliente Android/iOS/Windows, trial, pagamento sandbox, renovação, bloqueio, VPN, reboot e rollback.

## Pendências que dependem do equipamento/proprietário

- Inventário atual do MikroTik e confirmação do papel de cada porta.
- Escolha e homologação do armazenamento ext4 para runtime; o USB FAT32 observado anteriormente é somente staging, não runtime aprovado.
- Confirmação física do Device Mode quando solicitada pelo RouterOS.
- Credenciais privadas de Mercado Pago/InfinitePay configuradas localmente, nunca no Git.
- Testes físicos de rede, Container, HotSpot, certificados, WireGuard, pagamento e restauração.
