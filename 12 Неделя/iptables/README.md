# iptables

**Занятие 21.** iptables

---

Задание

1) реализовать knocking port
 - centralRouter может попасть на ssh inetrRouter через knock скрипт пример в материалах.
2) добавить inetRouter2, который виден(маршрутизируется (host-only тип сети для виртуалки)) с хоста или форвардится порт через локалхост.
3) запустить nginx на centralServer.
4) пробросить 80й порт на inetRouter2 8080.
5) дефолт в инет оставить через inetRouter.


---

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

1. Подготовка окружения

Запускаем подготовленные ВМ Vagrant и проверяем доступны ли они

![alt text](image.png)

Так же запускаем Ansible playbook

![alt text](image-1.png)

# Проверка Port Knocking

Проверяем скриптом, что через centralRouter, доступ по SSH закрыт. Так же через время повторно проверяем подключение

![alt text](image-2.png)

# Проверка Nginx

С хост машины, проверяем, что правило DNAT применяется к пакетам входящим в edge0

~~~bash
ip -4 route get 192.168.56.20
curl -fsS -i 'http://192.168.56.20:8080/?test=masquerade'
vagrant ssh inetRouter2 -c 'sudo iptables -t nat -vnL PREROUTING; sudo iptables -t nat -vnL POSTROUTING'
vagrant ssh centralServer -c 'sudo grep -F "test=masquerade" /var/log/nginx/access.log'
~~~

![alt text](image-3.png)

# Проверить выход в интернет

Выполняем следующие команды на хост машине:

~~~bash
ansible all -m ansible.builtin.command -a 'ip -4 route show default'
ansible all -m ansible.builtin.command -a 'curl -4fsS -o /dev/null -w %{http_code} --max-time 10 https://example.com/'
vagrant ssh centralServer -c 'sudo traceroute -n -I -m 5 -q 1 -w 2 1.1.1.1'
vagrant ssh inetRouter -c 'sudo iptables -t nat -vnL POSTROUTING'
~~~

![alt text](image-4.png)
