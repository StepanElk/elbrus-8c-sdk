# libzip 1.11.4

The full v1.1.2-glibc235 SDK ships a PIC static libzip for E2K v4. Source: https://libzip.org/download/libzip-1.11.4.tar.xz (SHA256 `8a247f57d1e3e6f6d11413b12a6f28a9d388de110adc0ec608d893180ed7097b`). The upstream license is included in the release archive.

Build configuration: LCC 1.29.16, `BUILD_SHARED_LIBS=OFF`, `CMAKE_POSITION_INDEPENDENT_CODE=ON`, OpenSSL 1.1.1o and zlib 1.2.11 from the SDK, tools/tests/examples/docs off, optional bzip2/lzma/zstd/GnuTLS/mbedTLS off. Install with a non-root prefix, using `DESTDIR` for staging. The shipped pkg-config prefix uses `${pcfiledir}/../..` for relocation.

Example: `./bin/elbrus-build project /path/to/examples/libzip`. Source is included in the release archive and in [libzip-smoke.c](libzip-smoke.c). The built executable is ELF64 e2k and its highest direct glibc requirement is 2.34. The release includes the built example at `runtime/zip-smoke`; no physical Elbrus run was performed.

Full archive SHA256: `1db8ccf4043959e6a5cf2b4e77a00400da3b98e76f42db53a142085f051c5fb0`.
