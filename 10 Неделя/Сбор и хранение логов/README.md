# Сбор и хранение логов

**Занятие 17.** Сбор и хранение логов

---

Задание

1) Поднимаем две машины — web и log.
2) На web поднимаем nginx.
3) Настраиваем центральный лог-сервер на любой системе по выбору:
 - journald;
 - rsyslog;
 - elk.
4) Настраиваем аудит, который будет отслеживать изменения конфигураций nginx.
 - Все критичные логи с web должны собираться и локально и удаленно.
 - Все логи с nginx должны уходить на удаленный сервер (локально только критичные).
 - Логи аудита должны также уходить на удаленную систему.

---

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

1. Подготовка окружения

Для начала работы разворачиваем 2 стенда ВМ 

![alt text](image.png)

После запуска ВМ, запускаем плейбук Ansible

![alt text](image-2.png)

После запуска стенда проверяем стенды

~~~bash
RUN="$(date +%s)"

curl -i "http://192.168.56.10/?run=$RUN"
curl -i "http://192.168.56.10/lab-forbidden/?run=$RUN"

vagrant ssh web -c "logger -p user.crit -t lab_system system-$RUN"
vagrant ssh web -c "sudo logger -u /run/nginx-lab.sock \
  --socket-errors=on -p local7.crit -t nginx_error nginx-critical-$RUN"
vagrant ssh web -c "sudo install -m 0644 /dev/null /etc/nginx/audit-test-$RUN.conf"

vagrant ssh web -c 'sudo nginx -t && sudo auditctl -l'
vagrant ssh web -c 'systemctl is-active rsyslog nginx auditd'
vagrant ssh log -c "sudo ss -ltnp 'sport = :514'"
~~~

![alt text](image-3.png)


И после проверяем логи на стендах

~~~bash
vagrant ssh web -c "sudo grep -F 'system-$RUN' /var/log/log-lab/system-critical.log"
vagrant ssh web -c "sudo grep -F 'nginx-critical-$RUN' /var/log/log-lab/nginx-critical.log"
vagrant ssh web -c "sudo ausearch -k nginx_config -f /etc/nginx/audit-test-$RUN.conf -i"

vagrant ssh web -c "if sudo grep -F '/lab-forbidden/?run=$RUN' \
  /var/log/log-lab/nginx-critical.log; then exit 1; fi"

vagrant ssh log -c "sudo grep -F 'run=$RUN' /var/log/remote/web/nginx_access.log"
vagrant ssh log -c "sudo grep -F '/lab-forbidden/?run=$RUN' /var/log/remote/web/nginx_error.log"
vagrant ssh log -c "sudo grep -F 'nginx-critical-$RUN' /var/log/remote/web/nginx_error.log"
vagrant ssh log -c "sudo grep -F 'system-$RUN' /var/log/remote/web/lab_system.log"
vagrant ssh log -c "sudo grep -F 'audit-test-$RUN.conf' /var/log/remote/web/audisp-syslog.log"
~~~

![alt text](image-5.png)

![alt text](image-4.png)

![alt text](image-6.png)