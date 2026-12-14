# Automação supervisionada do MikroTik

## Estado atual verificado — 2026-12-14

- PR #13 continua em rascunho e não foi mesclada.
- O commit `809a5ef7a5a0bc25012cfd64e65e00dd8ca17ce5` passou no GitHub Actions: testes unitários, análise estática, guarda de compatibilidade RouterOS 7.20.8, cross-build ARMv5 e construção da imagem ARMv5 concluídos com sucesso (run 49320863577).
- O código inclui diagnóstico somente leitura, endpoint MCP opt-in somente leitura, fila persistente de aprovação owner-only e um executor fechado para `set_dns_servers`.
- O executor permanece desativado por padrão; só pode ser habilitado por `SUPERVISOR_WRITE_ENABLED=true` e exige aprovação anterior e chamada separada do owner.
- **Ainda não há homologação física no E50UG.** Não habilitar o executor nem instalar/atualizar o Container de produção antes dos testes REST reais e de backup externo verificado.
- Não há túnel remoto nem conexão MCP com esta conversa. O MCP continua sem ferramentas de escrita.

> O histórico de implementação abaixo registra etapas anteriores. Quando alguma frase antiga disser que fila/executor ainda não existem ou que CI está pendente, prevalece este estado atual e as atualizações datadas mais recentes.

## Objetivo

Adicionar ao ErnestoNet uma camada de automação supervisionada para o RouterOS 7.20.8 do E50UG. O agente poderá executar diagnósticos e operações estritamente allowlisted; mudanças de configuração exigem aprovação explícita do owner.

**Estado desta especificação:** arquitetura inicial. Não habilita acesso remoto, não executa comandos no roteador e não altera a instalação atual.

## Limite de conectividade


O serviço ErnestoNet roda dentro do Container do MikroTik e consegue acessar o RouterOS pela REST HTTPS privada já prevista. Isso, sozinho, não permite que uma conversa do ChatGPT alcance a rede local: o E50UG está atrás de NAT e o endereço WAN observado é privado.

Para controle a partir do ChatGPT será necessário, numa fase posterior, conectar um servidor MCP/connector autenticado a um endpoint alcançável. A opção preferida é um túnel de saída iniciado pelo próprio Container até um relay HTTPS; não publicar WinBox, SSH, REST RouterOS ou o painel administrativo diretamente na WAN. A integração MCP deverá ser conectada e autorizada pelo usuário no ChatGPT. Sem essa conexão, o painel local continua sendo a interface de supervisão.

## Modelo de segurança

### Níveis de operação

1. **Leitura automática:** consultas fixas e somente leitura. Podem rodar sem aprovação, com rate limit e registro de auditoria.
2. **Alteração supervisionada:** catálogo fechado de operações, parâmetros tipados, pré-condições, plano de reversão e impacto apresentados antes da aprovação. Somente owner pode aprovar.
3. **Operações proibidas pelo agente:** comandos arbitrários, scripts livres, acesso ao terminal genérico, alteração de usuários administrativos, desligamento de firewall, exposição de serviços na WAN, reset de fábrica, formatação ou remoção de volumes/rootfs. A aprovação não libera essas operações.

### Regras obrigatórias

- Nunca aceitar texto de comando RouterOS ou caminho REST arbitrário vindo do modelo/cliente.
- Cada operação deve mapear para uma função Go específica e endpoints RouterOS fixos.
- Revalidar permissões, origem, sessão owner, pré-condições e estado atual imediatamente antes da execução.
- A aprovação deve estar vinculada ao hash do payload exato; qualquer alteração de parâmetro invalida a aprovação.
- Aprovações expiram em 5 minutos e são de uso único.
- Toda ação tem identificador idempotente, timeout, limite de tentativas e auditoria de solicitante/aprovador/resultado.
- Falha de pré-condição cancela a execução; não tentar "corrigir" o roteador por conta própria.
- Não retornar senhas, tokens, chaves privadas, CPF, dados de pagamento ou conteúdo sensível dos arquivos.
- A conta RouterOS REST continua restrita ao IP /32 do Container, HTTPS e firewall privado. Sua política `write` é ampla no RouterOS; por isso o serviço Go deve ser a única camada de comando e manter o catálogo fechado.
- A chave de conexão do relay/MCP deve ser independente das credenciais RouterOS e rotacionável.

## Catálogo inicial

### Leitura automática (primeira entrega)

- Estado do sistema, versão, board, memória e armazenamento.
- Estado de Container, mounts e VETH.
- Interfaces, endereços e rota padrão.
- Estado do Hotspot, perfis, clientes ativos e DHCP.
- Resumo de firewall/NAT com campos sensíveis omitidos.
- Estado de certificados (nome, validade e status; nunca exportar chave).
- Diagnóstico consolidado e recomendações, sem aplicar correções.

### Alterações que sempre exigem aprovação do owner

- Criar/alterar perfil Hotspot, trial e limites de dispositivos.
- Criar bridge/VETH, endereços, rotas, DHCP, DNS e regras de firewall/NAT.
- Criar/alterar conta REST, certificados, serviços administrativos ou VPN.
- Importar, configurar, iniciar, parar ou atualizar Container.
- Alterar portal ativo, plano comercial ou parâmetros de pagamento.
- Reiniciar o serviço ou o roteador.

A aprovação deve mostrar a mudança exata, os objetos afetados, o risco, as pré-condições e a estratégia de reversão. A primeira versão não deve oferecer reboot, reset, format, remoção de rootfs ou comandos livres como ações aprováveis.

## Fluxo

1. ChatGPT/connector solicita uma ação pelo nome do catálogo e argumentos tipados.
2. O serviço valida identidade, papel, limites e pré-condições.
3. Leitura segura pode ser executada imediatamente.
4. Alteração gera uma proposta imutável com diff/impacto e estado `pending_approval`.
5. Owner revisa e aprova ou rejeita no painel ErnestoNet.
6. Executor revalida o hash, expiração e pré-condições; executa uma função fixa.
7. O resultado e o estado posterior são registrados no audit log.
8. O solicitante recebe apenas o resultado sanitizado.

## Fases de implementação

- **Fase 1 — Diagnóstico local:** catálogo de leituras RouterOS fixas, testes com servidor HTTP simulado, UI local e auditoria.
- **Fase 2 — Aprovação:** fila persistente de propostas, aprovação owner-only, expiração, hash imutável, idempotência e revalidação.
- **Fase 3 — Executor restrito:** operações não destrutivas específicas, cada uma com pré-condições e compensação testadas.
- **Fase 4 — Ponte ChatGPT:** servidor MCP com ferramentas de catálogo (não terminal), autenticação separada e túnel de saída. Requer escolher e configurar um relay/túnel e conectar o MCP no ChatGPT.
- **Fase 5 — Homologação física:** testes no E50UG com backup externo verificado, primeiro em leitura, depois uma mudança de baixo risco aprovada.

## Critérios de aceite

- Nenhuma rota executa texto livre como comando.
- Usuário admin promovido pode consultar, mas não aprovar alterações críticas.
- Owner pode rejeitar/expirar propostas.
- Payload alterado após aprovação não executa.
- Repetição de request não duplica operação.
- Logs não contêm segredos.
- O serviço continua sem MCP/túnel: falha de conectividade externa não afeta Hotspot, autenticação nem pagamentos.
- Testes unitários, race detector, go vet e cross-build ARMv5 passam.
- A instalação física e os pagamentos só são declarados homologados após testes reais no equipamento.

## Relação com o estado atual do E50UG

A automação não deve ser instalada antes de concluir a conferência do estado real do roteador. No último diagnóstico fornecido pelo owner: RouterOS 7.20.8, pacote Container habilitado, USB ext4 montado, Hotspot ativo na ether3, mas sem Container cadastrado e sem `br-pix`/`veth-pix`. O diretório `rootfs-v2` e o TAR existente devem ser preservados até validar o pacote e criar backup externo independente.


## Atualização de implementação — 2026-12-14

- A primeira camada de diagnóstico está implementada em `GET /admin/api/supervisor/diagnostics`, protegida pela autenticação administrativa existente.
- O endpoint consulta somente caminhos REST fixos e usa exclusivamente HTTP GET: recursos do sistema, interfaces, endereços, rotas, DHCP, HotSpot, sessões (retorna apenas a contagem), firewall filter, NAT, serviços, metadados públicos dos certificados, Containers, VETH e discos.
- A resposta usa lista explícita de campos permitidos. Não devolve nomes de clientes, MACs, credenciais, chaves privadas, números de série, envlists ou regras arbitrárias completas.
- A leitura de diagnóstico também gera evento na auditoria administrativa.
- Testes simulam respostas REST e verificam GET-only, allowlist e redação de dados sensíveis.
- GitHub Actions do commit `607acc62823f9f31f2fb6bf1dcfa632e0a422c4d` concluiu com sucesso: testes Go, análise estática, guarda RouterOS e cross-build ARMv5. Essa execução antecede a ampliação de campos registrada nesta atualização; é necessário aguardar CI do novo HEAD para validar os commits mais recentes.

### Limites ainda ativos

- O endpoint de diagnóstico ainda não foi exercitado contra o E50UG físico; caminhos REST como `/certificate` e `/disk` precisam de confirmação na versão instalada.
- Ainda não há fila persistente de aprovação, executor de mutações, servidor MCP, túnel, nem conexão ChatGPT.
- Nenhuma alteração RouterOS é executada pelo supervisor nesta fase.
- O Container e a rede interna continuam ausentes no estado físico mais recente informado; não executar scripts antigos que presumem `br-pix`/`veth-pix` existentes.
- O PR continua em rascunho e não deve ser mesclado como versão de produção.


## Atualização MCP — endpoint inicial de leitura

- Foi adicionado um endpoint MCP Streamable HTTP stateless em `POST /mcp`, no listener HTTPS já existente do serviço local.
- O endpoint permanece desativado por padrão. Só responde quando `MCP_BEARER_TOKEN` está configurado com pelo menos 32 caracteres.
- A autenticação MCP usa token independente das credenciais REST do RouterOS. O tráfego exige TLS; HTTP simples é rejeitado.
- Métodos iniciais: `initialize`, `ping`, `tools/list` e `tools/call`.
- Catálogo inicial contém somente `router_diagnostics`, sem parâmetros e sem operações de escrita. Não existe terminal remoto, caminho REST fornecido pelo cliente ou execução de comandos.
- Chamadas de diagnóstico MCP geram evento de auditoria.
- Testes cobrem token ausente, exigência de TLS, inicialização, listagem de ferramenta, diagnóstico somente GET e rejeição de ferramenta/argumentos desconhecidos.

### Como habilitar (somente após implantação revisada)

Definir `MCP_BEARER_TOKEN` como segredo de ambiente gerado aleatoriamente com pelo menos 32 caracteres. Nunca colocar o valor no Git, em scripts públicos, no navegador ou nesta conversa. O endpoint deve ser publicado por túnel/relay com regra de roteamento exclusiva para `/mcp`; não encaminhar o listener inteiro nem publicar a REST do RouterOS.

**Ainda não habilitar no E50UG:** a implantação física do serviço, o caminho de túnel e a compatibilidade da conta ChatGPT precisam ser validados. O plano Go não tem a conexão personalizada MCP documentada para Business e Enterprise/Edu. A implementação atual é uma base de servidor MCP de diagnóstico, não uma conexão ativa com esta conversa.


## Decisão de arquitetura — ponte sob demanda no próprio E50UG

**Requisito do proprietário (2026-12-14):** não manter um PC ligado, não contratar VPS e usar a ponte apenas quando precisar. A instalação deve ser feita uma vez; depois, o proprietário quer ativar o acesso supervisionado sob demanda.

### O que é tecnicamente possível

- O serviço MCP pode ficar no Container do MikroTik e falar com RouterOS pela REST HTTPS privada.
- Como o roteador está atrás de NAT, o ChatGPT não consegue abrir uma conexão direta até o endereço privado do E50UG. Para acesso remoto é necessário um canal iniciado de dentro da rede (túnel de saída) ou outro relay alcançável.
- Cloudflare Tunnel é uma alternativa gerenciada que não exige administrar uma VPS própria, mas depende de conta Cloudflare, domínio configurado e do daemon `cloudflared`. A documentação oficial publica um binário Linux ARM genérico, mas isso **não comprova compatibilidade com ARMv5**. Antes de qualquer instalação, o artefato exato deve ser inspecionado (arquitetura/ABI), executado em teste isolado e ter hash verificado. Não baixar nem executar um binário ARM genérico no E50UG por suposição.
- Um túnel parado não pode ser ativado remotamente pelo próprio ChatGPT: se o canal estiver desligado, é necessário um acionamento local (painel LAN/RouterOS) ou um mecanismo de ativação sempre disponível. Esse trade-off precisa ser explicado ao proprietário antes da implantação.
- A documentação atual da OpenAI informa que conexões MCP personalizadas estão disponíveis para ChatGPT Business e Enterprise/Edu na web; não documenta Go como plano compatível. A conexão não pode ser declarada pronta para a conta atual sem verificar a disponibilidade real na interface do usuário.
- O Secure MCP Tunnel da OpenAI é uma opção própria para conectar servidores locais em produtos compatíveis; não presumir que seja instalável/operável no RouterOS ou disponível no plano Go.

### Política escolhida para o ErnestoNet

1. **Nenhum serviço administrativo RouterOS será publicado na WAN.** WinBox, SSH e REST do RouterOS permanecem privados.
2. Se um túnel for homologado, ele encaminhará somente `/mcp` para o serviço local; nunca o listener administrativo inteiro.
3. O MCP continuará desativado por padrão até que TLS, autenticação, compatibilidade do cliente, limitação de rota e auditoria sejam comprovados.
4. A primeira conexão externa oferecerá somente `router_diagnostics` (leitura). Nenhuma ferramenta de terminal, caminho REST arbitrário ou execução de script.
5. Alterações exigirão proposta imutável, aprovação explícita do owner e executor com operações fechadas; a confirmação do ChatGPT não substitui a autorização local exigida pelo ErnestoNet.
6. Se o túnel estiver desligado, o proprietário precisará ativá-lo pela rede local. Não será criada uma porta de entrada pública para permitir "ligar remotamente" o túnel.
7. Falha, queda ou atualização do túnel não poderá interromper HotSpot, DHCP, autenticação ou pagamentos.

### Bloqueios antes de instalar no equipamento

- Confirmar a arquitetura real do userspace do Container e testar o binário de túnel para ARMv5; a etiqueta `arm` sozinha não é suficiente.
- Confirmar se o Container do ErnestoNet está instalado e saudável. No último estado físico informado, a lista de Containers estava vazia; o TAR e `rootfs-v2` devem ser preservados.
- Confirmar domínio/conta e política do provedor de túnel, caso Cloudflare seja escolhido.
- Confirmar que a conta ChatGPT usada tem suporte a custom MCP ou Secure MCP Tunnel.
- Validar o transporte MCP com cliente real e testar apenas em ambiente isolado antes de conectar o roteador de produção.

**Resultado desta decisão:** a implementação no GitHub prepara o servidor e os limites de segurança, mas não ativa túnel, não cria serviço no RouterOS e não altera a configuração física. O requisito "sem PC e sem VPS própria" permanece desejado; sua viabilidade depende dos testes acima e de um relay gerenciado, se necessário.


### Atualização — fila persistente de aprovação (2026-12-14)

- Adicionado armazenamento persistente separado para propostas de alteração, com arquivo JSON próprio, gravação atômica, permissões de arquivo restritas e restauração do estado em caso de falha de gravação.
- Rotas administrativas: criar proposta, listar propostas (owner) e aprovar/rejeitar (owner-only).
- Catálogo inicial de propostas aceita somente `set_dns_servers`, com 1 a 3 endereços IP validados. Texto de comando, caminhos REST arbitrários e operações desconhecidas são rejeitados.
- Cada proposta recebe ID aleatório, hash SHA-256 dos parâmetros normalizados, solicitante, datas e expiração em 5 minutos.
- Aprovação/rejeição é de uso único; conteúdo alterado invalida a proposta; propostas expiradas não podem ser aprovadas.
- Administradores promovidos podem solicitar uma proposta, mas não podem listar, aprovar ou rejeitar. Somente owner pode revisar.
- **Limite crítico:** aprovar registra autorização; não executa a alteração RouterOS. O executor ainda não existe e o MCP continua apenas leitura. Não há nenhuma operação de escrita disponível para o ChatGPT nesta fase.
- Testes unitários adicionados para persistência, expiração, aprovação única, alteração de payload e rejeição de operações/parâmetros inválidos. CI do HEAD precisa concluir; não há resultado confirmado ainda.


### Atualização — executor DNS supervisionado (2026-12-14)

- Implementada a primeira operação de escrita fechada: `set_dns_servers`.
- Ao criar a proposta, o serviço consulta `GET /ip/dns` e captura o valor atual de `servers`. Esse estado anterior, o novo valor e a operação entram no hash SHA-256 aprovado.
- A aprovação muda o estado para `approved_pending_execution`; não executa por si só.
- A execução está disponível somente em rota administrativa owner-only `POST /admin/api/supervisor/proposals/{id}/execute`, protegida pela autenticação HTTPS/CSRF existente. A ferramenta MCP não expõe essa rota nem recebe argumentos de escrita.
- O executor usa apenas `POST /ip/dns/set` com campo `servers`; não aceita path, método ou comando fornecido pelo cliente.
- Antes de escrever, lê novamente `/ip/dns` e compara com o snapshot aprovado. Se o estado mudou, bloqueia sem escrever.
- Depois da chamada, relê `/ip/dns` e só marca `executed` quando o valor desejado é confirmado. Em estado ambíguo, marca falha e exige inspeção manual; não tenta sobrescrever alterações concorrentes com rollback automático.
- A execução é one-shot: estado `executing` é persistido antes da chamada. Se o processo cair durante a execução, a proposta fica bloqueada em `executing` para inspeção manual, nunca é repetida automaticamente.
- A variável `SUPERVISOR_WRITE_ENABLED` precisa ser explicitamente `true`; ausente ou qualquer outro valor mantém o executor desativado. O padrão de produção continua desligado até homologação física.
- Testes adicionados para alteração DNS bem-sucedida, bloqueio por estado desatualizado, persistência, expiração, hash, autorização e execução one-shot.

**Limites:** a implementação ainda não foi compilada/testada pela CI do HEAD atual nem exercitada no RouterOS 7.20.8 físico. Não habilitar `SUPERVISOR_WRITE_ENABLED` no E50UG agora. Antes da homologação, validar `GET /ip/dns`, `POST /ip/dns/set`, resposta real e comportamento de falha em ambiente isolado. Não há rollback automático porque uma reversão cega poderia sobrescrever uma alteração legítima concorrente.

### Limite de concorrência do executor DNS

A verificação do estado anterior e o `POST /ip/dns/set` são duas chamadas REST separadas; o RouterOS não oferece uma operação compare-and-set atômica para esse menu. Portanto, existe uma pequena janela entre a leitura de pré-condição e a escrita na qual uma alteração manual externa poderia ocorrer. O serviço revalida imediatamente antes de escrever e verifica o resultado depois, mas não consegue eliminar essa janela contra alterações feitas fora do próprio serviço. Durante a homologação, não altere DNS manualmente enquanto uma proposta estiver sendo executada. Se for necessário garantir exclusão também contra administradores externos, a operação deverá permanecer desabilitada até existir um mecanismo operacional de bloqueio/manutenção acordado.
