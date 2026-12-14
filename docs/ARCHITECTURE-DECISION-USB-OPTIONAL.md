# Decisão de arquitetura — USB apenas como backup

**Status: BLOQUEADO / decisão de produto necessária**

## Requisitos que precisam coexistir

1. Backend, portal e dados operacionais executados no MikroTik E50UG.
2. Nenhum VPS, banco de dados ou servidor externo.
3. USB/microSD apenas para backup opcional — nunca como dependência de runtime.
4. Instalação e operação acessíveis por interface gráfica, sem comandos manuais do cliente.
5. Preservar os dados e a configuração preexistentes.

## Evidências da plataforma

- O E50UG tem CPU EN7562CT, RAM de 512 MB e NAND de 128 MB.
- O diagnóstico anterior registrou cerca de 104 MiB livres na NAND; esse número é histórico e precisa ser reobtido pelo instalador.
- EN7562CT aceita somente imagens Container linux/arm/v5.
- A documentação oficial atual da MikroTik recomenda disco externo com pelo menos 100 MB/s sequenciais e 10K IOPS, recomenda evitar volumes Container no armazenamento interno e observa que o uso de armazenamento mais lento aumenta o tempo de extração.
- A implementação atual do backend é um Container Go ARMv5. O RouterOS REST é uma API de gerenciamento, não substitui por si só os endpoints dinâmicos do portal, cadastro e checkout.

Fontes oficiais:
- https://manual.mikrotik.com/docs/containers/
- https://mikrotik.com/product/hex_2024

## Consequência

Não existe, neste repositório, uma arquitetura de runtime local aprovada e homologada que cumpra simultaneamente os cinco requisitos. A NAND não pode ser aprovada apenas porque mostra espaço livre; a recomendação oficial é evitar volumes Container na memória interna. O Container atual usa root-dir no volume USB. Portanto:

- Não migrar automaticamente o root-dir para NAND.
- Não declarar o USB atual aprovado como runtime.
- Não instalar, atualizar ou iniciar Container pelo assistente enquanto essa decisão estiver aberta.
- Não mascarar o bloqueio com um botão "Continuar mesmo assim".
- O assistente pode detectar, inventariar e gerar relatório somente leitura.

## Decisão necessária para liberar instalação

A arquitetura precisa ser alterada ou o requisito de armazenamento precisa ser revisto pelo proprietário do produto. Caminhos tecnicamente distintos incluem aprovar armazenamento externo de desempenho adequado para runtime, alterar o hardware para uma plataforma que suporte o runtime pretendido, ou permitir um serviço local separado na LAN (o que deixa de ser "tudo no MikroTik"). Nenhum desses caminhos é escolhido automaticamente pelo instalador.

## Escopo permitido enquanto bloqueado

- Aplicação gráfica Windows.
- Descoberta e diagnóstico somente leitura.
- Validação de compatibilidade e TLS.
- Exportação de relatório sem segredos.
- Build e testes automatizados.
- Simulação do plano de instalação sem executar alterações.

## Critérios que não podem ser substituídos por CI

- Medição real de armazenamento e persistência.
- Reboot e recuperação no E50UG físico.
- Backup independente e restauração demonstrada.
- Health checks de Container, portal, TLS, HotSpot e pagamentos sandbox.
- Aprovação explícita da arquitetura final.

**Conclusão:** o instalador gráfico pode ser desenvolvido e testado até o modo de diagnóstico. A instalação automática completa não pode ser marcada como concluída sem resolver o conflito arquitetural acima.
