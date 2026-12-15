# ErnestoNet — instalação E50UG / RouterOS 7.20.8

> **Atenção — integração, não produção:** este guia aponta para a branch mutável `integration/ernestonet-consolidation` apenas para homologação de código. Não execute a instalação no roteador até existir release imutável com checksum, pacote ARMv5 aprovado e testes físicos de backup, persistência, reboot e rollback concluídos.
Snapshot do aparelho informado em 13/12/2026. Reexecute o preflight somente de leitura antes de instalar; não presuma que o estado físico permaneceu igual.

## Estado confirmado

- E50UG / hEX Refresh, RouterOS 7.20.8 Long-term, ARM, 512 MB RAM.
- WAN ether1: 192.168.1.178/24, gateway upstream 192.168.1.1. O roteador está atrás de NAT.
- LAN bridge: 192.168.88.1/24.
- USB usb1-part1: ext4, USB 2.0, cerca de 3,5 GiB livres. Não formatar. O desempenho ainda não foi homologado.
- br-pix, veth-pix (172.31.255.2/29), gateway 172.31.255.1/29 e NAT de saída já existem.
- Container ernestonet já importado do TAR local, parado, root-dir usb1-part1/ernestonet/rootfs-v2.
- Certificados Let's Encrypt com o DNS IP Cloud já existem no roteador (incluindo Lets encrypt1797173035).
- Diretórios certs, portal, rootfs-v2, tmp e data existem; certs e portal ainda precisam receber os arquivos.
- Container ainda não tem envlist nem mounts. Não há Hotspot server ativo. Perfil default existe; plano-30d ainda precisa ser criado.
- WWW HTTP está limitado à LAN; WWW-SSL, API e API-SSL estão desativados.
- Não executar routeros/08-container-network-template.rsc: recriaria rede existente.

## Preparação única

1. Faça backup exportado e binário e guarde outra cópia em computador/disco separado. Não use o próprio USB como única cópia.
2. Confirme ext4, espaço livre e integridade do USB. Se o dispositivo apresentar erros ou lentidão, substitua por SSD USB confiável antes de produção.
3. Copie e cole este bloco no Terminal do MikroTik:

```routeros
/tool fetch url="https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/integration/ernestonet-consolidation/routeros/00-download-e50ug-scripts.rsc" dst-path="usb1-part1/ernestonet/00-download-e50ug-scripts.rsc" check-certificate=yes
/import file-name=usb1-part1/ernestonet/00-download-e50ug-scripts.rsc
```

Isso baixa os scripts de instalação para usb1-part1/ernestonet/scripts/. Não inicia o Container nem altera a rede. Se o RouterOS bloquear o Fetch no device-mode, envie somente o arquivo 00 pelo WinBox e execute o /import.

## Sequência de instalação

Execute os scripts abaixo, nesta ordem, a partir de usb1-part1/ernestonet/scripts/. Antes de importar, edite localmente os campos marcados como placeholders nos scripts 18 e 24. Não compartilhe as senhas, chave privada WireGuard ou DATA_ENCRYPTION_KEY.

1. `16-create-local-directories-template.rsc` — confirma ext4/TAR/rootfs e cria somente diretórios ausentes.
2. `09-rest-certificate-template.rsc` — cria CA interna e certificado HTTPS do REST RouterOS; exporta somente router-ca.crt.
3. `12-public-acme-certificate-template.rsc` — reutiliza o certificado IP Cloud existente; só solicita novo ACME se não houver um para o DNS.
4. `13-hotspot-https-profile-template.rsc` — associa o certificado IP Cloud ao perfil Hotspot.
5. `14-export-api-cert-template.rsc` — exporta `api.crt/api.key` para o Container. A renovação automática diária ainda não está homologada: após renovação do certificado IP Cloud, baixe, edite e importe novamente o template 14 e reinicie o Container. Não use o template 15 atual; ele espera um arquivo `refresh-api-cert.rsc` que ainda não é gerado pelo fluxo.
6. `17-hotspot-html-directory-template.rsc` — baixa automaticamente todas as páginas, CSS e JavaScript do portal para usb1-part1/ernestonet/portal.
7. `01-hotspot-profile.rsc` — cria o perfil plano-30d, com até três sessões, sem rate-limit e com MAC-cookie persistente de 30 dias.

Após o primeiro login válido de um aparelho pago, o RouterOS grava um MAC-cookie. Nas reconexões ao mesmo Wi-Fi, o próprio HotSpot autentica esse MAC automaticamente, sem pedir telefone/senha. Não é uma senha guardada no navegador. Ao vencer/bloquear a conta ou remover o aparelho no painel, o serviço local apaga os MAC-cookies correspondentes e desconecta sessões. Depois de instalar essa atualização, cada aparelho que já estava conectado deve fazer um último login normal para receber seu MAC-cookie. Se Android/iOS trocar o MAC privado daquela rede, o roteador verá um aparelho novo e poderá pedir login novamente.
8. Edite `18-create-local-container-template.rsc`:
   - portalOrigin: https:// seguido exatamente do dns-name em /ip cloud.
   - encryptionKey: Base64 de 32 bytes aleatórios. Gere no Windows PowerShell com:\n\n     ```powershell\n     $b = New-Object byte[] 32\n     [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)\n     [Convert]::ToBase64String($b)\n     ```\n   - ownerPhone: telefone técnico/contato da conta owner com DDI, somente números.
   - ownerUsername: manter `ernestogm`, ou o nome de usuário proprietário escolhido.
   - ownerBootstrapPassword: senha inicial forte do owner, mínimo 12 caracteres. Não reutilize a senha exposta em conversas anteriores.
   - testUsername: manter `Ernestoteste`.
   - testPhone e testEmail: dados de contato locais da conta de teste; o telefone deve ser diferente do owner.
   - testPassword: senha inicial forte e exclusiva da conta de teste, mínimo 12 caracteres.
   - routerPassword: senha aleatória forte, com pelo menos 24 caracteres alfanuméricos.
   - adminCIDRs: manter 10.77.77.0/24 para a VPN WireGuard.
   - Nunca envie o arquivo editado com segredos para GitHub.
9. Importe `18-create-local-container-template.rsc`. Ele cria o usuário REST dedicado, restringe www-ssl ao IP 172.31.255.2/32, desativa serviços HTTP/API desnecessários, cria envlist/mounts e configura o Container existente. O bootstrap cria o owner gratuito `ernestogm` e a conta cliente `Ernestoteste`, que começa bloqueada/sem plano e só recebe acesso após pagamento confirmado. O usuário REST precisa de write por limitação de permissões do RouterOS; o risco é reduzido pelo /32, HTTPS e firewall.
10. Importe `19-start-local-container-template.rsc`. Confirme status running e teste /healthz e /admin/login pela LAN/VPN. Confirme no painel que owner e Ernestoteste existem, que o teste está como cliente pagante e que nenhuma cobrança real foi criada.
11. Depois da confirmação, importe `28-remove-bootstrap-secrets.rsc` para remover as variáveis temporárias de bootstrap do envlist e apagar as cópias locais editadas dos templates 18 e 14, que podem conter senhas/chaves. As contas e as senhas cifradas permanecem no banco local; não apague DATA_ENCRYPTION_KEY nem state.json.key.
12. Edite `24-wireguard-admin-template.rsc` com a chave pública do celular e importe. A chave privada fica somente no celular.
13. Importe `25-existing-network-api-forwarding.rsc`. Ele configura DNS local/DHCP, NAT LAN/VPN para a API local 8443, REST interno e Walled Garden sem recriar a rede.
14. Importe `03-walled-garden-mercadopago.rsc` para liberar somente domínios de checkout Mercado Pago/InfinitePay.
15. Confirme que bridge tem DHCP ativo e importe `20-hotspot-server-template.rsc`.
16. Importe `21-trial-10min-template.rsc` para habilitar a janela de pagamento de 10 minutos por MAC.
11. Edite `24-wireguard-admin-template.rsc` com a chave pública do celular e importe. A chave privada fica somente no celular.
12. Importe `25-existing-network-api-forwarding.rsc`. Ele configura DNS local/DHCP, NAT LAN/VPN para a API local 8443, REST interno e Walled Garden sem recriar a rede.
13. Importe `03-walled-garden-mercadopago.rsc` para liberar somente domínios de checkout Mercado Pago/InfinitePay.
14. Confirme que bridge tem DHCP ativo e importe `20-hotspot-server-template.rsc`.
15. Importe `21-trial-10min-template.rsc` para habilitar a janela de pagamento de 10 minutos por MAC.

Comandos de importação, um por vez:

```routeros
/import file-name=usb1-part1/ernestonet/scripts/16-create-local-directories-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/09-rest-certificate-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/12-public-acme-certificate-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/13-hotspot-https-profile-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/14-export-api-cert-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/17-hotspot-html-directory-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/01-hotspot-profile.rsc
/import file-name=usb1-part1/ernestonet/scripts/18-create-local-container-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/19-start-local-container-template.rsc
# Somente depois de confirmar as duas contas:
/import file-name=usb1-part1/ernestonet/scripts/28-remove-bootstrap-secrets.rsc
/import file-name=usb1-part1/ernestonet/scripts/24-wireguard-admin-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/25-existing-network-api-forwarding.rsc
/import file-name=usb1-part1/ernestonet/scripts/03-walled-garden-mercadopago.rsc
/import file-name=usb1-part1/ernestonet/scripts/20-hotspot-server-template.rsc
/import file-name=usb1-part1/ernestonet/scripts/21-trial-10min-template.rsc
```

Não cole o bloco inteiro de uma vez: pare se algum script apresentar erro. A ordem importa porque os scripts posteriores dependem dos recursos criados anteriormente.

## Acesso remoto

A WAN do MikroTik é privada (192.168.1.178). Para WireGuard funcionar diretamente, o modem/roteador upstream precisa encaminhar UDP 13231 para 192.168.1.178. Se o upstream também estiver atrás de CGNAT, será necessário um endpoint VPN público externo. Não exponha TCP 8443, REST, WinBox ou SSH na WAN.

Acesso ao painel: https://<dns-name-do-IP-Cloud>:8443/admin/login, somente pela VPN 10.77.77.0/24. O portal de clientes usa HTTPS no hostname IP Cloud e API local :8443.

O webhook InfinitePay TCP/8444 fica fechado por padrão. Só habilite o bloco opcional do template 25 depois de confirmar IP público e encaminhamento TCP 8444 no modem upstream. Sob CGNAT, mantenha fechado; o retorno do comprador ainda pode disparar confirmação server-side.

## Pagamentos e regras comerciais

- Preço inicial R$ 15,00 / 30 dias. Owner pode alterar o preço pelo painel; cobranças existentes mantêm o valor contratado.
- Três MACs persistentes por conta e três sessões simultâneas.
- Trial 10 minutos por MAC apenas para abrir portal e concluir pagamento.
- Só a confirmação server-side do provedor libera acesso.
- Mercado Pago: validar primeiro com credenciais de teste.
- InfinitePay: não há sandbox no Checkout Integrado; só testar transação real de baixo valor com autorização após homologação.

## Verificação e limites

Após instalação, validar /healthz, HTTPS, DNS local, DHCP, Hotspot, cadastro, login CHAP, trial, três aparelhos, pagamento confirmado/não confirmado, preço, renovação, expiração, bloqueio, reboot, backup e restauração. Testar Android, iOS e Windows. Conectar o AP em Bridge somente depois de testar por cabo.

CI verde valida testes e build de código, não homologa RouterOS físico, estabilidade do USB, CGNAT, WireGuard, webhook ou pagamentos reais. Não aceitar pagamentos reais até concluir os testes de aceitação.
