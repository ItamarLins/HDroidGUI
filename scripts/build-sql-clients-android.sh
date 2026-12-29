#!/usr/bin/env bash
set -euo pipefail
work=$1 ndk=$2 tag=$3 abi=$4
tools="$ndk/toolchains/llvm/prebuilt/$tag/bin"
case "$abi" in
    arm64-v8a) triple=aarch64-linux-android; host=aarch64-linux-android ;;
    armeabi-v7a) triple=armv7a-linux-androideabi; host=arm-linux-androideabi ;;
    x86_64) triple=x86_64-linux-android; host=x86_64-linux-android ;;
    x86) triple=i686-linux-android; host=i686-linux-android ;;
    *) echo "ABI inválida: $abi" >&2; exit 1 ;;
esac
for command in curl tar python3 bison flex cmake make; do
    command -v "$command" >/dev/null || { echo "Dependência ausente: $command" >&2; exit 1; }
done
download="$work/sql-downloads"
sources="$work/sql-sources"
mkdir -p "$download" "$sources"
fetch() {
    local url=$1 file=$2 sha=$3
    if [[ ! -f "$download/$file" ]]; then
        curl --fail --location --retry 3 "$url" -o "$download/$file.tmp"
        mv "$download/$file.tmp" "$download/$file"
    fi
    python3 - "$download/$file" "$sha" <<'PY'
import hashlib, sys
with open(sys.argv[1], 'rb') as f:
    h = hashlib.sha256()
    for chunk in iter(lambda: f.read(1024 * 1024), b''):
        h.update(chunk)
    digest = h.hexdigest()
if digest != sys.argv[2]:
    raise SystemExit("SHA256 inválido: " + sys.argv[1])
PY
}
fetch https://ftp.postgresql.org/pub/source/v18.7/postgresql-18.7.tar.bz2 postgresql-18.7.tar.bz2 441dfae4280cae3e0425e5f876f80559fb0731c140f1aae22b3e5a54d0411bfd
fetch https://codeload.github.com/mariadb-corporation/mariadb-connector-c/tar.gz/refs/tags/v3.4.11 mariadb-connector-c-3.4.11.tar.gz 7cdb35c571dd0c187f806f569285829d31b4aba4feb93957a034b0b1e887e276
pgsrc="$sources/postgresql-18.7"
mysrc="$sources/mariadb-connector-c-3.4.11"
[[ -d "$pgsrc" ]] || tar -xf "$download/postgresql-18.7.tar.bz2" -C "$sources"
[[ -d "$mysrc" ]] || tar -xf "$download/mariadb-connector-c-3.4.11.tar.gz" -C "$sources"
# Android exposes nl_langinfo_l only from API 26.
python3 - "$pgsrc/src/port/chklocale.c" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
if 'nl_langinfo_l is unavailable before Android API 26' not in s:
    start = 'loc = newlocale(LC_CTYPE_MASK, ctype, (locale_t) 0);'
    end = 'freelocale(loc);'
    if s.count(start) != 1 or s.count(end) != 1:
        raise SystemExit("Código de locale PostgreSQL inesperado")
    s = s.replace(start, '#if defined(__ANDROID__) && __ANDROID_API__ < 26\n\t/* nl_langinfo_l is unavailable before Android API 26. */\n\treturn -1;\n#else\n\t' + start).replace(end, end + '\n#endif')
    p.write_text(s)
PY
openssl="$work/openssl-3.5.10-$abi"
osslsrc="$work/openssl-source-3.5.10"
pgbuild="$work/sql-pg-18.7-$abi"
mybuild="$work/sql-my-3.4.11-$abi"
sdk="$work/sql-sdk/$abi"
mkdir -p "$pgbuild" "$mybuild" "$sdk/include" "$sdk/lib"
if [[ ! -s "$pgbuild/src/interfaces/libpq/libpq.so" ]]; then
    (
        cd "$pgbuild"
        export CC="$tools/${triple}24-clang" AR="$tools/llvm-ar" RANLIB="$tools/llvm-ranlib" NM="$tools/llvm-nm"
        export CPPFLAGS="-I$openssl/include -I$osslsrc/include"
        export LDFLAGS="-L$openssl -Wl,-z,max-page-size=16384" CFLAGS="-O2 -fPIC"
        "$pgsrc/configure" --host="$host" --without-icu --without-readline --without-zlib --with-ssl=openssl
        make -j"${JOBS:-4}" -C src/interfaces/libpq libpq.so
    )
fi
if [[ ! -s "$mybuild/libmariadb/libmariadb.so" ]]; then
    cmake -S "$mysrc" -B "$mybuild" \
        -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" \
        -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-24 -DCMAKE_BUILD_TYPE=Release \
        -DWITH_UNIT_TESTS=OFF -DWITH_CURL=OFF -DWITH_EXTERNAL_ZLIB=OFF -DWITH_SSL=OPENSSL \
        -DCMAKE_C_FLAGS="-I$openssl/include -I$osslsrc/include" \
        -DCMAKE_SHARED_LINKER_FLAGS="-Wl,-z,max-page-size=16384" \
        -DOPENSSL_ROOT_DIR="$openssl" -DOPENSSL_INCLUDE_DIR="$osslsrc/include" \
        -DOPENSSL_SSL_LIBRARY="$openssl/libssl.a" -DOPENSSL_CRYPTO_LIBRARY="$openssl/libcrypto.a" \
        -DCLIENT_PLUGIN_CACHING_SHA2_PASSWORD=STATIC -DCLIENT_PLUGIN_SHA256_PASSWORD=STATIC \
        -DCLIENT_PLUGIN_DIALOG=STATIC -DCLIENT_PLUGIN_CLIENT_ED25519=STATIC \
        -DCLIENT_PLUGIN_PARSEC=STATIC
    cmake --build "$mybuild" --target libmariadb --parallel "${JOBS:-4}"
fi
cp "$mysrc"/include/*.h "$sdk/include/"
cp "$mybuild"/include/{ma_config.h,mariadb_version.h} "$sdk/include/"
cp "$pgsrc/src/interfaces/libpq/libpq-fe.h" "$pgsrc/src/include/postgres_ext.h" "$sdk/include/"
install -m 755 "$pgbuild/src/interfaces/libpq/libpq.so" "$sdk/lib/libpq.so"
install -m 755 "$mybuild/libmariadb/libmariadb.so" "$sdk/lib/libmariadb.so"
