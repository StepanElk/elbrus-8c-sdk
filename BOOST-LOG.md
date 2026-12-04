# Boost.Log 1.74.0 для Эльбрус‑8С

Вариант SDK для glibc 2.35 и LCC 1.29.16 включает `libboost_log` и `libboost_log_setup`, динамические библиотеки (.so) и статические архивы (.a). Заголовки и версии других библиотек не менялись.

Получение обоих модулей при сборке Boost 1.74.0: добавьте `--with-log` в прежний вызов `b2` для LCC с `link=static,shared threading=multi cxxstd=17`. Boost.Log Setup собирается в составе `--with-log`.

Пример интеграции CMake:

```cmake
find_package(Boost 1.74.0 EXACT CONFIG REQUIRED COMPONENTS log log_setup)
target_link_libraries(my_target PRIVATE Boost::log_setup Boost::log)
# Только при выборе динамических библиотек:
target_compile_definitions(my_target PRIVATE BOOST_LOG_DYN_LINK)
```

В тесте `boost-log-smoke.cc` настройка консольного вывода требует Boost.Log Setup, а вывод через `BOOST_LOG_TRIVIAL` требует Boost.Log. Чтобы собрать отдельный тест, положите рядом файлы `boost-log-smoke.cc` и `BoostLogSmoke.cmake`, переименуйте второй в `CMakeLists.txt` и запустите `elbrus-build project /путь/к/тесту`. По умолчанию тест выбирает динамические библиотеки; статический вариант задаётся `-DBOOST_LOG_SMOKE_STATIC=ON` при конфигурации CMake.

В комплекте также имеется бинарник для целевой машины: `./runtime/run boost-log-smoke`. На физической машине его запуск не проверялся.
