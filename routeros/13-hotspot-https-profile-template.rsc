# Associa ao Hotspot o certificado público existente do IP Cloud.
# Compatível com os nomes reais Lets encrypt1797172845 / Lets encrypt1797173035.
# Preserva os métodos de login já configurados e acrescenta HTTPS.

:local hsProfile "default"
:local dnsName [/ip cloud get dns-name]
:local pids [/ip hotspot profile find where name=$hsProfile]
:if ([:len $pids] != 1) do={ :error "Esperado exatamente um perfil Hotspot default." }
:if ([:len $dnsName] = 0) do={ :error "IP Cloud dns-name vazio." }
:local certIDs [/certificate find where common-name=$dnsName]
:if ([:len $certIDs] = 0) do={ :error "Certificado público do IP Cloud não encontrado; execute 12 e aguarde ACME valid." }
:local certID [:pick $certIDs ([:len $certIDs] - 1)]
:if ([/certificate get $certID private-key] != true) do={ :error "O certificado selecionado não possui chave privada." }
:local certName [/certificate get $certID name]
:local pid [:pick $pids 0]
/ip hotspot profile set $pid dns-name=$dnsName ssl-certificate=$certName https-redirect=no
:local loginBy [/ip hotspot profile get $pid login-by]
:if ([:find $loginBy "https"] = nil) do={
    :if ([:len $loginBy] = 0) do={
        /ip hotspot profile set $pid login-by=https
    } else={
        /ip hotspot profile set $pid login-by=($loginBy . ",https")
    }
}
:put ("Hotspot HTTPS configurado com " . $certName . " para " . $dnsName)
:put ("Login methods preservados: " . [/ip hotspot profile get $pid login-by])
