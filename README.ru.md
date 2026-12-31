# Scrolls для Homebrew

[English](README.md) · [Формула](Formula/scrolls.rb) · [Scrolls](https://github.com/Raxta/scrolls)

[Scrolls](https://github.com/Raxta/scrolls) — локальный трекер задач и база знаний для разработчиков и ИИ-агентов. Этот Tap собирает [v0.1.2](https://github.com/Raxta/scrolls/releases/tag/v0.1.2) из исходников на Mac с Apple Silicon и в Linux x86_64.

## Установка

Используйте актуальный Homebrew и Git. На macOS установите Xcode Command Line Tools. Для сборки Homebrew использует Go 1.27 или новее и Node.js с npm. Во время сборки загружаются модули Go и пакеты npm.

Подключите Tap и прочитайте формулу. Она собирает Scrolls из исходников указанной ревизии без патча. [Подпись выпуска](https://github.com/Raxta/scrolls/blob/d4aa474386369b092efeadd4990477bf0b562dff/docs/release.ru.md) распространяется только на официальные ZIP-архивы.

```sh
brew tap raxta/scrolls
cat "$(brew --repository raxta/scrolls)/Formula/scrolls.rb"
```

Если вы согласны с содержимым формулы, [разрешите только её](https://docs.brew.sh/Tap-Trust), установите и проверьте Scrolls.

```sh
brew trust --formula raxta/scrolls/scrolls
brew install --build-from-source raxta/scrolls/scrolls
brew test raxta/scrolls/scrolls
scrolls --version
```

## Запуск Scrolls

```sh
scrolls start
scrolls status
```

На скрытые запросы введите два разных случайных токена. Они сохраняются в закрытом профиле в открытом виде. Используйте только локальный адрес. Любой клиент с доступом к порту HTTP может читать данные. Если порт 8080 занят, выполните `scrolls start --listen 127.0.0.1:18081`. Продолжайте с шага 2 [инструкции первого запуска](https://github.com/Raxta/scrolls/blob/d4aa474386369b092efeadd4990477bf0b562dff/docs/first-run.ru.md). Используйте адрес из вывода `status`.

Homebrew создаёт ссылку `bin/scrolls` на `libexec/scrolls`. Оставьте `scrolls.package` рядом с исполняемым файлом, чтобы Scrolls использовал профиль Homebrew. Команда `scrolls start` при первом запуске создаёт профиль или открывает прежний профиль Homebrew, включая данные, настройки, сохранённые токены и резервные копии.

| Система | Профиль Homebrew | Профиль ZIP |
| --- | --- | --- |
| macOS | `~/Library/Application Support/Scrolls-Homebrew` | `~/Library/Application Support/Scrolls` |
| Linux | `~/.local/share/scrolls-homebrew` | `~/.local/share/scrolls` |

Профиль ZIP и его папка `backups` остаются без изменений. Для доступа к прежним данным и функциям отката используйте полный путь к установленной из ZIP программе. Не направляйте два сервера на одни данные. Версия Homebrew отклоняет команды `scrolls install`, `update`, `update --check`, `rollback` и `uninstall`.

## Обновление и удаление

Перед обновлением или удалением остановите Scrolls от имени каждого пользователя. Скопируйте каждый профиль со скрытыми файлами в отдельное защищённое место. Проверьте полноту каждой копии. Homebrew не создаёт резервные копии данных и не выполняет их откат. Для обновления выполните следующие команды.

```sh
scrolls stop
# Перед продолжением скопируйте остановленный профиль и проверьте копию.
brew update
brew upgrade --build-from-source raxta/scrolls/scrolls
scrolls --version
scrolls start
scrolls status
```

Для удаления программы выполните `scrolls stop`, проверьте резервную копию и выполните `brew uninstall scrolls`. Профиль остаётся на диске. После повторной установки через Homebrew программа откроет его снова. Чтобы отключить Tap, выполните `brew untrust --formula raxta/scrolls/scrolls` и `brew untap raxta/scrolls`.

## Как прочитать резервную копию

Профиль хранит идентификатор каталога `data`. Если заменить каталог копией, его идентификатор изменится даже по прежнему пути. Scrolls откажется запускаться. Оставьте профиль и резервную копию без изменений.

Скопируйте весь каталог `data` из резерва в отдельную рабочую папку с доступом только для вас. Укажите в переменной `DATA` абсолютный путь к рабочей копии каталога и проверьте, что в ней есть нужные проекты. Используйте версию Scrolls, которая записала эти данные.

```sh
scrolls validate --data-dir "${DATA:?}" &&
  SCROLLS_HARNESS_TOKEN=$(openssl rand -hex 32) SCROLLS_AGENT_TOKEN=$(openssl rand -hex 32) \
  scrolls serve --data-dir "$DATA" --listen 127.0.0.1:18080
```

После успешной проверки и запуска откройте `http://127.0.0.1:18080`. Сервер может менять рабочую копию. Для остановки нажмите Ctrl+C.
