# PVPNASS 1.0.0-rc.2 · Windows x64

**[Скачать установщик Windows x64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0-rc.2-windows/PVPNASS-1.0.0-rc.2-windows-x64-setup.exe)** · [SHA-256 установщика](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0-rc.2-windows/PVPNASS-1.0.0-rc.2-windows-x64-setup.exe.sha256) · [ZIP без установки](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0-rc.2-windows/PVPNASS-1.0.0-rc.2-windows-x64.zip) · [Контрольные суммы](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0-rc.2-windows/SHA256SUMS.txt)

Предварительный выпуск для проверки установки и работы на Windows 10 и 11 x64. Версия 1.0.0-rc.2, сборка 1.0.0+6. Клиенту нужна ваша подписка или отдельный профиль.

### Установка

1. Скачайте `PVPNASS-1.0.0-rc.2-windows-x64-setup.exe`. Установщик без цифровой подписи. Windows может показать предупреждение SmartScreen. Сверьте SHA-256 файла с опубликованной суммой.
2. Запустите мастер и выберите папку. Библиотеки Visual C++ и установщик службы TUN уже в комплекте. Установка TUN выбрана по умолчанию и требует подтверждения администратора. Если нужен только системный прокси, снимите галочку TUN.
3. Откройте PVPNASS из меню «Пуск». Добавьте доверенную подписку, выберите сервер и режим подключения. Для ZIP распакуйте всю папку и запустите `PVPNASS.exe`. Если требуется TUN, установите службу через «Настройки» → «Подключение».

### Что изменилось

- Обновлены главное окно, эффекты стекла и меню. В заголовке списка находятся обновление, замер задержки и сортировка.
- В одной панели настраиваются плотность строк, порядок и видимость папок. Добавлены расписание темы и масштаб текста с предпросмотром.
- Другой сервер можно выбрать при работающем VPN. Во время смены сеанс кратко прерывается, и часть трафика может пройти напрямую. В настройках можно включить подтверждение смены и возврат при ошибке запуска.

### Что ещё проверяем

Продолжается проверка чистой установки, установки службы с UAC и обновления между версиями. У отдельных профилей возможен запуск VPN без передачи данных. Если у сервера доступны два варианта, проверьте также «Автовыбор | JSON». Правила маршрутизации могут зависеть от провайдера.

[Сообщить об ошибке](https://github.com/asseriess000-sys/PVPNASS/issues) можно с указанием версии Windows, режима и шагов. Не публикуйте ссылки подписок, QR-коды, конфигурации, ключи и необработанные журналы.

### Сборка из исходников

В этом теге находятся исходники Windows-клиента, общего интерфейса Flutter, помощника и установщика. Использованы Flutter 3.50.0, Visual Studio 2022 Build Tools с C++ для настольных приложений, Go 1.27.4 и Inno Setup 6. Установите ISCC.exe в стандартную папку пользователя или добавьте его в PATH. В корне распакованных исходников выполните

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build.ps1 -Mode release
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build-installer.ps1 -ReleaseSuffix rc.2
```

Скрипты проверяют закреплённые версии Xray-core и Wintun, собирают клиент и службу. Клиент появится в `app\build\windows\x64\runner\Release`, установщик с SHA-256 в `app\build\installer`. Открыть окно без автоподключения можно командой `pvpnass.exe --no-autoconnect`.

Клиент распространяется по [GPL-3.0-or-later](LICENSE). См. [лицензии компонентов](app/assets/licenses) и [исходники Xray-core 26.11.9](https://github.com/XTLS/Xray-core/tree/v26.11.9).

### English

[Download the Windows x64 installer](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0-rc.2-windows/PVPNASS-1.0.0-rc.2-windows-x64-setup.exe) and [verify SHA-256](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0-rc.2-windows/PVPNASS-1.0.0-rc.2-windows-x64-setup.exe.sha256). This unsigned release candidate includes the Visual C++ runtime. The optional TUN service is selected by default and requires administrator approval. For System Proxy alone, deselect TUN. Import your own trusted profile. Switching servers briefly interrupts the tunnel and can allow direct traffic. Keep private details out of issue reports.
