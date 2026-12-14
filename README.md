# Elbrus-8C SDK

Готовый офлайн SDK для C/C++: хост Linux x86-64, цель Эльбрус-8С (e2k-v4), LCC 1.29.16, glibc цели 2.35.

Скачайте полный архив из [Assets релиза](../../releases/latest), не Source code. Распакуйте и запустите `bash ./install.sh`. Установка без bwrap; см. [инструкцию](INSTALL.md).

В комплекте Boost 1.74.0 (включая Log и Log Setup), JsonCpp 1.9.5, OpenSSL 1.1.1o, zlib 1.2.11, **libzip 1.11.4**, libpq 14.3, libuuid, Drogon 1.9.14 / Trantor и libHaru 2.4.5.

[BUILD.md](BUILD.md) и [VERIFICATION.md](VERIFICATION.md) относятся к предыдущей версии на LCC 1.31.05. Для текущего релиза ориентируйтесь на INSTALL.md и описание релиза.

Для сборки в контейнере см. [Docker и Compose](DOCKER.md).
