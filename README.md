# stm32f7508-dk

Board support for the **STM32F7508-DK** discovery kit (STM32F750N8,
Cortex-M7 at up to 216 MHz) to write bare-metal C firmware at register
level: no HAL, no CMSIS, no CubeMX. It gives the register map, the board
wiring, the startup code, the linker scripts, generic drivers and a CMake
description of how to build and flash for this board.

## What's inside

| Path              | Role |
|:------------------|:-----|
| `mcu.h`           | STM32F750N8 registers, bit fields and memory map (RM0385) |
| `board.h`, `board.c` | Pins, LCD panel, QSPI flash, and the descriptors passed to the drivers (`BOARD_LED_LD1`, `BOARD_UART_VCP`...) |
| `startup.c`       | Vector table, reset handler, entry into the ROM DFU when USER is held at reset |
| `linker/`         | `internal-flash.ld` (64 KB at `0x08000000`), `qspi.ld` (execute in place at `0x90000000`) |
| `toolchain.cmake` | CMake toolchain file: the `arm-none-eabi` tools |
| `board.cmake`     | Board sources, memories and the `board_*` CMake functions (build, flash, DFU, reset) |
| `board/common/`   | Generic drivers: `boot`, `delay`, `fb`, `font`, `gpio`, `i2c`, `led`, `ltdc`, `qspi`, `rcc`, `terminal`, `text`, `touch`, `uart`; `defines.h` (return codes) |
| `board/tools/`    | Host tools: `dfu.py` (USB DFU), `fwhash.py`, `tamper.py`, `png2c.py`, `ttf2c.py` |
| `board/scripts/`  | `format_cxx.sh` (clang-format) and the Doxygen configuration |
| `board/docs/`     | Doxygen main page and images |
| `.clang-format`   | Code style |

A driver never names a pin: the hardware is a parameter, taken from the
descriptors of `board.h` (`LedInit(&BOARD_LED_LD1)`).

## Requirements

| Tool | Tested | For |
|:-----|:-------|:----|
| `arm-none-eabi-gcc` | 10.3.1 | Compiling |
| CMake | 3.22 (3.21 or later) | Building |
| OpenOCD | 0.11.0 | Flashing through the on-board ST-LINK |
| Python 3, `pyusb` | | `dfu.py`, flashing over USB DFU without the ST-LINK |
| Python 3, Pillow | | `png2c.py`, `ttf2c.py` (images and fonts to C) |
| clang-format 14, Doxygen | | Optional: formatting, documentation |

OpenOCD runs without sudo once the udev rule shipped with it
(`60-openocd.rules`) is installed and the user is in the `plugdev` group.

## Get it

In an existing project, as a Git submodule (recommended):

```sh
git submodule add https://github.com/zkariae/stm32f7508-dk.git stm32f7508-dk
```

On its own:

```sh
git clone https://github.com/zkariae/stm32f7508-dk.git
```

A project that already has it as a submodule is cloned with
`git clone --recurse-submodules <project>`, or with
`git submodule update --init` after a plain clone.

## Used by

[stm32f7508-dk-baremetal](https://github.com/zkariae/stm32f7508-dk-baremetal):
its applications, its hardware-in-the-loop bench and its CMake preset are
built on this repository (`cmake --preset stm32f7508-dk`, then
`cmake --build --preset stm32f7508-dk --target help`).

## License

MIT, see [LICENSE](LICENSE). The font glyphs of `board/common/font` are under
the SIL Open Font License 1.1 (`board/common/font/OFL.txt`).
