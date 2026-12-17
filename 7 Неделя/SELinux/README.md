# SELinux

**Занятие 9.** SELinux

---

Задание 

1) Запустить nginx на нестандартном порту 3-мя разными способами:
 - переключатели setsebool;
 - добавление нестандартного порта в имеющийся тип;
 - формирование и установка модуля SELinux.

2) Обеспечить работоспособность приложения при включенном selinux.
 - развернуть приложенный стенд https://github.com/mbfx/otus-linux-adm/tree/master/selinux_dns_problems;
 - выяснить причину неработоспособности механизма обновления зоны (см. README);
 - предложить решение (или решения) для данной проблемы;
 - выбрать одно из решений для реализации, предварительно обосновав выбор;
 - реализовать выбранное решение и продемонстрировать его работоспособность.

---

1) Предварительная настройка стенда. Скрипт и тестирование

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

Перед выполнение практической работы, был использован образ almalinux/9, который был взят по ссылке

https://github.com/Nickmob/vagrant_selinux.git

![alt text](image.png)

После установки пакета Vagrant запускаем ВМ и заходим в нее командами 

~~~bash
vagrant up selinux --provider=virtualbox
vagrant ssh selinux
~~~

![alt text](image-1.png)

Проверка и демонстрация запущенной ВМ

![alt text](image-2.png)

![alt text](image-3.png)

![alt text](image-4.png)

![alt text](image-5.png)

2) Запустить nginx на нестандартном порту 3-мя разными способами:

* переключатели setsebool

Переключаем значение nis_enabled в on

~~~bash
sudo setsebool -P nis_enabled on
getsebool nis_enabled
getenforce
sudo systemctl restart nginx
~~~

![alt text](image-6.png)

После проверяем 

~~~bash
systemctl is-active nginx
sudo ss -ltnp 'sport = :4881'
curl -i http://127.0.0.1:4881/
~~~

![alt text](image-7.png)

После возвращаем значение назад и проверяем это

![alt text](image-8.png)


* добавление нестандартного порта в имеющийся тип

Добавляем порт 4881 в http_port_t и после проверяем следующими командами

~~~bash
getsebool nis_enabled
sudo semanage port -l | awk '$1 == "http_port_t" && $2 == "tcp"'
sudo semanage port -a -t http_port_t -p tcp 4881
sudo semanage port -l -C
getenforce
sudo systemctl restart nginx
systemctl is-active nginx
sudo ss -ltnp 'sport = :4881'
curl -i http://127.0.0.1:4881/
~~~

![alt text](image-9.png)

После возвращаем значение назад и проверяем это

![alt text](image-10.png)


* формирование и установка модуля SELinux

Для выполнения задачи выполним команды

~~~bash
sudo audit2allow -M local_nginx_4881 -i nginx-4881.avc
cat local_nginx_4881.te
~~~

~~~bash
sudo semodule -i local_nginx_4881.pp
sudo semodule -l | awk '$1 == "local_nginx_4881"'
getenforce
sudo systemctl restart nginx
systemctl is-active nginx
sudo ss -ltnp 'sport = :4881'
curl -i http://127.0.0.1:4881/
~~~

![alt text](image-11.png)

И после проверяем

![alt text](image-12.png)


3) Обеспечить работоспособность приложения при включенном selinux.

Для выполнения данной работы был загружен Git репозиторий

https://github.com/mbfx/otus-linux-adm/tree/master/selinux_dns_problems

После запускаем ВМ и подключаемся командой 

~~~bash
vagrant ssh ns01
~~~

После проверяем загруженную ВМ

![alt text](image-13.png)

На client проверяем, что авторитативный DNS отвечает на запрос SOA

~~~bash
dig @192.168.50.10 ddns.lab. SOA +norecurse +noall +comments +answer
dig @192.168.50.10 www.ddns.lab. A +norecurse +noall +comments +answer

sudo nsupdate -k /etc/named.zonetransfer.key <<'EOF'
server 192.168.50.10
zone ddns.lab.
update add www.ddns.lab. 60 A 192.168.50.15
send
EOF
~~~

![alt text](image-15.png)

Результат проверки журнала BIND и аудит SELinux на ns01

![alt text](image-17.png)

![alt text](image-16.png)

Для решения задачи было решено все в /etc/named/dynamic. В данном случае при он сохраняет пути и представления BIND со стенда, ограничивает изменение одним поддеревом и задаёт метку, которую впоследствии восстановит restorecon. Назначает named_zone_t. named_cache_t уже предназначен для данных, которые BIND должен изменять.

Выполняем команды

 ~~~bash
sudo semanage fcontext -l -C
sudo semanage fcontext -a -t named_cache_t '/etc/named/dynamic(/.*)?'
sudo restorecon -Rv /etc/named/dynamic
sudo semanage fcontext -l -C | grep -F '/etc/named/dynamic'
sudo matchpathcon -V /etc/named/dynamic
sudo ls -ldZ /etc/named /etc/named/dynamic
sudo ls -lZ /etc/named/dynamic
getenforce
~~~

![alt text](image-18.png)

![alt text](image-19.png)

После настройки, проверяем на client настройку 

![alt text](image-20.png)

![alt text](image-21.png)