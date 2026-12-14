# Viabilidade do serviço local no E50UG

## Plataforma
- MikroTik E50UG / hEX Refresh, CPU EN7562CT.
- RAM 512 MB; NAND interna 128 MB.
- RouterOS 7.20.8 conforme diagnóstico anterior.
- Imagem Container exigida: linux/arm/v5.
- USB 2.0 tipo A.

Fontes oficiais: [manual hEX Refresh](https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh) e [manual RouterOS Containers](https://manual.mikrotik.com/docs/containers/).

## Decisão de arquitetura
O requisito do produto é operar sem armazenamento removível. A arquitetura em desenvolvimento posiciona root-dir, tmpdir, dados, certificados e portal em `flash/ernestonet`. Pendrive/microSD não pode ser requisito de funcionamento; quando presente, será usado somente para exportação/backup.

## Limitação técnica que impede declarar pronto
O diagnóstico anterior indicou aproximadamente 104 MiB livres na NAND. Esse valor precisa ser novamente medido no RouterOS imediatamente antes de qualquer tentativa. A MikroTik recomenda disco anexado para Containers e desaconselha o uso da memória interna. O limite de 64 MiB livres usado pelos templates é apenas uma trava preliminar: não garante espaço para download, extração, atualizações, logs e operação, nem garante desempenho ou vida útil da NAND.

**Conclusão:** runtime Container na NAND é uma hipótese experimental, não uma configuração aprovada para produção. Não habilitar o opt-in `enableInternalRuntime=YES` até concluir testes físicos controlados. Se a extração ou operação comprometer o roteador, interromper a tentativa e redesenhar o backend para cumprir o requisito sem depender de USB.

## Imagem do projeto
- Go estático, compilado com GOOS=linux GOARCH=arm GOARM=5 CGO_ENABLED=0.
- Dockerfile usa scratch, sem shell nem package manager.
- CI do commit `a6e8fee8af39f849b9efa0556f26d1c36ea6fe6f` passou pelos testes Go, vet, JavaScript, cross-build ARMv5 e construção da imagem Docker.
- Build de branch/CI não significa release versionada publicada no GHCR.

## Condições para teste físico
- Confirmar RouterOS, arquitetura e pacote Container exatos.
- Medir NAND livre e tamanho real da imagem/rootfs; estabelecer margem segura antes de pull.
- Fazer backup completo e independente da configuração antes do teste.
- Monitorar RAM, CPU, armazenamento, temperatura/estabilidade e logs durante pull, extração e carga.
- Confirmar persistência após reboot e recuperação após falha.
- Não executar em roteador que esteja atendendo clientes ou cuja recuperação não esteja garantida.

## Fontes
- [E50UG / hEX Refresh](https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh)
- [RouterOS Containers](https://manual.mikrotik.com/docs/containers/)
