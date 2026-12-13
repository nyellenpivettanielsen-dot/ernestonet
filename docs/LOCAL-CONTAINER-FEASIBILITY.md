# Viabilidade do serviço local no E50UG

## Plataforma

- MikroTik E50UG / hEX Refresh.
- CPU EN7562CT, dois núcleos a 950 MHz.
- RAM 512 MB; NAND interna 128 MB.
- RouterOS 7.20.8 conforme diagnóstico.
- Imagem Container linux/arm/v5.
- USB 2.0 tipo A.

Fontes: manual hEX Refresh e manual RouterOS Containers.

## Decisão vigente de armazenamento

A proposta inicial de usar NAND para runtime foi substituída após o preflight registrar aproximadamente 104 MiB livres. A margem não foi considerada segura para pull, extração, dados e atualização.

O Kingston atualmente conectado foi identificado como ext4 (não FAT32), USB 2.0, com aproximadamente 3,51 GiB livres. O filesystem é apropriado para rootfs Linux, mas o barramento USB 2.0 e o desempenho real do pendrive ainda não foram homologados. A arquitetura exige volume externo ext4 aprovado para root-dir, tmpdir, dados persistentes e certificados. Para produção, preferir SSD externo adequado e medir desempenho/estabilidade reais.

Não formatar, particionar ou apagar o Kingston durante o diagnóstico. O volume usado para runtime não substitui uma segunda cópia de backup em outro dispositivo físico.

## Imagem do projeto

- Go estático, compilado com GOOS=linux GOARCH=arm GOARM=5 CGO_ENABLED=0.
- Dockerfile usa scratch, sem shell nem package manager.
- O painel administrativo HTML é embutido no binário.
- CI testa Go, JavaScript, vet, cross-build ARMv5 e construção da imagem Docker.
- O GHCR só recebe imagem versionada quando uma tag semver é publicada; build CI de branch não significa imagem publicada.

## Estado do Container no aparelho

O TAR local hotspot-pix-armv5.tar já foi importado como Container ernestonet, parado, com root-dir usb1-part1/ernestonet/rootfs-v2. O template 18 configura esse Container local no RouterOS 7.20.8; não cria Container remoto. O Container ainda precisa envlists, mounts, certificados, usuário REST e testes.

## Regra de segurança

Não habilitar Container se:
- o pacote Container não corresponder exatamente ao RouterOS instalado e arquitetura;
- o volume externo não for ext4 ou não tiver espaço livre suficiente;
- desempenho, estabilidade, backup independente e restauração não estiverem aprovados;
- VETH, firewall, certificados e usuário REST não estiverem revisados.

## Confirmação física

Container é desabilitado por padrão. É necessário instalar o pacote correspondente, habilitar device-mode e confirmar fisicamente conforme o RouterOS solicitar. Testar o serviço no aparelho; CI não substitui homologação real.

## Fontes

- E50UG / hEX Refresh
- RouterOS Containers
