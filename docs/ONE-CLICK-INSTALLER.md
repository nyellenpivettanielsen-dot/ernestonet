# Instalador ErnestoNet — instalação assistida

## Objetivo

Reduzir a implantação a uma única importação inicial no Terminal do RouterOS e automatizar verificações e tarefas idempotentes que podem ser executadas com segurança. Alvo inicial: E50UG / RouterOS 7.20.8 / ARM.

**Estado real:** este é um bootstrap assistido, não uma instalação comercial ponta a ponta. Ele prepara templates, diagnóstico, perfil HotSpot, NTP e diretórios internos. Ainda não transfere automaticamente todos os arquivos do portal nem conclui rede, certificados, Container, WireGuard e pagamentos.

## Como iniciar pelo Terminal

Com o MikroTik conectado à internet e uma sessão administrativa aberta, execute no Terminal:

    /tool fetch url="https://raw.githubusercontent.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/feat/resumable-install-orchestrator/routeros/98-ernestonet-bootstrap.rsc" dst-path=ernestonet-bootstrap.rsc check-certificate=yes
    /import file-name=ernestonet-bootstrap.rsc

O bootstrap baixa e importa `routeros/99-ernestonet-installer.rsc`. Os scripts públicos não devem conter segredos. Antes de distribuir comercialmente, substituir a branch por uma tag imutável após revisão e publicação.

Se o download HTTPS falhar, **não desative `check-certificate`**. Confira pelo Terminal a data/hora, DNS, conectividade HTTPS e a cadeia de certificados confiáveis do RouterOS; corrija a causa e repita. Não há fallback por WinBox/SFTP neste fluxo, pois a meta de implantação é pelo Terminal.

## Retomada por checkpoints

O instalador grava `ernestonet-installer-v1/state.txt` com estado não secreto das etapas de perfil, NTP e diretórios. Ao reexecutar, ignora etapas marcadas como concluídas e tenta novamente as pendentes. O registro não contém senhas, tokens, chaves ou dados de pagamento. Não é rollback transacional nem prova de homologação. Containers existentes `ernestonet` e `hotspot-pix-service` são preservados.

## O que é automatizado hoje

1. Valida modelo E50UG, RouterOS 7.20.8 e arquitetura ARM.
2. Baixa templates RouterOS de apoio para uma pasta interna.
3. Identifica recursos existentes: bridge/VETH, Container, certificados, usuário REST, HotSpot e discos.
4. Cria/atualiza o perfil `plano-30d` sem configurar servidor HotSpot nem firewall.
5. Configura NTP e fuso `America/Sao_Paulo`.
6. Prepara diretórios em `flash/ernestonet` se houver pelo menos 64 MiB livres. USB/microSD não participa do runtime.

## O que ainda exige intervenção/revisão

- A cópia de todos os arquivos do portal para `flash/ernestonet/portal` ainda não está automatizada pelo instalador.
- WAN/LAN, DHCP/PPPoE/VLAN, bridge, NAT e firewall não são adivinhados nem alterados automaticamente.
- Device-mode exige confirmação física no equipamento; o script não tenta contornar essa proteção.
- Segredos, certificado público, certificado REST, usuário REST e chaves WireGuard exigem geração/configuração local protegida.
- A imagem ARMv5 precisa estar publicada no GHCR por tag imutável.
- O Container na NAND está bloqueado por padrão (`enableInternalRuntime=NO`) e só pode ser avaliado após backup independente verificado e homologação física.
- Backup automático continua bloqueado até validar cópia e restauração.

O instalador não formata discos, não apaga arquivos, não remove/substitui Containers existentes, não abre portas WAN nem expõe Winbox, SSH ou REST. Não declara produção pronta.

## Assistente local de segredos

O assistente Windows em `tools/Prepare-ErnestoNet-Setup.ps1` gera chave de cifragem e senha REST localmente. Os arquivos de saída contêm segredos e não podem ser enviados ao GitHub, chat ou terceiros. O padrão mantém `enableInternalRuntime=NO`; o opt-in não substitui homologação física.

## Critério de liberação

Não aceitar pagamentos reais antes de concluir a instalação no E50UG, validar persistência/reboot/recuperação, portal, HotSpot, REST, WireGuard e pagamentos de teste. CI aprovado não equivale a homologação física.
