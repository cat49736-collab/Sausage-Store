#!/usr/bin/env bash

set -e

########################################
# HELP
########################################
print_help() {
cat << EOF
Использование: $0 [OPTIONS]

OPTIONS:
  --host      Показать информацию о хосте
  --user      Показать информацию о пользователях
  --help      Показать эту справку

Если скрипт запущен без параметров — выводится справка.
EOF
}

########################################
# HOST INFO
########################################
host_info() {
    echo ""
    echo "===== ИНФОРМАЦИЯ О ХОСТЕ ====="
    echo ""

    # CPU
    cores=$(grep -c '^processor' /proc/cpuinfo)
    echo "1.CPU:"
    echo "  Количество ядер: $cores"
    echo ""

    # Memory
    mem_total=$(grep MemTotal /proc/meminfo | awk '{print $2}')
    mem_available=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
    mem_used=$((mem_total - mem_available))
    echo "2.Память (KB):"
    echo "  Всего: $mem_total"
    echo "  Использовано: $mem_used"
    echo ""

    # Disks
    echo "3.Диски:"
    df -h --output=source,size,used,avail,pcent | tail -n +2
    echo ""

    echo "Ошибки дисков (из /proc/diskstats):"
    awk '{print $3 ": read_err=" $4 ", write_err=" $8}' /proc/diskstats
    echo ""

    # Load average
    loadavg=$(cat /proc/loadavg)
    echo "4.Load average (1,5,15 мин): $loadavg"
    echo ""

    # Time
    echo "5.Текущее время: $(date)"
    echo ""

    # Uptime
    uptime_seconds=$(awk '{print int($1)}' /proc/uptime)
    echo "6.Uptime (сек): $uptime_seconds"
    uptime -p
    echo ""

    # Network
    echo "7.Сетевые интерфейсы:"
    ip -o addr show | awk '{print $2, $3, $4}'
    echo ""

    echo "Статистика интерфейсов (/proc/net/dev):"
    awk 'NR>2 {print $1 " RX=" $2 " TX=" $10 " RX_err=" $4 " TX_err=" $12}' /proc/net/dev
    echo ""

    # Ports
    echo "8.Слушающие порты:"
    if [[ $EUID -ne 0 ]]; then
        echo "  (для отображения портов нужны root-права)"
        ss -lntup 2>/dev/null || true
    else
        ss -lntup
    fi

    echo
}

########################################
# USER INFO
########################################
user_info() {
    echo "===== ИНФОРМАЦИЯ О ПОЛЬЗОВАТЕЛЯХ ====="

    echo "Все пользователи в системе:"
    cut -d: -f1 /etc/passwd

    echo
    echo "Root-пользователи (UID=0):"
    awk -F: '$3 == 0 {print $1}' /etc/passwd

    echo
    echo "Залогиненные пользователи:"
    who
    echo
}

########################################
# ARGUMENT PARSING (GNU getopt)
########################################
OPTS=$(getopt -o h --long host,user,help -n "$0" -- "$@")

if [[ $? -ne 0 ]]; then
    print_help
    exit 1
fi

eval set -- "$OPTS"

# Если аргументов нет
if [[ $# -eq 1 ]]; then
    print_help
    exit 0
fi

while true; do
    case "$1" in
        --host)
            host_info
            shift
            ;;
        --user)
            user_info
            shift
            ;;
        --help|-h)
            print_help
            exit 0
            ;;
        --)
            shift
            break
            ;;
        *)
            print_help
            exit 1
            ;;
    esac
done

