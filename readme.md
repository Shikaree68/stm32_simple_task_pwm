<p align="center"><sub><b>Русский</b> · <a href="#english">English</a></sub></p>

# stm32_simple_task_pwm

[![CI](https://github.com/Shikaree68/stm32_simple_task_pwm/actions/workflows/ci.yml/badge.svg)](https://github.com/Shikaree68/stm32_simple_task_pwm/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Тестовое задание для STM32F103C8T6 («BluePill»): виртуальный COM-порт по USB,
PWM на таймере и управление шириной импульса AT-командой.

## Что делает прошивка

- Поднимает USB CDC — виртуальный COM-порт для связи с компьютером.
- Запускает `TIM1`, канал 1, с выходом PWM на `PA8`.
- По команде `ATNxxxx` (например, `ATN1000`) задаёт ширину импульса в
  микросекундах; значение ограничивается автоперезагрузкой таймера.
- Кнопка `BTN_USER` на `PB0` (подтяжка к питанию) включает и выключает PWM;
  обработка кнопки неблокирующая, с антидребезгом.

## Сборка

### STM32CubeIDE

1. Откройте `SimpleTaskPWM.ioc` в STM32CubeIDE.
2. Перегенерируйте проект из `.ioc`, если менялись настройки периферии.
3. Соберите проект и прошейте плату.

### Командная строка

Нужны `arm-none-eabi-gcc/g++` и checkout STM32CubeF1 v1.8.x с
инициализированными сабмодулями HAL, CMSIS device и USB Device Library:

```bash
CUBE_F1_PATH=/path/to/STM32CubeF1 ./scripts/build_firmware.sh
```

Скрипт собирает `build/firmware.elf`, `.hex` и `.bin`; такую же сборку
запускает CI. Настройки тактирования, таймера и USB заданы в `.ioc`.

## Проверка

Подключите плату, откройте виртуальный COM-порт и отправьте `ATN1000` —
осциллограф на `PA8` покажет импульсы шириной 1000 мкс. Нажатие кнопки
останавливает и снова запускает PWM.

## Структура

- `Core/` — `main.cpp`, инициализация GPIO и таймера, обработчик кнопки.
- `USB_DEVICE/` — USB CDC: дескрипторы, конфигурация и приём данных.
- `SimpleTaskPWM.ioc` — конфигурация периферии STM32CubeMX.
- `STM32F103C8TX_FLASH.ld` — скрипт компоновки.

## English

A test assignment for the STM32F103C8T6 BluePill: a USB CDC virtual COM port,
PWM on `TIM1` channel 1 (`PA8`) and an `ATNxxxx` command that sets the pulse
width in microseconds. The user button on `PB0` toggles PWM with non-blocking
debouncing. Open `SimpleTaskPWM.ioc` in STM32CubeIDE, regenerate if needed,
build and flash. A command-line build is also available:
`CUBE_F1_PATH=/path/to/STM32CubeF1 ./scripts/build_firmware.sh`.

## Лицензия

MIT — см. [LICENSE](LICENSE).
