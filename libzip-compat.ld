/* GNU ld script: keep libzip and its dependencies in link order. */
INPUT ( libzip.a AS_NEEDED ( libcrypto.so libz.so ) )
