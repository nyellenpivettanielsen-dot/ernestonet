# Plano de armazenamento USB para o ErnestoNet

## Estado desta proposta

Esta documentacao registra a reavaliacao do Kingston DataTraveler G3 conectado ao hEX Refresh. Nao autoriza formatar, particionar, apagar, mover ou gravar arquivos. O procedimento de auditoria nao alterou o MikroTik.

## Diagnostico fisico observado em 13/12/2026

- Modelo: Kingston DataTraveler G3.
- Interface: USB 2.0.
- Particao: `usb1-part1`, filesystem ext4 conforme `/disk print`, aproximadamente 3,51 GiB livres.
- O RouterOS reconhece a particao como montada.
- O barramento USB 2.0 tem teto teorico de 60 MB/s, abaixo da recomendacao sequencial de 100 MB/s da MikroTik para armazenamento de Container.

## Conclusao

O ext4 elimina o bloqueio de filesystem FAT32 descrito em documentos anteriores. Isso nao comprova velocidade, IOPS, integridade ou estabilidade suficientes para producao. O Kingston deve permanecer em homologacao experimental ate teste de leitura/escrita, IOPS e estabilidade, com backup independente. Para producao, prefira SSD USB adequado.

## Estrutura existente no equipamento

```text
usb1-part1/ernestonet/
  hotspot-pix-armv5.tar
  certs/
  portal/
  rootfs-v2/   # root-dir ja associado ao container ernestonet
  tmp/
  data/
```

Os scripts devem usar o mount-point real informado por `/disk print detail`. Nao formatar ou recriar `rootfs-v2`.

## Backup e recuperacao

- O backup no mesmo pendrive nao protege contra falha fisica.
- Preservar `hotspot-pix-armv5.tar`, os dados, certificados/chaves, portal e configuracao RouterOS.
- Nao copiar chaves privadas/exports sensiveis para GitHub.
- Fazer uma copia independente em outro dispositivo antes de qualquer operacao destrutiva.
- O script `routeros/06-usb-backup-template.rsc` inclui a imagem TAR, data, certs e portal, mas o backup ainda deve ser exportado para outro dispositivo e restauracao testada.

## Scripts

- `routeros/16-create-local-directories-template.rsc`: verifica/cria tmp, data, certs e portal; preserva rootfs-v2 existente.
- `routeros/17-hotspot-html-directory-template.rsc`: aponta HTML do Hotspot para `usb1-part1/ernestonet/portal`, depois de verificar login.html e alogin.html.
- `routeros/09-rest-certificate-template.rsc`: exporta a CA publica do REST para o volume externo.
- `routeros/14-export-api-cert-template.rsc`: usa container name `ernestonet` e certificados no volume externo; preserva temporariamente o certificado anterior.
- `routeros/18-create-local-container-template.rsc`: desativado para este appliance, pois ja existe container importado por TAR.
- `routeros/19-start-local-container-template.rsc`: inicia apenas o container local existente depois de validada sua configuracao.
- `routeros/06-usb-backup-template.rsc`: faz backup local RouterOS, arquivos de dados/certificados/portal e TAR.

O pendrive e USB 2.0. O teste de desempenho e a restauracao devem ocorrer antes de venda real. Nao formatar o dispositivo.
