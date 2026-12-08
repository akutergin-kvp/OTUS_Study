# Vagrant

**Занятие 7.** Vagrant

---

Задание

1. Подготовка окружения:
 - Убедитесть, что установле VirtualBox и Vagrant.
 - Создайте директорию для проекта.

2. Создать базовую виртуальную машину:
 - Использовать можно любой образ.
 - Настроите память ВМ: 1024 МБ.

3. Добавление дисков:
- Добавьте пару виртуальных диска размером 1 ГБ каждый.

4. Настройка сети:
 - Настройте проброс 80 порта с гостевой системы на порт 8080 хостовой системы.

5. Провижининг:
Напишите провижининг, который:
Форматирует добавленные диски в файловую систему ext4.
Создает точки монтирования /mnt/disk1 и /mnt/disk2.
Монтирует диски в указанные директории.
Добавляет записи в /etc/fstab для автоматического монтирования при загрузке.

---

1. Подготовка окружения

Предварительно на подготовленную виртуальную машину Ubuntu 24.04, были установлены программы 

```bash
vagrant --version
VBoxManage --version
```

![alt text](image.png)

Так же загружаем образ Ubuntu для Vagrant

```bash
vagrant box add ubuntu/jammy64 --provider virtualbox
```


2. Подготовка Vagrantfile и провижининга

Далее подготовим Vagrantfile, для этого создадим отдельную директорию для работы 

Сам Vagrantfile

```ruby
Vagrant.configure("2") do |config|
  config.vm.box = "ubuntu/jammy64"
  config.vm.hostname = "vagrant-disks"
  config.vm.provider "virtualbox" do |vb|
    vb.memory = 1024
    vb.cpus = 1
  end
  config.vm.synced_folder ".", "/vagrant", disabled: true
  config.vm.disk :disk, size: "1GB", name: "disk1"
  config.vm.disk :disk, size: "1GB", name: "disk2"
  config.vm.network "forwarded_port", guest: 80, host: 8080,
    host_ip: "127.0.0.1", auto_correct: false
  config.vm.provision "shell", path: "provision.sh"
end
```

Так же provision.sh

```bash
#!/usr/bin/env bash
set -Eeuo pipefail

disks=(/dev/sdb /dev/sdc)
root_source=$(findmnt -n -o SOURCE /)
root_source=${root_source%%\[*}
root_disk=$(lsblk -s -n -r -p -o NAME,TYPE "$root_source" | awk '$2=="disk" {print $1}')
[[ -n "$root_disk" ]] || { echo 'Cannot identify root disk' >&2; exit 1; }
udevadm settle
for i in "${!disks[@]}"; do
  disk=${disks[$i]}
  target="/mnt/disk$((i+1))"
  [[ -b "$disk" && $(lsblk -dn -o TYPE "$disk") == disk ]] || { echo "Missing disk: $disk" >&2; exit 1; }
  if grep -Fxq "$disk" <<< "$root_disk"; then echo "Refusing root disk: $disk" >&2; exit 1; fi
  size=$(blockdev --getsize64 "$disk")
  (( size >= 1000000000 && size <= 1073741824 )) || { echo "Unexpected size: $disk ($size)" >&2; exit 1; }
  [[ $(lsblk -nr -o TYPE "$disk" | wc -l) -eq 1 ]] || { echo "Disk has children: $disk" >&2; exit 1; }
  fs=$(lsblk -dn -o FSTYPE "$disk")
  mounts=$(lsblk -dn -o MOUNTPOINT "$disk")
  [[ -z "$mounts" || "$mounts" == "$target" ]] || { echo "Unexpected mount: $disk" >&2; exit 1; }
  if [[ -z "$fs" ]]; then
    [[ -z $(wipefs -n --noheadings -o TYPE "$disk") ]] || { echo "Unexpected signature: $disk" >&2; exit 1; }
  else
    [[ "$fs" == ext4 && $(blkid -s LABEL -o value "$disk") == "disk$((i+1))" ]] || { echo "Unexpected filesystem: $disk" >&2; exit 1; }
  fi
done

for i in "${!disks[@]}"; do
  disk=${disks[$i]}
  label="disk$((i+1))"
  target="/mnt/$label"
  if [[ -z $(lsblk -dn -o FSTYPE "$disk") ]]; then
    mkfs.ext4 -L "$label" "$disk"
  fi
  uuid=$(blkid -s UUID -o value "$disk")
  [[ -n "$uuid" ]]
  mkdir -p "$target"
  entry="UUID=$uuid $target ext4 defaults 0 2"
  if awk -v t="$target" '$1 !~ /^#/ && $2==t {found=1} END {exit !found}' /etc/fstab; then
    grep -Fxq "$entry" /etc/fstab || { echo "Conflicting fstab entry: $target" >&2; exit 1; }
  else
    printf '%s\n' "$entry" >> /etc/fstab
  fi
  if ! mountpoint -q "$target"; then mount "$target"; fi
  [[ $(findmnt -n -o UUID --mountpoint "$target") == "$uuid" ]] || { echo "Wrong mount: $target" >&2; exit 1; }
done
systemctl daemon-reload
findmnt --verify
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx
systemctl enable --now nginx
printf '%s\n' '<h1>Vagrant: port forwarding works</h1>' > /var/www/html/index.html
```

Так же проверяем синтаксис файлов

```bash
bash -n provision.sh
vagrant validate
```


3. Запуск ВМ и проверка дисков

На хостовой Ubuntu выполняем команды для запуска ВМ Vagrant-а. Команды

```bash
vagrant up --provider=virtualbox
bash -n provision.sh
vagrant provision
vagrant ssh
```

![alt text](image-1.png)

Далее проверяем диски

```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS
sudo blkid
df -h
```

![alt text](image-3.png)

Так же проверяем fstab:

```bash
cat /etc/fstab
sudo findmnt --verify
findmnt /mnt/disk1
findmnt /mnt/disk2
```

![alt text](image-4.png)

Так же проверяем автоматическое монтирование, для этого, на хост машине выполняем 

```bash
vagrant reload
```

После рестарта машины, выполняем подключение, в результате следующих команд, можно увидеть что после рестарта Vagrant автомонтирование сработало

![alt text](image-8.png)


3. Проброс портов

На развернутом Vagrant сервере выполняем следующие команды

```bash
systemctl status nginx --no-pager
curl -I http://127.0.0.1:80
sudo ss -ltnp | grep ':80 '
exit
```

![alt text](image-5.png)

На хост машине выполняем команды 

```bash
vagrant port
sudo netstat -tulpn | grep 8080
```

![alt text](image-6.png)

Проверяем HTTP на хосте:

```bash
curl -i http://127.0.0.1:8080/
```

![alt text](image-7.png)

