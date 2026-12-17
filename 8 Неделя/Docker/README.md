# Docker

**Занятие 8.** Docker

---

Задание
 - Установите Docker на хост машину https://docs.docker.com/engine/install/ubuntu/
 - Установите Docker Compose - как плагин, или как отдельное приложение
 - Создайте свой кастомный образ nginx на базе alpine. После запуска nginx должен отдавать кастомную страницу (достаточно изменить дефолтную страницу nginx)
 - Определите разницу между контейнером и образом
 - Ответьте на вопрос: Можно ли в контейнере собрать ядро?

---

1. Подготовка стенда и окружения

Для выполнения работы на хост машину был установлен Docker, следующими командами

~~~bash
sudo apt update
sudo apt install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

. /etc/os-release
docker_suite="${UBUNTU_CODENAME:-$VERSION_CODENAME}"
docker_arch="$(dpkg --print-architecture)"

sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && printf '%s' "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

sudo apt update
sudo apt update && sudo apt install -y \
  docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now docker
~~~

Проверка Docker на стенде

![alt text](image-1.png)

Создаем следующую структуру проекта 

![alt text](image-2.png)

Далее собираем образ и запускаем с помощью Docker Compose 

~~~bash
sudo docker compose config
sudo docker compose up -d --build
sudo docker compose ps
sudo docker images nginx-alpine-homework
~~~

![alt text](image-4.png)

Так же запускаем образ Docker Compose

После запуска образа проверяем его командами

~~~bash
curl -fsS -i http://127.0.0.1:8080/
curl -fsS http://127.0.0.1:8080/ | grep -F 'Моя страница nginx на Alpine'
sudo docker compose exec -T web sh -c 'cat /etc/alpine-release && nginx -v'
sudo docker compose logs --tail=20 web
~~~


![alt text](image-5.png)

Выкладываем образ командами

~~~bash
read -r -p 'Docker Hub ID: ' DOCKERHUB_USER
IMAGE="$DOCKERHUB_USER/nginx-alpine-homework:1.0"

sudo docker tag nginx-alpine-homework:1.0 "$IMAGE"
sudo docker push "$IMAGE"
~~~

![alt text](image-6.png)

Выложенный образ в DockerHub

![alt text](image-7.png)

Ссылка:

https://hub.docker.com/repository/docker/akuterginkvp/nginx-alpine-homework/general

После выкладывания, выгружаем образ и запускаем на нестандартном порту следующей командой 

~~~bash
sudo docker pull "$IMAGE"
sudo docker run -d --rm --name nginx-hub-check \
  -p 127.0.0.1:8082:80 "$IMAGE"
curl -fsS --retry 5 --retry-connrefused http://127.0.0.1:8082/ |
  grep -F 'Моя страница nginx на Alpine'
sudo docker stop nginx-hub-check
~~~

![alt text](image-8.png)

Ответы на вопросы
 - Определите разницу между контейнером и образом

Образ - Набор слоёв только для чтения и метаданных запуска

Контейнер - Экземпляр образа со своей конфигурацией, записываемым слоем и жизненным циклом

 - Ответьте на вопрос: Можно ли в контейнере собрать ядро?

 Да. Компиляция ядра — работа инструментов сборки в пользовательском пространстве. В контейнер можно поместить исходники Linux, компилятор, make и зависимости нужной версии ядра, затем выполнить конфигурирование и сборку. Результат можно сохранить на примонтированный каталог и испытать загрузкой в виртуальной машине.