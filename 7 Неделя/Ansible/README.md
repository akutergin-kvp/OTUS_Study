# Ansible

**Занятие 8.** Ansible

---

Задание

Подготовить стенд на Vagrant как минимум с одним сервером. На этом сервере, используя Ansible необходимо развернуть nginx со следующими условиями:
 - необходимо использовать модуль yum/apt
 - конфигурационный файлы должны быть взяты из шаблона jinja2 с переменными
 - после установки nginx должен быть в режиме enabled в systemd
 - должен быть использован notify для старта nginx после установки
 - сайт должен слушать на нестандартном порту - 8080, для этого использовать переменные в Ansible

---

1) Предварительная настройка стенда. Скрипт и тестирование

Предварительно, перед выполнением задания, была постоена следующая файловую структуру. Весь проект выложен в директорию ansible-nginx

![alt text](image-1.png)

После настройки ФС и подготовки файлов, запускаем ВМ и формируем SSH-конфигурацию

~~~bash
vagrant validate
vagrant up nginx --provider=virtualbox
vagrant ssh-config nginx --host nginx > .vagrant/ssh-config
ssh -F .vagrant/ssh-config nginx 'hostname && python3 --version'
~~~

После запуска ВМ, проверяем корректность запущенных машин (что мы их видим)

~~~bash
ansible-inventory --graph
ansible web -m ansible.builtin.ping
~~~

![alt text](image-2.png)

Запускаем скрипт Ansible

~~~bash
ansible-playbook nginx.yml
~~~

![alt text](image-4.png)

После выполнения Ansible скрипта, выполняем проверку запущенного Nginx через проброс портов

~~~bash
vagrant port nginx
curl -fsS -i http://127.0.0.1:8080/
~~~

![alt text](image-3.png)

Так же проверяем  конфигурацию, systemd и сокета внутри ВМ.

~~~bash
vagrant ssh nginx -c 'sudo nginx -t'
vagrant ssh nginx -c 'systemctl is-enabled nginx'
vagrant ssh nginx -c 'systemctl is-active nginx'
vagrant ssh nginx -c "sudo ss -ltnp 'sport = :8080'"
~~~

![alt text](image-5.png)

После этого повторно запускаем плейбук (проверка что данные не изменились после выполнения работы)

![alt text](image-6.png)