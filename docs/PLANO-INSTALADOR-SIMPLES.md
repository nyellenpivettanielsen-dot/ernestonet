# Plano do instalador automático ErnestoNet

## Requisito inegociável

O cliente final não deve configurar o MikroTik manualmente. Se necessário para iniciar o canal seguro, poderá copiar e colar um único comando bootstrap; não haverá comandos adicionais nem importação manual de RSC. A instalação será conduzida pelo assistente gráfico no computador, em português.

A experiência esperada é: baixar e abrir o instalador oficial, conectar ao roteador, informar credenciais, revisar o diagnóstico, confirmar a instalação e acompanhar o progresso. Ao concluir, o assistente abre o painel ErnestoNet. A operação cotidiana será feita pelo painel, sem terminal.

## Bloqueio atual de arquitetura

A arquitetura oferece dois perfis: interno (sem USB) e externo (USB/SSD opcional). O instalador deve detectar e medir os dois, permitir Automático / Interno / Externo e validar capacidade, margem de atualização, I/O, persistência, reboot e restauração. A recomendação MikroTik por disco externo orienta desempenho, mas não torna o externo obrigatório. O perfil interno no E50UG precisa ser implementado e qualificado, assim como o perfil externo. A versão atual do assistente permanece somente leitura; a instalação completa segue em desenvolvimento.

## Fluxo do assistente gráfico

1. Baixar/abrir instalador Windows assinado de uma Release estável.
2. Descobrir o MikroTik na LAN ou permitir informar o IP.
3. Autenticar sem salvar ou registrar senha.
4. Detectar modelo, RouterOS, arquitetura, RAM, armazenamento, device-mode, Container e configuração de rede.
5. Inventariar recursos e instalações existentes; apresentar compatibilidade e conflitos.
6. Criar e verificar backup externo antes de mudanças.
7. Baixar release imutável, verificar assinatura e SHA-256.
8. Preparar staging, transferir portal completo, certificados e serviço.
9. Criar/reutilizar recursos idempotentemente, preservando estado anterior.
10. Iniciar e executar health checks, HotSpot, TLS, cadastro e sandbox de pagamento.
11. Apresentar o endereço do painel e abrir o assistente de primeira configuração.

O usuário nunca deverá precisar executar comandos no terminal do MikroTik. Se o serviço de gerenciamento seguro estiver desativado, o instalador orientará uma ação gráfica mínima no WinBox; não contornará autenticação nem usará Telnet/HTTP inseguro.

## Regras de segurança

- Nunca formatar mídia, resetar o roteador ou apagar configurações.
- USB/microSD é opcional: pode ser selecionado como runtime externo ou usado apenas para backup; o perfil interno sem USB também deve existir.
- Não substituir Container, rootfs, bridges, VETHs, NAT, DHCP, HotSpot, certificados ou dados sem comparação, backup verificado e plano de rollback.
- Nunca inferir que NAND suporta Container apenas pelo espaço livre.
- Usar HTTPS com validação de certificado, releases imutáveis, assinatura/checksum e menor privilégio.
- Segredos ficam localmente, nunca no GitHub, logs, argumentos de processo ou telemetria.
- Operações idempotentes, com checkpoints sem segredos, staging e retomada segura.
- Se estado desconhecido, incompatibilidade ou divergência: parar sem alterações e explicar.

## Painel administrativo

Após a instalação, configurar pelo painel: nome do serviço, preço, duração, limite de dispositivos, gateways, clientes, pagamentos, administradores, saúde, backup e WireGuard. Administradores promovidos têm acesso gratuito com permissões limitadas; apenas owner controla preço, gateways e privilégios.

## Critérios para declarar pronto

- Nenhum comando digitado/importado pelo usuário no MikroTik.
- Instalação limpa e atualização no E50UG com perfil interno sem USB e com perfil externo USB/SSD, cada um qualificado.
- Detecção de incompatibilidade sem alteração.
- Preservação de configurações e dados existentes.
- Recuperação após interrupção, reboot, backup e restauração demonstrados.
- Portal/HotSpot validados em Android, iOS e Windows.
- Mercado Pago sandbox, confirmação server-side, trial, limite de dispositivos e expiração validados.
- WireGuard e HTTPS sem administração exposta na WAN.
- Assistente em português e painel operacional.

## Estado atual

O repositório possui build ARMv5, pré-releases, pacote TAR/checksum, scripts RouterOS de implantação/diagnóstico e painel administrativo. Isso não equivale a instalador gráfico automático nem a homologação física.

Pendências: implementação e homologação dos perfis interno e externo; implementação do assistente gráfico; bootstrap seguro de gerenciamento; staging/transferência integral do portal; certificados; configuração automática idempotente; rollback; homologação E50UG; testes de pagamento e operação.

## Atualização: um único comando e configuração completa

O cliente baixa o ErnestoNet Setup no Windows e conecta o computador ao MikroTik. Se necessário, executará no máximo um único comando de bootstrap, copiado do assistente e colado uma vez no Terminal do RouterOS. Esse comando apenas inicia a implantação segura; não é uma sequência de comandos nem substitui diagnóstico, backup e confirmação. Depois dele, nenhuma outra ação manual no terminal será necessária.

O assistente deverá configurar automaticamente tudo que for necessário no MikroTik, conforme a topologia real: WAN/LAN, bridge, endereçamento, DHCP, DNS, NTP, rotas, NAT, firewall, gerenciamento seguro, runtime aprovado, certificados, HotSpot, Walled Garden, portal, backend e WireGuard. Deverá apresentar previamente o que será criado, reutilizado, ajustado e preservado. Conflitos ou estado ambíguo interrompem a instalação sem alterações automáticas.

O bootstrap deve vir de Release imutável, usar HTTPS validado, verificar autenticidade antes de executar, não conter segredos e não enfraquecer a segurança. Não poderá formatar, resetar, apagar ou substituir recursos existentes. Após a instalação, permissões temporárias deverão ser revogadas/reduzidas.

## Pacote mínimo no roteador

Copiar somente o pacote de produção indispensável: backend e dependências necessárias, portal, configurações RouterOS necessárias, certificados e componentes de segurança habilitados. Código-fonte, documentação, testes, ferramentas de CI, arquivos de build e instalador Windows ficam fora do MikroTik. USB/microSD será apenas backup opcional, nunca runtime.

O bloqueio atual permanece: ainda não há runtime local aprovado e homologado no E50UG sem USB obrigatório. Portanto, nem o bootstrap nem o assistente podem executar instalação de produção antes dessa decisão e homologação.
