#!/usr/bin/env bash
set -euo pipefail
location=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
root=$location
project=''
switch_sdk=0
while (( $# )); do
    case "$1" in
        --sdk) [[ $# -ge 2 ]] || exit 2; root=$(realpath -e -- "$2"); shift 2 ;;
        --project) [[ $# -ge 2 ]] || exit 2; project=$(realpath -e -- "$2"); shift 2 ;;
        --switch-sdk) switch_sdk=1; shift ;;
        -h|--help) echo "Usage: $0 [--sdk /path/to/extracted-sdk] [--project /path/to/cmake-project] [--switch-sdk]"; exit ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
    esac
done
[[ $(uname -sm) == 'Linux x86_64' ]] || { echo 'Run the installer on the Linux x86-64 build host, not on Elbrus.' >&2; exit 1; }
version=lcc-1.29.16.e2k-v4.8c.linux-6.1
vendor="$root/compiler/opt/mcst/$version"
fixed="/opt/mcst/$version"
[[ -x "$vendor/bin.toolchain/e2k-linux-g++" && -e "$root/sdk/lib/libpq.so.5" && -e "$root/cmake/e2k-lcc.cmake" && -f "$root/sdk/lib/libzip.a" ]] ||
    { echo 'Extract the glibc235 SDK archive first, or pass --sdk to its root.' >&2; exit 1; }
if [[ -n "$project" ]]; then
    [[ -f "$project/CMakeLists.txt" ]] || { echo 'Cannot find CMakeLists.txt in --project.' >&2; exit 1; }
    command -v cmake >/dev/null || { echo 'CMake is required for --project. Install it on the build host.' >&2; exit 1; }
fi
if [[ -e "$fixed" || -L "$fixed" ]]; then
    if [[ ! "$fixed" -ef "$vendor" ]]; then
        if (( ! switch_sdk )) || [[ ! -L "$fixed" ]]; then
            printf 'Not replacing the existing path: %s\nIf it is a link to the previous SDK, rerun with --switch-sdk.\n' "$fixed" >&2
            exit 1
        fi
        printf 'Switching the LCC link: %s -> %s\n' "$fixed" "$vendor"
        if [[ -w /opt/mcst ]] || (( EUID == 0 )); then
            ln -sfnT -- "$vendor" "$fixed"
        else
            sudo ln -sfnT -- "$vendor" "$fixed"
        fi
    fi
else
    if [[ -w /opt/mcst ]] || (( EUID == 0 )); then
        mkdir -p -- /opt/mcst
        ln -sT -- "$vendor" "$fixed"
    else
        command -v sudo >/dev/null || { echo 'Ask the build-host administrator to create the versioned link in /opt/mcst.' >&2; exit 1; }
        printf 'Administrator approval is needed once to link %s to this SDK.\n' "$fixed"
        sudo mkdir -p -- /opt/mcst
        sudo ln -sT -- "$vendor" "$fixed"
    fi
fi
launcher="$root/bin/elbrus-build"
if [[ ! -x "$launcher" ]]; then
    [[ -f "$location/elbrus-build" ]] || { echo 'Keep elbrus-build beside install.sh.' >&2; exit 1; }
    install -m 755 -- "$location/elbrus-build" "$launcher"
fi
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cat > "$tmp/probe.cc" <<'PROBE'
#include <libpq-fe.h>
#include <zip.h>
#include <boost/version.hpp>
#include <json/json.h>
#include <openssl/opensslv.h>
#include <zlib.h>
#include <uuid/uuid.h>
static_assert(BOOST_VERSION == 107400);
static_assert(JSONCPP_VERSION_MAJOR == 1 && JSONCPP_VERSION_MINOR == 9 && JSONCPP_VERSION_PATCH == 5);
static_assert(OPENSSL_VERSION_NUMBER == 0x101010ffL);
static_assert(ZLIB_VERNUM == 0x12b0);
int main() { uuid_t id; uuid_generate(id); return PQlibVersion() != 140003 || !zip_libzip_version(); }
PROBE
"$launcher" c++ --version
"$launcher" c++ -std=c++17 "$tmp/probe.cc" -lpq -luuid -lzip -lcrypto -lz -o "$tmp/probe"
if command -v readelf >/dev/null; then
    LC_ALL=C readelf -h "$tmp/probe" | grep -Ei 'Machine:.*(Elbrus|0xaf)'
fi
printf 'SDK ready: %s\n' "$launcher"
if [[ -n "$project" ]]; then "$launcher" project "$project"; fi
