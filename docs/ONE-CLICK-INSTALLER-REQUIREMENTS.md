# Requisitos do instalador gráfico automático ErnestoNet

## Decisão de produto (obrigatória)

O cliente final não deverá precisar configurar o roteador manualmente. Será permitido, somente quando indispensável para iniciar o canal seguro, copiar e colar um único comando bootstrap no RouterOS Terminal. Não serão exigidos comandos adicionais, importações manuais de RSC, edição de scripts ou configuração manual de serviços.

A instalação será conduzida por um assistente gráfico no computador (primeiro alvo: Windows 10/11), com telas em português. O usuário conecta o MikroTik à rede/computador, abre o ErnestoNet Setup, informa endereço/usuário/senha de administração do roteador e acompanha o processo. Nenhuma senha ou chave privada será enviada ao GitHub.

O instalador deve realizar automaticamente todas as etapas suportadas: diagnóstico, backup, preparação de armazenamento aprovado, transferência verificada, configuração, implantação, inicialização, health checks e abertura do assistente web inicial. O usuário não executa comandos no MikroTik.

## Limite técnico que precisa ser resolvido antes de implementar

O requisito de produto também determina que USB/microSD seja apenas backup opcional, nunca dependência de runtime. A base atual da PR #7 usa USB ext4 como runtime; a alternativa NAND da PR #11 não está homologada; RouterOS nativo não substitui o backend HTTP dinâmico do produto. Portanto, ainda não existe arquitetura de runtime aprovada para o E50UG que satisfaça simultaneamente "tudo no MikroTik" e "USB opcional".

O instalador gráfico não pode esconder esse bloqueio nem instalar uma arquitetura incompatível. Até a decisão e homologação do runtime, ele deve operar em modo de diagnóstico somente leitura e informar que a instalação está bloqueada. Não declarar a experiência completa pronta.

## Experiência do usuário

1. Baixar e abrir um único instalador assinado, distribuído por Release estável oficial.
2. Selecionar "Instalar ErnestoNet" e conectar-se ao MikroTik pela LAN.
3. O assistente detecta o roteador e mostra modelo, RouterOS, arquitetura, armazenamento e recursos existentes.
4. O usuário informa as credenciais de administração localmente. O programa testa o acesso sem exibir nem registrar a senha.
5. O assistente apresenta um resumo de compatibilidade, backup e alterações planejadas.
6. Se o roteador for compatível e houver backup verificável, o usuário confirma uma única vez a instalação.
7. O programa baixa o pacote correto, valida assinatura/checksum e executa as etapas automaticamente por uma interface de gerenciamento suportada.
8. Mostra progresso por etapas, sem exigir terminal nem copiar comandos.
9. Executa verificações finais, apresenta o endereço do painel e abre o assistente de configuração do negócio.
10. Se houver falha, preserva o estado válido, registra diagnóstico sem segredos e oferece "Tentar novamente" ou instruções simples.

## Transporte de gerenciamento e bootstrap

- Preferir RouterOS REST sobre HTTPS com validação de certificado, quando habilitado e suportado.
- O transporte alternativo (por exemplo, API-SSL ou SSH) só poderá ser usado se sua segurança, compatibilidade e escopo de comandos forem documentados e testados.
- Não usar Telnet nem HTTP administrativo em rede não confiável.
- Se o serviço de gerenciamento necessário estiver desabilitado, o assistente deve explicar a ação gráfica mínima no WinBox para habilitá-lo, sem fornecer instrução que exija colar comandos. O programa não deve tentar explorar, adivinhar senha ou contornar autenticação.
- A senha deve permanecer em memória pelo menor tempo possível, ser protegida pelo sistema operacional e nunca ser gravada em logs, arquivos de configuração, telemetria ou linha de comando.
- Não embutir credenciais padrão ou segredos no instalador.

## Fases automáticas obrigatórias

### A. Descoberta e pré-verificação (somente leitura)
- Descobrir roteador na LAN e permitir informar IP manualmente.
- Autenticar e identificar modelo, board-name, RouterOS, arquitetura, RAM, armazenamento e device-mode.
- Inventariar Container, imagens, root-dir, mounts, envlists, bridges, VETHs, endereços, rotas, DHCP, HotSpot, firewall/NAT, certificados e serviços.
- Detectar instalações ErnestoNet anteriores e conflitos.
- Verificar DNS, NTP, saída HTTPS e conectividade necessária aos provedores.
- Calcular espaço real exigido pelo pacote e margem operacional; espaço livre isolado nunca aprova runtime.
- Exibir "compatível", "incompatível" ou "aguardando homologação", com motivo.

### B. Backup e plano de mudanças
- Criar backup/export antes de qualquer mudança, quando a interface permitir.
- Pedir que o usuário salve uma cópia fora do roteador; validar que o arquivo existe e tem tamanho/hash plausível.
- Mostrar lista exata de recursos que serão criados, reutilizados ou alterados.
- Não prosseguir se o backup falhar, se o estado for ambíguo ou se a arquitetura não estiver homologada.
- Nunca formatar mídia, resetar o roteador ou apagar dados existentes.

### C. Download e preparação
- Baixar artefatos apenas de uma Release imutável e compatível.
- Validar assinatura digital e SHA-256 contra manifesto publicado por canal confiável.
- Baixar para staging temporário; não sobrescrever o portal ou serviço em uso.
- Validar todos os arquivos esperados, permissões, tamanhos e versão de esquema.
- Retomar download interrompido com verificação de integridade.

### D. Configuração e implantação
- Criar ou reutilizar de forma idempotente o conjunto de recursos necessário.
- Preservar Container/rootfs, bridges, VETHs, NAT, certificados, HotSpot, DHCP e firewall preexistentes.
- Não substituir recursos apenas porque têm nomes parecidos; comparar propriedades e parar em divergência.
- Preparar certificados e trust chain sem remover certificados válidos anteriores.
- Preparar portal integral em staging e só trocar o diretório ativo após verificação completa.
- Preparar serviço, mounts e variáveis secretas com permissões mínimas.
- Configurar HotSpot, Walled Garden, DNS e acesso remoto apenas conforme plano aprovado e sem expor administração na WAN.
- Ativar serviço somente depois de todos os pré-requisitos verificados.

### E. Validação, recuperação e conclusão
- Health check local, TLS, API REST restrita, portal e HotSpot.
- Teste de cadastro e fluxo de compra em sandbox; nunca cobrar cliente durante instalação.
- Teste de trial de 10 minutos, limite de três dispositivos, expiração e revogação.
- Confirmar persistência após reboot em teste de homologação.
- Se falhar, manter versão anterior ativa ou restaurar somente mudanças criadas pelo instalador, com rollback testado.
- Gerar relatório local sem credenciais, chaves, tokens ou dados pessoais.
- Abrir painel e orientar criação do owner e configuração do gateway.

## Segurança e preservação

- Menor privilégio: usar conta de instalação dedicada quando possível; revogar/reduzir permissões temporárias após instalação.
- HTTPS com validação de certificado; não desabilitar validação TLS para "fazer funcionar".
- Nunca registrar senha, token, chave privada, QR de pagamento, dados de cartão ou payload sensível.
- Nunca incluir segredos em GitHub, Releases, logs, argumentos de processo ou telemetria.
- Nunca sobrescrever ou remover configurações desconhecidas.
- Todas as operações devem ser idempotentes, auditáveis e associadas à versão exata do pacote.
- Checkpoints guardam somente etapa, versão, estado e timestamp; nenhum segredo.
- Atualização deve seguir o mesmo mecanismo de staging, validação, backup e rollback.

## Painel após instalação

A operação normal deve ocorrer no painel web, não no terminal:
- configurar nome/identidade do serviço;
- configurar Mercado Pago e InfinitePay;
- alterar preço, duração do plano e limite de dispositivos;
- gerenciar clientes, sessões, pagamentos e bloqueios;
- promover/rebaixar administradores limitados;
- consultar saúde, logs sanitizados e atualizações;
- configurar e testar backup e WireGuard.

## Critérios de aceite do instalador

- Usuário executa no máximo um único comando bootstrap, se necessário; nenhum comando adicional ou importação manual será exigido.
- Instalação limpa no E50UG homologado, com USB ausente.
- Reinstalação e atualização sem duplicar recursos ou perder dados.
- Roteador incompatível é detectado sem nenhuma alteração.
- Estado pré-existente é inventariado e preservado.
- Credenciais nunca aparecem em logs ou arquivos.
- Download adulterado ou incompleto é rejeitado.
- Interrupção em cada fase permite retomada segura.
- Falha de health check não deixa versão parcial ativa.
- Reboot, backup e restauração foram demonstrados.
- Cadastro, HotSpot, trial, limite de dispositivos, pagamentos sandbox e expiração passaram.
- A interface e as mensagens são em português simples.

## Situação

Este documento fixa o requisito de produto e a arquitetura do fluxo. Não é um instalador executável. A implementação fica bloqueada até ser resolvido e homologado o runtime local no E50UG sem USB obrigatório. Não anunciar instalação automática pronta antes de todos os critérios acima serem aprovados.

## Implementação inicial (2026-12)

Foi adicionada a aplicação gráfica Windows em `installer/windows/` (WinForms/.NET 8). A versão 0.1.0 é deliberadamente somente de diagnóstico: conecta via RouterOS REST sobre HTTPS com validação TLS padrão, executa apenas requisições GET de inventário e informa o bloqueio arquitetural. Ela não altera o roteador, não transfere arquivos e não instala o produto. O workflow de CI publica/builda o executável self-contained para Windows x64. A instalação de produção continua bloqueada até homologação do runtime local sem USB obrigatório e implementação/teste das fases de backup, staging, instalação e rollback.

## Atualização: bootstrap por um único comando

O cliente poderá copiar e colar, no máximo, um único comando de bootstrap no RouterOS Terminal, gerado pelo ErnestoNet Setup para a versão estável selecionada. Esse será o único comando manual permitido em todo o processo. Ele apenas inicia o canal autenticado de implantação; não representa a instalação completa. Depois disso, o assistente executa automaticamente as demais fases.

Regras do comando:
- Gerado para uma Release imutável; nunca usar main, branch mutável ou URL genérica.
- Copiável em uma única ação e específico para o RouterOS/modelo detectados.
- HTTPS com validação de certificado e verificação criptográfica de autenticidade compatível com RouterOS. Se não puder validar, parar.
- Sem senhas, tokens, chaves privadas, dados de clientes ou segredos embutidos.
- Sem formatar mídia, resetar o roteador, apagar configurações ou substituir recursos existentes.
- Não instalar runtime nem alterar rede/HotSpot antes do inventário, backup verificado, aprovação de arquitetura e plano de mudanças.
- Criar somente o canal temporário e restrito necessário ao assistente; revogar/reduzir permissões ao concluir.
- Se autenticação, TLS ou permissões seguras não estiverem disponíveis, parar e orientar uma ação gráfica segura. Nunca contornar autenticação.

## Configuração integral do MikroTik

A instalação deve planejar e configurar todos os recursos realmente necessários, conforme a topologia detectada: WAN/LAN, interfaces, bridge, endereçamento, DHCP, DNS, NTP, rotas, NAT, firewall, gerenciamento seguro, armazenamento/runtime aprovado, certificados, HotSpot, Walled Garden, portal, backend e WireGuard. Não aplicar configuração universal cegamente: cada recurso deve ser inventariado, comparado, reutilizado ou criado de forma idempotente. Se houver ambiguidade ou conflito, interromper e pedir decisão.

Antes de alterar, mostrar uma tabela de mudanças (criar / reutilizar / ajustar / preservar), incluindo possíveis desconexões da rede, e exigir backup externo verificado e confirmação explícita. Nunca expor administração na WAN.

O requisito de um comando não elimina o bloqueio do runtime sem USB obrigatório. Enquanto não houver runtime aprovado e homologado no E50UG, o bootstrap não poderá implantar o produto; poderá apenas executar preparação/diagnóstico seguro, ou permanecer indisponível.

## Política de armazenamento — decisão aprovada

O ErnestoNet terá dois perfis reais de runtime, ambos previstos na arquitetura e no instalador:
- **Interno (sem USB):** para clientes que não conectarem armazenamento externo. O instalador deve dimensionar e validar o armazenamento interno antes de usar Container/rootfs e dados persistentes.
- **Externo (USB/SSD):** para clientes que desejarem capacidade/desempenho adicional. Detectar, validar e configurar a unidade escolhida sem formatar ou apagar conteúdo automaticamente.

A escolha será Automático / Interno / Externo. Automático recomenda com base em medições. O usuário pode escolher o externo; não é obrigatório. A recomendação MikroTik de usar disco externo para Container orienta desempenho e homologação, mas não remove o modo interno do produto. Em cada modelo, um perfil só será habilitado quando espaço, margem de atualização, I/O, persistência, reboot e restauração passarem. Se o perfil escolhido não for viável naquele equipamento, explicar e oferecer o outro; isso não transforma armazenamento externo em requisito geral.

Separar rootfs, estado, dados, logs, staging e backups; limitar logs e escritas; atualização A/B e rollback; não usar RAM disk para dados persistentes. Nunca formatar mídia ou migrar root-dir automaticamente. A documentação detalhada fica em `docs/STORAGE-PROFILES.md`.
