# Управление процессами

**Занятие 8.** Управление процессами

---

**Задача:**

- Создать Bash-скрипт, который получает информацию о процессах через файловую систему `/proc`.
- Реализовать вывод полей `PID`, `PPID`, состояние процесса и имя или команду запуска.
- Проверить работу скрипта на запущенной Linux-системе.
- Зафиксировать пример результата выполнения.

**Ожидаемый результат:** рабочий скрипт, выводящий список процессов по данным из `/proc`.

---

1) Подготовка стенда

Для начала проверим что ФС `/proc` доступна:

```bash
mount | grep ' on /proc '
ls /proc | head -n 30
```

Числовые каталоги соответствуют идентификаторам процессов (`PID`). В каждом из них находятся файлы со сведениями о соответствующем процессе.

![alt text](image.png)


2) Bash-скрипт

Далее был подготовлен скрипт `proc_ps.sh`, который перебирает числовые каталоги в `/proc`, считывает необходимые поля и выводит список процессов в виде таблицы.

```bash
#!/usr/bin/env bash

set -u

printf '%-8s %-8s %-6s %s\n' 'PID' 'PPID' 'STATE' 'COMMAND'

for proc_dir in /proc/[0-9]*; do
    [[ -r "$proc_dir/status" ]] || continue

    pid=${proc_dir##*/}
    ppid=''
    state=''
    name=''

    while IFS= read -r line; do
        case "$line" in
            Name:*)  name=${line#Name:};  name=${name#[$' \t']};;
            State:*) state=${line#State:}; state=${state#[$' \t']}; state=${state:0:1} ;;
            PPid:*)  ppid=${line#PPid:};  ppid=${ppid#[$' \t']} ;;
        esac
    done < "$proc_dir/status" 2>/dev/null

    [[ "$ppid" =~ ^[0-9]+$ && -n "$state" && -n "$name" ]] || continue

    command=''
    if [[ -r "$proc_dir/cmdline" ]]; then
        command=$(tr '\0\n\t' '   ' < "$proc_dir/cmdline" 2>/dev/null) || command=''
    fi
    command=${command% }
    [[ -n "$command" ]] || command="[$name]"

    printf '%s\t%s\t%s\t%s\n' "$pid" "$ppid" "$state" "$command"
done | sort -t $'\t' -k1,1n | awk -F '\t' '{
    printf "%-8s %-8s %-6s %s\n", $1, $2, $3, $4
}'
```

3) Запуск скрипта

Скрипт размещаем в каталоге пользователя и выдаем права на выполнение

```bash
chmod +x proc_ps.sh
```

После чего выполняем скрипт 

```bash
./proc_ps.sh
```

![alt text](image-1.png)

4) Проверка результатов

Следующей командой выводим информацию о текущих процессах

```bash
ps -e -o pid,ppid,state,args
```

![alt text](image-2.png)

