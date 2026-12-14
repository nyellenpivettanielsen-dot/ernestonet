# Atualizações do ErnestoNet

## Estado da implantação atual

O E50UG atual usa um Container local chamado ernestonet, importado do TAR hotspot-pix-armv5.tar e com root-dir rootfs-v2. O template 18 foi adaptado para configurar esse Container existente no RouterOS 7.20.8; ele não faz pull GHCR nem cria um Container novo.

**Não executar routeros/22-update-container-template.rsc no Container atual.** O script 22 é somente para uma futura instalação migrada para GHCR e procura o Container hotspot-pix-service com remote-image configurado.

## Publicação futura no GHCR

O workflow .github/workflows/release-container.yml publica uma imagem linux/arm/v5 quando uma tag Git semver vMAJOR.MINOR.PATCH é enviada. Antes de publicar:
1. revisar o código e as alterações RouterOS;
2. exigir CI verde;
3. revisar a imagem e seu digest;
4. tratar a primeira versão como candidata de homologação, não produção;
5. configurar o pacote GHCR como Public se o RouterOS precisar baixar sem credenciais.

Build CI de branch não significa imagem publicada. A release antiga ErnestoNetARMv5 contém TAR experimental e não é uma imagem GHCR versionada.

## Migração futura do TAR local para GHCR

A migração não está automatizada neste repositório. Exige procedimento separado com:
- backup externo verificado de data, certs, portal e TAR local;
- tag imutável e digest da nova imagem;
- manutenção do state.json e DATA_ENCRYPTION_KEY;
- Container novo em diretório root-dir diferente, mantendo o rootfs-v2 atual para rollback;
- validação de envs, mounts, certificados, /healthz, pagamento e reboot;
- troca controlada de tráfego e rollback testado.

Não sobrescrever rootfs-v2 nem remover o TAR até a nova imagem ser homologada.

## Atualizações posteriores após migração

Somente depois da migração validada para GHCR, adaptar o template 22 ao nome do Container/tag e executar manualmente após backup. Não atualizar durante pagamentos em andamento. Atualização da imagem não altera RouterOS, pacote Container, Hotspot nem schema de dados automaticamente.

## Dados e segredos

- state.json e certificados ficam em mounts persistentes no volume externo.
- Credenciais de gateway são configuradas no painel owner e cifradas no estado local.
- Nunca colocar tokens, senhas, chaves privadas, DATA_ENCRYPTION_KEY ou dados de clientes no GitHub.
- Registrar tag imutável e digest OCI em inventário operacional fora do pendrive.

## Critério de produção

A publicação de imagem não equivale à homologação. Não aceitar pagamentos reais antes de validar instalação física, armazenamento/desempenho, HTTPS, WAN/LAN, Hotspot, limites de dispositivos, gateways, reboot, backup independente e restauração no E50UG.
