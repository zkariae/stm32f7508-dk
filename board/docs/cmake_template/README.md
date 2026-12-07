<!-- SPDX-License-Identifier: MIT -->
<!--
****************************
\file       stm32f7508-dk/board/docs/cmake_template/README.md
\brief      How to start an application from the CMake template.

\author     Z. BEN-AKKA
\version    1.0
\date       07/12/2026

\section cmake_template_readme_version_history Version history
| Version | Date       | Author      | Description      |
|:-------:|:----------:|:------------|:-----------------|
| 1.0     | 07/12/2026 | Z. BEN-AKKA | Initial version. |
****************************
-->

# CMake template of an application

`CMakeLists.txt` of this folder is a complete CMake project for one
application in the internal flash (64 KB at `0x08000000`). It is copied next
to the application's `main.c`; it is not built where it is.

## Layout

```
my-app/
├── apps/
│   └── app01/
│       ├── CMakeLists.txt   copied from this folder
│       └── main.c
└── stm32f7508-dk/           this repository, as a submodule
```

The template finds the board two folders up (`../../stm32f7508-dk`), so it
must stay at `apps/<app>/`.

## Start an application

From `my-app/`:

```sh
git submodule add https://github.com/zkariae/stm32f7508-dk.git stm32f7508-dk
mkdir -p apps/app01
cp stm32f7508-dk/board/docs/cmake_template/CMakeLists.txt apps/app01/
```

Then edit two lines of the copy:

| Line                      | Change it to |
|:--------------------------|:-------------|
| `set(APP app01)`          | The application name, used for the targets and the build folder |
| `set(MODULES delay gpio led)` | The drivers of `board/common` that `main.c` uses, by folder name (for example `uart`, `ltdc`); an unknown name stops the configuration |

A second application is a copy of the folder with another `APP`.

## Build and flash

From `my-app/`:

```sh
cmake -S apps/app01 -B build/app01                   # configure, once
cmake --build build/app01                            # build
cmake --build build/app01 --target app01-flash       # build and flash with the ST-LINK
cmake --build build/app01 --target app01-dfu         # or over USB DFU, USER held at reset
cmake --build build/app01 --target app01-size        # flash and RAM usage
cmake --build build/app01 --target reset             # restart the board
```

The outputs are `build/app01/app01/app01.elf`, `.map` and `.bin`.

## What it builds

The board sources (`startup.c`, `board.c`), then `main.c`, then the drivers,
in that order, with `-Wall -Wextra -O2 -g3` and the board options of
[`board.cmake`](../../../board.cmake) (Cortex-M7, no C library,
`--gc-sections`).

It builds the same image as `add_image()` of stm32f7508-dk-baremetal: built
from the `main.c` of 01-blink, the binary is byte-identical to that project's
`01-blink.bin`.

## Limits

Internal flash only. An application run in place from the QSPI needs a
bootloader and two images: see `add_image()` and `add_group()` in
stm32f7508-dk-baremetal (`cmake/images.cmake`).

The requirements are those of the board README: `arm-none-eabi-gcc`, CMake
3.21 or later, and OpenOCD for flashing. See
[Requirements](../../../README.md#requirements).
