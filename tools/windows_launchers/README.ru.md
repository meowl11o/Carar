# Windows x64 — выбор графического API

Распакуйте архив полностью в одну папку. Все три небольших нативных Win64 EXE запускают общие `MySpringCarar.exe` и `MySpringCarar.pck` из своего каталога (поддерживают кириллицу и пробелы в пути).

| Запуск | Запрошенный режим | Журнал |
|---|---|---|
| `MySpringCarar-DirectX12.exe` | Forward+ / D3D12 | `%TEMP%\MySpringCarar-DirectX12.log` |
| `MySpringCarar-Vulkan.exe` | Forward+ / Vulkan | `%TEMP%\MySpringCarar-Vulkan.log` |
| `MySpringCarar-OpenGL.exe` | Compatibility / OpenGL 3 | `%TEMP%\MySpringCarar-OpenGL.log` |

Лаунчеры задают `CARAR_REQUESTED_RENDERER`, передают движку `--rendering-method`, `--rendering-driver`, `--main-pack`, `--log-file` и дополнительную командную строку. Godot может переключить драйвер при недоступности запрошенного API: ориентируйтесь на фактический драйвер игры и журналы. Не гарантируется доступность DX12 на любом Windows/GPU. При ошибке запуска появится сообщение; код завершения программы возвращается вызывающей стороне.

В использованном официальном Godot 4.8 Windows runtime ранее подтверждено наличие D3D12 backend (`D3D12CreateDevice`, `D3D12GetInterface`). Официальный [исходник Godot](https://raw.githubusercontent.com/godotengine/godot/6b1d9928d/drivers/d3d12/rendering_context_driver_d3d12.cpp) предусматривает системный D3D12 fallback, если Agility SDK недоступен. Дополнительные DLL сторонних сборок не включены.

## Сборка и проверка

В Linux с GNU GCC, as, ld, objcopy, nm и Python 3 выполните `python3 build_launchers.py`. Исходник `launcher.c` компилируется freestanding, PIC, без CRT и сетевых зависимостей. Генератор формирует стандартные PE32+ x86-64 import tables, WinAPI, NX, ASLR/DIR64 relocation. `gcc -O2 test_pe.c -o obj/test_pe && obj/test_pe bin/MySpringCarar-{DirectX12,Vulkan,OpenGL}.exe` — 24 сценария проверки фактического машинного кода PE посредством Linux memory loader и mock WinAPI. Это **не** нативный запуск Windows или проверка реального DX12/GPU. Нативный Windows/RTX не проверены.
