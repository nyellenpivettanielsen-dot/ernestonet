# Decisão de arquitetura — perfis de armazenamento ErnestoNet

**Status: DIRETRIZ DE PRODUTO APROVADA / IMPLEMENTAÇÃO E HOMOLOGAÇÃO EM ANDAMENTO**

## Decisão

O ErnestoNet oferecerá dois perfis de runtime, escolhidos pelo usuário e validados automaticamente pelo instalador:

1. **Interno (sem USB):** executar o backend e manter os dados operacionais no armazenamento interno do MikroTik, somente quando o conjunto de verificações de capacidade, persistência, desempenho, espaço de atualização e recuperação for aprovado.
2. **Externo (USB/SSD):** executar o runtime e os dados no disco externo compatível, quando conectado e selecionado. O instalador valida filesystem suportado, espaço, velocidade, IOPS, estabilidade, montagem após reboot e integridade.

O armazenamento externo é opcional para o produto como um todo. Não é requisito universal. **Não existe exigência de marca Kingston nem de qualquer fabricante específico.** Podem ser avaliados pendrives USB e SSDs de diferentes marcas e modelos; a compatibilidade depende do filesystem, capacidade útil, desempenho medido, estabilidade, persistência e testes no RouterOS/E50UG. Marca, capacidade nominal ou interface USB não substituem homologação. A seleção "Automático" recomenda um perfil com base em medições, mas nunca escolhe um perfil incompatível sem informar o usuário.

## Alvo inicial: MikroTik E50UG / hEX Refresh

- CPU EN7562CT, 2 núcleos a 950 MHz.
- ARM32; para EN7562CT usar imagens linux/arm/v5.
- RAM 512 MB.
- NAND 128 MB.
- RouterOS 7.x.
- USB 2.0 Type-A.

A documentação oficial MikroTik recomenda disco externo com pelo menos 100 MB/s sequenciais e 10K IOPS e recomenda evitar volumes Container no armazenamento interno. Isso é uma recomendação de desempenho/robustez, não deve ser transformada em bloqueio universal do produto. O perfil interno será implementado como caminho suportado experimentalmente e só será aprovado para cada modelo/versão após testes objetivos. Fontes:
- https://manual.mikrotik.com/docs/containers/
- https://mikrotik.com/product/hex_2024

## Política de compatibilidade

- Não presumir que o E50UG comporta qualquer conjunto de dados só por ter 128 MB NAND ou 512 MB RAM.
- Não presumir que o armazenamento interno é impossível; medir o espaço real e executar testes não destrutivos de leitura/escrita, persistência e recuperação.
- Não presumir que qualquer pendrive USB 2.0 é adequado; medir o dispositivo.
- O instalador calcula o tamanho do pacote descompactado, dados previstos, margem de atualização, logs e reserva do RouterOS.
- Separar binário imutável, estado transacional, dados de clientes, certificados/segredos e arquivos temporários.
- Reduzir escritas desnecessárias, usar gravações atômicas, limites de logs e backups com rotação.
- Se o perfil escolhido não passar, oferecer o outro perfil se disponível; não fazer fallback silencioso.
- Se nenhum perfil passar, parar sem alterações destrutivas e explicar qual requisito falta. Isso é um resultado de compatibilidade daquele aparelho, não um bloqueio global do produto.

## Perfis e layout

### Interno
- Root-dir/container e dados em diretórios persistentes do armazenamento interno suportado pelo RouterOS.
- Camada temporária de extração separada e limitada; não consumir a reserva do RouterOS.
- Dados e estado persistente em volume próprio, com backup externo opcional.
- Não usar RAM disk para dados que precisam sobreviver a reboot.
- Antes de habilitar: confirmar device-mode, package container, espaço antes/depois da extração, espaço de atualização A/B, teste de escrita/leitura limitado, reboot e recuperação.

### Externo
- Disco detectado e montado pelo RouterOS, filesystem suportado e validado.
- Root-dir, tmpdir e dados persistentes no disco selecionado, com paths próprios do ErnestoNet.
- Testar estabilidade, latência, IOPS, throughput, montagem no boot e comportamento de remoção inesperada.
- Não formatar automaticamente disco que contenha dados. Formatação só em fluxo separado com confirmação explícita e backup verificado.
- Manter configuração e recuperação essenciais no roteador; o disco não deve ser confundido com backup.

## Assistente e fluxo

1. Detectar discos internos e externos.
2. Mostrar capacidade total/livre, filesystem, velocidade e resultado de saúde.
3. Oferecer Automático, Interno e Externo; desabilitar visualmente apenas opções comprovadamente incompatíveis, com explicação.
4. Mostrar exatamente onde ficarão runtime, dados, certificados e backups.
5. Gerar plano de instalação e backup antes de qualquer alteração.
6. Fazer staging, validar SHA-256, instalar e testar.
7. Registrar perfil selecionado e paths no estado local, sem segredos.
8. Na atualização, preservar dados e permitir rollback.
9. Se disco externo for removido, parar serviço de forma segura, manter RouterOS operável e apresentar recuperação; nunca apagar dados.

## Critérios de homologação

- Instalação limpa e atualização nos perfis interno e externo.
- Teste de reboot e power-cycle.
- Teste de interrupção durante staging e atualização.
- Health checks de backend, portal, TLS, HotSpot e REST.
- Teste de crescimento do banco/estado e limites de logs.
- Backup externo e restauração integral demonstrados.
- Teste de disco ausente, desconectado, cheio, lento e com filesystem inválido.
- Teste de margem de NAND para RouterOS e updates.
- Medir RAM/CPU com sessões e pagamentos simulados.
- Não aceitar pagamentos reais antes de homologar gateway e recuperação.

## Situação da implementação

A versão Windows de diagnóstico continua somente leitura. A seleção visual de preferência de armazenamento está sendo introduzida como planejamento, sem aplicar alterações. Os dois perfis são a arquitetura-alvo; provisioning, detecção/benchmark completo e homologação física ainda precisam ser implementados. Não declarar nenhum perfil de runtime aprovado no E50UG antes dos testes.
