# ErnestoNet — Walled Garden mínimo para portal e checkout hospedado.
# A API local :8443 é liberada separadamente por routeros/25-existing-network-api-forwarding.rsc.
# Não libera navegação geral nem acesso a bancos.

:local domains {"mercadopago.com.br";"*.mercadopago.com.br";"mercadopago.com";"*.mercadopago.com";"mpago.la";"*.mpago.la";"infinitepay.io";"*.infinitepay.io"}
:foreach domain in=$domains do={
    :if ([:len [/ip hotspot walled-garden find where dst-host=$domain]] = 0) do={
        /ip hotspot walled-garden add action=accept dst-host=$domain comment=("ErnestoNet checkout: " . $domain)
    }
}
:put "Walled Garden de checkout configurado: Mercado Pago e InfinitePay."
:put "Apenas domínios de checkout; API local :8443 é liberada pelo template 25."
