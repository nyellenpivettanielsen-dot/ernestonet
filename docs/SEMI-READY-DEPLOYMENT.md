# ErnestoNet — pacote semi-pronto de implantação

**Estado:** preparação documental e operacional. Não é autorização para aplicar mudanças no roteador.

Este pacote transforma as quatro pendências em etapas verificáveis. O objetivo é reduzir o trabalho manual sem presumir que a rede do cliente esteja vazia ou que os recursos antigos do roteador correspondam ao inventário atual.

## Regras de segurança inegociáveis

- Não resetar o E50UG, formatar o USB, apagar diretórios existentes nem substituir Container/rootfs.
- Não importar em lote todos os templates de RouterOS.
- Não habilitar acesso administrativo pela WAN.
- Não ativar pagamentos reais antes de confirmar a validação server-side e a reconciliação.
- Não executar alterações se o backup não puder ser criado e conferido.
- O instalador deve parar em caso de estado desconhecido; nunca interpretar ausência de informação como rede vazia.
- Segredos, tokens, chaves privadas e backups binários não devem ser enviados ao GitHub.

## Fase A — inventário e pré-instalação (somente leitura)

Contrato de estados, bloqueios e idempotência: [INSTALLER-STATE-MACHINE.md](INSTALLER-STATE-MACHINE.md).

Requisitos do assistente completo de configuração do provedor: [PROVIDER-SETUP-WIZARD.md](PROVIDER-SETUP-WIZARD.md).

1. Executar o bootstrap HTTPS existente: [ONE-COMMAND-INSTALL.md](ONE-COMMAND-INSTALL.md).
2. Ler `INSTALL-STATE.txt` e guardar uma cópia fora do roteador.
3. Executar o endpoint autenticado de diagnóstico, quando o serviço local estiver instalado e a rota REST estiver homologada.
4. Comparar os resultados com o inventário físico atual:
   - modelo E50UG e versão exata do RouterOS;
   - arquitetura, RAM e armazenamento USB;
   - WAN, LAN, bridges, VETH, DHCP, rotas e NAT;
   - HotSpot, perfis, walled garden e sessões;
   - Containers, imagens, root-dir e mounts;
   - certificados e serviços de gerenciamento.
5. Classificar cada recurso como PRESERVAR, REUTILIZAR, AJUSTAR, CRIAR ou BLOQUEAR. Qualquer conflito sem decisão explícita bloqueia a fase de aplicação.

**Saída exigida:** inventário datado + plano de mudanças proposto. Nenhuma alteração de rede nesta fase.

## Fase B — backup e recuperação

1. Criar backup binário do RouterOS e export textual em armazenamento externo seguro.
2. Copiar também os arquivos do ErnestoNet que serão tocados, incluindo portal, certificados públicos e configuração do serviço. Não copiar chaves privadas para GitHub.
3. Registrar tamanho, data, versão RouterOS e local de armazenamento.
4. Confirmar que os arquivos aparecem no WinBox > Files e baixar uma cópia para computador seguro.
5. Fazer restauração apenas em equipamento de laboratório ou após janela de manutenção aprovada. Um arquivo criado não é um backup comprovado até que a restauração seja testada.

**Critério de aprovação:** backup legível, cópia externa verificada e ensaio de restauração documentado. Sem isso, não prosseguir para alterações.

## Fase C — provisionamento idempotente

O futuro orquestrador deverá trabalhar em módulos independentes e registrar cada decisão:

1. Pré-condições e bloqueios.
2. Plano de mudanças e aprovação explícita.
3. Backup e verificação.
4. Preparação de diretórios gerenciados sem apagar dados existentes.
5. Configuração de rede somente após identificar interfaces e topologia reais.
6. Preparação do Container somente após confirmar suporte da versão exata do RouterOS, arquitetura, espaço e imagem assinada/versionada.
7. Configuração do serviço local e HTTPS.
8. HotSpot, portal e regras de acesso.
9. Health checks e relatório final.
10. Rollback documentado para cada alteração aplicada.

Cada módulo deve ser reexecutável sem duplicar bridges, VETH, regras NAT, perfis, usuários, certificados ou agendamentos. Se o estado divergir do esperado, deve parar e pedir revisão.

## Fase D — HotSpot, teste grátis e plano de 30 dias

Homologar em rede de teste antes de clientes reais:

- cliente novo recebe exatamente 10 minutos de teste, sem poder renovar indefinidamente por troca de MAC;
- portal abre em dispositivos Android, iOS e Windows;
- compra Pix cria cobrança única e pendente;
- confirmação de pagamento é consultada no servidor junto ao provedor, nunca aceita apenas por retorno do navegador;
- webhook é autenticado/validado, idempotente e tolera reenvio;
- acesso é liberado somente após confirmação de pagamento aprovado;
- plano concede 30 dias a partir da regra de ativação definida;
- expiração bloqueia acesso sem apagar conta ou histórico;
- limite de 3 dispositivos por conta é aplicado no servidor e reconciliado com RouterOS;
- usuário administrador autorizado não paga; conta de teste `Ernestoteste` continua como cliente pagante;
- usuário proprietário `ernestogm` só recebe privilégios após provisionamento seguro e validação de identidade.

Não usar credenciais ou pagamentos reais durante os testes iniciais. Usar sandbox e contas de teste.

## Fase E — WireGuard e administração remota

1. Definir primeiro a topologia e confirmar se o roteador está atrás de NAT/CGNAT.
2. Gerar chaves individualizadas no ambiente de destino; não armazenar chaves privadas no repositório.
3. Criar perfil de acesso mínimo, somente para administração necessária.
4. Restringir serviços administrativos à LAN e à interface WireGuard.
5. Não publicar WinBox, SSH, API, REST ou painel diretamente na WAN.
6. Testar conexão, revogação de peer, perda de túnel e recuperação local.
7. Se houver CGNAT, documentar a limitação e aprovar uma alternativa antes de prometer acesso remoto.

**Critério de aprovação:** acesso remoto funcional, limitado, revogável e testado sem exposição de serviços administrativos na internet.

## Critérios de pronto para produção

A instalação só pode ser marcada como concluída quando todos forem verdadeiros:

- [ ] Inventário físico atual conferido.
- [ ] Backup e restauração testados.
- [ ] Plano de alterações aprovado e rollback disponível.
- [ ] Instalador idempotente testado no E50UG com a versão exata do RouterOS.
- [ ] Container e serviço local iniciam após reboot.
- [ ] HotSpot e teste grátis validados em dispositivos reais.
- [ ] Plano de 30 dias, expiração e limite de dispositivos validados.
- [ ] Pix testado em sandbox e em transação controlada, com confirmação server-side.
- [ ] Painel administrativo e contas/roles validados.
- [ ] WireGuard testado, com chaves privadas fora do Git.
- [ ] Relatório final sem erros críticos.

## Situação atual conhecida

O bootstrap existente prepara arquivos e executa preflight; não aplica configuração de rede, firewall, HotSpot, Container, certificados, usuários ou VPN. O diagnóstico autenticado é somente leitura e ainda precisa ser executado no E50UG. Portanto, este documento organiza a implantação e define bloqueios; não declara que o instalador completo esteja implementado nem que houve homologação física.
