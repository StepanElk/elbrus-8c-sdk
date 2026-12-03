#!/usr/bin/env bash
# LCC 1.31 searches /opt/mcst even when the executable is invoked elsewhere.
# Mount the unpacked vendor distribution there in a private mount namespace.
set -euo pipefail
if [[ $# == 0 ]]; then echo "Usage: $0 EXTRACT_DIR [-- COMMAND ...]" >&2; exit 2; fi
here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
dist=$(realpath -e -- "$1/opt/mcst")
shift
if [[ $# == 0 ]]; then
    set -- "$here/build.sh" e2k
else
    [[ $1 == -- && $# -ge 2 ]] || { echo "Expected -- COMMAND" >&2; exit 2; }
    shift
fi
lcc=/opt/mcst/lcc-1.31.05.e2k-v4.8c.linux-6.1
test -x "$dist/${lcc##*/}/bin.toolchain/e2k-linux-g++"
work=$(realpath -m -- "${WORK:-$here/work}")
downloads=$(realpath -m -- "${DOWNLOADS:-$work/downloads}")
mkdir -p "$work" "$downloads"
args=(--clearenv --setenv PATH "$PATH" --setenv HOME /tmp --setenv LC_ALL C
      --ro-bind / / --bind "$work" "$work" --bind "$downloads" "$downloads"
      --tmpfs /opt --ro-bind "$dist" /opt/mcst --dev /dev --proc /proc
      --tmpfs /tmp --chdir "$here")
shopt -s nullglob
for entry in /opt/*; do
    [[ $entry == /opt/mcst ]] || args+=(--ro-bind "$entry" "$entry")
done
for key in CMAKE PYTHONPATH JOBS E2K_CFLAGS E2K_CXXFLAGS E2K_LDFLAGS LD_LIBRARY_PATH \
           https_proxy http_proxy no_proxy HTTPS_PROXY HTTP_PROXY NO_PROXY SSL_CERT_FILE CURL_CA_BUNDLE; do
    if [[ -v $key ]]; then args+=(--setenv "$key" "${!key}"); fi
done
exec bwrap "${args[@]}" \
    --setenv WORK "$work" --setenv DOWNLOADS "$downloads" --setenv E2K_PREFIX "$work/e2k/prefix" \
    --setenv E2K_CC "$lcc/bin.toolchain/e2k-linux-gcc" \
    --setenv E2K_CXX "$lcc/bin.toolchain/e2k-linux-g++" \
    --setenv E2K_AR "$lcc/bin.toolchain/e2k-linux-ar" \
    --setenv E2K_RANLIB "$lcc/bin.toolchain/e2k-linux-ranlib" \
    --setenv PKG_CONFIG_LIBDIR "$work/e2k/prefix/lib/pkgconfig:$work/e2k/prefix/share/pkgconfig:$lcc/fs/usr/lib/pkgconfig:$lcc/fs/usr/share/pkgconfig" \
    --setenv E2K_SYSROOT "$lcc/fs" -- "$@"
