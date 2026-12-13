# Decisão de arquitetura — ErnestoNet

## Decisão vigente: execução integral no MikroTik

A partir de 13/12/2026, o requisito do projeto é que **toda a aplicação ErnestoNet seja executada diretamente no MikroTik E50UG, usando recursos nativos do RouterOS 7.20.x**.

A arquitetura-alvo NÃO deve depender de:
- Container Linux;
- backend Go em execução;
- VPS, servidor web externo ou banco de aplicação externo;
- SSD, pendrive ou outro armazenamento USB para executar o sistema.

O GitHub é usado somente para versionamento, distribuição de arquivos e backup do código. O funcionamento normal do hotspot não pode depender de acesso ao GitHub.

Serviços externos estritamente necessários continuam permitidos: Mercado Pago/InfinitePay para processar pagamentos, DNS/IP Cloud, NTP e autoridade de certificação quando HTTPS público for necessário. Esses serviços não hospedam nem executam o ErnestoNet.

## Equipamento-alvo e limites

- MikroTik hEX Refresh E50UG, CPU EN7562CT, RouterOS 7.20.x.
- Memória RAM: 512 MB; NAND nominal: 128 MB.
- O espaço livre real da NAND deve ser medido no equipamento antes de instalar qualquer arquivo.
- Não assumir que o tamanho compactado do código equivale ao espaço de execução, nem que o espaço livre observado anteriormente continua igual.
- O projeto deve manter arquivos pequenos, limitar logs e gravações, e prever backup/exportação dos dados.
- Não formatar discos, apagar arquivos, alterar device-mode, habilitar Container ou modificar a configuração de rede como parte desta migração.

## Componentes a reconstruir nativamente

1. Portal cativo: páginas HTML/CSS/JavaScript estáticas servidas pelo Hotspot.
2. Cadastro e autenticação: integração com os mecanismos Hotspot/RouterOS, com desenho explícito para hash de senha, sessões e recuperação.
3. Controle de plano: R$ 15,00 por 30 dias como valor inicial, preço alterável pelo owner; pedidos existentes preservam o preço contratado.
4. Dispositivos: até três MACs registrados por conta e até três sessões simultâneas; remoção e substituição de aparelhos.
5. Acesso temporário: janela de 10 minutos por MAC exclusivamente para concluir pagamento, sem conceder plano gratuito.
6. Pagamentos: criação e confirmação server-side de cobranças Mercado Pago Pix e InfinitePay, se os recursos HTTPS/JSON/TLS do RouterOS permitirem implementação segura e testável.
7. Provisionamento: liberar acesso somente após confirmação independente do provedor, validando identificador, referência, moeda e valor.
8. Painel administrativo: clientes, dispositivos, sessões, pagamentos, preço, bloqueios e auditoria.
9. Papéis: owner pode promover/rebaixar administradores; administradores promovidos têm acesso gratuito e permissões limitadas.
10. Acesso remoto: WireGuard e firewall restritivo; não expor Winbox, SSH, REST ou interfaces administrativas à WAN.

## Restrições técnicas que precisam ser provadas

RouterOS scripting não é um runtime geral equivalente a Go. Antes de implementar ou prometer paridade funcional, testar em RouterOS 7.20.x:
- chamadas HTTPS de saída, validação de certificados e timeouts;
- parsing e geração JSON sem truncamento ou injeção;
- suporte às operações criptográficas necessárias para senhas, tokens e dados sensíveis;
- armazenamento atômico/consistente e recuperação após queda de energia;
- concorrência, idempotência e prevenção de cobranças/liberações duplicadas;
- limites de tamanho de scripts, variáveis, memória, scheduler e logs;
- interface web administrativa possível sem servidor de aplicação;
- confirmação dos pagamentos sem confiar em parâmetros enviados pelo navegador ou em webhook não autenticado.

**Não armazenar senhas em texto puro. Não inventar criptografia própria.** Se o RouterOS não oferecer primitivos adequados para uma função essencial, registrar a limitação e propor uma alternativa local compatível antes de implementá-la.

## Estratégia de migração

- Preservar a implementação Container/Go existente em seu estado atual como referência histórica; não apagá-la nesta etapa.
- Desenvolver a nova implementação em branch separada, sem misturar código incompatível.
- Construir primeiro uma prova de conceito nativa para HTTPS/JSON, persistência segura, autenticação e controle Hotspot.
- Em seguida implementar pagamentos e reconciliação idempotente.
- Só então construir painel, papéis administrativos, VPN e fluxos completos.
- Atualizar documentação, scripts e testes para refletir exclusivamente o caminho nativo quando a migração estiver concluída.
- Manter o procedimento de rollback e backup antes de qualquer implantação no roteador.

## Estado atual

**Decisão aprovada; migração ainda não implementada.** A versão existente no branch principal usa backend Go em Container e armazenamento externo ext4 para runtime. Ela não atende ao novo requisito sem reescrita. Nenhuma alteração foi instalada no MikroTik e nenhum pagamento real deve ser processado pela versão de migração até homologação.

## Critério de aceite

A arquitetura só será considerada pronta quando:
- portal, lógica de aplicação, persistência e painel executarem no E50UG sem Container e sem armazenamento USB de runtime;
- os fluxos de pagamento forem confirmados no servidor/roteador e forem seguros contra falsificação, replay e duplicidade;
- cadastro, 3 dispositivos, 3 sessões, janela de 10 minutos, validade de 30 dias e papéis administrativos passarem nos testes;
- VPN e firewall forem validados de uma rede externa;
- reinicialização, falha de energia, backup e restauração forem testados;
- consumo de NAND/RAM e estabilidade forem medidos no equipamento físico.

Até cumprir todos os critérios, o projeto permanece em desenvolvimento e não deve ser usado para cobrar clientes.
