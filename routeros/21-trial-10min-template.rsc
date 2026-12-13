# ErnestoNet — perfil da janela temporaria de 10 minutos para pagamento.
# RouterOS 7.20.x. Este script NAO altera o Server Profile do HotSpot.
# A ativacao do metodo trial e feita separadamente, preservando os metodos
# de login ja existentes no equipamento.
#
# Antes de usar:
# 1) Confirme o nome do Server Profile em /ip hotspot profile print detail.
# 2) Faca backup: /export file=before-ernestonet-trial
# 3) Execute este script. Ele cria/valida somente o User Profile do trial.
# 4) No Server Profile, configure # RouterOS 7.20.x: parametro combinado trial-uptime=limite/reset.
#    trial-uptime=10m/3650d,
#    trial-uptime-reset=3650d e trial-user-profile=ernestonet-trial-10m.
# 5) Inclua "trial" no login-by SEM remover os metodos que ja estao ativos.
#
# O RouterOS disponibiliza o trial por MAC e cria usuario dinamico T-<MAC>.
# O reset de 3650d impede, na pratica, um segundo trial durante o ciclo comercial.
# Isto NAO e um mecanismo de cobranca nem confirma pagamento.

:local trialProfile "ernestonet-trial-10m"
:local profileID [/ip hotspot user profile find where name=$trialProfile]

:if ([:len $profileID] = 0) do={
    /ip hotspot user profile add name=$trialProfile shared-users=1 session-timeout=10m add-mac-cookie=no comment="ErnestoNet - janela de pagamento 10 minutos"
    :put ("Perfil " . $trialProfile . " criado.")
} else={
    :local currentTimeout [/ip hotspot user profile get $profileID session-timeout]
    :local currentShared [/ip hotspot user profile get $profileID shared-users]
    :if (($currentTimeout != 10m) || ($currentShared != 1)) do={
        :error ("Perfil existente " . $trialProfile . " tem parametros diferentes; revise manualmente. Nenhuma alteracao feita.")
    }
    :put ("Perfil " . $trialProfile . " ja existe e foi validado; nenhuma alteracao feita.")
}

:put "PASSO MANUAL OBRIGATORIO — preserve os metodos login-by atuais e acrescente trial."
:put "Configure no Server Profile: trial-uptime=10m/3650d trial-user-profile=ernestonet-trial-10m."
:put "Consulte /ip hotspot profile print detail antes de alterar."
:put "Ate concluir o passo manual, o link de trial nao estara habilitado."
