# Резервное копирование

**Занятие 18.** Резервное копирование

---

Задание:
Настроить удаленный бекап каталога /etc c сервера client при помощи borgbackup. Резервные копии должны соответствовать следующим критериям:

 - директория для резервных копий /var/backup. Это должна быть отдельная точка монтирования. В данном случае для демонстрации размер не принципиален, достаточно будет и 2GB;
 - репозиторий дле резервных копий должен быть зашифрован ключом или паролем - на ваше усмотрение;
 - имя бекапа должно содержать информацию о времени снятия бекапа;
 - глубина бекапа должна быть год, хранить можно по последней копии на конец месяца, кроме последних трех.
 - Последние три месяца должны содержать копии на каждый день. Т.е. должна быть правильно настроена политика удаления старых бэкапов;
 - резервная копия снимается каждые 5 минут. Такой частый запуск в целях демонстрации;
 - написан скрипт для снятия резервных копий. Скрипт запускается из соответствующей Cron джобы, либо systemd timer-а - на ваше усмотрение;
 - настроено логирование процесса бекапа. Для упрощения можно весь вывод перенаправлять в logger с соответствующим тегом. Если настроите не в syslog, то обязательна ротация логов.

---

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

1. Подготовка окружения

Запускаем подготовленные ВМ Vagrant и проверяем доступны ли они

![alt text](image.png)

Результат проливки Ansible плейбука 

![alt text](image-1.png)

После проверяем точки монтирования, шифрование, время обеих ВМ и ближайший запуск командами 

~~~bash
vagrant ssh backup_server -c 'findmnt --mountpoint /var/backup; df -h /var/backup; lsblk -f'
vagrant ssh client -c 'sudo borg-lab info'
ansible all -m ansible.builtin.command -a 'date -u'
vagrant ssh client -c 'systemctl list-timers --all borg-etc.timer'
vagrant ssh client -c 'systemd-analyze calendar "*-*-* *:00/5:00 UTC"'
~~~

![alt text](image-2.png)

![alt text](image-3.png)

![alt text](image-4.png)

Дале оставляем стенд на 30 минутв ожидание и по завершению проверяем журналы резервного копирования

~~~bash
sleep 1800

vagrant ssh client -c 'sudo journalctl -u borg-etc.service --since "30 min ago" --no-pager'
vagrant ssh client -c 'sudo borg-lab list --short'
vagrant ssh client -c 'sudo /usr/local/sbin/borg-etc-retention.py'
~~~

![alt text](image-5.png)

Так же список резервных копий:

![alt text](image-8.png)

Далее останавливаем таймер заданий

Выполняем команды 

~~~bash
sudo -i
systemctl stop borg-etc.timer
while true; do
  case "$(systemctl show borg-etc.service -p ActiveState --value)" in
    activating|active|deactivating|reloading) sleep 2 ;;
    inactive|failed) break ;;
    *) echo "Unexpected service state" >&2; break ;;
  esac
done
systemctl is-active borg-etc.timer borg-etc.service
systemctl show borg-etc.service -p ActiveState -p Result
~~~

![alt text](image-9.png)

![alt text](image-10.png)

По итогу команд таймер переходит в inactive после извлекаем архтв и смотрим на его содержимое командой:

~~~bash
borg-lab info "::$ARCHIVE" &&
  (cd "$STAGE" && borg-lab extract --list "::$ARCHIVE") &&
  test -s "$STAGE/etc/passwd" &&
  test -s "$STAGE/etc/fstab" &&
  grep -Fx BORG_BACKUP_OK "$STAGE/etc/borg-lab-marker"
~~~

Где ARCHIVE это имя архива бэкапа 'etc-YYYY-MM-DDTHH-MM-SSZ'

Далее запускаем полноценное восстановление каталога /etc командой 

~~~bash
(
  set -euo pipefail
  test "$(hostname -s)" = client
  test -s "$STAGE/etc/passwd"
  test -s "$STAGE/etc/fstab"
  grep -Fx BORG_BACKUP_OK "$STAGE/etc/borg-lab-marker"

  mount_targets=$(findmnt -rn -o TARGET)
  if grep -Eq '^/etc(/|$)' <<<"$mount_targets"; then
    echo '/etc or a subdirectory is a mount point' >&2
    exit 1
  fi
  test "$(stat -c %d /etc)" = "$(stat -c %d "$STAGE/etc")"

  OLD="/etc.before-borg-$(date -u +%Y%m%dT%H%M%SZ)"
  test ! -e "$OLD"
  trap 'if [[ ! -e /etc && -d "$OLD" ]]; then mv -T -- "$OLD" /etc; fi' EXIT

  printf '%s\n' CHANGED_AFTER_BACKUP > /etc/borg-lab-marker
  mv -T -- /etc "$OLD"
  mv -T -- "$STAGE/etc" /etc

  grep -Fx BORG_BACKUP_OK /etc/borg-lab-marker
  grep -Fx CHANGED_AFTER_BACKUP "$OLD/borg-lab-marker"
  printf 'Previous /etc saved at %s\n' "$OLD"
)
~~~

Результат выполнения команды

![alt text](image-11.png)