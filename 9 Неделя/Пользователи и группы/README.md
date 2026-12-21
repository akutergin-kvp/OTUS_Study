# Пользователи и группы. Ограничение входа через PAM

**Занятие 16.** Пользователи и группы. Ограничение входа через PAM

---

Задание:

Ограничить доступ к системе для всех пользователей, кроме группы администраторов, в выходные дни (суббота и воскресенье), за исключением праздничных дней.

Доп задание:

Предоставить определённому пользователю доступ к Docker и право перезапускать Docker-сервис.

---

1. Подготовка окружения

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

Предварительно перед началом работы составим следующую ФС проекта

![alt text](image.png)

После создания и выдачи прав на файлы, запускаем плейбук Ansible, так же проверяем созданных на стенде пользователей

~~~bash
ansible-playbook site.yml
vagrant ssh pam -c 'getent group pam_admins; id otus; id otusadm'
~~~

![alt text](image-1.png)

После проверяем настройку прав, в выходные дни у обычного пользователя происходит Connection close, у админа такие право на подключение сохраняется в любой день

Команды для проверки 

~~~bash
set_pam_date 2026-02-14
try_pam_ssh otus
try_pam_ssh otusadm

set_pam_date 2026-02-15
try_pam_ssh otus
try_pam_ssh otusadm
~~~

![alt text](image-3.png)

Так же првоеряем журнал 

![alt text](image-4.png)

Так же проверяем есть ли доступ у пользователей подключиться к стенду  

~~~bash
sudo pamtester login otus acct_mgmt
sudo pamtester login otusadm acct_mgmt
~~~

![alt text](image-5.png)


Доп задание (доступ к Docker) 

Для задания был дополнительно подготовлен ansible плейбук docker-lab.yml, запускаем плейбук. Результат выполненияL

![alt text](image-6.png)

На хост машине выполняем следующие команды. Ожидается что при запуске команд, команды docker будут выполняться без прав sudo

~~~bash
ssh -i .vagrant/otusdocker -o IdentitiesOnly=yes otusdocker@192.168.57.10 \
  'id; docker ps && sudo -n /usr/bin/systemctl restart docker.service && /usr/bin/systemctl is-active docker.service'
ssh -i .vagrant/otusdocker -o IdentitiesOnly=yes otusdocker@192.168.57.10 \
  'sudo -n -l /usr/bin/systemctl stop docker.service'

vagrant ssh pam -c 'sudo rm -f /etc/security/pam-weekend/test-date'
~~~

Результат выполнения:

![alt text](image-7.png)