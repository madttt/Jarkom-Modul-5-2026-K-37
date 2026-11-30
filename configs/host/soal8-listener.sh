#!/bin/sh
set -eu

case ${0##*/} in
    pen-pen.sh)
        gw=10.82.3.193
        mode=pen-pen
        ;;
    tokyo3-core.sh)
        gw=10.82.4.105
        mode=tokyo3-core
        ;;
    *)
        printf '%s\n' 'Simpan skrip sebagai pen-pen.sh atau tokyo3-core.sh.' >&2
        exit 1
        ;;
esac

if ! command -v socat >/dev/null; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get -o Acquire::Retries=0 -o Acquire::http::Timeout=15 update
    apt-get -o Acquire::Retries=0 -o Acquire::http::Timeout=15 \
        install -y --no-install-recommends socat
fi

if ! command -v nc.openbsd >/dev/null; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get -o Acquire::Retries=0 -o Acquire::http::Timeout=15 update
    apt-get -o Acquire::Retries=0 -o Acquire::http::Timeout=15 \
        install -y --no-install-recommends netcat-openbsd
fi

ip link set eth0 up
ip route replace default via "$gw" dev eth0

socat_bin=$(command -v socat)

start_banner_listener() {
    port=$1
    banner=$2
    pidfile=/run/soal8-$port.pid
    log=/var/log/soal8-$port.log
    expected=$(printf '%s\n' "$socat_bin" -T1 "TCP-LISTEN:$port,reuseaddr,fork" "SYSTEM:echo $banner")

    if [ -r "$pidfile" ]; then
        read -r pid < "$pidfile" || pid=
        case $pid in
            ''|*[!0-9]*) ;;
            *)
                if [ -r "/proc/$pid/cmdline" ]; then
                    if [ "$(tr '\000' '\n' < "/proc/$pid/cmdline")" = "$expected" ] &&
                        [ -n "$(ss -H -ltn "sport = :$port")" ]; then
                        printf 'Listener TCP %s sudah berjalan.\n' "$port"
                        return 0
                    fi
                    kill "$pid" 2>/dev/null || true
                    sleep 1
                fi
                ;;
        esac
    fi

    if [ -n "$(ss -H -ltn "sport = :$port")" ]; then
        printf 'TCP %s sudah dipakai proses lain.\n' "$port" >&2
        exit 1
    fi

    nohup "$socat_bin" -T1 "TCP-LISTEN:$port,reuseaddr,fork" "SYSTEM:echo $banner" </dev/null >> "$log" 2>&1 &
    pid=$!
    printf '%s\n' "$pid" > "$pidfile"
    sleep 1
    if ! kill -0 "$pid" 2>/dev/null || [ -z "$(ss -H -ltn "sport = :$port")" ]; then
        printf 'Listener TCP %s gagal dibuka. Cek %s.\n' "$port" "$log" >&2
        exit 1
    fi
    printf 'Listener TCP %s aktif (%s). Log %s.\n' "$port" "$banner" "$log"
}

case $mode in
    pen-pen)
        start_banner_listener 80 'Welcome to Pen-Pen'
        ;;
    tokyo3-core)
        start_banner_listener 80 'Welcome to Tokyo3-Core'
        start_banner_listener 8080 'syifa imutz'
        ;;
esac
