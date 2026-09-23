# Инициализация системы. Systemd

**Занадние 7.** Инициализация системы. Systemd

---

Задание. 

 - Написать service, который будет раз в 30 секунд мониторить лог на предмет наличия ключевого слова (файл лога и ключевое слово должны задаваться в /etc/default).
 - Установить spawn-fcgi и создать unit-файл (spawn-fcgi.sevice) с помощью переделки init-скрипта (https://gist.github.com/cea2k/1318020).
 - Доработать unit-файл Nginx (nginx.service) для запуска нескольких инстансов сервера с разными конфигурационными файлами одновременно.

---

Задание 1. Написать service, который будет раз в 30 секунд мониторить лог на предмет наличия ключевого слова (файл лога и ключевое слово должны задаваться в /etc/default).

Для выполнения этого задания, была подготовлена виртуальная машина с дистрибутивом Linux - Ubuntu 24.04

Для начала создадим конфиг файл в директории /etc/default

![alt text](image-4.png)

Далее создадим скрипт /opt/watchlog.sh, так же добавляем права на запуск файла

![alt text](image-6.png)

После этого создаем юнит для сервиса и юнит для таймера

![alt text](image-9.png)

После чего запускаем wathlog.timer

![alt text](image-10.png)

И в логе syslog

![alt text](image-11.png)

Задание 2. Установить spawn-fcgi и создать unit-файл (spawn-fcgi.sevice) с помощью переделки init-скрипта (https://gist.github.com/cea2k/1318020).

Для начала установим на стенд spawn-fcgi, командой 

```bash
apt install spawn-fcgi php php-cgi php-cli apache2 libapache2-mod-fcgid -y
```

Создаем файл fcgi.conf

![alt text](image-12.png)

После этого создаем spawn-fcgi.service

![alt text](image-13.png)

И запускаем spawn-fcgi

![alt text](image-14.png)

Задание 3. Доработать unit-файл Nginx (nginx.service) для запуска нескольких инстансов сервера с разными конфигурационными файлами одновременно.

Устанавливаем Nginx командой 

```bash
apt install nginx -y
```

После чего пишем сервив для запуска

![alt text](image-15.png)

Копируем от основного конфиг файла, два конфига для двух серверов Nginx и редактируем их

![alt text](image-16.png)

После чего запускаем серверы и проверяем работу через systemctl status

![alt text](image-17.png)

Так же проверяем работу двух Nginx с помощью следующих команд:

```bash
ss -tnulp | grep nginx

ps afx | grep nginx
```

![alt text](image-18.png)

