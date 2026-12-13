# Plano de armazenamento USB para o ErnestoNet

## Estado desta proposta

Esta documentação registra a reavaliação autorizada do Kingston DataTraveler G3 atualmente conectado ao hEX Refresh. **Não autoriza formatar, particionar, apagar, mover ou gravar arquivos no dispositivo.** Nenhum comando de implantação deve ser executado com base apenas neste plano.

## Diagnóstico físico já observado

- Modelo: Kingston DataTraveler G3.
- Interface: USB 2.0 (480 Mbps teóricos).
- Capacidade: aproximadamente 3,65 GiB.
- Partição: `usb1-part1`, FAT32, montada e com aproximadamente 3,64 GiB livres.
- A partição está com leitura/escrita habilitadas.
- O RouterOS reportou `smb-sharing=yes` e `media-sharing=yes` na partição.
- O hEX Refresh usa CPU EN7562CT e aceita somente imagens Container linux/arm/v5.

## Bloqueio principal: FAT32

A partição atual é FAT32. Embora o RouterOS consiga montar e ler/escrever nela, isso **não comprova** que seja apropriada para `root-dir` de Container. O root filesystem de uma imagem Linux depende de atributos e recursos de filesystem (por exemplo, links simbólicos, permissões e ownership) que não devem ser presumidos em FAT32.

A documentação de Containers da MikroTik exige filesystem suportado e recomenda disco externo com pelo menos 100 MB/s sequenciais de leitura/escrita e 10.000 IOPS aleatórios. A interface USB 2.0 do Kingston tem teto teórico de 60 MB/s, abaixo da recomendação sequencial, antes de considerar as limitações reais do pendrive.

Fontes oficiais:
- https://manual.mikrotik.com/docs/containers/
- https://manual.mikrotik.com/docs/hardware/disks/
- https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh

**Conclusão:** o Kingston atual não pode ser usado como `root-dir`, `tmpdir` ou volume persistente enquanto estiver em FAT32. Além disso, seu barramento USB 2.0 não alcança a recomendação sequencial oficial de 100 MB/s. Mesmo após conversão para ext4, ele só deve ser considerado para homologação experimental, não para produção, salvo medição real que demonstre desempenho e estabilidade adequados.

## Layout pretendido no volume externo ext4 aprovado

Os templates RouterOS adaptados usam `usb1-part1/ernestonet` como raiz configurável. O valor `usb1-part1` deve corresponder exatamente ao `mount-point` mostrado por `/disk print detail`. A estrutura só pode ser criada depois de o preflight confirmar ext4 e espaço. O Kingston atual continua FAT32 e, portanto, bloqueado.

Em um volume ext4 compatível e com desempenho suficiente, a estrutura proposta é:

```text
<mount-point>/
  ernestonet/
    rootfs/             # root-dir da imagem OCI
    tmp/                # download e extração
    data/               # state.json e dados persistentes
    certs/              # certificados e chaves TLS
    portal/             # arquivos do Hotspot do projeto
    scripts/            # scripts operacionais sem segredos
  backups/
    YYYY-MM-DD/
      router-config.backup
      data/
      certs/
      portal/
      hotspot-original/
      refresh-api-cert.rsc
      login.html
```

Os caminhos reais devem usar o mount-point retornado por `/disk print detail`, não presumir que seja `usb1`. No equipamento observado, o mount-point é `usb1-part1`.

## Regra de backup e recuperação

Se runtime e backups ficarem na mesma unidade física, a cópia em `backups/` protege contra alguns erros lógicos e permite recuperação após falhas de configuração, mas **não protege contra perda, defeito, roubo ou corrupção física do próprio pendrive**.

Portanto:
1. manter cópia local de backup no volume, se houver espaço;
2. exportar uma segunda cópia para outro dispositivo físico ou computador, desconectado após a cópia;
3. proteger o backup RouterOS com senha forte;
4. tratar `state.json`, certificados/chaves privadas, `DATA_ENCRYPTION_KEY` e credenciais de recuperação como dados sensíveis;
5. nunca gravar tokens, senhas reais ou chaves no GitHub;
6. testar restauração em procedimento controlado antes de produção;
7. não agendar backup automático até comprovar gravação, integridade e restauração.

O backup binário RouterOS é específico do equipamento. Para migração a outro roteador, restaurar apenas os arquivos de aplicação após reconfigurar e validar a topologia; não carregar cegamente o backup binário de outro aparelho.

## Templates adicionados ao repositório

- `routeros/23-usb-storage-preflight.rsc`: somente leitura; verifica mount-point, filesystem e espaço livre. Não mede desempenho.
- `routeros/16-create-local-directories-template.rsc`: cria `ernestonet/rootfs`, `tmp`, `data`, `certs` e `portal` no volume ext4 e copia o Hotspot original sem modificar a origem.
- `routeros/09-rest-certificate-template.rsc`: exporta somente a CA pública para `usb1-part1/ernestonet/certs/router-ca.crt`; remove do volume a cópia da chave privada da CA.
- `routeros/14-export-api-cert-oficial.rsc`: exporta o certificado público e a chave TLS para `usb1-part1/ernestonet/certs/api.crt` e `api.key`, o mesmo diretório montado em `/certs` no Container. A chave TLS fica sem senha para compatibilidade com o serviço Go e exige proteção física do volume e dos backups.
- `routeros/18-create-local-container-template.rsc`: configura `tmpdir`, `root-dir` e mounts persistentes no volume externo. Bloqueado por padrão com `enableExternalRuntime=NO`; exige volume ext4 e pelo menos 1 GiB livre. Kingston FAT32/USB 2.0 permanece não aprovado.
- `routeros/06-usb-backup-template.rsc`: grava backup binário protegido e cópias recursivas de `data`, `certs`, `portal` e Hotspot original em `backups/`. Não copia `rootfs`, pois a imagem deve ser recuperada do GHCR por tag versionada. Exige ext4 e nomes exclusivos.

Os templates são código versionado, não comandos já homologados. Devem ser revisados/importados em laboratório RouterOS 7.20.8 antes de uso. O script de backup requer política `sensitive` e permissões de arquivos adequadas.

## Sequência segura para o Kingston atual

1. Concluir inventário somente leitura do disco e do conteúdo existente.
2. Copiar os arquivos existentes do Kingston para um computador e verificar a cópia por tamanho/hash.
3. Confirmar que a cópia externa inclui os arquivos de backup preexistentes.
4. Avaliar a condição física e o desempenho do pendrive. Os testes que escrevem dados ficam proibidos até haver cópia externa verificada e autorização específica.
5. Avaliar se é possível obter filesystem Linux adequado. A conversão de FAT32 para ext4 é destrutiva para os dados existentes; não há conversão in-place presumida. Os templates não formatam automaticamente o disco.
6. Só após autorização explícita para uma operação destrutiva, considerar formatar/recriar o volume em ext4 e restaurar os arquivos necessários.
7. Antes de usar em produção, medir desempenho com método que não coloque em risco a única cópia dos dados e confirmar estabilidade após reboot.
8. Se o Kingston não cumprir os requisitos, mantê-lo como mídia de backup e usar SSD/armazenamento externo adequado para runtime.

## Requisitos de segurança no RouterOS

- Desativar SMB guest e media sharing antes de produção, após planejar e validar o acesso administrativo.
- Não expor SMB à WAN.
- Não deixar o pendrive conectado como única cópia de backup.
- Não executar `/disk format`, `/disk partition`, `/disk test`, `/disk eject` ou comandos de limpeza durante a fase de diagnóstico.
- Não instalar/puxar a imagem Container até filesystem, desempenho, espaço, backup externo e restauração estarem aprovados.

## Status

**Planejamento e templates no GitHub apenas.** O Kingston segue intacto, FAT32, montado em `usb1-part1`. O preflight vai bloquear o uso como runtime. Nenhuma mudança foi aplicada ao MikroTik.
