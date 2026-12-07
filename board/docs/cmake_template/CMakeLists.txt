# SPDX-License-Identifier: MIT
# /*!
# ****************************
# \file       stm32f7508-dk/board/docs/cmake_template/CMakeLists.txt
# \brief      Top-level template of a project with applications in internal flash.
#
# \author     Z. BEN-AKKA
# \version    2.0
# \date       07/12/2026
#
# \details
#   Not built where it is: copy it to the root of a project, then list the
#   applications in APPS:
#     my-app/CMakeLists.txt              this file
#     my-app/apps/app01/CMakeLists.txt   add_image(app01 SOURCES main.c MODULES delay gpio led)
#     my-app/apps/app01/main.c
#     my-app/stm32f7508-dk/              the board, as a submodule
#   From my-app:
#     cmake -S . -B build                                  configure
#     cmake --build build                                  build every application
#     cmake --build build --target app01-flash             build and flash (ST-LINK)
#   add_image() builds what add_image() of stm32f7508-dk-baremetal builds for
#   an image in internal flash: the board sources, the SOURCES, then the
#   drivers, in that order, with the same options. Images in QSPI behind a
#   bootloader are not covered.
#
# \section cmake_template_version_history Version history
# | Version | Date       | Author      | Description                                |
# |:-------:|:----------:|:------------|:-------------------------------------------|
# | 1.0     | 07/12/2026 | Z. BEN-AKKA | Initial version.                           |
# | 2.0     | 07/12/2026 | Z. BEN-AKKA | Top-level template: add_image() and APPS.  |
# ****************************
# */

cmake_minimum_required(VERSION 3.21)

####################################################################
# To change
####################################################################

# Applications, folders of apps/ with a CMakeLists.txt
set(APPS app01)

####################################################################
# Board
####################################################################

# The board submodule, next to this file
set(BOARD_PATH ${CMAKE_CURRENT_SOURCE_DIR}/stm32f7508-dk)

# The board's toolchain, never the host compiler; set before project()
if(NOT CMAKE_TOOLCHAIN_FILE)
  set(CMAKE_TOOLCHAIN_FILE ${BOARD_PATH}/toolchain.cmake)
endif()

project(${APP} LANGUAGES C)

include(${BOARD_PATH}/board.cmake)

####################################################################
# Images
####################################################################

# add_image(<name> SOURCES <files>... [MODULES <drivers>...])
# Links the board sources, the SOURCES, then the drivers, in that order,
# into an image in internal flash.
function(add_image name)
  cmake_parse_arguments(PARSE_ARGV 1 IMG "" "" "SOURCES;MODULES")
  if(NOT IMG_SOURCES)
    message(FATAL_ERROR "add_image(${name}): no SOURCES")
  endif()

  set(common ${BOARD_DIR}/board/common)

  set(module_srcs "")
  foreach(module IN LISTS IMG_MODULES)
    set(file ${common}/${module}/${module}.c)
    if(NOT EXISTS ${file})
      message(FATAL_ERROR "${name}: module '${module}' not found (${file})")
    endif()
    list(APPEND module_srcs ${file})
  endforeach()

  set(out ${CMAKE_BINARY_DIR}/${name})
  set(elf ${name}-elf)
  set(bin ${out}/${name}.bin)

  add_executable(${elf} ${BOARD_SRCS} ${IMG_SOURCES} ${module_srcs})
  set_target_properties(${elf} PROPERTIES
    OUTPUT_NAME ${name}
    SUFFIX .elf
    RUNTIME_OUTPUT_DIRECTORY ${out})

  board_compile(${elf})
  target_compile_options(${elf} PRIVATE -Wall -Wextra -O2 -g3)
  target_include_directories(${elf} PRIVATE ${common})
  board_link(${elf} flash ${out}/${name}.map)

  board_bin(${elf} ${bin})
  add_custom_target(${name} ALL DEPENDS ${bin})

  board_flash(${name}-flash ${bin} flash)
  board_dfu(${name}-dfu ${bin} flash)
  board_size(${name}-size ${elf})
endfunction()

####################################################################
# Applications and board targets
####################################################################

foreach(app IN LISTS APPS)
  add_subdirectory(apps/${app})
endforeach()

board_reset(reset)
