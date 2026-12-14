# Apaga da memoria os valores locais da instalacao.
# Depois desta fase, remova manualmente o arquivo ernestonet-installer.rsc do roteador.

:global enExternalRuntime
:global enContainerImage
:global enPortalOrigin
:global enOwnerPhone
:global enAdminCIDRs
:global enRouterPassword
:global enTLSKeyPassphrase
:global enBackupLabel
:global enBackupPassword
:global enUpdateImage
:global enWireGuardPeerPublicKey

:set enExternalRuntime "NO"
:set enContainerImage "ghcr.io/nyellenpivettanielsen-dot/ernestonet:SUBSTITUA_POR_TAG_PUBLICADA"
:set enPortalOrigin "https://NOME-DNS-IP-CLOUD.sn.mynetname.net"
:set enOwnerPhone "TELEFONE_NORMALIZADO_DA_CONTA_OWNER"
:set enAdminCIDRs "10.77.77.0/24"
:set enRouterPassword "SUBSTITUA_POR_SENHA_REST_FORTE"
:set enTLSKeyPassphrase "SUBSTITUA_PELA_NOVA_SENHA_DA_CHAVE_TLS"
:set enBackupLabel "backup-AAAA-MM-DD"
:set enBackupPassword "SUBSTITUA-POR-SENHA-FORTE-LOCAL"
:set enUpdateImage "ghcr.io/nyellenpivettanielsen-dot/ernestonet:stable"
:set enWireGuardPeerPublicKey "COLE_A_CHAVE_PUBLICA_DO_CELULAR"

:put "Valores locais redefinidos para placeholders. Remova manualmente ernestonet-installer.rsc do armazenamento do RouterOS."
