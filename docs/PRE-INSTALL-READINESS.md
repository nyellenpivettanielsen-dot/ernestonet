# Preparação antes da instalação — ErnestoNet / E50UG

## Objetivo

Preparar o E50UG para receber a internet do provedor, controlar o Hotspot e distribuir a rede por um roteador Wi-Fi em modo AP/Bridge. O portal e o backend ficam no MikroTik; não há VPS nem banco de aplicação externo. Provedores de pagamento, DNS, NTP e emissão de certificado continuam sendo serviços externos.

**Estado: código integrado e CI aprovado; ainda não instalado nem homologado no aparelho físico. Não aceitar pagamentos reais.**

## Topologia desejada

```
Internet do provedor
        |
        v
MikroTik E50UG — WAN, LAN, DHCP/DNS, firewall, Hotspot e Container
        |
        v
Roteador Wi-Fi em Access Point / Bridge
        |
        v
Celulares e notebooks dos clientes
```

Não presumir WAN/LAN. Confirmar DHCP, PPPoE, IP estático, VLAN ou vínculo MAC com o provedor. O Wi-Fi deve ter DHCP/NAT próprios desligados.

## Diagnóstico conhecido

- E50UG / hEX Refresh, RouterOS 7.20.8 conforme diagnóstico anterior.
- 512 MB RAM; 128 MB NAND; cerca de 104,4 MB livres no preflight anterior.
- CPU EN7562CT; imagem Container linux/arm/v5.
- Container ainda não instalado; device-mode e NTP precisam ser configurados.
- Kingston DataTraveler G3: USB 2.0 e FAT32; não aprovado para runtime.
- Preservar os arquivos Hotspot e backups existentes antes de qualquer mudança.

## Arquitetura de armazenamento vigente

**Usar armazenamento externo ext4 com desempenho e estabilidade aprovados para root-dir, tmpdir, estado e certificados.** Não usar a NAND observada como root-dir: a margem livre de aproximadamente 104 MiB não foi considerada segura. O Kingston FAT32 não é compatível como rootfs Linux e sua interface USB 2.0 fica abaixo da recomendação sequencial do fabricante. Para produção, preferir SSD externo adequado. Não formatar o Kingston sem cópia externa verificada e autorização explícita.

Manter uma segunda cópia de backup em outro dispositivo físico, desconectado após a verificação. Runtime e backup na mesma unidade não constituem redundância física.

## O que já está no GitHub

- Portal de cadastro/login e painel do cliente.
- Backend Go compilável para ARMv5.
- Mercado Pago Pix e InfinitePay Checkout, com confirmação server-side.
- Plano inicial R$ 15,00 por 30 dias, preço editável e persistido.
- Até três dispositivos por conta e três sessões simultâneas.
- Janela temporária de 10 minutos por MAC para concluir pagamento.
- Painel administrativo com clientes, sessões, pagamentos, bloqueio/liberação e preço.
- Owner e administradores promovidos; administradores promovidos têm permissões limitadas e acesso gratuito.
- Scripts RouterOS de preflight, HotSpot, VETH/NAT, REST/TLS, NTP, certificados, Container interno experimental, detecção de mídia opcional e atualização.
- CI para JavaScript, testes Go, go vet, cross-build ARMv5 e construção da imagem.

## O que ainda depende do aparelho e de serviços externos

1. Inspecionar portas, bridge, interface lists, DHCP, rotas, DNS, firewall, serviços, discos e arquivos.
2. Confirmar WAN, IP LAN, prefixo de armazenamento persistente e topologia real do provedor.
3. Medir a NAND e validar experimentalmente extração, I/O, persistência e estabilidade; manter backup independente verificado. USB/microSD não é requisito de runtime.
4. Confirmar pacote Container exato para RouterOS 7.20.8 e device-mode com confirmação física.
5. Emitir certificado público IP Cloud/ACME e testar renovação.
6. Configurar VETH/NAT, REST TLS, usuário REST e allowlist administrativa.
7. Confirmar alcance público da porta TCP/8444; CGNAT impede webhook de entrada.
8. Homologar Hotspot, MAC/IP/hostname, três aparelhos, janela de 10 minutos, pagamentos, renovação, expiração, reboot, energia e restauração.

## Pagamentos

- Mercado Pago: configurar Access Token no painel /admin e validar primeiro com credenciais de teste.
- InfinitePay: configurar InfiniteTag e API Key no painel /admin. Não há sandbox; teste real baixo somente após homologação e autorização.
- O webhook InfinitePay é isolado em HTTPS TCP/8444. Sob CGNAT, depender do retorno do comprador ao portal para confirmação server-side.
- Outros gateways exigem adaptador específico.

## Teste por cabo antes do Wi-Fi

1. Confirmar IP, gateway e DNS recebidos do MikroTik.
2. Testar certificado, portal HTTPS e login CHAP.
3. Criar servidor Hotspot somente depois de confirmar IP e DHCP na LAN.
4. Validar a janela temporária de pagamento de 10 minutos por MAC.
5. Testar cadastro, login, nome/MAC/IP/hostname e associação à conta.
6. Testar três aparelhos e rejeição do quarto.
7. Testar Mercado Pago sandbox; InfinitePay somente com compra real baixa autorizada.
8. Confirmar que somente confirmação server-side libera 30 dias.
9. Testar renovação, vencimento, bloqueio, reboot, falha de energia, backup e restauração.

O roteador Wi-Fi entra somente depois desses testes por cabo.

**Não executar instalação, formatação ou alteração de firewall antes de revisar o preflight do aparelho físico. Não aceitar pagamentos reais antes da homologação completa.**
