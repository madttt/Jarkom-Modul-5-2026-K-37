#!/bin/sh
set -eu

chain=SOAL13_BALTHASAR
if ! iptables -w 5 -S "$chain" >/dev/null 2>&1; then
    iptables -w 5 -N "$chain"
fi

iptables -w 5 -F "$chain"
iptables -w 5 -A "$chain" -s 10.82.4.58/32 -j ACCEPT

for pilot in 10.82.4.66 10.82.4.67 10.82.4.68 10.82.3.130; do
    iptables -w 5 -A "$chain" -s "$pilot/32" -j ACCEPT
done

iptables -w 5 -A "$chain" -p tcp -j REJECT --reject-with tcp-reset

while iptables -w 5 -D INPUT -j "$chain" 2>/dev/null; do
    :
done

set -- -p tcp -m multiport --dports 5000,5001 -j "$chain"
if ! iptables -w 5 -C INPUT "$@" 2>/dev/null; then
    iptables -w 5 -I INPUT 1 "$@"
fi
iptables -w 5 -P INPUT ACCEPT
