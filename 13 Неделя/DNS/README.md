# DNS

**Занятие 24.** DNS

---

Задание:

взять стенд https://github.com/erlong15/vagrant-bind
добавить еще один сервер client2
завести в зоне dns.lab

имена
 - web1 - смотрит на клиент1
 - web2 смотрит на клиент2

завести еще одну зону newdns.lab
завести в ней запись
www - смотрит на обоих клиентов

настроить split-dns
 - клиент1 - видит обе зоны, но в зоне dns.lab только web1
 - клиент2 видит только dns.lab

настроить все без выключения selinux*

---

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

1. Подготовка окружения

Запускаем подготовленные ВМ Vagrant и проверяем доступны ли они

![alt text](image.png)

После проливки Ansible плейбука 

![alt text](image-1.png)

После проверяем SELinux, конфигурацию обоих bind и передачу зон:

~~~bash
ansible all -m ansible.builtin.command -a getenforce
ansible dns_servers -b -m ansible.builtin.command -a 'named-checkconf -z /etc/named.conf'
vagrant ssh ns01 -c 'sudo ls -Z /etc/named.conf /var/named/dns.lab.* /var/named/newdns.lab.*'
vagrant ssh ns02 -c 'sudo ls -lZ /var/named/slaves; sudo journalctl -u named -n 40 --no-pager'
~~~

![alt text](image-2.png)

Так же проверяем на основном файлы зон:

~~~bash
vagrant ssh ns02 -c 'sudo rndc zonestatus dns.lab IN client1'
vagrant ssh ns02 -c 'sudo rndc zonestatus dns.lab IN client2'
vagrant ssh ns02 -c 'sudo rndc zonestatus newdns.lab IN client1'
~~~

![alt text](image-3.png)

После проверяем матрицу запросов 

~~~bash
for vm in client client2; do
  for dns in 192.168.50.10 192.168.50.11; do
    printf '\n== %s -> %s ==\n' "$vm" "$dns"
    vagrant ssh "$vm" -c "
      dig @$dns web1.dns.lab. A +norecurse +noall +comments +answer
      dig @$dns web2.dns.lab. A +norecurse +noall +comments +answer
      dig @$dns www.newdns.lab. A +norecurse +noall +comments +answer
      dig @$dns newdns.lab. SOA +norecurse +noall +comments +answer
    "
  done
done
~~~

~~~bash
vagrant ssh client -c 'dig @192.168.50.10 www.newdns.lab. A +tcp +short'
~~~

Так же проверяем системный резолвер

~~~bash
vagrant ssh client -c 'getent ahostsv4 web1.dns.lab; getent ahostsv4 www.newdns.lab'
vagrant ssh client2 -c 'getent ahostsv4 web1.dns.lab; getent ahostsv4 web2.dns.lab'
~~~

![alt text](image-4.png)