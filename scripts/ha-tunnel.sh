#!/usr/bin/env bash
set -Eeuo pipefail

DEPENDENCIES=(adb python3)
SCRIPT_NAME=$(basename "$0")
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

HA_HOST="${HA_HOST:-192.168.1.202}"
HA_PORT="${HA_PORT:-80}"
TUNNEL_PORT="${TUNNEL_PORT:-8123}"
CHECK_SECONDS="${CHECK_SECONDS:-10}"
FORWARD_PID=""

usage_text() {
    cat <<EOM

Túnel USB del marc a Home Assistant, per a desenvolupament:
    marc 127.0.0.1:${TUNNEL_PORT} -> adb reverse -> PC -> ${HA_HOST}:${HA_PORT}

Es queda en primer pla i refà l'adb reverse si es perd (reconnexió del cable, adbd penjat).
Ctrl+C ho tanca tot. No desa res al marc.

usage: ${SCRIPT_NAME} [options]

options:
    -h|--help    Mostra aquesta ajuda

environment:
    HA_HOST        Amfitrió o IP de Home Assistant (per defecte 192.168.1.202)
    HA_PORT        Port de Home Assistant (per defecte 80)
    TUNNEL_PORT    Port al marc i al PC (per defecte 8123)
    CHECK_SECONDS  Segons entre comprovacions del túnel (per defecte 10)

dependencies: ${DEPENDENCIES[*]}

examples:
    ${SCRIPT_NAME}
    HA_HOST=192.168.1.50 HA_PORT=8123 ${SCRIPT_NAME}

EOM
}

cleanup() {
    trap - EXIT
    if [ -n "$FORWARD_PID" ]; then
        kill "$FORWARD_PID" 2>/dev/null || true
    fi
    timeout 5 adb reverse --remove "tcp:${TUNNEL_PORT}" >/dev/null 2>&1 || true
}

reverse_is_up() {
    local listing
    listing="$(timeout 10 adb reverse --list 2>/dev/null)" || return 1
    grep -q "tcp:${TUNNEL_PORT} tcp:${TUNNEL_PORT}" <<<"$listing"
}

ensure_reverse() {
    if reverse_is_up; then
        return
    fi
    if ! timeout 10 adb reverse "tcp:${TUNNEL_PORT}" "tcp:${TUNNEL_PORT}" >/dev/null 2>&1; then
        print_warning "$(date +%T) El marc no respon; ho torno a provar d'aquí a ${CHECK_SECONDS} s"
        return
    fi
    print_success "$(date +%T) Túnel obert: marc 127.0.0.1:${TUNNEL_PORT} -> ${HA_HOST}:${HA_PORT}"
}

main() {
    while [ $# -gt 0 ]; do
        case $1 in
        -h | --help)
            usage 0
            ;;
        *)
            print_error "Opció desconeguda '$1'"
            usage
            ;;
        esac
        shift
    done

    exit_on_missing_tools "${DEPENDENCIES[@]}"
    require_device
    check_identity

    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    python3 "${SCRIPT_DIR}/tcp-forward.py" "$TUNNEL_PORT" "$HA_HOST" "$HA_PORT" &
    FORWARD_PID=$!

    while true; do
        # El sleep va en segon pla perquè els senyals s'atenguin de seguida
        sleep 1 &
        wait $!
        if ! kill -0 "$FORWARD_PID" 2>/dev/null; then
            print_error "El reenviador s'ha aturat (port ${TUNNEL_PORT} ocupat?)"
            exit 1
        fi
        ensure_reverse
        sleep "$CHECK_SECONDS" &
        wait $!
    done
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
