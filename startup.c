// SPDX-License-Identifier: MIT
/*!
****************************
\file       stm32f7508-dk/startup.c
\brief      Reset handler, vector table and default exception handlers.

\ingroup    board

\author     Z. BEN-AKKA
\version    1.7
\date       03/12/2026

\details
  Shared by every application. On reset:
  1) Leaves for the ST ROM bootloader (USB DFU) if USER is held.
  2) Copies .data from flash to RAM and zeroes .bss.
  3) Calls main().
  Exception handlers are weak aliases of Default_Handler, which traps.

\section startup_c_version_history Version history
| Version | Date       | Author      | Description                                  |
|:-------:|:----------:|:------------|:---------------------------------------------|
| 1.0     | 29/08/2026 | Z. BEN-AKKA | Initial version.                             |
| 1.1     | 25/09/2026 | Z. BEN-AKKA | Enter the ROM bootloader when USER is held.  |
| 1.2     | 10/10/2026 | Z. BEN-AKKA | Use defines.h; comments per Contributing.md. |
| 1.3     | 11/10/2026 | Z. BEN-AKKA | Moved to boards/stm32f7508-dk; uses board.h. |
| 1.4     | 11/10/2026 | Z. BEN-AKKA | Board folder at the repository root.         |
| 1.5     | 16/10/2026 | Z. BEN-AKKA | Add the USART1 external interrupt vector.    |
| 1.6     | 29/10/2026 | Z. BEN-AKKA | Vector table kept out of clang-format.       |
| 1.7     | 03/12/2026 | Z. BEN-AKKA | Doxygen group Board.                         |
****************************
*/

#include <stdint.h>

#include "board.h"

// Provided by the linker script
extern uint32_t _sidata, _sdata, _edata, _sbss, _ebss, _estack;

int main(void);

/*!
\brief  Jump to the ST ROM bootloader if USER is pressed at reset.

\details
  Runs before anything else so the ROM finds the chip in reset state; the
  only clock gate opened is closed again. Also turns the ROM's exit jump
  (PLL running, VTOR on the ROM) into a real system reset.
*/
static void enter_bootloader_if_requested(void)
{
  // After a reset the core always runs on HSI: anything else is the ROM jumping back
  if (RCC_CFGR & RCC_CFGR_SWS_MASK) {
    __asm volatile("dsb");
    SCB_AIRCR = SCB_AIRCR_VECTKEY | SCB_AIRCR_SYSRESETREQ;
    while (1) {}
  }

  RCC_AHB1ENR |= RCC_AHB1ENR_GPIOIEN;
  (void)RCC_AHB1ENR; // read back: the clock reaches the port
  uint32_t pressed = GPIO_IDR(GPIOI_BASE) & (1U << USER_BUTTON_PIN);
  RCC_AHB1ENR &= ~RCC_AHB1ENR_GPIOIEN;

  if (!pressed) {
    return;
  }

  uint32_t sp = REG(SYSMEM_BASE);
  uint32_t pc = REG(SYSMEM_BASE + 4);
  SCB_VTOR = SYSMEM_BASE;
  __asm volatile("msr msp, %0\n\tbx %1" : : "r"(sp), "r"(pc));
  __builtin_unreachable();
}

/*!
\brief  Entry point after reset: initialise memory, then run main().
*/
void Reset_Handler(void)
{
  enter_bootloader_if_requested();

  // Copy .data from flash into RAM
  uint32_t *src = &_sidata;
  uint32_t *dst = &_sdata;
  while (dst < &_edata) {
    *dst++ = *src++;
  }

  // Zero .bss
  dst = &_sbss;
  while (dst < &_ebss) {
    *dst++ = 0;
  }

  main();

  while (1) {} // main must never return
}

/*!
\brief  Trap for every exception without its own handler.
*/
void Default_Handler(void)
{
  while (1) {}
}

// Weak aliases: an application or driver definition overrides these.
void NMI_Handler(void) __attribute__((weak, alias("Default_Handler")));
void HardFault_Handler(void) __attribute__((weak, alias("Default_Handler")));
void MemManage_Handler(void) __attribute__((weak, alias("Default_Handler")));
void BusFault_Handler(void) __attribute__((weak, alias("Default_Handler")));
void UsageFault_Handler(void) __attribute__((weak, alias("Default_Handler")));
void SVC_Handler(void) __attribute__((weak, alias("Default_Handler")));
void DebugMon_Handler(void) __attribute__((weak, alias("Default_Handler")));
void PendSV_Handler(void) __attribute__((weak, alias("Default_Handler")));
void SysTick_Handler(void) __attribute__((weak, alias("Default_Handler")));
void USART1_IRQHandler(void) __attribute__((weak, alias("Default_Handler")));

// Not formatted: clang-format would pack several vectors on one line
// clang-format off
/// Cortex-M vector table, placed first in flash by the linker script.
__attribute__((section(".isr_vector"), used)) void (*const vector_table[])(void) = {
    (void (*)(void))&_estack, // 0x00: initial stack pointer
    Reset_Handler,            // 0x04: reset
    NMI_Handler,
    HardFault_Handler,
    MemManage_Handler,
    BusFault_Handler,
    UsageFault_Handler,
    0, // reserved
    0, // reserved
    0, // reserved
    0, // reserved
    SVC_Handler,
    DebugMon_Handler,
    0, // reserved
    PendSV_Handler,
    SysTick_Handler,

    // External interrupt vectors: IRQ 0 through IRQ 37 (STM32F750).
    Default_Handler, // 0: WWDG
    Default_Handler, // 1: PVD
    Default_Handler, // 2: TAMP_STAMP
    Default_Handler, // 3: RTC_WKUP
    Default_Handler, // 4: FLASH
    Default_Handler, // 5: RCC
    Default_Handler, // 6: EXTI0
    Default_Handler, // 7: EXTI1
    Default_Handler, // 8: EXTI2
    Default_Handler, // 9: EXTI3
    Default_Handler, // 10: EXTI4
    Default_Handler, // 11: DMA1_Stream0
    Default_Handler, // 12: DMA1_Stream1
    Default_Handler, // 13: DMA1_Stream2
    Default_Handler, // 14: DMA1_Stream3
    Default_Handler, // 15: DMA1_Stream4
    Default_Handler, // 16: DMA1_Stream5
    Default_Handler, // 17: DMA1_Stream6
    Default_Handler, // 18: ADC
    Default_Handler, // 19: CAN1_TX
    Default_Handler, // 20: CAN1_RX0
    Default_Handler, // 21: CAN1_RX1
    Default_Handler, // 22: CAN1_SCE
    Default_Handler, // 23: EXTI9_5
    Default_Handler, // 24: TIM1_BRK_TIM9
    Default_Handler, // 25: TIM1_UP_TIM10
    Default_Handler, // 26: TIM1_TRG_COM_TIM11
    Default_Handler, // 27: TIM1_CC
    Default_Handler, // 28: TIM2
    Default_Handler, // 29: TIM3
    Default_Handler, // 30: TIM4
    Default_Handler, // 31: I2C1_EV
    Default_Handler, // 32: I2C1_ER
    Default_Handler, // 33: I2C2_EV
    Default_Handler, // 34: I2C2_ER
    Default_Handler, // 35: SPI1
    Default_Handler, // 36: SPI2
    USART1_IRQHandler, // 37: USART1
};
// clang-format on
