# ErnestoNet — trial de 10 minutos por MAC para abrir portal e concluir pagamento.
# RouterOS trial-uptime usa o formato uptime/reset, por exemplo 10m/3650d.
# Preserva métodos de login existentes e acrescenta trial.

:local serverProfile "default"
:local trialProfile "ernestonet-trial-10m"
:local serverIDs [/ip hotspot profile find where name=$serverProfile]
:if ([:len $serverIDs] != 1) do={ :error "Esperado exatamente um Server Profile default." }
:local serverID [:pick $serverIDs 0]
:if ([:len [/ip hotspot find where profile=$serverProfile and disabled=no]] = 0) do={
    :error "Crie e habilite o servidor Hotspot antes de ativar o trial."
}
:if ([:len [/ip hotspot user profile find where name=$trialProfile]] = 0) do={
    /ip hotspot user profile add name=$trialProfile shared-users=1 session-timeout=10m add-mac-cookie=no comment="ErnestoNet - trial pagamento 10m"
} else={
    /ip hotspot user profile set [/ip hotspot user profile find where name=$trialProfile] shared-users=1 session-timeout=10m rate-limit="" add-mac-cookie=no comment="ErnestoNet - trial pagamento 10m"
}
:local loginBy [/ip hotspot profile get $serverID login-by]
:if ([:find $loginBy "trial"] = nil) do={
    :if ([:len $loginBy] = 0) do={
        /ip hotspot profile set $serverID login-by=trial
    } else={
        /ip hotspot profile set $serverID login-by=($loginBy . ",trial")
    }
}
/ip hotspot profile set $serverID trial-uptime=10m/3650d trial-user-profile=$trialProfile
:put "Trial configurado: 10 minutos por MAC; intervalo de reset de 3650 dias."
:put "Métodos de login anteriores preservados. Não é plano gratuito."
