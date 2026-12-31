# virglrenderer for Otter

[virglrenderer](https://gitlab.freedesktop.org/virgl/virglrenderer) built for Android, as Otter ships it. Linux programs in Otter's Debian draw 3D pictures with it on the phone's graphics chip. This repository holds the exact sources, the changes to them, the script that builds them, and the built programs. It is a submodule of Otter at `third_party/virglrenderer`.

| | |
| --- | --- |
| virglrenderer | 1.3.0, commit [`ca50e0088638`](https://gitlab.freedesktop.org/virgl/virglrenderer/-/commit/ca50e008863837e094747a69974dde3ae148aeaa). Source: `src/virglrenderer-1.3.0.tar.gz`, made with `git archive`, and the changes in `patches` |
| libepoxy | 1.5.10, commit [`c84bc9459357`](https://github.com/anholt/libepoxy/commit/c84bc9459357a40e46e2fec0408d04fbdde2c973), linked in statically. Source: `src/libepoxy-1.5.10.tar.gz`, made with `git archive` |
| Toolchain | Android NDK 28.2.13676358, API level 26 |
| ABIs | `arm64-v8a`, `armeabi-v7a`, `x86_64` |

`src/SHA256SUMS` lists the sources and `jniLibs.sha256` the built programs.

## How it works

Android's graphics drivers only work for Android's own programs, so Debian's Mesa can't use them. `libvirgl.so` is virglrenderer's test server, `virgl_test_server`. It is a program, and has that name because Android only installs `lib*.so` files into the folder an app may run programs from. Otter runs it beside Debian. In Debian, Mesa's `virpipe` driver sends it what a program draws, over a socket at `/tmp/.virgl_test`. The server draws that with Android's OpenGL ES and sends the picture back.

Programs then have OpenGL 3.3 and OpenGL ES 3.2, on a chip with OpenGL ES 3.2 and `GL_EXT_shader_framebuffer_fetch`. That was tried on a Pixel 7 (Mali-G710).

## The changes

1. The server makes its context on Android's one display. Before, it needed GBM, which Android doesn't have.
2. OpenGL ES can't leave out drawing by an occlusion query's result, which OpenGL 3.0 needs. The server reads the result and leaves the drawing out itself.
3. OpenGL 3.2 needs depth clipping that can be turned off. OpenGL ES can't do that, and **the server says it can**: a program that turns it off still has its picture clipped. Without this, GTK 3 and Flutter programs get no OpenGL at all.
4. OpenGL 3.3 needs blending with two colors from one shader. The server does that in the shader, by reading the picture so far. It was compared with Mesa's own renderer for every pair of factors on five kinds of picture, and no value was more than 2 of 255 off.

`shim` stands in for two headers of Android's platform that the NDK doesn't have.

## Build

On Linux or macOS, with the NDK, `meson`, `ninja`, `pkg-config`, and `python3` with PyYAML:

```sh
./build.sh
```

The same sources give the same files. `git diff jniLibs.sha256` shows whether a rebuild changed anything.

## Licenses

virglrenderer and libepoxy are both under the MIT license: [COPYING](COPYING) and [COPYING-libepoxy](COPYING-libepoxy). The patches, `shim` and `build.sh` are under the same terms as virglrenderer.
