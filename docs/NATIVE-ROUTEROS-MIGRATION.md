# Migração para ErnestoNet nativo no RouterOS

## Meta obrigatória

Manter 100% das funcionalidades existentes e executar toda a aplicação no MikroTik E50UG / RouterOS 7.20.x. Não usar Container Linux, VPS, servidor de aplicação externo ou armazenamento USB/SSD para runtime. GitHub é somente versionamento e distribuição.

## Regra de desenvolvimento

Não remover nem enfraquecer funções para fazer a migração parecer concluída. Cada requisito tem de ter implementação equivalente, teste e evidência. Se RouterOS não oferecer um mecanismo seguro para uma função, registrar bloqueio técnico e não publicar como pronto.

## Ordem de trabalho

### 1. Prova de conceito da plataforma
- Testar `/tool fetch` HTTPS com validação de certificado, hostname, timeout, erro HTTP e resposta JSON.
- Testar `:deserialize` e `:serialize` com JSON aninhado, campos ausentes, strings especiais e entradas malformadas.
- Testar primitives criptográficas disponíveis no RouterOS 7.20.x; definir hash de senha e proteção de tokens sem criptografia artesanal.
- Testar persistência local, atualização consistente, limites de arquivo e recuperação após reboot/interrupção.
- Testar limites de scheduler, execução simultânea, memória e logs.

### 2. Núcleo de acesso
- Reutilizar Hotspot para autenticação e sessões de rede.
- Definir como as contas do portal se relacionam com usuários Hotspot.
- Implementar cadastro e autenticação segura sem expor senhas no browser ou em scripts públicos.
- Implementar plano, preço versionado por pedido, validade de 720 horas e renovação idempotente.
- Implementar até três MACs e três sessões, incluindo remoção e quarto aparelho.
- Implementar janela de 10 minutos por MAC sem crédito gratuito.

### 3. Pagamentos
- Implementar Mercado Pago Pix e InfinitePay com credenciais guardadas apenas no roteador e protegidas.
- O roteador cria a cobrança e consulta o gateway diretamente.
- Validar identificador, referência, valor, moeda e estado.
- Não confiar no browser, retorno de checkout ou webhook sem autenticação.
- Garantir reconciliação após timeout/reboot sem cobrança ou crédito duplicado.
- Testar estorno, cancelamento e retorno tardio.

### 4. Painéis e permissões
- Construir portal cliente e painel administrativo em HTML/CSS/JS.
- As páginas são somente interface: todas as operações sensíveis devem ser autorizadas no lado confiável.
- Implementar visão de clientes, sessões, dispositivos, pagamentos, preço, bloqueios e auditoria.
- Implementar owner e admin limitado, com promoção/rebaixamento exclusivos do owner.
- Nunca inserir token, chave ou senha administrativa em JavaScript.

### 5. Acesso remoto
- WireGuard e firewall restritivo.
- Painel acessível somente pela rede administrativa/VPN.
- Não publicar Winbox, SSH, API ou REST na WAN.

### 6. Homologação
- Executar todos os itens de `docs/ACCEPTANCE-TESTS.md`.
- Medir CPU, RAM, NAND, tempo de resposta e estabilidade.
- Testar Android, iOS, Windows, MAC aleatório, reboot, falha de energia, backup e restauração.
- Só preparar instalador quando tudo passar.

## Bloqueio de arquitetura identificado

A investigação da REST oficial do RouterOS identificou que ela é um wrapper dos comandos do roteador, não um servidor de endpoints HTTP customizados. Ela usa Basic Auth do RouterOS e não fornece CORS para o navegador. Assim, não pode ser exposta ao Hotspot nem receber credenciais administrativas no JavaScript. Detalhes e implicações: `docs/NATIVE-HTTP-ENDPOINT-BLOCKER.md`.

Foi adicionado `routeros/30-native-capability-audit.rsc`, um script somente leitura para coletar evidências do E50UG. O template WireGuard foi revisado para remover regras e referências obsoletas ao Container; ele ainda exige revisão da topologia e teste físico.

## Estado atual

A documentação, matriz e primeiros artefatos de auditoria foram atualizados. Ainda não há implementação nativa completa. A versão Go/Container anterior permanece preservada na branch principal e não deve ser confundida com a versão nativa.
