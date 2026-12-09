#!/usr/bin/env bash
# Build the STM32F103C8T6 firmware without STM32CubeIDE.
#
# Requires arm-none-eabi-gcc/g++ and an STM32CubeF1 checkout (v1.8.x) with
# Drivers/STM32F1xx_HAL_Driver and Middlewares/ST/STM32_USB_Device_Library
# initialized. Set CUBE_F1_PATH to the checkout location.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CUBE="${CUBE_F1_PATH:-$ROOT/STM32CubeF1}"
BUILD="${BUILD_DIR:-$ROOT/build}"
OBJ="$BUILD/obj"

CC="${CC:-arm-none-eabi-gcc}"
CXX="${CXX:-arm-none-eabi-g++}"
OBJCOPY="${OBJCOPY:-arm-none-eabi-objcopy}"
SIZE="${SIZE:-arm-none-eabi-size}"

if [[ ! -f "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal.c" ]]; then
  echo "STM32CubeF1 not found at $CUBE (set CUBE_F1_PATH)" >&2
  exit 1
fi
if [[ ! -f "$CUBE/Middlewares/ST/STM32_USB_Device_Library/Core/Src/usbd_core.c" ]]; then
  echo "STM32 USB Device Library not found in $CUBE" >&2
  exit 1
fi

rm -rf "$BUILD"
mkdir -p "$OBJ"

CPU_FLAGS=(-mcpu=cortex-m3 -mthumb)
DEFINES=(-DUSE_HAL_DRIVER -DSTM32F103xB)
INCLUDES=(
  -I"$ROOT/Core/Inc"
  -I"$ROOT/USB_DEVICE/App"
  -I"$ROOT/USB_DEVICE/Target"
  -I"$CUBE/Drivers/STM32F1xx_HAL_Driver/Inc"
  -I"$CUBE/Drivers/STM32F1xx_HAL_Driver/Inc/Legacy"
  -I"$CUBE/Drivers/CMSIS/Device/ST/STM32F1xx/Include"
  -I"$CUBE/Drivers/CMSIS/Include"
  -I"$CUBE/Middlewares/ST/STM32_USB_Device_Library/Core/Inc"
  -I"$CUBE/Middlewares/ST/STM32_USB_Device_Library/Class/CDC/Inc"
)
COMMON_FLAGS=("${CPU_FLAGS[@]}" "${DEFINES[@]}" "${INCLUDES[@]}" -Os -g3 -ffunction-sections -fdata-sections)
CFLAGS=("${COMMON_FLAGS[@]}" -std=gnu11)
CXXFLAGS=("${COMMON_FLAGS[@]}" -std=gnu++17 -fno-exceptions -fno-rtti)
ASFLAGS=("${COMMON_FLAGS[@]}" -x assembler-with-cpp)

C_SOURCES=(
  "$ROOT/Core/Src/gpio.c"
  "$ROOT/Core/Src/tim.c"
  "$ROOT/Core/Src/stm32f1xx_hal_msp.c"
  "$ROOT/Core/Src/stm32f1xx_it.c"
  "$ROOT/Core/Src/syscalls.c"
  "$ROOT/Core/Src/sysmem.c"
  "$ROOT/Core/Src/system_stm32f1xx.c"
  "$ROOT/USB_DEVICE/App/usb_device.c"
  "$ROOT/USB_DEVICE/App/usbd_cdc_if.c"
  "$ROOT/USB_DEVICE/App/usbd_desc.c"
  "$ROOT/USB_DEVICE/Target/usbd_conf.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_cortex.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_dma.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_exti.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_flash.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_flash_ex.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_gpio.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_pcd.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_pcd_ex.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_pwr.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_rcc.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_rcc_ex.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_tim.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_hal_tim_ex.c"
  "$CUBE/Drivers/STM32F1xx_HAL_Driver/Src/stm32f1xx_ll_usb.c"
  "$CUBE/Middlewares/ST/STM32_USB_Device_Library/Core/Src/usbd_core.c"
  "$CUBE/Middlewares/ST/STM32_USB_Device_Library/Core/Src/usbd_ctlreq.c"
  "$CUBE/Middlewares/ST/STM32_USB_Device_Library/Core/Src/usbd_ioreq.c"
  "$CUBE/Middlewares/ST/STM32_USB_Device_Library/Class/CDC/Src/usbd_cdc.c"
)
CXX_SOURCES=(
  "$ROOT/Core/Src/main.cpp"
)
ASM_SOURCES=(
  "$ROOT/Core/Startup/startup_stm32f103c8tx.s"
)

OBJECTS=()
for src in "${C_SOURCES[@]}"; do
  obj="$OBJ/$(basename "${src%.c}").o"
  "$CC" "${CFLAGS[@]}" -c "$src" -o "$obj"
  OBJECTS+=("$obj")
done
for src in "${CXX_SOURCES[@]}"; do
  obj="$OBJ/$(basename "${src%.cpp}").o"
  "$CXX" "${CXXFLAGS[@]}" -c "$src" -o "$obj"
  OBJECTS+=("$obj")
done
for src in "${ASM_SOURCES[@]}"; do
  obj="$OBJ/$(basename "${src%.s}").o"
  "$CC" "${ASFLAGS[@]}" -c "$src" -o "$obj"
  OBJECTS+=("$obj")
done

"$CXX" "${CPU_FLAGS[@]}" \
  -T"$ROOT/STM32F103C8TX_FLASH.ld" \
  -Wl,--gc-sections \
  -Wl,-Map="$BUILD/firmware.map" \
  -specs=nano.specs -specs=nosys.specs \
  -o "$BUILD/firmware.elf" \
  "${OBJECTS[@]}" -lm

"$OBJCOPY" -O binary "$BUILD/firmware.elf" "$BUILD/firmware.bin"
"$OBJCOPY" -O ihex "$BUILD/firmware.elf" "$BUILD/firmware.hex"
"$SIZE" "$BUILD/firmware.elf"
