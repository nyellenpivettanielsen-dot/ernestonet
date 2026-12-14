# ErnestoNet — 10 minutos de janela temporária para pagamento por aparelho.
# RouterOS registra o uso do trial por MAC e permite reutilizar somente após trial-uptime reset.
# 3650d equivale a aproximadamente 10 anos: na prática, uma única janela temporária para pagamento por MAC.
# Ajuste o nome do Server Profile abaixo ao perfil real do seu Hotspot.

:local serverProfile "default"
:local trialProfile "ernestonet-trial-10m"
:local serverID [/ip hotspot profile find where name=$serverProfile]
:if ([:len $serverID] = 0) do={
    :error ("Server Profile nao encontrado: " . $serverProfile)
}

:local trialIDs [/ip hotspot user profile find where name=$trialProfile]
:if ([:len $trialIDs] = 0) do={
    /ip hotspot user profile add name=$trialProfile shared-users=1 session-timeout=10m add-mac-cookie=no comment="ErnestoNet - janela de pagamento 10 minutos"
} else={
    :local trialID [:pick $trialIDs 0]
    :if ([/ip hotspot user profile get $trialID session-timeout] != 10m || [/ip hotspot user profile get $trialID shared-users] != 1) do={
        :error "O perfil do trial ja existe com parametros diferentes; revise-o antes de alterar."
    }
}

:local loginMethods [/ip hotspot profile get $serverID login-by]
:if ([:typeof [:find $loginMethods "trial"]] = "nil") do={
    :if ($loginMethods = "") do={
        :set loginMethods "trial"
    } else={
        :set loginMethods ($loginMethods . ",trial")
    }
}
/ip hotspot profile set $serverID login-by=$loginMethods trial-uptime=10m/3650d trial-user-profile=$trialProfile

:put "Janela de pagamento ErnestoNet configurada: 10 minutos por MAC, reset em 3650 dias."
:put "Metodos de login existentes foram preservados; o RouterOS controla o trial por MAC."
