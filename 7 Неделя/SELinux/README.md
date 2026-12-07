# SELinux

**Занятие 9.** SELinux

---

Написать скрипт для CRON, который раз в час формирует отчёт и отправляет его на заданную почту.


Отчёт должен содержать:
 - IP-адреса с наибольшим числом запросов (с момента последнего запуска);
 - Запрашиваемые URL с наибольшим числом запросов (с момента последнего запуска);
 - Ошибки веб-сервера/приложения (с момента последнего запуска);
 - HTTP-коды ответов с указанием их количества (с момента последнего запуска).

Скрипт должен предотвращать одновременный запуск нескольких копий, до его завершения.

В письме должен быть прописан обрабатываемый временной диапазон.

---

1) Предварительная настройка стенда. Скрипт и тестирование

Перед выполнением работы на стенд был установлен и запущен Nginx 

![alt text](image.png)

Так же был установлен пакет для работы с email 

```bash
sudo apt install -y bsd-mailx
```

Далее был подготовлен следующий скрипт 

```bash
#!/usr/bin/env bash
set -Eeuo pipefail

MAIL_TO='tehb2078@gmail.com'
ACCESS_LOG='/var/log/nginx/access.log'
ERROR_LOG='/var/log/nginx/error.log'
STATE_DIR='/var/lib/nginx-hourly-report'
STATE_FILE="$STATE_DIR/state"
LOCK_FILE='/run/lock/nginx-hourly-report.lock'
TOP_N=10

umask 077
mkdir -p "$STATE_DIR"
exec 9>"$LOCK_FILE"
if ! flock -n 9; then
    echo 'Previous report is still running; skip.' >&2
    exit 0
fi

TMP_DIR=$(mktemp -d)
cleanup() { rm -rf -- "$TMP_DIR"; }
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
log_info() { printf '%s\n' "$*" >&2; }
file_id() { stat -c '%d:%i' -- "$1"; }
file_size() { stat -c '%s' -- "$1"; }

for path in "$ACCESS_LOG" "$ERROR_LOG"; do
    [[ -f "$path" && -r "$path" ]] || fail "Cannot read $path"
done
command -v mail >/dev/null || fail "Install and configure 'mail' and an SMTP-capable MTA"

ACCESS_ID=$(file_id "$ACCESS_LOG")
ACCESS_SIZE=$(file_size "$ACCESS_LOG")
ERROR_ID=$(file_id "$ERROR_LOG")
ERROR_SIZE=$(file_size "$ERROR_LOG")
NOW=$(date +%s)

if [[ ! -e "$STATE_FILE" ]]; then
    printf '%s %s %s %s %s\n' "$NOW" "$ACCESS_ID" "$ACCESS_SIZE" "$ERROR_ID" "$ERROR_SIZE" > "$TMP_DIR/state"
    mv -f -- "$TMP_DIR/state" "$STATE_FILE"
    log_info 'Initialized baseline. Next cron run will send the first report.'
    exit 0
fi

read -r LAST_TS OLD_ACCESS_ID OLD_ACCESS_SIZE OLD_ERROR_ID OLD_ERROR_SIZE < "$STATE_FILE" || fail 'Invalid state file'
[[ "$LAST_TS" =~ ^[0-9]+$ && "$OLD_ACCESS_SIZE" =~ ^[0-9]+$ && "$OLD_ERROR_SIZE" =~ ^[0-9]+$ ]] || fail 'Invalid state values'

WARNINGS="$TMP_DIR/warnings"
: > "$WARNINGS"

append_bytes() {
    local source=$1 start=$2 limit=$3 destination=$4
    if (( limit > start )); then
        tail -c "+$((start + 1))" -- "$source" | head -c "$((limit - start))" >> "$destination" || {
            local status=$?
            [[ $status -eq 141 ]] || return "$status"
        }
    fi
}

collect_log() {
    local current=$1 old_id=$2 old_size=$3 new_id=$4 new_size=$5 output=$6
    local candidate candidate_id candidate_size found=''
    : > "$output"
    if [[ "$old_id" == "$new_id" ]]; then
        if (( new_size >= old_size )); then
            append_bytes "$current" "$old_size" "$new_size" "$output"
        else
            printf 'Log truncated: %s; earlier unread bytes may be lost.\n' "$current" >> "$WARNINGS"
            append_bytes "$current" 0 "$new_size" "$output"
        fi
        return
    fi

    while IFS= read -r -d '' candidate; do
        [[ "$candidate" == "$current" ]] && continue
        candidate_id=$(file_id "$candidate")
        if [[ "$candidate_id" == "$old_id" ]]; then
            found=$candidate
            break
        fi
    done < <(find "$(dirname "$current")" -maxdepth 1 -type f -name "$(basename "$current")*" -print0)

    if [[ -n "$found" ]]; then
        candidate_size=$(file_size "$found")
        append_bytes "$found" "$old_size" "$candidate_size" "$output"
    else
        printf 'Previous inode not found for %s (rotated/compressed/deleted); some lines may be lost.\n' "$current" >> "$WARNINGS"
    fi
    append_bytes "$current" 0 "$new_size" "$output"
}

collect_log "$ACCESS_LOG" "$OLD_ACCESS_ID" "$OLD_ACCESS_SIZE" "$ACCESS_ID" "$ACCESS_SIZE" "$TMP_DIR/access"
collect_log "$ERROR_LOG" "$OLD_ERROR_ID" "$OLD_ERROR_SIZE" "$ERROR_ID" "$ERROR_SIZE" "$TMP_DIR/error"

awk -F '"' 'NF >= 3 {
    split($1, prefix, " "); split($2, request, " "); split($3, response, " ");
    if (prefix[1] != "") print prefix[1];
}' "$TMP_DIR/access" | sort | uniq -c | sort -rn | awk -v n="$TOP_N" 'NR <= n' > "$TMP_DIR/ips"

awk -F '"' 'NF >= 3 {split($2, req, " "); if (req[2] != "") print req[2]}' "$TMP_DIR/access" \
    | sed -E 's/\?.*$//' \
    | sort | uniq -c | sort -rn | awk -v n="$TOP_N" 'NR <= n' > "$TMP_DIR/urls"

awk -F '"' 'NF >= 3 {split($3, response, " "); if (response[1] ~ /^[0-9][0-9][0-9]$/) print response[1]}' "$TMP_DIR/access" \
    | sort | uniq -c | sort -k2,2n > "$TMP_DIR/statuses"

awk -F '"' 'NF >= 3 {split($3, response, " "); if (response[1] ~ /^5[0-9][0-9]$/) print}' "$TMP_DIR/access" \
    | tail -n 30 > "$TMP_DIR/server_errors"

sed -E 's/[[:space:]]+$//' "$TMP_DIR/error" | tail -n 30 > "$TMP_DIR/error_excerpt"

TOTAL_REQUESTS=$(wc -l < "$TMP_DIR/access")
TOTAL_ERROR_LINES=$(wc -l < "$TMP_DIR/error")
TOTAL_5XX=$(awk -F '"' 'NF >= 3 {split($3, x, " "); if (x[1] ~ /^5[0-9][0-9]$/) n++} END {print n+0}' "$TMP_DIR/access")
FROM=$(date -d "@$LAST_TS" '+%Y-%m-%d %H:%M:%S %Z')
TO=$(date -d "@$NOW" '+%Y-%m-%d %H:%M:%S %Z')

section() {
    printf '\n%s\n' "$1"
    if [[ -s "$2" ]]; then cat -- "$2"; else printf '(none)\n'; fi
}

{
    printf 'Nginx hourly report\nPeriod: %s -> %s\n' "$FROM" "$TO"
    printf 'Requests: %s\n5xx responses: %s\nError-log entries: %s\n' "$TOTAL_REQUESTS" "$TOTAL_5XX" "$TOTAL_ERROR_LINES"
    section 'TOP IP ADDRESSES (count IP)' "$TMP_DIR/ips"
    section 'TOP URLs (count path, query string omitted)' "$TMP_DIR/urls"
    section 'HTTP STATUS CODES (count status)' "$TMP_DIR/statuses"
    section 'LAST 30 HTTP 5xx REQUESTS' "$TMP_DIR/server_errors"
    section 'LAST 30 NGINX ERROR LOG LINES' "$TMP_DIR/error_excerpt"
    section 'ROTATION / TRUNCATION WARNINGS' "$WARNINGS"
} > "$TMP_DIR/report"

mail -s "Nginx report: $FROM -> $TO" "$MAIL_TO" < "$TMP_DIR/report" || fail 'Mail command failed; state unchanged (data will be retried)'

printf '%s %s %s %s %s\n' "$NOW" "$ACCESS_ID" "$ACCESS_SIZE" "$ERROR_ID" "$ERROR_SIZE" > "$TMP_DIR/state"
mv -f -- "$TMP_DIR/state" "$STATE_FILE"
log_info "Report handed to mailer: $MAIL_TO ($FROM -> $TO)"

```

Далее скрипт был размещен по пути:

/home/a 

![alt text](image-1.png)

и запускаем его

![alt text](image-2.png)

Для проверки выполним следующую команду

```bash
for i in {1..10}; do
    curl -s -o /dev/null http://localhost/
done
```

После ее выполнения повторно запускаем скрипт, и в результате его выполнения на введеную почту приходит email сообщение (как в примере ниже):

![alt text](image-3.png)