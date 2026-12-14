# Implantação simplificada e controlada — ErnestoNet

**Alvo:** MikroTik hEX Refresh E50UG, RouterOS v7, Container `linux/arm/v5`.

**Estado:** o código e o CI estão integrados, mas a instalação ainda depende de conferência do roteador, armazenamento, certificados, credenciais e homologação física. Não aceite pagamentos reais antes de concluir os testes.

## Fluxo único

Para quem instala, o ponto de entrada é um único arquivo: `routeros/INSTALAR-ERNESTONET.rsc`. Envie-o pelo WinBox e execute `/import file-name=INSTALAR-ERNESTONET.rsc`. Ele coleta o diagnóstico e não altera configurações. Os demais arquivos `.rsc` são módulos internos de implantação, não uma lista de comandos para copiar manualmente.


A implantação deve seguir estas fases. Os scripts numerados continuam separados para facilitar revisão e recuperação, mas a pessoa que instala não precisa decorar sua ordem: use esta lista como roteiro oficial.

### 1. Diagnosticar sem alterar

No WinBox, envie somente `routeros/INSTALAR-ERNESTONET.rsc` para Files e execute:

```routeros
/import file-name=INSTALAR-ERNESTONET.rsc
```

Salve o resultado. Não compartilhe MACs, números de série, IP público ou dados de clientes sem ocultá-los.

Confirme com o provedor se a WAN usa DHCP, PPPoE, IP fixo, VLAN ou vínculo MAC. Identifique interface WAN, bridge LAN, endereço LAN, DHCP, rotas, firewall, serviços e Hotspots existentes. **Não presuma** `bridge`, `192.168.88.1/24` ou interface list `WAN`.

### 2. Fazer backup e aprovar armazenamento

- Faça backup RouterOS e cópia dos arquivos existentes para outro dispositivo.
- Verifique que a cópia pode ser lida; não basta o backup estar listado.
- Avalie NAND e USB/SSD pelo mesmo critério: espaço real após extração, margem para atualizações e temporários, I/O, persistência após reboot e restauração.
- Perfil externo: exigir ext4 e medições aprovadas. O USB Kingston observado em 14/12/2026 é EXT4/USB 2.0, com cerca de 3,77 GB livres, mas ainda não tem aprovação de I/O/IOPS, estabilidade e restore independente.
- Não formatar, particionar, mover ou apagar arquivos sem cópia verificada e autorização explícita.
- Se nenhum perfil passar, pare aqui. Não faça fallback silencioso para NAND.

### 3. Preparar RouterOS

1. Confirme versão RouterOS e pacote Container compatível com a arquitetura do aparelho.
2. Confirme NTP e relógio correto (`routeros/11-time-sync-template.rsc`).
3. Habilite os recursos exigidos do Device Mode somente após backup e com confirmação física (`routeros/07-enable-required-device-mode.rsc`).
4. Gere o certificado público IP Cloud/ACME (`routeros/12-public-acme-certificate-template.rsc`) e aguarde estado válido.
5. Configure o perfil Hotspot HTTPS preservando os métodos existentes (`routeros/13-hotspot-https-profile-template.rsc`).

A ordem de Device Mode e instalação do pacote precisa respeitar o procedimento exigido pela versão exata do RouterOS instalada. Não importe um pacote de outra versão.

### 4. Preparar rede privada do serviço

Revise e ajuste `routeros/08-container-network-template.rsc` com a WAN/LAN confirmadas. O template cria VETH, bridge privada, NAT e encaminhamentos. Ele não é um script universal: não execute sem conferir endereço LAN, interface list WAN, sub-redes em uso e firewall atual.

Em seguida, configure o certificado interno REST e usuário dedicado com `09-rest-certificate-template.rsc` e `10-rest-user-template.rsc`. O grupo REST tem permissão ampla de escrita do RouterOS; restrinja origem por endereço, firewall e www-ssl. Nunca exponha esse serviço na WAN.

### 5. Instalar os arquivos do portal e serviço

1. Copie os arquivos de `hotspot/` para o diretório Hotspot escolhido, mantendo a estrutura `css/`.
2. Copie `alogin.html` da raiz do repositório para o mesmo diretório.
3. Preserve páginas padrão que não estejam no repositório.
4. Crie/atualize o perfil de usuário com `routeros/01-hotspot-profile.rsc` (três sessões e sem limite de banda artificial).
5. Prepare diretórios conforme o perfil aprovado. O template atual `16-create-local-directories-template.rsc` é específico ao volume ext4 `usb1-part1`; ajuste com cautela se o mount-point for outro.
6. Configure `17-hotspot-html-directory-template.rsc` para apontar ao diretório real do portal.

### 6. Certificados da API e Container

1. Exporte a CA REST e certificado/chave da API pelos scripts 09 e 14, revisando os caminhos de destino.
2. Confirme que `router-ca.crt`, `api.crt` e `api.key` existem e correspondem ao hostname/certificado usados.
3. Atualize localmente o template 18 com a imagem versionada publicada no GHCR, `PORTAL_ORIGIN`, telefone da conta proprietária, CIDR da VPN, senha REST e passphrase TLS. Não publique essas cópias editadas nem as envie em chat.
4. O template 18 permanece bloqueado por padrão até o volume e backup serem aprovados. Não troque para YES sem homologação do armazenamento.
5. Aguarde o pull/extract concluir. Inicie com `19-start-local-container-template.rsc`.
6. Confira status do Container, `/healthz`, certificado, persistência do estado e logs.

A imagem deve ser publicada pelo workflow de release com tag imutável `vMAJOR.MINOR.PATCH`. Não use uma tag não publicada ou presumida. Confirme o acesso público do pacote GHCR para o roteador.

### 7. Acesso remoto e painel

Configure WireGuard com `routeros/24-wireguard-admin-template.rsc` somente após ajustar sub-rede, endpoint e firewall. CGNAT impede conexão de entrada direta; nesse caso é necessário um endpoint VPN alcançável, ainda não fornecido pelo projeto.

Configure `ADMIN_ALLOWED_CIDRS` para a rede administrativa real. Cadastre a conta proprietária com telefone idêntico ao `ADMIN_OWNER_PHONE`. Acesse `/admin/login` pela VPN e HTTPS e configure o provedor de pagamento no painel.

### 8. Ativar Hotspot e janela de pagamento

Crie o servidor Hotspot com `routeros/20-hotspot-server-template.rsc` somente depois de confirmar interface LAN, IP e DHCP. Depois aplique `routeros/21-trial-10min-template.rsc` para habilitar a janela temporária de 10 minutos por MAC. Esse tempo serve somente para concluir pagamento; não é plano grátis nem crédito pago.

Ajuste o Walled Garden do gateway efetivamente selecionado. Teste primeiro por cabo, antes de conectar o AP/Bridge Wi-Fi.

### 9. Homologar antes de produção

Siga `docs/ACCEPTANCE-TESTS.md` e registre resultados. Inclua cadastro, login, trial, três aparelhos, rejeição do quarto, pagamentos simulados/credenciais de teste, confirmação server-side, vencimento, renovação, bloqueio, reboot, queda de energia, backup e restauração.

InfinitePay Checkout não oferece sandbox para esse fluxo; só faça transação real de baixo valor após homologação de rede e segurança, e com autorização explícita.

## Pontos que bloqueiam a produção

- WAN/LAN ou interface list presumidas.
- NAND/USB sem avaliação de espaço, I/O, estabilidade, persistência e restore.
- Device Mode ou pacote Container incompatíveis.
- Certificado inválido ou caminhos de chave/CA incorretos.
- API REST administrativa alcançável por clientes ou WAN.
- VPN/allowlist não testada.
- Pagamentos sem confirmação server-side.
- Backup sem cópia independente testada.
- Qualquer teste físico de aceitação pendente.

**Regra final:** CI verde comprova somente as verificações automatizadas. Não comprova instalação real nem pagamento em produção.
