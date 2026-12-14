# Plano do perfil externo opcional e backup do ErnestoNet

## Estado desta proposta

Esta documentação descreve o perfil externo e a avaliação da unidade conectada ao hEX Refresh. Embora o armazenamento externo seja opcional na arquitetura desejada, os templates atuais implementam somente o perfil externo; o runtime interno e o instalador de avaliação não estão disponíveis no `main`. **Não autoriza formatar, particionar, apagar, mover ou gravar arquivos no dispositivo.**

## Diagnóstico físico já observado

- Unidade atualmente conectada: Kingston DataTraveler G3.
- Interface: USB 2.0 (480 Mbps teóricos).
- Capacidade: aproximadamente 3,65 GiB.
- Partição: `usb1-part1`, EXT4, montada e com aproximadamente 3,77 GB livres (diagnóstico de 2026-12-14).
- A partição está com leitura/escrita habilitadas.
- O RouterOS reportou `smb-sharing=yes` e `media-sharing=yes` na partição.
- O hEX Refresh usa CPU EN7562CT e aceita somente imagens Container linux/arm/v5.

## Avaliação da unidade atualmente conectada

A partição atual é EXT4, o que atende ao pré-requisito de filesystem indicado neste plano. Isso **não comprova** que seja apropriada para `root-dir` de Container: ainda faltam medições de desempenho/IOPS, validação de estabilidade, persistência após reboot e teste de restauração independente.

A documentação de Containers da MikroTik recomenda armazenamento externo com filesystem Linux compatível e desempenho adequado, incluindo referência de 100 MB/s sequenciais e 10.000 IOPS aleatórios. O barramento USB 2.0 do dispositivo atual tem teto teórico inferior à recomendação sequencial. Portanto, esta unidade permanece **não aprovada para runtime até concluir os testes pendentes**. O limite teórico do USB 2.0 (480 Mbps, aproximadamente 60 MB/s antes de overhead) fica abaixo da referência sequencial de 100 MB/s citada pela documentação MikroTik. Isso não torna mídia externa obrigatória: sem unidade conectada, o instalador deve avaliar o perfil interno e só permitir a instalação se a NAND passar pelos mesmos critérios de capacidade, I/O, persistência, reboot e recuperação.

Fontes oficiais:
- https://manual.mikrotik.com/docs/containers/
- https://manual.mikrotik.com/docs/hardware/disks/
- https://help.mikrotik.com/docs/spaces/UM/pages/279052324/hEX+refresh

## Requisitos do perfil externo opcional

Quando o usuário conectar uma unidade externa, runtime Container, `root-dir`, `tmpdir` e dados persistentes poderão residir nela se o filesystem ext4 e todos os critérios forem aprovados. Sem unidade externa, o perfil interno deve ser avaliado separadamente; não presumir que a NAND seja suficiente. A aprovação é por medições e testes do dispositivo específico, não por marca:

1. ext4 funcional e compatível com atributos Linux;
2. capacidade livre suficiente para imagem extraída, estado, logs, temporários, staging de atualização e reserva operacional;
3. desempenho de leitura/gravação e IOPS medido;
4. persistência de dados após reinicialização;
5. montagem estável no boot e comportamento seguro após remoção ou falha;
6. backup e restauração verificados em mídia física independente.

Nenhum Kingston, SSD ou outra marca é automaticamente aprovada. Um dispositivo externo diferente deve passar pelo mesmo preflight e homologação.

## Layout pretendido quando o perfil externo for aprovado

O valor de mount-point deve corresponder exatamente ao informado por `/disk print detail`. No equipamento observado, a partição atual aparece como `usb1-part1`, mas isso não a torna adequada para runtime.

Em um volume ext4 aprovado, a estrutura proposta é:

```text
<mount-point>/
  ernestonet/
    rootfs/             # root-dir da imagem OCI
    tmp/                # download e extração
    data/               # estado e dados persistentes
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
```

Os caminhos reais devem usar o mount-point retornado pelo RouterOS. Não assumir que outra unidade será montada como `usb1-part1`.

## Regra de backup e recuperação

Runtime e backups na mesma unidade física não constituem backup independente. A cópia no próprio volume protege contra alguns erros lógicos, mas não contra perda, defeito, roubo ou corrupção física da unidade.

1. Manter uma cópia de recuperação local, se houver espaço.
2. Exportar uma segunda cópia para outro dispositivo físico ou computador, desconectado após a cópia.
3. Proteger o backup RouterOS com senha forte.
4. Tratar estado local, certificados/chaves privadas, `DATA_ENCRYPTION_KEY` e credenciais de recuperação como dados sensíveis.
5. Nunca gravar tokens, senhas reais ou chaves no GitHub.
6. Testar restauração em procedimento controlado antes de produção.
7. Não agendar backup automático até comprovar gravação, integridade e restauração.

O backup binário RouterOS é específico do equipamento. Para migração a outro roteador, restaurar apenas os arquivos de aplicação após reconfigurar e validar a topologia; não carregar cegamente o backup binário de outro aparelho.

## Templates no repositório

- `routeros/23-usb-storage-preflight.rsc`: somente leitura; verifica mount-point, filesystem e espaço livre. Não mede desempenho.
- `routeros/16-create-local-directories-template.rsc`: cria diretórios no volume configurado e copia arquivos conforme o template. Revisar antes de executar.
- `routeros/18-create-local-container-template.rsc`: configura runtime externo; bloqueado por padrão e exige volume compatível com ext4 e espaço mínimo indicado pelo script.
- `routeros/06-usb-backup-template.rsc`: modelo de backup local; exige revisão de permissões e verificação da cópia independente.

Os templates são código versionado, não comandos homologados. Devem ser revisados/importados em laboratório RouterOS 7.24.8, a versão observada no equipamento, antes de uso. Nenhum template autoriza formatar a unidade ou mover dados automaticamente.

## Sequência segura para a unidade atual

1. Concluir inventário somente leitura do disco e do conteúdo existente.
2. Copiar os arquivos existentes do Kingston para um computador e verificar a cópia por tamanho/hash.
3. Confirmar que a cópia externa inclui os arquivos de backup preexistentes.
4. Não executar teste de escrita, formatação ou conversão antes de haver cópia externa verificada e autorização específica.
5. Substituir por unidade externa adequada ou planejar a conversão destrutiva para ext4 somente após backup verificado e autorização explícita.
6. Medir desempenho e estabilidade, incluindo montagem após reboot.
7. Se a unidade não cumprir os requisitos, mantê-la apenas para finalidade de backup não exclusiva, e usar armazenamento externo adequado para runtime.

## Segurança no RouterOS

- Desativar SMB guest e media sharing antes de produção, após planejar e validar o acesso administrativo.
- Não expor SMB à WAN.
- Não deixar a unidade de runtime como única cópia de backup.
- Não executar `/disk format`, `/disk partition`, `/disk test`, `/disk eject` ou comandos de limpeza durante a fase de diagnóstico.
- Não instalar/puxar a imagem Container até filesystem, desempenho, espaço, backup externo e restauração estarem aprovados.

## Status

**Planejamento e templates no GitHub apenas.** O Kingston segue intacto, EXT4, montado em `usb1-part1`, USB 2.0 e aproximadamente 3,77 GB livres. Continua bloqueado para runtime até medições de desempenho/IOPS, estabilidade, persistência após reboot e restauração independente. Nenhuma mudança foi aplicada ao MikroTik.
