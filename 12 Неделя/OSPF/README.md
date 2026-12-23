# OSPF

**Занятие 22.** OSPF

---

Задание

1) Поднять три виртуалки
2) Объединить их разными vlan
 - поднять OSPF между машинами на базе Quagga;
 - изобразить ассиметричный роутинг;
 - сделать один из линков "дорогим", но что бы при этом роутинг был симметричным.


---

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

1. Подготовка окружения

Запускаем подготовленные ВМ Vagrant и проверяем доступны ли они

![alt text](image.png)

Так же запускаем Ansible playbook

![alt text](image-1.png)

# Проверяем VLAN, соседства и маршруты

Проверяем командами:

~~~bash
ansible all -b -m ansible.builtin.command -a 'ip -d link show type vlan'
ansible all -b -m ansible.builtin.command -a 'vtysh -c "show ip ospf neighbor"'
ansible all -b -m ansible.builtin.command -a 'vtysh -c "show ip route ospf"'
vagrant ssh router1 -c 'ping -n -I 192.168.10.1 -c 3 -W 2 192.168.20.1'
vagrant ssh router1 -c 'ping -n -I 192.168.10.1 -c 3 -W 2 192.168.30.1'
~~~

~~~bash
vagrant ssh router1 -c 'ip -4 route get 192.168.20.1 from 192.168.10.1'
vagrant ssh router2 -c 'ip -4 route get 192.168.10.1 from 192.168.20.1'
~~~

Часть проверки

![alt text](image-2.png)

![alt text](image-3.png)

![alt text](image-4.png)

![alt text](image-5.png)


# Переключаем профиль (ассиметричный роутинг) 

Переключаем один профиль на ассиметричный роутинг и проверяем оба направления командами:

~~~bash
ansible-playbook site.yml --tags ospf -e ospf_profile=asymmetric

vagrant ssh router1 -c 'ip -4 route get 192.168.20.1 from 192.168.10.1'
vagrant ssh router2 -c 'ip -4 route get 192.168.10.1 from 192.168.20.1'

vagrant ssh router1 -c 'sudo traceroute -n -I -q 1 -w 2 -s 192.168.10.1 192.168.20.1'
vagrant ssh router2 -c 'sudo traceroute -n -I -q 1 -w 2 -s 192.168.20.1 192.168.10.1'
~~~

![alt text](image-6.png)

![alt text](image-8.png)


Так же увидеть оба направления можно с помощью команд ниже (запущенных в разных окнах терминала)

~~~bash
# Терминал 1
vagrant ssh router2 -c 'sudo timeout 25 tcpdump -l -ni vlan120 "icmp and host 192.168.10.1 and host 192.168.20.1"'

# Терминал 2
vagrant ssh router2 -c 'sudo timeout 25 tcpdump -l -ni vlan110 "icmp and host 192.168.10.1 and host 192.168.20.1"'

# Терминал 3
vagrant ssh router1 -c 'ping -n -I 192.168.10.1 -c 4 -W 2 192.168.20.1'
~~~

![alt text](image-9.png)

# Переключаем профиль (симетричный роутинг)

Так же переключаем другой профиль на симетричный роутинг и проверяем командами

~~~bash
ansible-playbook site.yml --tags ospf -e ospf_profile=symmetric

vagrant ssh router1 -c 'sudo vtysh -c "show ip ospf interface vlan110"; ip -4 route get 192.168.20.1 from 192.168.10.1'
vagrant ssh router2 -c 'sudo vtysh -c "show ip ospf interface vlan110"; ip -4 route get 192.168.10.1 from 192.168.20.1'

vagrant ssh router1 -c 'sudo traceroute -n -I -q 1 -w 2 -s 192.168.10.1 192.168.20.1'
vagrant ssh router2 -c 'sudo traceroute -n -I -q 1 -w 2 -s 192.168.20.1 192.168.10.1'
~~~

![alt text](image-10.png)

![alt text](image-11.png)

![alt text](image-12.png)