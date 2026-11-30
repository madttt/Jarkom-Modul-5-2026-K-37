#!/bin/sh
set -eu

# Jadwal WIB dikonversi ke UTC (-7 jam) karena container memakai waktu UTC.
PILOT_START=${PILOT_START:-01:00:00}
PILOT_STOP=${PILOT_STOP:-08:59:59}
PILOT_DAYS=${PILOT_DAYS:-Mon,Tue,Wed,Thu,Fri}
STAF_START=${STAF_START:-10:00:00}
STAF_STOP=${STAF_STOP:-15:59:59}

chain=SOAL14_PENPEN
if ! iptables -w 5 -S "$chain" >/dev/null 2>&1; then
    iptables -w 5 -N "$chain"
fi
iptables -w 5 -F "$chain"

ensure_input() {
    if ! iptables -w 5 -C INPUT "$@" 2>/dev/null; then
        iptables -w 5 -I INPUT 1 "$@"
    fi
}

for pilot in 10.82.4.66 10.82.4.67 10.82.4.68 10.82.3.130; do
    iptables -w 5 -A "$chain" -s "$pilot/32" -m time --timestart "$PILOT_START" --timestop "$PILOT_STOP" \
        --weekdays "$PILOT_DAYS" -j ACCEPT
    iptables -w 5 -A "$chain" -s "$pilot/32" -j DROP
done

for staf in 10.82.4.74 10.82.4.75; do
    iptables -w 5 -A "$chain" -s "$staf/32" -m time --timestart "$STAF_START" --timestop "$STAF_STOP" -j ACCEPT
    iptables -w 5 -A "$chain" -s "$staf/32" -j DROP
done

for terduga in 10.82.4.50 10.82.4.51 10.82.4.102; do
    iptables -w 5 -A "$chain" -s "$terduga/32" -j DROP
done

iptables -w 5 -A "$chain" -j ACCEPT
ensure_input -p icmp --icmp-type echo-request -j "$chain"
ensure_input -p tcp --dport 80 -j "$chain"
