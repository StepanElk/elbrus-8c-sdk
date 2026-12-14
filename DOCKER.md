# Сборка для Эльбруса через Docker

Образ использует **тот же архив SDK v1.1.4-glibc235** (LCC 1.29.16), что и [проверенный релиз](https://github.com/StepanElk/elbrus-8c-sdk/releases/tag/v1.1.4-glibc235). При сборке образа архив проверяется по SHA-256. Контейнер работает на хосте Linux x86-64 с Docker и Compose V2; выходные файлы предназначены для Эльбруса-8С (e2k-v4, glibc 2.35). Ничего на целевом Эльбрусе для сборки устанавливать не нужно.

## Собрать образ и проект

Команды выполняются из корня этого репозитория:

```bash
docker compose build sdk
PROJECT_DIR=/абсолютный/путь/к/проекту LOCAL_UID="$(id -u)" LOCAL_GID="$(id -g)" JOBS=8 \
  docker compose run --rm sdk
```

`PROJECT_DIR` должен содержать `CMakeLists.txt`. Сборка по умолчанию использует Ninja и штатную команду `elbrus-build release`, включает `CMAKE_BUILD_TYPE=Release` и `RELEASE_BUILD=ON`. Результат появится в папке проекта `build-elbrus-glibc235-release/`. При первом переходе с обычной сборки используй новый каталог, чтобы не переиспользовать CMake-кэш с другими путями и генератором:

```bash
PROJECT_DIR="$HOME/my-project" LOCAL_UID="$(id -u)" LOCAL_GID="$(id -g)" \
  docker compose run --rm sdk release /work /work/build-elbrus-docker
```

Проверить версию LCC: `docker compose run --rm sdk c++ --version`.

## Перенести на сборочную машину без интернета

На машине с интернетом:

```bash
docker compose build sdk
docker save elbrus-8c-sdk:v1.1.4-glibc235 | gzip > elbrus-8c-sdk-docker-v1.1.4-glibc235.tar.gz
```

На офлайн-машине с установленными Docker и Compose V2:

```bash
docker load -i elbrus-8c-sdk-docker-v1.1.4-glibc235.tar.gz
PROJECT_DIR=/абсолютный/путь/к/проекту LOCAL_UID="$(id -u)" LOCAL_GID="$(id -g)" \
  docker compose run --pull never --rm sdk
```

Для Compose на офлайн-машине нужен `compose.yaml` из этого репозитория. Если сам проект скачивает зависимости во время сборки, подготовь их отдельно. Сборка в Docker не заменяет проверку запуска на физическом Эльбрусе.

Если есть успешный запуск [Docker SDK в GitHub Actions](../../actions/workflows/docker-sdk.yml), готовый архив и его SHA-256 можно скачать из раздела **Artifacts** этого запуска. Для скачивания войди в GitHub.
