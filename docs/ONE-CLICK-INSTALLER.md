# Instalador ErnestoNet — instalação assistida

## Objetivo

Reduzir a implantação a uma única importação inicial no RouterOS e automatizar verificações e tarefas que podem ser executadas com segurança. O alvo inicial é E50UG / RouterOS 7.20.8. O fluxo identifica instalação nova e equipamento parcialmente preparado.

## Como iniciar

Com o MikroTik conectado à internet e uma sessão administrativa aberta, execute a linha abaixo no Terminal do RouterOS:

    /tool fetch url="https://raw.githubusercontent.com/nyellenpivettanielsen-dot/mikrotik-captive-portal/feat/one-click-installer/routeros/98-ernestonet-bootstrap.rsc" dst-path=ernestonet-bootstrap.rsc check-certificate=yes; /import file-name=ernestonet-bootstrap.rsc

O bootstrap baixa e importa routeros/99-ernestonet-installer.rsc. Os scripts são públicos e não contêm segredos. Para distribuição comercial, substituir a referência de branch por tag imutável depois da revisão e publicação.

Se a verificação TLS falhar, não desabilite a validação. Importe os arquivos manualmente pelo WinBox ou corrija a cadeia de CA confiáveis.

## Retomada por checkpoints

O instalador grava `ernestonet-installer-v1/state.txt` com o estado não secreto das etapas de perfil, NTP e diretórios. Ao reexecutar após interrupção, ignora as etapas marcadas como concluídas e tenta novamente as pendentes. O registro não contém senhas, tokens, chaves ou dados de pagamento. Ele não é rollback transacional nem prova de homologação. A etapa de armazenamento só é marcada como concluída após o template 16 terminar sem erro e continua bloqueada para FAT32. Containers existentes `ernestonet` e `hotspot-pix-service` são preservados.

## O que é automatizado

1. Valida modelo E50UG, RouterOS 7.20.8 e arquitetura ARM.
2. Baixa os templates de apoio para uma pasta pequena na memória interna.
3. Identifica recursos existentes: br-pix, veth-pix, Container, certificados, usuário REST, HotSpot e discos.
4. Cria/atualiza o perfil plano-30d de forma idempotente.
5. Configura NTP e fuso America/Sao_Paulo.
6. Prepara diretórios em `flash/ernestonet` na NAND interna se houver pelo menos 64 MiB livres. USB/microSD não participa da execução.

## O que deliberadamente não faz

- Não formata, particiona, limpa ou move arquivos.
- Usa a flash interna como destino pretendido do runtime, mas bloqueia abaixo de 64 MiB livres e exige homologação de desgaste/desempenho; a MikroTik recomenda disco anexado e desaconselha Containers na memória interna.
- Não substitui, remove, importa novamente ou reinicia Container existente.
- Não recria bridge/VETH/NAT/firewall quando já existe rede.
- Não adivinha WAN, PPPoE, VLAN, DHCP, IP estático ou topologia LAN.
- Não abre portas públicas nem expõe WinBox, SSH ou REST.
- Não exporta chaves privadas sem conferir o estado existente.
- Não cria conta REST com senha padrão nem salva credenciais no GitHub.
- Não instala imagem sem tag GHCR versionada.
- Não habilita device-mode sem confirmação física.
- Não declara produção pronta.

Esses bloqueios evitam derrubar a administração do roteador ou destruir dados do cliente.

## Assistente local de segredos

No Windows, execute tools/Prepare-ErnestoNet-Setup.bat (ou o .ps1 no PowerShell). O assistente solicita telefone owner, tag GHCR e CIDR WireGuard; gera DATA_ENCRYPTION_KEY e senha REST com gerador criptográfico; e cria 10-rest-user.local.rsc e 18-create-local-container.local.rsc em installer-output/. O padrão mantém enableExternalRuntime=NO. Só muda para YES se o operador confirmar explicitamente que filesystem ext4, espaço, backup independente, desempenho e restauração já foram homologados. Os arquivos contêm segredos e são ignorados pelo Git; não os envie ao GitHub/chat e apague-os com segurança depois de importar.

O assistente não configura WAN, não ativa device-mode, não cria chaves WireGuard, não publica imagem GHCR e não substitui homologação física. A tag informada precisa existir no GHCR e ser pública.

## Etapas restantes para instalação completa

WAN/LAN, volume ext4, telefone owner, senha REST, chave de cifragem, peer público WireGuard e credenciais dos provedores precisam ser informados pelo proprietário. O Container também exige imagem GHCR linux/arm/v5 publicada, HTTPS válido, certificados, rede privada, mounts persistentes e backup independente.

O Kingston DataTraveler G3 não será usado como runtime. Se conectado, será apenas mídia opcional para backup/exportação. Sem mídia removível, o sistema não depende dela. O runtime pretendido fica em `flash/ernestonet`; como a MikroTik recomenda disco anexado e desaconselha flash interna, o uso no E50UG permanece condicionado à medição real de espaço, desempenho, desgaste e estabilidade.

## Segurança e recuperação

- Bootstrap usa HTTPS com validação de certificado.
- Scripts públicos não incluem tokens ou senhas.
- Não execute 08-container-network-template.rsc se br-pix/veth-pix já existirem.
- Não execute 18-create-local-container-template.rsc sem cumprir pré-requisitos e preencher segredos localmente.
- Mantenha backup independente fora do roteador.
- Se uma etapa falhar, pare e revise o diagnóstico; não repita scripts de rede/certificado cegamente.

## Status

Este primeiro estágio automatiza diagnóstico e tarefas idempotentes seguras. Ainda não é instalador comercial ponta a ponta. Assistente de segredos, rollback transacional e migração do Container antigo, atualização/recuperação automática e homologação física do E50UG permanecem necessários. Não aceitar pagamentos reais antes de todos os testes de aceitação.
