# PVPNASS · Windows 10 / 11 x64

Клиент для подписок и отдельных профилей на базе [Xray-core](https://github.com/XTLS/Xray-core/tree/v26.11.9). Интерфейс на русском и английском языках. Для подключения нужен свой сервер или подписка.

**[Скачать установщик PVPNASS для Windows 10 / 11 x64 · 52 МиБ](https://github.com/asseriess000-sys/PVPNASS/releases/download/v0.1.0-beta.1/PVPNASS-0.1.0-beta.1-windows-x64-setup.exe)**

0.1.0 Beta 1 · [SHA-256 установщика](https://github.com/asseriess000-sys/PVPNASS/releases/download/v0.1.0-beta.1/PVPNASS-0.1.0-beta.1-windows-x64-setup.exe.sha256) · [ZIP без установки](https://github.com/asseriess000-sys/PVPNASS/releases/download/v0.1.0-beta.1/PVPNASS-0.1.0-beta.1-windows-x64.zip) · [Все выпуски](https://github.com/asseriess000-sys/PVPNASS/releases)

## Первый запуск

1. Скачайте и запустите `PVPNASS-0.1.0-beta.1-windows-x64-setup.exe`. Выберите папку или оставьте предложенную. Библиотеки Visual C++ уже внутри. Права администратора для установки в личную папку не нужны.
2. Оставьте галочку «Создать значок на Рабочем столе» и нажмите **Установить**. Откройте PVPNASS из мастера, с рабочего стола или из меню «Пуск».
3. Нажмите **Вставить ссылку**, проверьте список и нажмите **Добавить**. Используйте только доверенные профили. Правила из JSON могут направлять часть запросов напрямую.
4. Выберите сервер и **Системный прокси**. Нажмите кнопку подключения. Этот режим подходит для программ, которые используют настройки прокси Windows. Для TUN установите отдельную службу в **Настройки → Подключение**. Windows запросит права администратора.
5. После проверки отключитесь и выйдите из приложения через значок в трее. Для удаления приложения откройте **Параметры Windows → Приложения → PVPNASS → Удалить**. Настройки и подписки сохранятся в профиле пользователя. Если устанавливали службу и больше не планируете её использовать, удалите **PVPNASS TUN** через список установленных программ Windows.

Сборка для бета-теста без цифровой подписи. Windows может предупредить о неизвестном издателе. Сравните результат команды PowerShell с [суммой установщика](https://github.com/asseriess000-sys/PVPNASS/releases/download/v0.1.0-beta.1/PVPNASS-0.1.0-beta.1-windows-x64-setup.exe.sha256). Для ZIP используйте `SHA256SUMS.txt`. При несовпадении не запускайте файл.

```powershell
Get-FileHash .\PVPNASS-0.1.0-beta.1-windows-x64-setup.exe -Algorithm SHA256
```

Для просмотра без автоподключения, восстановления прокси и планового обновления подписок запустите `pvpnass.exe --no-autoconnect`. Кнопки подключения и замера остаются активны.

## Обратная связь

В [Issues](https://github.com/asseriess000-sys/PVPNASS/issues) укажите версию Windows, режим, шаги для повторения и текст ошибки. Версии компонентов можно скопировать в разделе «О приложении». Особенно полезны отзывы о Windows 10 22H2, скорости TUN, выходе из сна и восстановлении сети после отключения. Не прикладывайте подписки, QR-коды, адреса серверов, ключи, полный JSON или необработанные журналы.

## Сборка из исходников

Для этого выпуска использованы Flutter 3.50.0, Visual Studio 2022 Build Tools с C++ для настольных приложений, Go 1.27.4 и Inno Setup 6. Установите ISCC.exe в стандартную папку пользователя или добавьте его в PATH. В корне распакованных исходников выполните

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build.ps1 -Mode release
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build-installer.ps1
```

Установщик и его SHA-256 появятся в `app\build\installer`. Для упаковки готовой Beta 1 укажите скрипту `build-installer.ps1` параметр `-BetaZip` с путём к опубликованному ZIP. Скрипт проверит архив и подписи библиотек из комплекта Visual Studio x64. Исходники установщика добавлены в ветку `main` после выпуска тега `v0.1.0-beta.1`.

Собранный клиент находится в `app\build\windows\x64\runner\Release`. Скрипт проверяет контрольные суммы Xray и Wintun, собирает приложение, помощник и установщик службы. Версия клиента внутри приложения — 0.1.0+1. Лицензия PVPNASS — [GPL-3.0-or-later](LICENSE). Условия сторонних компонентов находятся в [app/assets/licenses](app/assets/licenses).

## English

[Download the Windows x64 installer](https://github.com/asseriess000-sys/PVPNASS/releases/download/v0.1.0-beta.1/PVPNASS-0.1.0-beta.1-windows-x64-setup.exe). Check its [SHA-256](https://github.com/asseriess000-sys/PVPNASS/releases/download/v0.1.0-beta.1/PVPNASS-0.1.0-beta.1-windows-x64-setup.exe.sha256), run Setup and choose a folder. The installer includes the Visual C++ runtime and creates Start menu and desktop shortcuts by default. The beta is unsigned. Import your own trusted subscription, choose a server and try System Proxy first. TUN requires installing the optional service from Settings with administrator approval. JSON routing rules may send some traffic directly. Disconnect before exiting. Keep credentials, QR codes, profiles and raw logs out of public issues.
