# MSC Lawnchair — Windows x64

Нативный лаунчер My Spring Carar, написанный на Go 1.26.12 с Win32/GDI, без сторонних библиотек, сети и встроенного браузера.

## Установка
Распакуйте игру целиком. `MSC Lawnchair.exe` должен лежать на верхнем уровне архива, рядом с папкой `game/`, а внутри — штатные `MySpringCarar.exe`, `MySpringCarar.pck` и остальные файлы игры. Не меняйте имена. Не запускайте изнутри архиватора.

В лаунчере выберите DirectX 12 (Forward+), Vulkan (Forward+) или OpenGL (Compatibility), нажмите «Играть». Клавиши 1–3 выбирают API, Enter запускает игру (или кнопку с фокусом), Tab переключает фокус, пробел активирует выделенный элемент. Выбор сохраняется отдельно от игрового профиля в `%LOCALAPPDATA%/MSC Lawnchair/preferences.json`. Не изменяются игровые сейвы и настройки.

Запуск игры: `game/MySpringCarar.exe`, рабочая папка `game/`, точные аргументы `--rendering-method forward_plus --rendering-driver d3d12` или `vulkan`, либо `--rendering-method gl_compatibility --rendering-driver opengl3`, и `--log-file` с уникальным именем. Без `--main-pack`, без подмены переменных среды: штатная игра обнаруживает одноимённый PCK сама. Если движок выберет запасной драйвер, лаунчер показывает подтверждённый заголовок реального лога. Если подтверждения нет — так и показывает. Сам лаунчер не переключает API автоматически. Выберите другой API явно при ошибке.

Логи запуска и отдельный лог Godot пишутся в `%TEMP%/MSC Lawnchair`. При ошибке указан код завершения hex, файлы доступны кнопкой «Открыть лог» (при ошибке открывает собственный журнал с кодом и stdout/stderr; при штатном запуске — лог движка, если он имеется). Вывод stdout/stderr и результат процесса захватываются в собственный журнал. Логи могут содержать локальные пути. Кнопка повтора повторяет только выбранный API.

## Сборка
Проверенный официальный toolchain Go 1.26.12. Из этой папки, без сети:

```sh
GOTOOLCHAIN=local GOPROXY=off GOSUMDB=off CGO_ENABLED=0 go test -buildvcs=false -v .
GOTOOLCHAIN=local GOPROXY=off GOSUMDB=off CGO_ENABLED=0 GOOS=windows GOARCH=amd64 go build -buildvcs=false -trimpath -ldflags '-H=windowsgui -s -w -buildid=' -o 'MSC Lawnchair.exe' .
```

Проверки `qa.log`: 5/5 верхнеуровневых тестов, включая реальные Linux child processes по трём API (строгие argv/cwd, Unicode paths, запоминание выбора, stdout + stderr, exit 0/77 и фактический драйвер из лога), парсер сообщений и отсутствие файлов. PE32+ x86-64 с GUI subsystem создан Go. Тестовые child processes не являются Godot/DirectX и не подтверждают нативный запуск Windows или GPU. Графический тест Windows — только при наличии совместимой среды, иначе не заявляется.
