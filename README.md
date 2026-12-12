# PVPNASS · Windows 10 / 11 x64

Клиент для подписок и отдельных профилей на базе [Xray-core](https://github.com/XTLS/Xray-core/tree/v26.11.9). Интерфейс на русском и английском языках. Для подключения нужен свой сервер или подписка.

**[Скачать PVPNASS 0.1.0 Beta 1 для Windows x64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v0.1.0-beta.1/PVPNASS-0.1.0-beta.1-windows-x64.zip)** · [Все выпуски и контрольные суммы](https://github.com/asseriess000-sys/PVPNASS/releases)

## Первый запуск

1. Скачайте `PVPNASS-0.1.0-beta.1-windows-x64.zip` и распакуйте всю папку **PVPNASS**. Встроенные архивы GitHub с пометкой Source code содержат исходный код для разработчиков.
2. Откройте `pvpnass.exe` от обычного пользователя. Если Windows сообщает об отсутствии VCRUNTIME или MSVCP, установите [Microsoft Visual C++ Redistributable x64](https://learn.microsoft.com/ru-ru/cpp/windows/latest-supported-vc-redist?view=msvc-170).
3. Нажмите **Вставить ссылку**, проверьте список и нажмите **Добавить**. Используйте только доверенные профили. Правила из JSON могут направлять часть запросов напрямую.
4. Выберите сервер и **Системный прокси**. Нажмите кнопку подключения. Этот режим подходит для программ, которые используют настройки прокси Windows. Для TUN установите отдельную службу в **Настройки → Подключение**. Windows запросит права администратора.
5. После проверки отключитесь и выйдите из приложения через значок в трее. Если устанавливали службу и больше не планируете её использовать, удалите **PVPNASS TUN** через список установленных программ Windows.

Сборка для бета-теста без цифровой подписи. Windows может предупредить о неизвестном издателе. Сравните результат команды PowerShell с `SHA256SUMS.txt` из того же выпуска. При несовпадении не запускайте файл.

```powershell
Get-FileHash .\PVPNASS-0.1.0-beta.1-windows-x64.zip -Algorithm SHA256
```

Для просмотра без автоподключения, восстановления прокси и планового обновления подписок запустите `pvpnass.exe --no-autoconnect`. Кнопки подключения и замера остаются активны.

## Обратная связь

В [Issues](https://github.com/asseriess000-sys/PVPNASS/issues) укажите версию Windows, режим, шаги для повторения и текст ошибки. Версии компонентов можно скопировать в разделе «О приложении». Особенно полезны отзывы о Windows 10 22H2, скорости TUN, выходе из сна и восстановлении сети после отключения. Не прикладывайте подписки, QR-коды, адреса серверов, ключи, полный JSON или необработанные журналы.

## Сборка из исходников

Для этого выпуска использованы Flutter 3.50.0, Visual Studio 2022 Build Tools с C++ для настольных приложений, Go 1.27.4 и Inno Setup 6. Установите ISCC.exe в стандартную папку пользователя или добавьте его в PATH. В корне распакованных исходников выполните

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build.ps1 -Mode release
```

Результат находится в `app\build\windows\x64\runner\Release`. Скрипт проверяет контрольные суммы Xray и Wintun, собирает приложение, помощник и установщик службы. Версия клиента внутри приложения — 0.1.0+1. Лицензия PVPNASS — [GPL-3.0-or-later](LICENSE). Условия сторонних компонентов находятся в [app/assets/licenses](app/assets/licenses).

## English

[Download the Windows x64 beta](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v0.1.0-beta.1). Verify the ZIP against `SHA256SUMS.txt`, extract the entire folder and start `pvpnass.exe` as a regular user. The beta is unsigned. Import your own trusted subscription, choose a server and try System Proxy first. TUN requires installing the optional service from Settings with administrator approval. JSON routing rules may send some traffic directly. Disconnect before exiting. Keep credentials, QR codes, profiles and raw logs out of public issues.
