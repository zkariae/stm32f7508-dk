<!-- SPDX-License-Identifier: MIT -->
<!--
****************************
\file       stm32f7508-dk/board/docs/cmake_template/README.md
\brief      How to start a project from the CMake template.

\author     Z. BEN-AKKA
\version    2.0
\date       07/12/2026

\section cmake_template_readme_version_history Version history
| Version | Date       | Author      | Description                               |
|:-------:|:----------:|:------------|:------------------------------------------|
| 1.0     | 07/12/2026 | Z. BEN-AKKA | Initial version.                          |
| 2.0     | 07/12/2026 | Z. BEN-AKKA | Top-level template: add_image() and APPS. |
****************************
-->

# CMake template of a project

`CMakeLists.txt` of this folder is the top-level `CMakeLists.txt` of a
project. It is copied to the project root (`my-app/CMakeLists.txt`); it is not
built where it is. It defines `add_image()` and adds each application of
`APPS` with `add_subdirectory(apps/<app>)`. Internal flash only (64 KB at
`0x08000000`).

## Layout

```
my-app/
├── CMakeLists.txt          copied from this folder
├── apps/
│   └── app01/
│       ├── CMakeLists.txt  one add_image() line
│       └── main.c
└── stm32f7508-dk/          this repository, as a submodule
```

The template finds the board next to it (`stm32f7508-dk/`).

## Start a project

From `my-app/`:

```sh
git submodule add https://github.com/zkariae/stm32f7508-dk.git stm32f7508-dk
cp stm32f7508-dk/board/docs/cmake_template/CMakeLists.txt .
mkdir -p apps/app01
```

Then write `apps/app01/CMakeLists.txt` with one line:

```cmake
add_image(app01 SOURCES main.c MODULES delay gpio led)
```

## What to change

| Where                           | What |
|:--------------------------------|:-----|
| `set(APPS app01)`, top-level file | The application folders of `apps/`, each with its `CMakeLists.txt` |
| `add_image(<name> …)`           | The name, used for the targets and the build folder |
| `SOURCES`                       | The `.c` files of the application, at least one; without any, "no SOURCES" stops the configuration |
| `MODULES`                       | The drivers of `board/common` by folder name (for example `uart`, `ltdc`); an unknown name stops the configuration |

## Add an application

Create `apps/app02/` with its `main.c` and its `CMakeLists.txt`
(`add_image(app02 …)`), then add `app02` to `APPS`.

## Build and flash

From `my-app/`:

```sh
cmake -S . -B build                          # configure, once
cmake --build build                          # build every application
cmake --build build --target app01-flash     # build and flash with the ST-LINK
cmake --build build --target app01-dfu       # or over USB DFU, USER held at reset
cmake --build build --target app01-size      # flash and RAM usage
cmake --build build --target reset           # restart the board
```

The outputs are `build/app01/app01.elf`, `.map` and `.bin`.

`project()` takes its name from the variable `APP`, which the template does
not set. Pass it at configuration if wanted:
`cmake -S . -B build -DAPP=my-app`.

## What it builds

For each `add_image()`: the board sources (`startup.c`, `board.c`), then the
`SOURCES`, then the drivers, in that order, with `-Wall -Wextra -O2 -g3` and
the board options of [`board.cmake`](../../../board.cmake) (Cortex-M7, no C
library, `--gc-sections`).

The order and the options are those of `add_image()` of
stm32f7508-dk-baremetal for an image in internal flash.

## Limits

Internal flash only. An application run in place from the QSPI needs a
bootloader and two images: see `add_image()` and `add_group()` in
stm32f7508-dk-baremetal (`cmake/images.cmake`).

The requirements are those of the board README: `arm-none-eabi-gcc`, CMake
3.21 or later, and OpenOCD for flashing. See
[Requirements](../../../README.md#requirements).
