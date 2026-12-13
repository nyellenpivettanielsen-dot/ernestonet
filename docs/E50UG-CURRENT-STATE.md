# Checkpoint atual do aparelho — 13/12/2026

Este arquivo registra o estado do E50UG reportado em diagnósticos do aparelho. Não substitui nova leitura antes de executar scripts.

## Equipamento e rede

- MikroTik E50UG / hEX Refresh, RouterOS 7.20.8 Long-term.
- CPU ARM, 2 núcleos, 512 MB RAM; cerca de 438,8 MiB livres no diagnóstico.
- NAND 128 MB, aproximadamente 102,8 MiB livres; bad blocks 0,1%.
- WAN ether1 via DHCP: 192.168.1.178/24, gateway 192.168.1.1. IP privado atrás de NAT upstream; CGNAT e possibilidade de port-forward ainda não confirmados.
- LAN bridge 192.168.88.1/24; pool DHCP 192.168.88.10–192.168.88.254.
- Interface lists WAN=ether1 e LAN=bridge.

## Armazenamento

- Kingston DataTraveler G3, USB 2.0, aproximadamente 3,9 GB.
- Partição usb1-part1, ext4, montada read-write, aproximadamente 3,51 GiB livres.
- Bad blocks reportados: 0,1%.
- Preservar diretórios/arquivos existentes. Não formatar nem apagar.
- USB 2.0 não está homologado para desempenho/estabilidade de produção; manter backup independente em outro dispositivo.

## Container

- Container package / RouterOS ARMv5 conforme diagnóstico.
- TAR local usb1-part1/ernestonet/hotspot-pix-armv5.tar, aproximadamente 6,4 MiB, importado como imagem docker.io/library/ernestonet:armv5.
- Container ernestonet, parado.
- Root-dir usb1-part1/ernestonet/rootfs-v2.
- Envlist vazio; mounts vazios; DNS/hostname em branco; start-on-boot=no.
- Entrypoint da imagem /payment-service; expõe 8443/tcp e 8444/tcp; healthcheck /payment-service healthcheck.
- Diretórios existentes: certs, portal, rootfs-v2, tmp, data.
- Não recriar Container nem alterar root-dir. O script 18 atual configura o Container local existente.

## Rede Container já existente

- Bridge br-pix, running.
- VETH veth-pix, MAC 02:50:49:58:00:02, IP 172.31.255.2/29, gateway 172.31.255.1.
- Gateway 172.31.255.1/29 na br-pix.
- NAT de saída para 172.31.255.0/29 via WAN e masquerade WAN padrão.
- Não executar routeros/08-container-network-template.rsc; duplicaria recursos.
- Sem DNAT atual para API 8443 ou webhook 8444.

## Hotspot e serviços

- Ainda não há servidor Hotspot.
- Perfil de servidor default existe; hotspot-address 0.0.0.0, login-by cookie,http-chap.
- Perfil de usuário default shared-users=1, add-mac-cookie=yes, mac-cookie-timeout=3d.
- Um usuário Hotspot preexistente; preservar credenciais.
- hotspot/login.html local foi observado vazio (0 bytes); não copiar a pasta antiga por cima do portal novo.
- FTP/SSH/Telnet desativados; WWW HTTP ativo apenas para LAN 192.168.88.0/24; WWW-SSL, API e API-SSL desativados.
- Certificados e IP Cloud ainda precisam ser verificados com /certificate print e /ip cloud print.
- NTP habilitado e sincronizado com a.st1.ntp.br.

## Próximas leituras necessárias (sem alteração)

~~~routeros
/container mounts print detail
/container envs print detail
/certificate print
/file print detail where name~"usb1-part1/ernestonet"
/ip cloud print
/ip hotspot print detail
/ip firewall nat print detail
/ip firewall filter print detail
~~~

Não compartilhe chaves privadas, senhas, tokens, export completo, MACs ou IP público sem redigir. Esses resultados são necessários para fechar a configuração de certificados, diretórios e alcance remoto.

## Bloqueios

1. Backup externo verificado em outro dispositivo.
2. Desempenho e estabilidade do USB ext4/USB 2.0.
3. Certificado público IP Cloud e CA/certificado REST interno.
4. Usuário REST dedicado e envlist/mounts do Container.
5. VPN WireGuard e confirmação de CGNAT/port-forward.
6. Cópia do portal atualizado e criação do Hotspot.
7. Testes de pagamento, três dispositivos, trial, expiração, reboot e restauração.

Nenhuma mudança de configuração do roteador foi executada por esta atualização do repositório.
