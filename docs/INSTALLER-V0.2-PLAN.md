# ErnestoNet Setup — plano da próxima versão

## Objetivo do produto

Assistente gráfico Windows em português. O cliente conecta o PC ao MikroTik, informa endereço e credenciais e acompanha diagnóstico, backup, plano de mudanças, instalação e testes. Nenhum comando manual/importação RSC será exigido no fluxo final. Se o canal seguro não estiver disponível, o assistente para e explica; não contorna autenticação.

## Estado conhecido e decisão desta versão

- Alvo: hEX Refresh E50UG, RouterOS 7.20.8, arquitetura ARM32v5.
- **Container `ernestonet` já existe.** O instalador deve validá-lo e reutilizá-lo. Não importar TAR, remover, recriar, substituir imagem, trocar root-dir ou alterar mounts/envs sem comparar o estado e obter aprovação explícita.
- A rede `br-pix`, `veth-pix`, endereços e NAT existentes devem ser inventariados e reaproveitados quando compatíveis. Não executar template antigo que recria a rede.
- Plano: R$ 15,00 / 30 dias por padrão, preço editável pelo owner; três dispositivos/sessões por conta; 10 minutos por MAC apenas para concluir pagamento; confirmação server-side obrigatória.
- Mercado Pago Pix e InfinitePay; credenciais inseridas no painel owner, não no instalador nem em arquivos versionados.
- Owner promove/revoga administradores limitados e gratuitos. Apenas owner altera preço, gateways e privilégios.
- Gerenciamento remoto por WireGuard; nunca expor WinBox, SSH, REST ou painel administrativo diretamente na WAN.
- Armazenamento externo é opcional. Os perfis interno e externo precisam de avaliação real. Nenhum perfil é aprovado apenas por espaço livre. Não formatar, mover ou apagar mídia automaticamente.
- Backup independente, fora do roteador e fora da unidade usada pelo runtime, com hash e verificação antes de qualquer mudança.

## Plano de instalação

Cada recurso recebe uma ação: CREATE, REUSE, ADJUST, PRESERVE ou BLOCK.

- CREATE: ausente, não destrutivo e incluído no plano aprovado.
- REUSE: existente e todas as propriedades requeridas correspondem.
- ADJUST: divergência conhecida e ajustável; bloqueia até confirmação explícita.
- PRESERVE: divergência desconhecida ou recurso de terceiros; não alterar.
- BLOCK: conflito, duplicidade, operação destrutiva ou pré-requisito ausente.

A classe `InstallationPlan.cs` implementa a primeira versão pura/offline desse mecanismo. Não envia comandos ao RouterOS. Os testes cobrem reutilização, criação planejada, conflito, backup, arquitetura e Container existente.

## Etapas finais do instalador

1. Conexão HTTPS com validação de certificado e autenticação.
2. Inventário allowlist: identidade, RouterOS, arquitetura, memória, discos, Container, mounts, envlists (somente nomes), bridge/VETH, IPs, rotas, WAN/LAN, DHCP, DNS, NAT, firewall, HotSpot, certificados (metadados) e WireGuard.
3. Validar Container existente por status, imagem, root-dir, interface, mounts, envlists, health endpoint e persistência. Reutilizar se íntegro; parar se houver divergência.
4. Medir perfil interno e externo; aprovar somente PASS. Armazenamento externo pode estar ausente.
5. Gerar backup binário/export e cópia independente; conferir hash e legibilidade.
6. Gerar plano de mudanças e apresentar recursos CREATE/REUSE/ADJUST/PRESERVE/BLOCK.
7. Obter confirmação do usuário antes de aplicar qualquer mudança.
8. Baixar pacote de Release imutável, validar assinatura e SHA-256; staging sem sobrescrever serviço ativo.
9. Aplicar recursos de forma idempotente, com verificação pós-operação e checkpoints sem segredos.
10. Configurar certificados, portal, HotSpot, DNS/Walled Garden, WireGuard e serviços somente conforme a topologia detectada.
11. Executar health checks, testes do portal, trial, limite de aparelhos, pagamentos sandbox, renovação e expiração.
12. Gerar relatório sanitizado e abrir o painel para primeira configuração do owner.

## Não fazer automaticamente

- Reset de fábrica, apagar configuração, formatar ou migrar armazenamento.
- Recriar ou substituir Container/rootfs já existente.
- Duplicar bridge, VETH, endereços, rotas, NAT, DHCP ou HotSpot.
- Desativar validação TLS, expor serviço administrativo na WAN ou incluir credenciais em logs/Git.
- Ativar pagamentos reais antes da homologação física e dos provedores.
- Aplicar ajustes com conflitos sem confirmação e backup restaurável.

## Situação de implementação

Esta alteração adiciona o primeiro planejador de mudanças testável. A GUI atual ainda é somente diagnóstico GET; não se deve chamar esta versão de instalador automático concluído. Continuam pendentes: coletor tipado real, avaliador de armazenamento conectado, backup/restore verificável, transporte autenticado de arquivos, execução REST idempotente, integração da GUI, checkpoints/rollback, assinatura de release e homologação física do E50UG.
