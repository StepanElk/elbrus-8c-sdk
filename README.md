# Elbrus‑8C SDK

Набор для кросс-компиляции C и C++ под Эльбрус‑8С на Linux x86‑64. Готовый архив в [Releases](../../releases) включает LCC 1.31.05, целевой sysroot, установщик и уже собранные Drogon/Trantor, JsonCpp, Boost, libHaru, OpenSSL и zlib.

## Что скачать

- **Готовый SDK:** `elbrus-8c-sdk-linux-x86_64.tar.gz` из релиза. Распакуйте его и следуйте `README.md` из архива.
- **Исходники сборочного набора:** [elbrus-8c-sdk-source.zip](elbrus-8c-sdk-source.zip). В архиве сохранены полная структура каталогов и права на запуск скриптов, включая CMake toolchain, пример `smoke/` и оболочку `portable/bin/elbrus-run`.

Воспроизводимая сборка описана в [BUILD.md](BUILD.md), результат проверки в [VERIFICATION.md](VERIFICATION.md). Из чистой распаковки на Debian 13 x86‑64 тест C++17 собрался в ELF64 для Эльбрус‑8С. Запуск на физическом Эльбрусе не проверялся.

Компилятор: [пакет МЦСТ cross‑1.31.05.e2k‑8c](https://dev.mcst.ru/download/). Бинарные зависимости и лицензии находятся в релизном архиве, не в истории Git.
