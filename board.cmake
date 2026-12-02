# SPDX-License-Identifier: MIT
# /*!
# ****************************
# \file       stm32f7508-dk/board.cmake
# \brief      STM32F7508-DK build for CMake: board files, memories and recipes.
#
# \author     Z. BEN-AKKA
# \version    1.0
# \date       02/12/2026
#
# \details
#   Included by the CMakeLists.txt of the main repository, which declares the
#   images and calls the functions below; nothing here depends on them. The
#   toolchain comes from toolchain.cmake of this folder. Every board provides
#   the same names:
#     BOARD_DIR, BOARD_TOOLS                      this folder, its host tools
#     BOARD_SRCS                                  sources linked into every image
#     BOARD_MEMORIES, BOARD_DEFAULT_MEMORY        where an image can live
#     MEMORY_<m>_LDSCRIPT, _ADDR, _OPENOCD, _DFU  how it is linked and reached
#     board_compile, board_link, board_bin        build recipes
#     board_flash, board_dfu, board_reset,        programming targets
#     board_reset_sw
#     board_size, board_disasm, board_sections    inspection targets
#   The project-wide options (warnings, optimisation, the drivers) are the
#   main repository's, not the board's.
#
# \section board_cmake_version_history Version history
# | Version | Date       | Author      | Description      |
# |:-------:|:----------:|:------------|:-----------------|
# | 1.0     | 02/12/2026 | Z. BEN-AKKA | Initial version. |
# ****************************
# */

include_guard(GLOBAL)

set(BOARD_DIR   ${CMAKE_CURRENT_LIST_DIR})
set(BOARD_TOOLS ${BOARD_DIR}/board/tools)

####################################################################
# Compiler and linker options
####################################################################

# Cortex-M7. -mfloat-abi=soft is explicit on purpose: the M7 has an FPU, but
# the coprocessor is never enabled, so any VFP instruction would fault.
set(BOARD_ARCH -mcpu=cortex-m7 -mthumb -mfloat-abi=soft)

# Freestanding code, no C library; one section per function so that the
# link drops what is unused. mcu.h and board.h come from this folder.
set(BOARD_COMPILE_OPTIONS ${BOARD_ARCH} -ffunction-sections -fdata-sections -nostdlib -ffreestanding)
set(BOARD_LINK_OPTIONS    ${BOARD_ARCH} -nostdlib -Wl,--gc-sections)

# Linked into every image, first
set(BOARD_SRCS ${BOARD_DIR}/startup.c ${BOARD_DIR}/board.c)

####################################################################
# Memories
####################################################################

# Memories an image can be linked into
set(BOARD_MEMORIES       flash qspi)
set(BOARD_DEFAULT_MEMORY flash)

# Internal flash, 64 KB; also reachable by the ST ROM bootloader (USB DFU)
set(MEMORY_flash_LDSCRIPT ${BOARD_DIR}/linker/internal-flash.ld)
set(MEMORY_flash_ADDR     0x08000000)
set(MEMORY_flash_OPENOCD  -f interface/stlink.cfg -f target/stm32f7x.cfg)
set(MEMORY_flash_DFU      YES)

# N25Q128A QSPI flash, 16 MB, executed in place once a bootloader maps it.
# The OpenOCD board config adds the stmqspi bank and sets up the QSPI pins.
set(MEMORY_qspi_LDSCRIPT ${BOARD_DIR}/linker/qspi.ld)
set(MEMORY_qspi_ADDR     0x90000000)
set(MEMORY_qspi_OPENOCD  -f board/stm32f746g-disco.cfg)
set(MEMORY_qspi_DFU      NO)

set(BOARD_OPENOCD ${MEMORY_flash_OPENOCD})

# Stops the configuration on a memory this board does not have
function(board_check_memory memory)
  if(NOT memory IN_LIST BOARD_MEMORIES)
    message(FATAL_ERROR "board: unknown memory '${memory}' (memories: ${BOARD_MEMORIES})")
  endif()
endfunction()

####################################################################
# Build recipes
####################################################################

# Board options and include folder for the objects of an image target
function(board_compile target)
  target_compile_options(${target} PRIVATE ${BOARD_COMPILE_OPTIONS})
  target_include_directories(${target} PRIVATE ${BOARD_DIR})
endfunction()

# Link an image target for a memory, with a map file; print its size
function(board_link target memory map)
  board_check_memory(${memory})
  set(ldscript ${MEMORY_${memory}_LDSCRIPT})
  target_link_options(${target} PRIVATE ${BOARD_LINK_OPTIONS} "SHELL:-T ${ldscript}" -Wl,-Map=${map})
  set_property(TARGET ${target} APPEND PROPERTY LINK_DEPENDS ${ldscript})
  add_custom_command(TARGET ${target} POST_BUILD
    COMMAND ${BOARD_SIZE} $<TARGET_FILE:${target}>
    VERBATIM)
endfunction()

# Raw binary from the ELF of an image target: a custom command whose output
# is the binary
function(board_bin target bin)
  add_custom_command(OUTPUT ${bin}
    COMMAND ${CMAKE_OBJCOPY} -O binary $<TARGET_FILE:${target}> ${bin}
    DEPENDS ${target}
    VERBATIM)
endfunction()

####################################################################
# Programming targets
####################################################################

# OpenOCD runs as the user: the udev rule shipped with OpenOCD
# (60-openocd.rules) gives the ST-LINK to the plugdev group, so the user must
# be in plugdev. No sudo, so automated test runs need no password.

# Target <name>: program a binary into a memory with the ST-LINK
function(board_flash name bin memory)
  board_check_memory(${memory})
  add_custom_target(${name}
    COMMAND openocd ${MEMORY_${memory}_OPENOCD} -c "program ${bin} ${MEMORY_${memory}_ADDR} verify reset exit"
    DEPENDS ${bin}
    VERBATIM)
endfunction()

# Target <name>: program a binary over USB, through the ST ROM bootloader
# (DFU memories only)
function(board_dfu name bin memory)
  board_check_memory(${memory})
  if(NOT MEMORY_${memory}_DFU)
    message(FATAL_ERROR "board: memory '${memory}' cannot be programmed over DFU")
  endif()
  add_custom_target(${name}
    COMMAND python3 ${BOARD_TOOLS}/dfu.py --address ${MEMORY_${memory}_ADDR} ${bin}
    DEPENDS ${bin}
    VERBATIM)
endfunction()

# Target <name>: reset the board without reprogramming it
function(board_reset name)
  add_custom_target(${name}
    COMMAND openocd ${BOARD_OPENOCD} -c "init; reset; exit"
    VERBATIM)
endfunction()

# Target <name>: software reset, SYSRESETREQ in the Cortex-M7 AIRCR (VECTKEY
# 0x05FA). The core also pulls NRST, so RCC_CSR reports SFTRSTF and PINRSTF.
function(board_reset_sw name)
  add_custom_target(${name}
    COMMAND openocd ${BOARD_OPENOCD} -c "init; mww 0xE000ED0C 0x05FA0004; exit"
    VERBATIM)
endfunction()

####################################################################
# Inspection targets
####################################################################

# Target <name>: flash and RAM usage of an image target
function(board_size name target)
  add_custom_target(${name} COMMAND ${BOARD_SIZE} $<TARGET_FILE:${target}> VERBATIM)
  add_dependencies(${name} ${target})
endfunction()

# Target <name>: disassembly of an image target
function(board_disasm name target)
  add_custom_target(${name} COMMAND ${CMAKE_OBJDUMP} -d $<TARGET_FILE:${target}> VERBATIM)
  add_dependencies(${name} ${target})
endfunction()

# Target <name>: section addresses of an image target
function(board_sections name target)
  add_custom_target(${name} COMMAND ${CMAKE_OBJDUMP} -h $<TARGET_FILE:${target}> VERBATIM)
  add_dependencies(${name} ${target})
endfunction()
