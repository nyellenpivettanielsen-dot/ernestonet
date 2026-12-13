# ErnestoNet — janela temporaria de 10 minutos para pagamento por aparelho.
# RouterOS registra o uso do trial por MAC; trial-uptime limita a reutilizacao.
# 3650d equivale a aproximadamente dez anos (uma janela por aparelho na pratica).

:local serverProfile "default"
:local trialProfile "ernestonet-trial-10m"
:local serverIDs [/ip hotspot profile find where name=$serverProfile]
:if ([:len $serverIDs] != 1) do={ :error "Esperado exatamente um Server Profile default." }
:local serverID [:pick $serverIDs 0]
:if ([:len [/ip hotspot find where profile=$serverProfile and disabled=no]] = 0) do={
    :error "Crie e habilite o servidor Hotspot antes de ativar o trial."
}

:if ([:len [/ip hotspot user profile find where name=$trialProfile]] = 0) do={
    /ip hotspot user profile add name=$trialProfile shared-users=1 session-timeout=10m add-mac-cookie=no comment="ErnestoNet - janela de pagamento 10 minutos"
} else={
    /ip hotspot user profile set [/ip hotspot user profile find where name=$trialProfile] shared-users=1 session-timeout=10m rate-limit="" add-mac-cookie=no comment="ErnestoNet - janela de pagamento 10 minutos"
}

# Preserva os metodos de login ja configurados (CHAP/HTTPS/cookie) e acrescenta trial.
:local loginBy [/ip hotspot profile get $serverID login-by]
:if ([:find $loginBy "trial"] = nil) do={
    :if ([:len $loginBy] = 0) do={
        /ip hotspot profile set $serverID login-by=trial
    } else={
        /ip hotspot profile set $serverID login-by=($loginBy . ",trial")
    }
}
/ip hotspot profile set $serverID trial-uptime=10m/3650d trial-user-profile=$trialProfile

:put "Janela temporaria configurada: 10 minutos por MAC, reset em 3650 dias."
:put "Metodos de login existentes foram preservados; trial foi acrescentado."
