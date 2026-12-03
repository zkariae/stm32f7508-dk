<!-- SPDX-License-Identifier: MIT -->
<!-- Doxygen main page (Z. BEN-AKKA, 03/12/2026, command to open the documentation); images live in board/docs/images. -->

# STM32F7508-DK bare-metal {#mainpage}

C firmware for the STM32F7508-DK discovery board (STM32F750N8, Cortex-M7),
written at register level: no HAL, no CMSIS, no CubeMX.

\image html architecture.svg "Firmware layers"

## Applications

| Application            | What it shows                                                  |
|:-----------------------|:---------------------------------------------------------------|
| 01-blink               | GPIO output, busy-wait delay                                   |
| 02-clock               | 216 MHz PLL with over-drive, SysTick                           |
| 03-uart                | USART1 console on the ST-LINK virtual COM port                 |
| 04-lcd-backlight       | LCD panel and backlight power-up                               |
| 05-lcd-init            | LTDC timings and background colour                             |
| 06-lcd-layer           | RGB565 framebuffer on LTDC layer 1                             |
| 07-lcd-logo            | Palette-indexed logo, frame drawn before the panel is lit      |
| 08-custombootloader    | Bootloader running an application in place from QSPI flash     |
| 09-securebootloader    | Same, starting the application only if its SHA-256 matches     |
| 07-lcd-logo-xip        | 07-lcd-logo at 216 MHz, run in place from QSPI by the 08 bootloader |
| 10-touch-paint         | Finger painting with the touch panel, run in place from QSPI by the 08 bootloader |
| 11-text-console        | Text received on the UART shown on the LCD, run in place from QSPI by the 08 bootloader |

Each application has its own page under \ref applications "Applications".

## Shared code

The code has two sides:

- **The main repository**: what is built, and how it is tested.
  - `dev/apps/`: the \ref applications "applications" above,
    one `main.c` each.
  - `tests/`: the HIL bench firmware and the host tests.
  - `CMakeLists.txt` (the root one, and one per application and test
    image), `cmake/`, `CMakePresets.json`: the images, their sources,
    modules and memories, one preset per board.
- **`stm32f7508-dk/`** (one folder per board, a Git submodule): the board,
  and the code every application builds on.
  - `board.cmake`: board sources, memories (flash, QSPI) and the recipes
    (compile, link, flash, DFU, reset) called by the root `CMakeLists.txt`;
    `toolchain.cmake`: the arm-none-eabi tools.
  - `mcu.h`: registers and bit fields of the microcontroller (RM0385).
  - `board.h`, `board.c`: pins, LCD panel, QSPI flash, and the descriptors
    passed to the drivers (`BOARD_LED_LD1`, `BOARD_UART_VCP`...).
  - `startup.c`, `linker/`: vector table, reset handler, memory layout.
    `mcu.h`, `board.h`, `board.c` and `startup.c` form the \ref board "Board"
    group.
  - `board/common/`: generic \ref drivers "drivers" (`gpio`, `led`, `uart`,
    `rcc`, `delay`, `ltdc`, `fb`, `qspi`, `boot`, `i2c`, `touch`), the
    hardware they drive is a parameter; \ref text "text" modules (`font`,
    `text`, `terminal`); `defines.h` holds the project-wide return codes.
  - `board/scripts/`, `board/tools/`, `board/docs/`: formatting,
    documentation, [host tools](namespaces.html).

## Build

One CMake preset per board folder; the build folder is `work/build/<board>`.

```sh
cmake --preset stm32f7508-dk                                          # configure, once
cmake --build --preset stm32f7508-dk --target 01-blink                # build one application
cmake --build --preset stm32f7508-dk --target 01-blink-flash          # build and flash it with the ST-LINK
cmake --build --preset stm32f7508-dk --target 07-lcd-logo-xip-flash   # flash the logo to QSPI, then the 08 bootloader
cmake --build --preset stm32f7508-dk --target reset                   # restart: one boot, one logo
cmake --build --preset stm32f7508-dk --target documentation           # this documentation, in work/doc/html
explorer.exe "$(wslpath -w work/doc/html/index.html)"                 # open it in the Windows browser (WSL)
```
