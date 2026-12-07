# SPDX-License-Identifier: MIT
# /*!
# ****************************
# \file       stm32f7508-dk/board/docs/cmake_template/CMakeLists.txt
# \brief      Template of the CMakeLists.txt of one application, in internal flash.
#
# \author     Z. BEN-AKKA
# \version    1.0
# \date       07/12/2026
#
# \details
#   Not built where it is: copy it next to the main.c of an application,
#   then change APP (and MODULES if main.c uses other drivers):
#     my-app/apps/app01/CMakeLists.txt   this file
#     my-app/apps/app01/main.c
#     my-app/stm32f7508-dk/              the board, as a submodule
#   From my-app:
#     cmake -S apps/app01 -B build/app01                      configure
#     cmake --build build/app01                               build
#     cmake --build build/app01 --target app01-flash          build and flash (ST-LINK)
#   Builds what add_image() of stm32f7508-dk-baremetal builds for an image in
#   internal flash: the board sources, main.c, then the drivers, in that
#   order, with the same options. Images in QSPI behind a bootloader are not
#   covered. See README.md of this folder.
#
# \section cmake_template_version_history Version history
# | Version | Date       | Author      | Description      |
# |:-------:|:----------:|:------------|:-----------------|
# | 1.0     | 07/12/2026 | Z. BEN-AKKA | Initial version. |
# ****************************
# */

cmake_minimum_required(VERSION 3.21)

####################################################################
# To change
####################################################################

# Application name: targets <APP>, <APP>-flash, <APP>-dfu, <APP>-size
set(APP app01)

# Drivers of board/common that main.c uses
set(MODULES delay gpio led)

####################################################################
# Board
####################################################################

# The board submodule, two levels up: my-app/stm32f7508-dk
set(BOARD_PATH ${CMAKE_CURRENT_SOURCE_DIR}/../../stm32f7508-dk)

# The board's toolchain, never the host compiler; set before project()
if(NOT CMAKE_TOOLCHAIN_FILE)
  set(CMAKE_TOOLCHAIN_FILE ${BOARD_PATH}/toolchain.cmake)
endif()

project(${APP} LANGUAGES C)

include(${BOARD_PATH}/board.cmake)

####################################################################
# Image
####################################################################

set(common ${BOARD_DIR}/board/common)

set(module_srcs "")
foreach(module IN LISTS MODULES)
  set(file ${common}/${module}/${module}.c)
  if(NOT EXISTS ${file})
    message(FATAL_ERROR "${APP}: module '${module}' not found (${file})")
  endif()
  list(APPEND module_srcs ${file})
endforeach()

set(out ${CMAKE_BINARY_DIR}/${APP})
set(elf ${APP}-elf)
set(bin ${out}/${APP}.bin)

# Board sources first, then the application, then the drivers
add_executable(${elf} ${BOARD_SRCS} main.c ${module_srcs})
set_target_properties(${elf} PROPERTIES
  OUTPUT_NAME ${APP}
  SUFFIX .elf
  RUNTIME_OUTPUT_DIRECTORY ${out})

board_compile(${elf})
target_compile_options(${elf} PRIVATE -Wall -Wextra -O2 -g3)
target_include_directories(${elf} PRIVATE ${common})
board_link(${elf} flash ${out}/${APP}.map)

board_bin(${elf} ${bin})
add_custom_target(${APP} ALL DEPENDS ${bin})

####################################################################
# Board targets
####################################################################

board_flash(${APP}-flash ${bin} flash)
board_dfu(${APP}-dfu ${bin} flash)
board_size(${APP}-size ${elf})
board_reset(reset)
