# Backup e restauração do ErnestoNet no armazenamento externo

## Estado e pré-requisitos

Este procedimento ainda precisa de homologação em RouterOS 7.24.8. O Kingston observado está em EXT4, mas é USB 2.0 e ainda não foi aprovado para runtime/backup combinado por falta de medições de desempenho/IOPS, estabilidade, persistência e restauração independente. O volume de runtime/backup combinado precisa ser ext4, montado e aprovado; o Kingston observado é USB 2.0 e fica abaixo da recomendação sequencial do fabricante, portanto não é aprovado para produção.

Antes de qualquer operação destrutiva, copie todos os arquivos atuais do Kingston para um computador/outro dispositivo e verifique a cópia por tamanho e hash. Não formate sem autorização explícita.

Execute `routeros/23-usb-storage-preflight.rsc` para leitura somente. O script de backup também exige ext4, mas isso não substitui a verificação manual.

## Conteúdo do backup

O template `routeros/06-usb-backup-template.rsc` cria `<mount-point>/backups/<backupLabel>/` com:

- `router-config.backup`: backup binário criptografado e específico deste E50UG;
- `data/`: inclui `state.json`, `state.json.key` (quando gerado automaticamente), ledger, contas e tokens cifrados;
- `certs/`: certificados, chave privada TLS e CA REST;
- `portal/`: arquivos do portal ErnestoNet;
- `hotspot-original/`: cópia da pasta Hotspot original;
- `refresh-api-cert.rsc`, se existir;
- `login.html` raiz, se existir.

O diretório `rootfs` não é copiado. A imagem do serviço deve ser recuperada do GHCR usando a tag versionada e o digest OCI registrados no inventário operacional. Não dependa de uma tag mutável `stable` para restauração.

## Criar backup

1. Confirmar o mount-point real com `/disk print detail`.
2. Confirmar `filesystem=ext4` e espaço livre com `routeros/23-usb-storage-preflight.rsc`.
3. Confirmar que `ernestonet/data`, `ernestonet/certs` e `ernestonet/portal` existem.
4. Editar localmente no template 06 `mountPoint`, `backupLabel` exclusivo e `backupPassword` forte. Nunca commitar valores reais.
5. Executar manualmente com permissões RouterOS adequadas, incluindo `sensitive` para o backup binário.
6. Conferir no `/file print detail` a existência e os tamanhos de `router-config.backup`, `data/`, `certs/`, `portal/` e `hotspot-original/`.
7. Copiar a pasta inteira para outro dispositivo/computador. Verificar hashes e tamanhos fora do roteador. A cópia no mesmo pendrive não protege contra defeito/perda dele.
8. Preservar `state.json` e `state.json.key` juntos. A aplicação gera a chave automaticamente quando não há estado anterior e grava o arquivo `.key` no mesmo diretório de dados com permissões restritas. Nunca apagar, regenerar ou separar esse arquivo do state. Proteger a cópia externa e a senha do backup.
9. Apagar do RouterOS as cópias editadas dos templates 06, 10 e 18 após uso, pois podem conter segredos.

Não agendar backups automáticos até validar criação, cópia externa, integridade e restauração.

## Restaurar no mesmo E50UG

1. Desconectar o roteador Wi-Fi e manter um computador conectado por cabo ao MikroTik.
2. Conectar o volume ext4 e confirmar que o backup contém os arquivos e diretórios listados acima.
3. Restaurar o backup binário pelo WinBox (System → Backup → Load), informando a senha. O roteador reiniciará.
4. Reconectar e conferir RouterOS, device-mode, pacote Container, discos, VETH, bridge, IPs, firewall e Hotspot.
5. Restaurar `data/`, `certs/`, `portal/` e `refresh-api-cert.rsc` para `<mount-point>/ernestonet/`, sem sobrescrever arquivos sem confirmar.
6. Recriar o rootfs a partir da tag imutável/versionada no GHCR com o template 18 revisado. Não copiar um rootfs antigo sobre a imagem recém-extraída.
7. Confirmar que as envlists contêm os mesmos valores locais: `ADMIN_OWNER_PHONE`, `ADMIN_ALLOWED_CIDRS` e `ROUTEROS_PASSWORD`. A chave de dados é recuperada de `data/state.json.key`; nunca gerar uma chave nova para um `state.json` antigo.
8. Confirmar certificado IP Cloud/ACME e CA REST. Se necessário, reexportar os certificados com o script 14 e validar a renovação.
9. Confirmar scheduler de renovação e caminhos dos arquivos.
10. Iniciar o Container e verificar `/healthz`, `/admin`, portal, autenticação, sessões e consulta de pagamento.
11. Manter clientes sem acesso pago até concluir os testes e confirmar os dados persistidos.

## Restaurar em outro roteador

Não carregar backup binário de um E50UG em outro modelo/dispositivo sem procedimento de migração validado. Certificados, identidade, endereços, interface lists, MAC binding, VETH, DHCP e WAN podem divergir. Reconfigurar a topologia, emitir certificados apropriados e restaurar somente dados de aplicação após revisão.

## Limitações e segurança

- Este procedimento e os templates ainda não foram testados em uma restauração física.
- O backup contém dados pessoais, tokens cifrados e chave privada TLS; proteja fisicamente o dispositivo.
- A unidade que hospeda runtime e backup é um ponto único de falha; mantenha uma segunda cópia desconectada.
- O backup binário é específico deste roteador.
- A imagem OCI deve ser recuperável no GHCR por tag versionada; registre a tag e o digest OCI no inventário operacional mantido fora do pendrive.
- Não desligar o roteador imediatamente após transações; aguardar persistência e gravações pendentes.
