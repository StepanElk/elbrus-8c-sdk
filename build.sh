#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
mode=${1:-e2k}
case "$mode" in e2k|native) ;; *) echo "Usage: $0 [e2k|native]" >&2; exit 2 ;; esac
for cmd in curl tar sha256sum make perl readelf python3; do command -v "$cmd" >/dev/null; done
cmake=${CMAKE:-cmake}
command -v "$cmake" >/dev/null
jobs=${JOBS:-4}
work=$(realpath -m "${WORK:-$here/work}")
downloads=$(realpath -m "${DOWNLOADS:-$work/downloads}")
build=$work/$mode
prefix=$build/prefix
mkdir -p "$downloads" "$build"/{logs,src} "$prefix"
export E2K_PREFIX=$prefix
toolchain=()
if [[ $mode == e2k ]]; then
    for v in E2K_CC E2K_CXX E2K_AR E2K_RANLIB; do
        if [[ ${!v:-} != /* || ! -x ${!v} ]]; then
            printf 'Set %s to the absolute path of the MCST tool.\n' "$v" >&2
            exit 2
        fi
    done
    cc=$E2K_CC cxx=$E2K_CXX ar=$E2K_AR ranlib=$E2K_RANLIB
    cflags=${E2K_CFLAGS:-} cxxflags=${E2K_CXXFLAGS:-} ldflags=${E2K_LDFLAGS:-}
    export PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig:$prefix/share/pkgconfig"
    if [[ -n ${E2K_SYSROOT:-} ]]; then
        PKG_CONFIG_LIBDIR+=":$E2K_SYSROOT/usr/lib/pkgconfig:$E2K_SYSROOT/usr/share/pkgconfig:$E2K_SYSROOT/usr/lib/e2k-linux-gnu/pkgconfig"
    fi
    unset PKG_CONFIG_PATH
    toolchain=(-DCMAKE_TOOLCHAIN_FILE="$here/cmake/e2k-lcc.cmake")
else
    cc=$(command -v gcc) cxx=$(command -v g++) ar=$(command -v ar) ranlib=$(command -v ranlib)
    cflags= cxxflags= ldflags=
    export PKG_CONFIG_PATH="$prefix/lib/pkgconfig"
fi

assert_machine() {
    local machine
    machine=$(readelf -h "$1" | awk -F: '/Machine:/ {print $2}' | sort -u)
    [[ -n $machine ]] || { echo "No ELF machine type: $1" >&2; return 1; }
    if [[ $mode == e2k ]]; then
        if grep -viEq 'elbrus|mcst|unknown: 0xaf' <<<"$machine"; then
            printf 'Not E2K: %s (%s)\n' "$1" "$machine" >&2
            return 1
        fi
    fi
}
echo 'int main() { return 0; }' > "$build/compiler-probe.cc"
"$cxx" $cxxflags "$build/compiler-probe.cc" $ldflags -o "$build/compiler-probe"
assert_machine "$build/compiler-probe"

while read -r name sha url; do
    file="$downloads/$name.src"
    if [[ ! -f $file ]]; then
        curl --fail --location --retry 2 --connect-timeout 15 --max-time 300 --output "$file.part" -- "$url"
        printf '%s  %s\n' "$sha" "$file.part" | sha256sum -c -
        mv -- "$file.part" "$file"
    fi
    printf '%s  %s\n' "$sha" "$file" | sha256sum -c -
    dest="$build/src/$name"
    if [[ ! -f $dest/.extracted ]]; then
        mkdir -p "$dest"
        tar -xf "$file" --no-same-owner --no-same-permissions -C "$dest" --strip-components=1
        : > "$dest/.extracted"
    fi
done < "$here/sources.lock"
src=$build/src
if [[ ! -f $src/drogon-next/trantor/CMakeLists.txt ]]; then
    cp -a "$src/trantor/." "$src/drogon-next/trantor/"
fi
# Drogon 1.9.14 uses Boost.UUID when selected but its installed config
# unconditionally asks consumers for the system libuuid. Preserve both modes.
python3 - "$src/drogon-next/cmake/templates/DrogonConfig.cmake.in" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
old = 'find_dependency(UUID REQUIRED)'
new = 'if(@DROGON_USE_BOOST_UUID@)\n  find_dependency(Boost REQUIRED)\nelse()\n  find_dependency(UUID REQUIRED)\nendif()'
if new not in s:
    assert s.count(old) == 1, 'Unexpected Drogon package configuration'
    p.write_text(s.replace(old, new))
PY


if [[ $mode == e2k ]]; then
    # Keep compiler diagnostics visible, but do not assume the vendor
    # compiler emits exactly the same warnings as upstream GCC/Clang.
    for f in "$src/drogon-next/CMakeLists.txt" "$src/drogon-next/trantor/CMakeLists.txt"; do
        sed -i 's/-Wall -Wextra -Werror/-Wall -Wextra/' "$f"
    done
fi

log() {
    local name=$1; shift
    printf 'Building %s [%s]\n' "$name" "$mode"
    if ! "$@" >"$build/logs/$name.log" 2>&1; then
        tail -n 60 "$build/logs/$name.log" >&2
        return 1
    fi
}
configure() {
    local dir=$1 out=$2; shift 2
    "$cmake" -S "$dir" -B "$out" "${toolchain[@]}" \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" \
        -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_PREFIX_PATH="$prefix" \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF \
        -DOPENSSL_ROOT_DIR="$prefix" -DOPENSSL_USE_STATIC_LIBS=TRUE -DZLIB_USE_STATIC_LIBS=TRUE "$@"
}
cmake_install() {
    local name=$1; shift
    local out=$build/$name
    configure "$src/$name" "$out" "$@" &&
        "$cmake" --build "$out" --parallel "$jobs" &&
        "$cmake" --install "$out"
}
build_openssl() (
    mkdir -p "$build/openssl"
    cd "$build/openssl"
    opts=(no-asm no-shared no-tests)
    if [[ $mode == e2k ]]; then
        # The target glibc in MCST 1.31 lacks makecontext for OpenSSL's POSIX async backend.
        opts+=(no-async)
    fi
    env CC="$cc" CXX="$cxx" AR="$ar" RANLIB="$ranlib" \
      CFLAGS="-O2 -fPIC $cflags" CXXFLAGS="-O2 -fPIC $cxxflags" LDFLAGS="$ldflags" \
      perl "$src/openssl/Configure" linux-generic64 "${opts[@]}" \
      --prefix="$prefix" --libdir=lib &&
      make -j"$jobs" build_sw &&
      make install_sw
)
build_boost() (
    cd "$src/boost"
    if [[ ! -x b2 ]]; then ./bootstrap.sh --with-toolset=gcc || exit; fi
    cat > "$build/boost-user.jam" <<JAM
using gcc : 12 : "$cxx" : <archiver>"$ar" <cxxflags>"-fPIC $cxxflags" <linkflags>"$ldflags" ;
JAM
    ./b2 --ignore-site-config --user-config="$build/boost-user.jam" \
      --build-dir="$build/boost-obj" --prefix="$prefix" --libdir="$prefix/lib" \
      toolset=gcc-12 target-os=linux address-model=64 link=static threading=multi variant=release cxxstd=17 \
      --with-filesystem --with-program_options --with-regex --with-thread --with-chrono \
      --with-atomic --with-date_time -j"$jobs" install
)

log zlib cmake_install zlib -DZLIB_BUILD_TESTING=OFF -DZLIB_BUILD_SHARED=OFF
log openssl build_openssl
log jsoncpp cmake_install jsoncpp -DJSONCPP_WITH_TESTS=OFF -DJSONCPP_WITH_POST_BUILD_UNITTEST=OFF -DBUILD_OBJECT_LIBS=OFF
log libharu cmake_install libharu -DLIBHPDF_EXAMPLES=OFF -DCMAKE_DISABLE_FIND_PACKAGE_PNG=TRUE
log boost build_boost
log drogon cmake_install drogon-next -DBUILD_CTL=OFF -DBUILD_EXAMPLES=OFF -DBUILD_ORM=OFF -DUSE_STATIC_LIBS_ONLY=ON \
  -DBUILD_BROTLI=OFF -DBUILD_YAML_CONFIG=OFF -DDROGON_USE_BOOST_UUID=ON -DBUILD_C-ARES=OFF \
  -DCMAKE_DISABLE_FIND_PACKAGE_Hiredis=TRUE -DCMAKE_DISABLE_FIND_PACKAGE_uring=TRUE -DTRANTOR_TLS_PROVIDER=openssl
build_smoke() {
    configure "$here/smoke" "$build/smoke" &&
        "$cmake" --build "$build/smoke" --parallel "$jobs"
}
log smoke build_smoke
assert_machine "$build/smoke/stack-smoke"
readelf -h "$build/smoke/stack-smoke" | grep -E 'Class:|Machine:'
if [[ $mode == native ]]; then
    "$build/smoke/stack-smoke" --pdf "$build/smoke/smoke.pdf"
    file "$build/smoke/smoke.pdf"
fi
printf 'Installed prefix: %s\nTest program: %s\n' "$prefix" "$build/smoke/stack-smoke"
