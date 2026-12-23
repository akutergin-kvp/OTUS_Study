# DHCP, PXE

**Занятие 20.** DHCP, PXE

---

Задание
 - Настроить загрузку по сети дистрибутива Ubuntu 24
 - Установка должна проходить из HTTP-репозитория.
 - Настроить автоматическую установку c помощью файла user-data

---

(Предварительно, все Vagrantfile, Ansible, и прочие скрипты выложены в директорию задания)

1. Подготовка окружения

Запускаем сервер и проверяем его.

![alt text](image.png)

После запуска проверяем интерфейсы PXE, UDP 67/69 и HTTP для ISO и seed. Так же проверяем `noble/InRelease`, он должен возвращать подписанные метаданные APT.

~~~bash
vagrant ssh pxeserver -c 'ip -br -4 addr'
vagrant ssh pxeserver -c 'sudo ss -lunp | grep -E ":(67|69)[[:space:]]"'
vagrant ssh pxeserver -c 'curl -fsSI http://10.0.0.20/images/ubuntu-24.04.4-live-server-amd64.iso'
vagrant ssh pxeserver -c 'curl -fsSI http://10.0.0.20/seed/bios/user-data'
vagrant ssh pxeserver -c 'curl -fsSI http://10.0.0.20/seed/uefi/user-data'
vagrant ssh pxeserver -c 'curl -fsS http://10.0.0.20/seed/bios/meta-data'
vagrant ssh pxeserver -c 'curl -fsS http://10.0.0.20/ubuntu/dists/noble/InRelease | head -n 5'
vagrant ssh pxeserver -c 'curl -fsSI http://10.0.0.20/ubuntu/dists/noble-security/InRelease'
~~~

![alt text](image-1.png)

![alt text](image-3.png)

После этого запускаем через хост ВМ, пустой PXE-клиент BIOS 

~~~bash
bash create-client.sh bios
VBoxManage startvm pxeclient-bios --type gui
~~~

После загрузки PXELINUX, ядра, initrd и автоматической установки. Выключаем созданную ВМ, и переключаем загрузку на диск перед новым запуском

~~~bash
VBoxManage modifyvm pxeclient-bios --boot1 disk --boot2 none
VBoxManage startvm pxeclient-bios --type gui
~~~

В уже созданной новой ВМ, заходим под созданным пользователем

![alt text](image-4.png)