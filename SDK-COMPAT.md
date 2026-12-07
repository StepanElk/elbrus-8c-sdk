# SDK v1.1.3: compatibility with existing CMake projects

Build from the full release archive with `./bin/elbrus-build project /path/to/project`.
The SDK uses a new default build directory, `build-elbrus-glibc235-compat`, to avoid stale CMake search flags.

- The toolchain automatically adds the SDK include directory and library lookup paths, and seeds the JsonCpp/libzip config directories when they exist.
- `sdk/include/jsoncpp/json` is a relative symlink to `../json`.
- `sdk/lib/libjsoncpp_lib.a` is a relative symlink to `libjsoncpp.a`.
- Two GNU ld linker scripts in `sdk/lib/compat` resolve legacy `-lhpdf` and `-lzip` with the SDK's transitive dependencies.

A C++ test with the unmodified `target_link_libraries(app PRIVATE hpdf zip jsoncpp_lib)` and the nested JsonCpp include was compiled and linked for e2k with Ninja and GNU Make. No physical Elbrus run was performed. Use `bash ./install.sh --switch-sdk` when switching from an earlier SDK location.
