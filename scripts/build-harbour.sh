#!/usr/bin/env bash
set -euo pipefail

project=$(cd "$(dirname "$0")/.." && pwd)
revision=$(cat "$project/scripts/harbour-revision.txt")
repository=https://github.com/ItamarLins/harbour-core.git
ndk_version=30.0.16248370
ndk=${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}
if [[ -z "$ndk" && -n ${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}} ]]; then
    ndk="${ANDROID_HOME:-$ANDROID_SDK_ROOT}/ndk/$ndk_version"
fi
[[ -n "$ndk" && -f "$ndk/source.properties" ]] || {
    echo "Defina ANDROID_NDK_HOME para o NDK $ndk_version." >&2
    exit 1
}
ndk=$(cd "$ndk" && pwd)
grep -Eq "^Pkg\.Revision[[:space:]]*=[[:space:]]*$ndk_version[[:space:]]*$" "$ndk/source.properties" || {
    echo "NDK esperado: $ndk_version ($ndk)." >&2
    exit 1
}

case $(uname -s) in
    Linux) tag=linux-x86_64; host_platform=linux; host_compiler=gcc; make_command=make ;;
    Darwin) tag=darwin-x86_64; host_platform=darwin; host_compiler=clang; make_command=gmake ;;
    *) echo "Execute com Linux, macOS ou WSL." >&2; exit 1 ;;
esac
tools="$ndk/toolchains/llvm/prebuilt/$tag/bin"
work=${HDROID_NATIVE_BUILD_DIR:-"$project/hdroidgui/build/harbour"}
[[ "$ndk:$work:$project" != *[[:space:]]* ]] || {
    echo "O build do Harbour requer caminhos sem espaços." >&2
    exit 1
}
mkdir -p "$work"
work=$(cd "$work" && pwd)
# Use a pinned client checkout by default. LETO_SOURCE may point to a local checkout.
if [[ -z ${LETO_SOURCE:-} ]]; then
    leto_revision=eee4fa499d4cc0db08efad731dc036982c096e55
    LETO_SOURCE="$work/leto-source"
    if [[ ! -d "$LETO_SOURCE/.git" ]]; then
        git init -q "$LETO_SOURCE"
    fi
    if [[ $(git -C "$LETO_SOURCE" rev-parse HEAD 2>/dev/null || true) != "$leto_revision" ]]; then
        git -C "$LETO_SOURCE" fetch --depth 1 https://github.com/ItamarLins/LetoDBf.git "$leto_revision"
        git -C "$LETO_SOURCE" checkout --detach FETCH_HEAD
    fi
fi
jobs=${JOBS:-4}
source="${HARBOUR_SOURCE:-"$work/source"}"
if [[ -z ${HARBOUR_SOURCE:-} ]]; then
    if [[ ! -d "$source/.git" ]]; then
        git init -q "$source"
    fi
    if [[ $(git -C "$source" rev-parse HEAD 2>/dev/null || true) != "$revision" ]]; then
        git -C "$source" fetch --depth 1 "$repository" "$revision"
        git -C "$source" checkout --detach FETCH_HEAD
    fi
fi
[[ $(git -C "$source" rev-parse HEAD) == "$revision" ]] || {
    echo "HARBOUR_SOURCE deve apontar para o fork na revisão $revision." >&2
    exit 1
}

host="$work/host-$revision"
prepare_source() {
    mkdir -p "$1"
    if [[ ! -f "$1/.hdroid-source" ]]; then
        git -C "$source" archive "$revision" | tar -xf - -C "$1"
        touch "$1/.hdroid-source"
    fi
}
prepare_source "$host"
"$make_command" -C "$host/src" -j"$jobs" HB_PLATFORM="$host_platform" \
    HB_COMPILER="$host_compiler" HB_BUILD_PARTS=compiler HB_BUILD_DYN=no HB_BUILD_3RDEXT=no
host_bin="$host/bin/$host_platform/$host_compiler"
shopt -s nullglob
mkdir -p "$work/generated"
generated=()
prgflags=(-dHDROID_LETO)
sql_drivers=${HDROID_SQL_DRIVERS-PG,MY}
sql_sdk=${HDROID_SQL_SDK:-"$work/sql-sdk"}
IFS=',' read -r -a requested_drivers <<< "$sql_drivers"
for driver in "${requested_drivers[@]}"; do
    case "$driver" in
        "") ;;
        PG|MY|OCI) prgflags+=("-dHDROID_SDD$driver") ;;
        *) echo "Driver SQL inválido: $driver (use PG,MY,OCI)." >&2; exit 1 ;;
    esac
done
for input in "$project"/src/prg/*.prg; do
    generated_c="$work/generated/$(basename "${input%.prg}").c"
    "$host_bin/harbour" "$input" "${prgflags[@]}" -n -q -w2 -i"$host/include" -i"$project/src/include" -o"$generated_c"
    generated+=("$generated_c")
done

bridge=("$project/src/prg/h4droid.c" "$project/src/prg/hd-argon2.c")
leto=$(cd "$LETO_SOURCE" && pwd)
if [[ ! -f "$leto/rddleto.hbp" ]]; then
    echo "LETO_SOURCE deve indicar a raiz dos fontes do LetoDBf." >&2
    exit 1
fi
"$host_bin/harbour" "$leto/source/client/rddsys.prg" -n -q -i"$host/include" -i"$leto/include" \
    -o"$work/generated/rddleto.c"
bridge+=(-I"$leto/include" -I"$leto/source/3rd/lz4/lib" -DUSE_LZ4=1 -DUSE_PMURHASH=1 -DLETO_TLS=1
    "$work/generated/rddleto.c" "$leto"/source/client/{letocl,leto1,letomgmn,letosqlt,letovf}.c
    "$leto"/source/common/{blowfish,common_c,lz4net,PMurHash,letotls,letoscram}.c "$leto/source/3rd/lz4/lib/lz4.c")

prepare_extras() {
    local target=$1
    local module="$target/src/androidextras"
    mkdir -p "$module"
    cp "$project/scripts/harbour-extras/Makefile" "$module/Makefile"
    cp -p "$target"/contrib/hbtip/*.{c,prg,ch} "$module/"
    cp -p "$target"/contrib/hbnetio/{netiocli.c,netio.h,hbnetio.ch} "$module/"
    cp -p "$target"/contrib/hbssl/{hbssl.ch,hbssl.hbx} "$module/"
    if ! grep -q '^      DYNDIRLIST_BASE += src/androidextras$' "$target/src/Makefile"; then
        sed -e 's|^      export DYNDIRLIST_BASE$|      DYNDIRLIST_BASE += src/androidextras\
      export DYNDIRLIST_BASE|' \
            -e 's|^         DIRS += dynlib{|         DIRS += androidextras dynlib{androidextras,|' \
            "$target/src/Makefile" > "$target/src/Makefile.hdroid"
        mv "$target/src/Makefile.hdroid" "$target/src/Makefile"
    fi
    if ! grep -q '^HB_DYN_LIBS += hbandroidextras$' "$target/config/lib.mk"; then
        sed '/^# Added only for hbpp/i\
HB_DYN_LIBS += hbandroidextras\
' "$target/config/lib.mk" > "$target/config/lib.mk.hdroid"
        mv "$target/config/lib.mk.hdroid" "$target/config/lib.mk"
        touch "$module/"*.c "$module/"*.prg
    fi
}

api=24
abis=(arm64-v8a armeabi-v7a x86_64 x86)
if (( $# > 0 )); then
    abis=("$@")
fi
output="$work/jniLibs-$(IFS=-; echo "${abis[*]}")"
for abi in "${abis[@]}"; do
    case $abi in
        arm64-v8a) triple=aarch64-linux-android; cpu=arm64 ;;
        armeabi-v7a) triple=armv7a-linux-androideabi; cpu=arm ;;
        x86_64) triple=x86_64-linux-android; cpu=x86_64 ;;
        x86) triple=i686-linux-android; cpu=x86 ;;
        *) echo "ABI inválida: $abi" >&2; exit 1 ;;
    esac
    target="$work/$abi-$revision"
    cc="$tools/$triple$api-clang"
    prepare_source "$target"
    python3 "$project/scripts/patch-sddpg-android.py" "$target/contrib/sddpg/core.c"
    prepare_extras "$target"
    "$make_command" -C "$target/src" -j"$jobs" HB_PLATFORM=android HB_COMPILER=clang HB_CPU="$cpu" \
        HB_BUILD_PARTS=lib HB_BUILD_3RDEXT=no HB_BUILD_DYN=yes HB_BUILD_STRIP=no \
        HB_HOST_BIN="$host_bin" HB_MT=yes CC="$cc" DY="$cc" LD="$cc" AR="$tools/llvm-ar" \
        HB_USER_PRGFLAGS="-i$target/src/androidextras" \
        HB_USER_DFLAGS="-Wl,--no-undefined,-z,max-page-size=16384"
    harbour=$(find "$target/lib" "$target/bin" -name libharbour.so -type f -print 2>/dev/null | sed -n '1p') || true
    [[ -s "$harbour" ]] || { echo "libharbour.so ausente para $abi." >&2; exit 1; }
    mkdir -p "$output/$abi"
    install -m 755 "$harbour" "$output/$abi/libharbour.so"
    openssl="$work/openssl-3.5.10-$abi"
    "$project/scripts/build-openssl-android.sh" "$work" "$ndk" "$tag" "$abi"
    if [[ -z ${HDROID_SQL_SDK:-} && ( ",$sql_drivers," == *,PG,* || ",$sql_drivers," == *,MY,* ) ]]; then
        "$project/scripts/build-sql-clients-android.sh" "$work" "$ndk" "$tag" "$abi"
    fi
    # SQLMIX and SQLBASE are part of the Harbour distribution. Native
    # native SDDs are built only against the supplied Android SDK for this ABI.
    sql_sources=("$target/contrib/rddsql/sqlbase.c" "$target/contrib/rddsql/sqlmix.c")
    sql_flags=(-I"$target/contrib/rddsql")
    sql_libs=()
    sql_manifest="$work/$abi-sql-libs.txt"
    if [[ -f "$sql_manifest" ]]; then
        while IFS= read -r name; do
            [[ "$name" =~ ^lib[a-zA-Z0-9_+.-]+\.so$ && "$name" != libharbour.so && "$name" != libh4droid.so ]] || exit 1
            rm -f "$output/$abi/$name"
        done < "$sql_manifest"
        rm -f "$sql_manifest"
    fi
    if [[ -n "$sql_drivers" ]]; then
        sdk="$sql_sdk/$abi"
        sql_flags+=(-I"$sdk/include")
        for driver in "${requested_drivers[@]}"; do
            case "$driver" in
                PG) module=sddpg; library=libpq.so; header=libpq-fe.h ;;
                MY) module=sddmy; library=libmariadb.so; header=mysql.h ;;
                OCI) module=sddoci; library=libocilib.so; header=ocilib.h ;;
                *) echo "Driver SQL inválido: $driver" >&2; exit 1 ;;
            esac
            [[ -f "$sdk/include/$header" && -f "$sdk/lib/$library" ]] || {
                echo "SDK $abi/$driver requer include/$header e lib/$library." >&2; exit 1;
            }
            sql_sources+=("$target/contrib/$module/core.c")
            sql_libs+=("$sdk/lib/$library")
        done
        shopt -s nullglob
        sdk_libs=("$sdk"/lib/*.so)
        : > "$sql_manifest"
        for lib in "${sdk_libs[@]}"; do
            name=$(basename "$lib")
            [[ "$name" =~ ^lib[a-zA-Z0-9_+.-]+\.so$ && "$name" != libharbour.so && "$name" != libh4droid.so ]] || {
                echo "Nome de biblioteca SQL inválido: $name" >&2; exit 1;
            }
            dynamic=$("$tools/llvm-readelf" -d "$lib")
            [[ "$dynamic" == *"(SONAME)"*"[$name]"* ]] || {
                echo "SONAME deve ser $name: $lib" >&2; exit 1;
            }
            printf '%s\n' "$name" >> "$sql_manifest"
            install -m 755 "$lib" "$output/$abi/$name"
        done
    fi
    "$cc" -shared -fPIC -O2 -I"$target/include" "${sql_flags[@]}" "${sql_sources[@]}" -I"$openssl/include" \
        -I"$work/openssl-source-3.5.10/include" "${bridge[@]}" \
        "${generated[@]}" -L"$output/$abi" -lharbour \
        "${sql_libs[@]}" "$openssl/libssl.a" "$openssl/libcrypto.a" -ldl \
        -Wl,--no-undefined,-z,max-page-size=16384,-soname,libh4droid.so \
        -o "$output/$abi/libh4droid.so"
done
