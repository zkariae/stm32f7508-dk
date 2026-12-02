# SPDX-License-Identifier: MIT
# /*!
# ****************************
# \file       stm32f7508-dk/toolchain.cmake
# \brief      CMake toolchain file: the arm-none-eabi GNU toolchain, bare metal.
#
# \author     Z. BEN-AKKA
# \version    1.0
# \date       02/12/2026
#
# \details
#   Given to CMake as CMAKE_TOOLCHAIN_FILE (the preset of the main repository
#   does it). It only names the cross tools; the CPU options are the board's
#   and live in board.cmake. There is no C library nor startup code at
#   configure time, so CMake tests the compiler by building a static
#   library instead of a program.
#
# \section toolchain_cmake_version_history Version history
# | Version | Date       | Author      | Description      |
# |:-------:|:----------:|:------------|:-----------------|
# | 1.0     | 02/12/2026 | Z. BEN-AKKA | Initial version. |
# ****************************
# */

# No operating system
set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR arm)

set(CMAKE_C_COMPILER arm-none-eabi-gcc)
set(CMAKE_OBJCOPY    arm-none-eabi-objcopy)
set(CMAKE_OBJDUMP    arm-none-eabi-objdump)
set(BOARD_SIZE       arm-none-eabi-size)   # No standard CMake variable for size

# The compiler check cannot link a program without startup code
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
