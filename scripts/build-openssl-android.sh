#!/usr/bin/env bash
set -euo pipefail
work=$1 ndk=$2 tag=$3 abi=$4
revision=938b2b47eb2a7c2d12fd0f23aa14b560249883ca
src="$work/openssl-source-3.5.10"
out="$work/openssl-3.5.10-$abi"
case "$abi" in
    arm64-v8a) target=android-arm64 ;;
    armeabi-v7a) target=android-arm ;;
    x86_64) target=android-x86_64 ;;
    x86) target=android-x86 ;;
    *) echo "ABI inválida: $abi" >&2; exit 1 ;;
esac
if [[ ! -d "$src/.git" ]]; then
    git clone --depth 1 --branch openssl-3.5.10 https://github.com/openssl/openssl.git "$src"
fi
[[ $(git -C "$src" rev-parse HEAD) == "$revision" ]] || {
    echo "Revisão inesperada do OpenSSL." >&2; exit 1;
}
if [[ -s "$out/libssl.a" && -s "$out/libcrypto.a" && -f "$out/include/openssl/opensslv.h" ]]; then
    exit 0
fi
mkdir -p "$out"
export ANDROID_NDK_ROOT="$ndk"
export PATH="$ndk/toolchains/llvm/prebuilt/$tag/bin:$PATH"
cd "$out"
perl "$src/Configure" "$target" -D__ANDROID_API__=24 no-shared no-tests no-module no-legacy -fPIC
make -j"${JOBS:-4}" build_libs
