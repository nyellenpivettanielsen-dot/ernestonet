# ErnestoNet - INICIALIZADOR AUTOMATICO VIA SFTP
# Envie este arquivo ao MikroTik por SFTP com o nome EXATO:
# ERNESTONET-INSTALADOR.auto.rsc
#
# RouterOS executa arquivos *.auto.rsc automaticamente quando recebidos
# por FTP/SFTP. Upload por WinBox Files ou /tool fetch NAO dispara auto-import.
# Este inicializador baixa o bootstrap oficial por HTTPS validado e o importa.
# O bootstrap baixa os arquivos e inicia somente o preflight/checkpoint.
# Nenhuma configuracao de rede/Hotspot/Container e aplicada nesta fase.

:local model [/system routerboard get model]
:if ($model != "E50UG") do={
    :error ("ErnestoNet bloqueado: modelo esperado E50UG; detectado " . $model)
}
:local rosVersion [/system resource get version]
:if ([:pick $rosVersion 0 2] != "7.") do={
    :error ("ErnestoNet bloqueado: RouterOS 7.x necessario; detectado " . $rosVersion)
}
:local bootFile "ERNESTONET-BOOTSTRAP.rsc"
:local bootUrl "https://raw.githubusercontent.com/nyellenpivettanielsen-dot/ernestonet/main/routeros/BOOTSTRAP-ONLINE.rsc"

:put "ErnestoNet: recebimento automatico confirmado via SFTP."
:put "Baixando bootstrap oficial com validacao TLS..."
:do {
    /tool fetch url=$bootUrl dst-path=$bootFile check-certificate=yes
} on-error={
    :put "Falha ao baixar bootstrap. Confira internet, data/hora, DNS e certificados confiaveis."
    :error "ErnestoNet: bootstrap nao baixado; nenhuma configuracao foi aplicada."
}
:if ([:len [/file find where name=$bootFile]] = 0) do={
    :error "ErnestoNet: arquivo bootstrap ausente apos fetch."
}
:put "Executando bootstrap: staging + preflight seguro."
/import file-name=$bootFile
:put "ErnestoNet: preflight encerrado. Consulte INSTALL-STATE.txt no USB."
:put "Nenhuma alteracao de WAN/LAN, firewall, Hotspot, Container, certificados ou VPN foi aplicada."
