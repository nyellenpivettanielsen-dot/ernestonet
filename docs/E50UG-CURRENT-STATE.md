# Checkpoint do MikroTik E50UG — diagnóstico de 13/12/2026

Este documento registra os últimos comandos enviados pelo usuário. Não é um export completo e não autoriza presumir configurações que não apareceram no diagnóstico.

## Equipamento e rede

- MikroTik E50UG / hEX Refresh, RouterOS 7.20.8 Long-term, ARM, 2 núcleos, 512 MB RAM.
- WAN ether1: DHCP privado 192.168.1.178/24, gateway upstream 192.168.1.1.
- IP Cloud DDNS: habilitado e atualizado; o roteador informa que está atrás de NAT. O acesso externo depende do modem upstream e da ausência de CGNAT.
- LAN bridge: 192.168.88.1/24; DHCP pool previamente observado 192.168.88.10–192.168.88.254.
- Interface lists WAN=ether1 e LAN=bridge.

## Armazenamento

- Kingston DataTraveler G3 USB 2.0, partição usb1-part1, ext4, montada read-write, aproximadamente 3,51 GiB livres no último diagnóstico.
- Não formatar, particionar ou apagar arquivos existentes.
- USB 2.0 ainda não foi homologado para operação contínua; manter backup independente em outro dispositivo e testar estabilidade/desempenho antes de produção.

## Container local

- TAR existente: usb1-part1/ernestonet/hotspot-pix-armv5.tar, aproximadamente 6,4 MiB.
- Imagem importada: docker.io/library/ernestonet:armv5, linux/arm/v5.
- Container: ernestonet, parado.
- Root-dir existente: usb1-part1/ernestonet/rootfs-v2.
- Entrypoint /payment-service; portas 8443/tcp e 8444/tcp; healthcheck /payment-service healthcheck.
- /container mounts print detail e /container envs print detail retornaram vazios.
- Diretórios existentes: certs, portal, rootfs-v2, tmp e data. A consulta ao diretório certs não mostrou arquivos.
- Não recriar Container, não reimportar TAR e não alterar root-dir.

## Rede Container já existente

- Bridge br-pix.
- VETH veth-pix: 172.31.255.2/29, gateway 172.31.255.1.
- Gateway 172.31.255.1/29 configurado na br-pix.
- NAT de saída existente para 172.31.255.0/29 pela WAN e masquerade padrão.
- Nenhuma regra DNAT para 8443 ou 8444.
- Não executar routeros/08-container-network-template.rsc: duplicaria bridge/VETH/NAT já existentes.

## Certificados e serviços

- Certificado público com chave privada e common-name igual ao DNS IP Cloud: Lets encrypt1797172845.
- Segundo certificado público com chave privada e o mesmo common-name: Lets encrypt1797173035.
- Certificados intermediários também aparecem na lista.
- IP Cloud status=updated; aviso de NAT upstream.
- FTP, SSH e Telnet desativados.
- WWW HTTP ativo, limitado a 192.168.88.0/24.
- WWW-SSL, API e API-SSL desativados.
- WinBox limitado a 192.168.88.0/24.
- O template 12 agora reutiliza o certificado existente do IP Cloud; 13 e 14 selecionam o certificado pelo common-name, sem depender de um nome fixo.
- O template 09 cria uma CA interna e o certificado para REST HTTPS. O template 18 cria o usuário REST, restringe o serviço ao VETH /32 e configura envlist/mounts.

## Hotspot

- /ip hotspot print detail não mostrou servidor Hotspot.
- Perfil de servidor default existe; hotspot-address=0.0.0.0; login-by=cookie,http-chap.
- Perfil de usuário default shared-users=1, add-mac-cookie=yes, mac-cookie-timeout=3d.
- Perfil plano-30d ainda não existe.
- A pasta antiga hotspot/login.html foi observada vazia; o portal novo será baixado para usb1-part1/ernestonet/portal pelo template 17.
- Usuário REST hotspot-pix-service não existe no último diagnóstico.

## Estado do código

- Branch de implantação: fix/e50ug-local-tar-routeros-7208.
- PR #7 permanece draft.
- Script 00 baixa os scripts de instalação para o USB.
- Script 17 baixa as páginas e recursos do portal.
- Script 18 configura o Container local existente e cria o usuário REST.
- Script 25 completa DNS/DHCP, encaminhamento local 8443, REST interno e Walled Garden sem recriar a rede.
- Nenhuma configuração foi aplicada ao roteador por estas alterações de código.

## Bloqueios antes de produção

1. Fazer backup externo e testar integridade/estabilidade do USB.
2. Executar os scripts de configuração em ordem, preenchendo localmente telefone owner, chave de cifragem, senha REST e chave pública WireGuard.
3. Confirmar a validade do certificado IP Cloud e exportar api.crt/api.key e router-ca.crt.
4. Confirmar acesso remoto WireGuard; o modem upstream pode exigir encaminhamento UDP 13231. Sob CGNAT, será necessário endpoint VPN público.
5. Testar Hotspot, DNS, portal, trial, três dispositivos, pagamentos, expiração, reboot e restauração.
6. Não aceitar pagamentos reais antes de concluir os testes físicos e transações de homologação.

Segredos, chaves privadas, tokens, MACs de clientes e export completo não devem ser publicados no GitHub ou compartilhados em chat.
