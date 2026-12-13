# Walled Garden do ErnestoNet.
# Mercado Pago e consultado server-side; api.mercadopago.com nao precisa ser liberado aos clientes.
# A API local em 192.168.88.1:8443 e liberada pelo template 08.
# O checkout hospedado InfinitePay precisa continuar acessivel apos a janela de 10 minutos.
# Libere somente os dominios oficiais de checkout necessarios, sem navegação geral.

:if ([:len [/ip hotspot walled-garden find where dst-host="*.infinitepay.io"]] = 0) do={
    /ip hotspot walled-garden add action=accept dst-host="*.infinitepay.io" comment="ErnestoNet: InfinitePay hosted checkout"
}
:if ([:len [/ip hotspot walled-garden find where dst-host="infinitepay.io"]] = 0) do={
    /ip hotspot walled-garden add action=accept dst-host="infinitepay.io" comment="ErnestoNet: InfinitePay checkout root domain"
}

:put "Walled Garden libera somente checkout hospedado InfinitePay."
:put "Mercado Pago permanece server-side; nao abra api.mercadopago.com aos clientes."
:put "A API local :8443 e liberada no template 08. Nao libere dominios genericos."
