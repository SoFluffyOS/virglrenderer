#!/bin/bash
# Builds virglrenderer's test server for Android, from the sources in src/ and
# the changes in patches/, into jniLibs/<abi>/libvirgl.so. It is a program; the
# name is the one Android installs into an app's nativeLibraryDir.
#
# Needs: Linux or macOS, the Android NDK 28.2.13676358 (NDK=...), meson, ninja,
# pkg-config, and python3 with PyYAML (PYTHON=... for another one).
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
case "$(uname)" in
  Darwin) host=darwin-x86_64 sdk="$HOME/Library/Android/sdk" ;;
  *) host=linux-x86_64 sdk="$HOME/Android/Sdk" ;;
esac
NDK="${NDK:-$sdk/ndk/28.2.13676358}"
BIN="$NDK/toolchains/llvm/prebuilt/$host/bin"
API=26
WORK="${WORK:-$HERE/.build}"

(cd "$HERE/src" && shasum -a 256 -c SHA256SUMS >/dev/null)

rm -rf "$WORK" && mkdir -p "$WORK/bin"
# virglrenderer's own scripts start "python3".
printf '#!/bin/sh\nexec "%s" "$@"\n' "$(command -v "${PYTHON:-python3}")" > "$WORK/bin/python3"
chmod +x "$WORK/bin/python3"
export PATH="$WORK/bin:$PATH"
python3 -c 'import yaml'

tar -xzf "$HERE/src/libepoxy-1.5.10.tar.gz" -C "$WORK"
tar -xzf "$HERE/src/virglrenderer-1.3.0.tar.gz" -C "$WORK"
for change in "$HERE"/patches/*.patch; do
  patch -s -p1 -d "$WORK/virglrenderer-1.3.0" < "$change"
done

for target in aarch64:arm64-v8a armv7a:armeabi-v7a x86_64:x86_64; do
  arch="${target%%:*}"
  abi="${target#*:}"
  case "$arch" in
    armv7a) triple=armv7a-linux-androideabi family=arm ;;
    *) triple=$arch-linux-android family=$arch ;;
  esac
  root="$WORK/$abi"
  mkdir -p "$root"
  # The paths of this computer stay out of the program. 16 KB pages: Android 15
  # and later run on devices with them, and Play asks for them.
  cat > "$root/cross.ini" <<INI
[binaries]
c = '$BIN/$triple$API-clang'
cpp = '$BIN/$triple$API-clang++'
ar = '$BIN/llvm-ar'
strip = '$BIN/llvm-strip'
pkg-config = '$(command -v pkg-config)'
[built-in options]
c_args = ['-ffile-prefix-map=$WORK=.', '-I$HERE/shim']
c_link_args = ['-llog', '-Wl,-z,max-page-size=16384', '-Wl,--build-id=none']
[properties]
pkg_config_libdir = '$root/lib/pkgconfig'
[host_machine]
system = 'android'
cpu_family = '$family'
cpu = '$arch'
endian = 'little'
INI
  # libepoxy finds GL's functions. EGL only: Android has no GLX.
  meson setup "$root/epoxy" "$WORK/libepoxy-1.5.10" --cross-file "$root/cross.ini" \
    --prefix "$root" --libdir lib --buildtype release --default-library static \
    -Dglx=no -Degl=yes -Dx11=false -Dtests=false > "$root/epoxy.log"
  ninja -C "$root/epoxy" install >> "$root/epoxy.log"
  meson setup "$root/virgl" "$WORK/virglrenderer-1.3.0" --cross-file "$root/cross.ini" \
    --prefix "$root" --libdir lib --buildtype release --default-library static \
    -Dplatforms=egl > "$root/virgl.log"
  ninja -C "$root/virgl" >> "$root/virgl.log"
  mkdir -p "$HERE/jniLibs/$abi"
  "$BIN/llvm-strip" -o "$HERE/jniLibs/$abi/libvirgl.so" "$root/virgl/vtest/virgl_test_server"
  echo "built $abi"
done

(cd "$HERE" && find jniLibs -name "*.so" | sort | xargs shasum -a 256 > jniLibs.sha256)
rm -rf "$WORK"
