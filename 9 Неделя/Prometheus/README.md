# Prometheus

**Занятие 15.** Prometheus

---

Задание

Настроить дашборд с 4-мя графиками

 - память;
 - процессор;
 - диск;
 - сеть.
Настроить на одной из систем:

zabbix (использовать screen (комплексный экран);
prometheus - grafana.

---

1. Подготовка окружения

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

Предварительно перед началом работы составим следующую ФС проекта

![alt text](image.png)

После устанавливаем образы Prometheus и grafana, после чего запускаем

~~~bash
sudo docker compose config --quiet
sudo docker compose pull
sudo docker compose run --rm --no-deps --entrypoint /bin/promtool \
  prometheus check config /etc/prometheus/prometheus.yml
sudo docker compose up -d
sudo docker compose ps
~~~

![alt text](image-2.png)

После запуска образов, проверяем работу контейнеров командами 

~~~bash
curl -fsS http://127.0.0.1:9100/metrics |
  awk '/^node_(memory_MemAvailable_bytes|cpu_seconds_total|filesystem_avail_bytes|network_receive_bytes_total)([{ ]|$)/ {
    split($1, fields, /[{]/)
    if (!seen[fields[1]]++) print
  }'

curl -fsS http://127.0.0.1:9090/-/ready

curl -fsS -G http://127.0.0.1:9090/api/v1/query \
  --data-urlencode 'query=up{job="linux"}' | python3 -m json.tool

curl -fsS http://127.0.0.1:3000/api/health
~~~

![alt text](image-3.png)

После запуска заходим в браузер и в сети localhost делаем проверку

![alt text](image-4.png)

После подключаемся по адресу:

http://127.0.0.1:3000/login

И вводим логин пароль

![alt text](image-5.png)

Итоговый интерфейс 

![alt text](image-7.png)
