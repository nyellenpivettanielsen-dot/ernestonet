# Plano de migração para RouterOS nativo

## Objetivo

Substituir a arquitetura Go/Container por uma implementação que execute integralmente no MikroTik E50UG com RouterOS 7.20.x. Nenhum processo de aplicação deve depender de Container Linux, VPS, servidor externo ou armazenamento USB de runtime.

## Fases e entregáveis

### Fase 1 — inventário e provas de conceito
- Registrar versão exata do RouterOS, arquitetura, RAM/NAND disponível e pacotes instalados.
- Validar `/tool fetch` ou mecanismo HTTPS suportado: TLS, CA, SNI, timeout, códigos HTTP e tamanho de resposta.
- Validar parsing/geração JSON com respostas reais e entradas inválidas.
- Medir limites práticos de scripts, variáveis, scheduler, memória, logs e gravação.
- Investigar primitivas criptográficas nativas adequadas a hash de senha, autenticação de sessão e proteção de credenciais.
- Demonstrar gravação consistente e recuperação de estado após reboot e interrupção.

**Saída obrigatória:** relatório de viabilidade com comandos reproduzíveis e resultados no RouterOS 7.20.x. Não avançar para pagamentos se segurança/HTTPS/JSON/persistência não forem comprovados.

### Fase 2 — núcleo de acesso
- Definir modelo de dados mínimo para contas, dispositivos, planos, pedidos, sessões e auditoria.
- Definir autenticação sem senha em texto puro e sem criptografia artesanal.
- Implementar cadastro/login, validade de 30 dias, bloqueio/expiração e limite de três dispositivos/sessões.
- Implementar janela temporária de 10 minutos por MAC, sem conceder plano gratuito.
- Garantir operações idempotentes e tratamento de concorrência.

### Fase 3 — pagamentos
- Implementar criação de cobrança Mercado Pago Pix e InfinitePay somente se as provas de HTTPS/JSON/segredos forem aprovadas.
- O roteador deve consultar diretamente o provedor e validar identificador, referência, moeda, valor e estado.
- Nunca liberar acesso por retorno do browser, QR, parâmetro do cliente ou webhook isolado.
- Registrar estados pendentes e reconciliar respostas perdidas sem duplicar crédito.
- Preservar preço original de cada pedido; alterações de preço só afetam pedidos novos.

### Fase 4 — painéis e administração
- Portal cliente: cadastro, login, plano, vencimento, pagamento e gestão de dispositivos.
- Painel administrativo: clientes, sessões, pagamentos, preço, bloqueio e auditoria.
- Owner pode promover/rebaixar administradores e alterar configurações críticas.
- Administradores promovidos têm acesso gratuito e permissões limitadas.
- Se RouterOS não puder hospedar com segurança uma interface dinâmica, documentar alternativa local compatível; não fingir que scripts de Hotspot oferecem capacidades de servidor web que não possuem.

### Fase 5 — acesso remoto e homologação
- WireGuard para administração remota e firewall com negação por padrão.
- Não expor Winbox, SSH, API ou painel administrativo à WAN.
- Testar Android, iOS e Windows, MAC aleatório, três/quatro dispositivos, pagamentos pendentes/aprovados, vencimento, reboot, falha de energia, backup e restauração.
- Medir CPU, RAM, NAND, latência e estabilidade em operação prolongada.

## Segurança e limites

- Não armazenar senha em texto puro.
- Não inventar algoritmos criptográficos.
- Não colocar tokens, chaves privadas ou dados reais no GitHub.
- Não confiar em dados enviados pelo navegador para confirmar pagamento.
- Não permitir cobrança/liberação duplicada em concorrência ou retry.
- Não instalar scripts automaticamente sem revisar cada comando e seu impacto.
- Não formatar mídia, apagar arquivos, alterar device-mode ou rede durante a migração sem diagnóstico e autorização explícita.

## Critério de conclusão

A migração só termina quando todos os requisitos funcionais estiverem implementados e testados no equipamento físico, com execução sem Container e sem armazenamento USB de runtime. Até lá, manter o estado como desenvolvimento e não processar pagamentos reais.
