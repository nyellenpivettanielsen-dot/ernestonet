# Viabilidade do serviço local no E50UG

## Plataforma

- MikroTik E50UG / hEX Refresh.
- CPU EN7562CT, dois núcleos a 950 MHz.
- RAM 512 MB; NAND interna 128 MB.
- RouterOS 7.20.8 conforme diagnóstico anterior.
- Imagem Container exigida: linux/arm/v5.
- USB 2.0 tipo A.

Fontes: [manual hEX Refresh](https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh) e [manual RouterOS Containers](https://manual.mikrotik.com/docs/containers/).

## Decisão vigente de armazenamento

A proposta inicial de usar NAND para runtime foi substituída após o preflight registrar aproximadamente 104,4 MB livres. A margem não foi considerada segura para pull, extração, dados e atualização.

A arquitetura atual exige volume externo ext4 aprovado para root-dir, tmpdir, dados persistentes e certificados. O Kingston conectado foi identificado como FAT32 e USB 2.0; não está aprovado para runtime. FAT32 não deve ser presumido compatível com rootfs Linux. USB 2.0 também fica abaixo da recomendação sequencial de armazenamento publicada pela MikroTik. Para produção, preferir SSD externo adequado e medir desempenho/estabilidade reais.

Não formatar, particionar ou apagar o Kingston durante o diagnóstico. Qualquer conversão FAT32 → ext4 é destrutiva e requer cópia externa verificada e autorização explícita. O volume usado para runtime não substitui uma segunda cópia de backup em outro dispositivo físico.

## Imagem do projeto

- Go estático, compilado com GOOS=linux GOARCH=arm GOARM=5 CGO_ENABLED=0.
- Dockerfile usa scratch, sem shell nem package manager.
- O painel administrativo HTML é embutido no binário.
- CI testa Go, JavaScript, vet, cross-build ARMv5 e construção da imagem Docker.
- O GHCR só recebe imagem versionada quando uma tag semver é publicada; build CI de branch não significa imagem publicada.

## Regra de segurança

Não habilitar Container se:
- o pacote Container não corresponder exatamente ao RouterOS instalado e arquitetura;
- o volume externo não for ext4 ou não tiver espaço livre suficiente;
- desempenho, estabilidade, backup independente e restauração não estiverem aprovados;
- VETH, firewall, certificados e usuário REST não estiverem revisados.

## Confirmação física

Container é desabilitado por padrão. É necessário instalar o pacote correspondente, habilitar device-mode e confirmar fisicamente conforme o RouterOS solicitar. Testar o serviço no aparelho; CI não substitui homologação real.

## Fontes

- [E50UG / hEX Refresh](https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh)
- [RouterOS Containers](https://manual.mikrotik.com/docs/containers/)
