# C++-окружение для Эльбрус-8С

Воспроизводимый рецепт сборки библиотек и интеграционного теста. Это не дистрибутив LCC. Цель: Linux-хост x86-64 с официальным кросс-компилятором МЦСТ LCC 1.31.05 для Эльбрус-8С (e2k-v4). Компилятор, его sysroot и собранные бинарники не входят в этот репозиторий.

## Что входит

- Drogon 1.9.14 (HTTP, Trantor из подмодуля и OpenSSL для TLS, без ORM/СУБД, YAML, Brotli и drogon_ctl).
- JsonCpp 1.9.6, libHaru 2.4.5 (с zlib; поддержка PNG не включена), OpenSSL 3.5.7 (в целевой сборке без asm и POSIX async, обычный TLS включён), zlib 1.3.2.
- Boost 1.89.0: заголовки всех компонентов, статические Atomic, Chrono, DateTime, Filesystem, ProgramOptions, Regex и Thread.
- Интеграционный тест, который создаёт объект HTTP-ответа с JSON, инициализирует OpenSSL и создаёт сжатый PDF.

Библиотеки собираются статическими. Это не означает, что приложение полностью статическое: целевые libc и C++ runtime могут остаться динамическими зависимостями. Исходники зависимостей берутся с официальных площадок и проверяются по SHA-256 из `sources.lock`.

## Подготовка хоста

Нужны Bash, GCC/G++ для хоста (в том числе для Boost.Build), GNU Make, CMake 3.24+, Perl, Python 3, curl, tar с gzip/bzip2, binutils (`readelf`), pkg-config, coreutils и `file`. У внешних инструментов МЦСТ есть зависимость от хостовой `libfl.so.2` (пакет `libfl2` на Ubuntu/Debian). На Ubuntu/Debian нужные инструменты обычно входят в пакеты `build-essential cmake perl python3 curl bzip2 binutils pkg-config file`. Для Ubuntu 22.04 потребуется отдельно CMake 3.24 или новее. Тестовая машина: Debian 13 x86-64, CMake 3.31.10.

Загрузите `cross-1.31.05.e2k-8c` со [страницы МЦСТ](https://dev.mcst.ru/download/) и проверьте контрольную сумму SHA-512 из той же строки. Распакуйте пакет и следуйте входящей в него инструкции, либо используйте вариант без установки в систему ниже. Возьмите абсолютные пути именно к драйверу C, драйверу C++, целевым `ar` и `ranlib` из поставки. Не подставляйте системный GCC/G++ в режим e2k: скрипт проверяет архитектуру уже на первой пробной линковке.

```bash
export E2K_CC=/absolute/path/to/target-c-driver
export E2K_CXX=/absolute/path/to/target-cxx-driver
export E2K_AR=/absolute/path/to/target-ar
export E2K_RANLIB=/absolute/path/to/target-ranlib
# Если библиотеки/заголовки sysroot должны участвовать в поиске CMake:
# export E2K_SYSROOT=/absolute/path/to/vendor-sysroot
# Дополнительно доступны E2K_CFLAGS, E2K_CXXFLAGS, E2K_LDFLAGS.
JOBS=4 ./build.sh e2k
```

### Запуск без установки в /opt

У этой версии LCC внутри зашит путь `/opt/mcst`. Вариант ниже монтирует распакованный архив туда только в изолированном процессе и не меняет системный каталог. Требуются `bubblewrap` (`bwrap`), поддержка непривилегированных пространств имён и Python 3.12+ для распаковки. На Ubuntu 22.04 понадобится отдельно Python 3.12+ для этой команды либо пакет, заранее распакованный совместимым инструментом. Запускайте из обычного рабочего каталога вне `/opt` и `/tmp`.

```bash
python3 unpack-lcc.py /path/to/cross-sp-public-osl-1.31.05.e2k-v4.8c.linux-6.1_64.tgz ./toolchains/lcc
JOBS=4 ./build-in-sandbox.sh ./toolchains/lcc
```

Если `libfl2` распакован локально, передайте путь к его хостовой библиотеке через `LD_LIBRARY_PATH`.

Результат: `work/e2k/prefix`, тест: `work/e2k/smoke/stack-smoke`, журналы: `work/e2k/logs`. Скрипт проверяет ELF как e2k, но не запускает его на хосте. Скопируйте тест на целевой Эльбрус и запустите `./stack-smoke --pdf smoke.pdf`. Для ОС Эльбрус 9 МЦСТ отдельно [указывает требования к glibc и lcc-libs для LCC 1.31](https://dev.mcst.ru/). Обновления целевой ОС не выполняются этим рецептом.

### Как собрать своё приложение CMake

Из каталога этого набора задайте исходники приложения через `-S`. Путь сборки должен лежать под тем же `WORK`, что и собранные библиотеки; по умолчанию это `./work`.

```bash
kit_dir="$PWD"
sdk="$kit_dir/toolchains/lcc"
./build-in-sandbox.sh "$sdk" -- cmake \
  -S /absolute/path/to/your/project -B "$kit_dir/work/my-app" \
  -DCMAKE_TOOLCHAIN_FILE="$kit_dir/cmake/e2k-lcc.cmake" \
  -DCMAKE_PREFIX_PATH="$kit_dir/work/e2k/prefix"
./build-in-sandbox.sh "$sdk" -- cmake --build "$kit_dir/work/my-app" --parallel 4
```

Примеры импортируемых целей CMake: `Drogon::Drogon`, `JsonCpp::JsonCpp`, `Boost::filesystem`, `OpenSSL::SSL`, `OpenSSL::Crypto` и `ZLIB::ZLIB`. Для libHaru используйте `find_path(… hpdf.h)` и `find_library(… hpdf)`, как в тесте.

Чтобы проверить скрипт и интеграцию на хосте без LCC:

```bash
JOBS=4 ./build.sh native
```

Это собирает и запускает тот же тест, но результаты режима `native` не подходят для Эльбруса.
Для новой версии компилятора или новых флагов укажите новый каталог через `WORK=/absolute/path`: кэш CMake нельзя переиспользовать с несовместимым компилятором.

Перед публикацией в GitHub оставьте в репозитории только скрипт, файл версий, пример и документацию, если условия лицензий не проверены отдельно. Права на архив МЦСТ и сторонние библиотеки остаются у их правообладателей.
