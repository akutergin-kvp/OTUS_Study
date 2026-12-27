# VPN

**Занятие 23.** VPN

---

Задание:

 - Настроить VPN между двумя ВМ в tun/tap режимах, замерить скорость в туннелях, сделать вывод об отличающихся показателях

 - Поднять RAS на базе OpenVPN с клиентскими сертификатами, подключиться с локальной машины на ВМ

---

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

1. Предварительно перед началом работы создаем комплект ключей. Ключи и профиль RAS защищены правами доступа. После проверяем их 

~~~bash
openssl verify -purpose sslserver -CAfile .vpn-pki/ca.crt .vpn-pki/vpn-lab-server.crt
openssl verify -purpose sslclient -CAfile .vpn-pki/ca.crt .vpn-pki/vpn-bench.crt .vpn-pki/vpn-ras.crt
openssl verify -purpose sslserver -verify_ip 192.168.56.10 \
  -CAfile .vpn-pki/ca.crt .vpn-pki/ocserv-lab.crt
~~~

![alt text](image.png)

Так же прикрепляю скрин с директорией ключей

![alt text](image-8.png)


2. Подготовка окружения

Предварительно разворачивем 2 ВМ:

![alt text](image-1.png)

После выполняем Ansible плейбук 

![alt text](image-2.png)

После проверяем доступы


~~~bash
vagrant ssh server -c 'ip -br -4 addr show; sudo ss -lunp | grep -E ":(1194|1195|1207)[[:space:]]"'
vagrant ssh client -c 'ip -br -4 addr show; ip -4 route get 10.77.10.1; ip -4 route get 10.77.20.1'
vagrant ssh client -c 'ping -c 3 -W 2 10.77.10.1 && ping -c 3 -W 2 10.77.20.1'
~~~

![alt text](image-3.png)

Так же проверяем что адрес 10.77.10.1 идет через tun-bench, а 10.77.20.1 — через tap-bench

~~~bash
vagrant ssh client -c 'sudo journalctl -u openvpn-client@bench-tun -u openvpn-client@bench-tap -n 40 --no-pager'
~~~

![alt text](image-4.png)

В основном терминале запускаем iperf3, и оставляем его работать

~~~bash
vagrant ssh server -c 'iperf3 -s'
~~~

После запускаем скрипт measure.sh для открытия VPN сессии, через второй терминал (скрипт так же сохраняет результаты работы в директорию /result в формате json)
 
![alt text](image-5.png)

Так же прикрепляю лог работы стенда VPN

![alt text](image-6.png)

Скрин директории result

![alt text](image-7.png)