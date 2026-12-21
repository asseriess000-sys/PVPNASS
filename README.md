# PVPNASS

Клиент для Windows и Android на базе [Xray-core](https://github.com/XTLS/Xray-core). Для первого подключения понадобится ссылка подписки или QR-код. Интерфейс доступен на русском и английском языках.

**[1.0.8 · Стабильный выпуск](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.8)** · [Что изменилось](CHANGELOG.md) · [English](#english) · [Все выпуски](https://github.com/asseriess000-sys/PVPNASS/releases)

| Платформа | Скачать | Другие варианты | Проверить файл |
| --- | --- | --- | --- |
| [Windows 10 / 11 x64](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.8) | **[Установщик EXE](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-windows-x64-setup.exe)** | [ZIP](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-windows-x64.zip) | [SHA-256 Windows](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/SHA256SUMS.txt) |
| [Android 7+](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.8) | **[APK ARM64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-arm64-v8a.apk)** | [ARM 32-бит](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-armeabi-v7a.apk) · [x86-64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-x86_64.apk) | [SHA-256 Android](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/SHA256SUMS.txt) |

Для большинства современных телефонов подходит **ARM64**. Для Windows нужен процессор x64 и Windows 10 версии 1809 или новее. Установщик Windows без цифровой подписи. Все три APK подписаны тем же сертификатом, что и Android Beta 1.

## Как установить 1.0.8

1. Отключите VPN в PVPNASS. Откройте **Настройки → О приложении → Проверить обновления** и нажмите **Обновить**. На версии 1.0.0 откройте скачанный файл вручную.
2. **Android** может запросить подтверждение. Проверьте название приложения и нажмите **Обновить**. Если предыдущая версия не смогла завершить установку, скачайте APK для своего устройства со страницы выпуска и откройте его из «Загрузок». Для большинства телефонов подходит ARM64. Удалять приложение и подписку не нужно.
3. **Windows** перезапустит установленный клиент после обновления. При обновлении через приложение из ZIP откроется мастер установки. Перед ручной установкой закройте клиент из трея. Установщик без цифровой подписи. Для службы TUN нужны права администратора. Если вы используете только системный прокси, при ручной установке можно снять флажок службы.
4. В разделе **О приложении** проверьте номер **1.0.8**. На Android ARM64 код сборки равен **2017**.

**Первый запуск.** Выберите язык и добавьте подписку по ссылке или QR-коду. Для QR-кода на Windows выберите изображение. Настройки появятся после импорта. Уже добавленные профили останутся доступны.

**Как проверить правила.** Удерживайте строку сервера и выберите «Посмотреть JSON». Сравните исходный профиль провайдера и конфигурацию для Xray. Оба документа могут содержать пароли и ключи. Не публикуйте их и снимки этого окна.

**Мобильный интернет на Android.** Если VPN включён, а сайты не открываются, проверьте, предлагает ли приложение перейти на «Автовыбор | JSON». Его можно выбрать и стрелкой у сервера. Это отдельный профиль с правилами провайдера.

**Что ещё проверяем.** В некоторых сетях первые запросы после подключения могут завершиться по тайм-ауту. Подождите несколько секунд и обновите страницу. Скорость одиночных загрузок может заметно меняться. На прошивках с ограничениями фоновой работы отдельно проверьте VPN после блокировки экрана.

**Параметры подписки** доступны из бокового меню. Там можно проверить трафик, обновить список серверов и изменить название. Пункт **Удалить подписку** находится отдельно в том же меню. Удаление с устройства требует подтверждения.

В меню со стрелкой рядом с сервером видны параметры каждого варианта. Ссылка и «Автовыбор | JSON» могут вести на разные серверы. Если подписка повторяет одну и ту же ссылку с разными названиями, в этом меню появится подсказка.

**В списке серверов** под названием видны параметры подключения, например `VLESS | TCP | REALITY | JSON`. Метка JSON означает, что для сервера есть полный профиль. В настройках можно выбрать, чьи правила маршрутизации использовать.

## Что появилось в 1.0.8

- **Свой интерфейс.** В настройках оформления выберите дневной и ночной варианты, фото или короткое видео для фона. Посмотрите результат перед сохранением. Оформление по календарю можно отключить.
- **Резервная копия.** Сохраните подписки и настройки в файл с паролем. Храните пароль отдельно. Набор из семи параметров интерфейса и пинга можно перенести без подписок и ключей.
- **Подписки и правила.** Задайте для каждой подписки свой интервал обновления, вид задержки и профиль маршрутов. Просмотрите импортируемые правила перед применением. На Android можно разрешить фоновое обновление.
- **Подключение.** В настройках доступны локальные порты прокси, параметры UDP, выбор стартового сервера и настраиваемый пинг. На Android можно совместить VPN и прокси. Для совместимых ссылок доступны Mux и Fragment.
- **Диагностика.** В разделе «О приложении» откройте график скорости за текущий сеанс, выберите срок хранения журнала или найдите инструкцию в разделе «Частые вопросы».

[Все изменения](CHANGELOG.md) · [Исходники библиотек для видео и лицензии](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-media-sources.zip)

## Интерфейс

В версии 1.0.8 откройте **«Темы и кнопки»**, чтобы выбрать свой градиент, фон и картинки для трёх состояний подключения. В разделе **«Сезоны и праздники»** можно включить смену оформления по календарю или оставить любимый вариант. На снимках тестовая подписка и демонстрационные стикеры.

**Загрузка стикеров.** Когда вы выбираете загрузку публичного набора по ссылке, stickerapi.sbs обрабатывает имя набора и идентификаторы файлов. Для локальных файлов этот сервис не нужен. Вход в Telegram не требуется.

<p align="center">
  <img src="docs/screenshots/home-new-year-ru-390.png" width="31%" alt="Главный экран 1.0.8 с новогодней гирляндой и снегом">
  <img src="docs/screenshots/studio-gradient-ru-390.png" width="31%" alt="Настройка градиента и фона с предпросмотром">
  <img src="docs/screenshots/studio-stickers-ru-390.png" width="31%" alt="Демонстрационные стикеры для трёх состояний кнопки">
</p>

### Другие экраны из предыдущих версий

<p align="center">
  <img src="docs/screenshots/menu-ru-390.png" width="31%" alt="Действия с подпиской в боковом меню">
  <img src="docs/screenshots/subscriptions-ru-390.png" width="31%" alt="Параметры подписки и трафик">
  <img src="docs/screenshots/removal-ru-390.png" width="31%" alt="Подтверждение удаления с устройства">
</p>

<p align="center">
  <img src="docs/screenshots/welcome-ru-390.png" width="38%" alt="Первый запуск и добавление подписки">
  <img src="docs/screenshots/update-ru-390.png" width="38%" alt="Окно обновления с примером списка изменений">
</p>

[Первый запуск на Windows](docs/screenshots/welcome-ru-1100.png) · [Окно обновления на английском](docs/screenshots/update-en-1100.png)

На первом экране можно вставить ссылку подписки или использовать QR-код. На Android доступна камера, на Windows — выбор изображения. Данные сохраняются после подтверждения. В окне обновления видны текущая версия и список изменений.

<p align="center">
  <img src="docs/screenshots/home-ru-390.png" width="31%" alt="Главный экран Android с таймером, кнопкой подключения и карточкой подписки">
  <img src="docs/screenshots/servers-ru-390.png" width="31%" alt="Список серверов, папки, поиск и задержка">
  <img src="docs/screenshots/buttons-ru-390.png" width="31%" alt="Примерка размера и стиля кнопки">
</p>

![Главное окно Windows с выбранным сервером и списком справа](docs/screenshots/home-ru-1100.png)

На снимках из предыдущих выпусков показана тестовая подписка с вымышленными данными. В версии 1.0.8 добавились новые варианты оформления и настройки.

<details>
<summary>Посмотреть 24 фона и 8 новых кнопок в трёх состояниях</summary>

![Фоны с подсветкой, пейзажами, карбоном и ночными городами](docs/screenshots/scenes-ru-720.png)

![Состояния кнопок при отключении, подключении и активном соединении](docs/screenshots/powers-ru-960.png)

</details>

## Первое подключение

1. Установите приложение для своей платформы. На приветственном экране вставьте ссылку подписки или используйте QR-код от доверенного провайдера.
2. Выберите сервер. Если у него два варианта профиля, откройте список стрелкой рядом с именем. У полного JSON могут быть собственные правила маршрутизации.
3. Нажмите кнопку подключения. На Android подтвердите системный запрос VPN. На Windows выберите системный прокси или TUN.

### Windows

Перед обновлением отключитесь и закройте PVPNASS через значок в трее. Скачайте EXE, сверьте сумму и откройте мастер. Windows может показать предупреждение SmartScreen. В комплект включены библиотеки Visual C++.

Установка или обновление службы TUN выбраны по умолчанию. Служба требует прав администратора. Если нужен только системный прокси, снимите флажок TUN. Для ZIP распакуйте всю папку и запустите `pvpnass.exe`. Службу можно установить позже в настройках подключения.

### Android

Скачайте один APK. Если система запросит разрешение на установку из этого источника, предоставьте его только на время установки. Чтобы сохранить данные, выберите обновление поверх прежней версии. Номер сборки можно сверить в «О приложении».

### Частые вопросы

**Как проверить файл?** В Windows откройте PowerShell в папке загрузки и выполните `Get-FileHash .\PVPNASS-1.0.8-windows-x64-setup.exe -Algorithm SHA256`. Для APK или ZIP подставьте его имя. Сравните результат со строкой этого файла в таблице сумм для вашей платформы.

**Нужно ли включать бета-версии?** Стабильный выпуск доступен при любом положении переключателя. Если GitHub временно ограничил число запросов, повторите проверку позже или скачайте файл из таблицы выше.

**Соединение установлено, а сайты не открываются. Что проверить?** Обновите подписку и уточните у провайдера, какой профиль использовать. Для одного из проверенных серверов прямой вариант без JSON давал тайм-аут, а полный профиль JSON работал. Правила профиля могут направлять часть трафика напрямую. При смене сервера соединение кратко прерывается.

**Что проверено?** Автоматические тесты проверяют выбор пакета, отмену и повторное открытие установщика, защиту активной подписки, смену сети и серверов, цвета кнопки в 77 темах. Доступность сайтов на мобильных сетях и расход батареи требуют проверки на устройстве с SIM-картой.

## Обратная связь

[Сообщить об ошибке](https://github.com/asseriess000-sys/PVPNASS/issues) · [Конфиденциальное сообщение о безопасности](SECURITY.md)

Укажите версию приложения, ОС, шаги и результат. Уберите из сообщений и снимков ссылки подписок, QR-коды, ключи, полные профили и личные данные. Перед отправкой журнала проверьте его содержимое в предпросмотре.

## Сборка из исходников

[Тег v1.0.8](https://github.com/asseriess000-sys/PVPNASS/tree/v1.0.8) содержит исходники обеих платформ. Использованы Flutter 3.50.0, Dart 3.14 и Go 1.27.4. Команды выполняются в PowerShell из корня проекта на Windows. Скрипты сверяют контрольные суммы файлов Xray-core и Wintun по [закреплённой версии](tools/xray-pin.json).

<details>
<summary>Windows x64 и установщик</summary>

Установите Visual Studio 2022 Build Tools с поддержкой C++ для настольных приложений и Inno Setup 6. Добавьте ISCC.exe в PATH или используйте стандартную папку установки для текущего пользователя.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build.ps1 -Mode release
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build-installer.ps1
```

Клиент появится в `app\build\windows\x64\runner\Release`, установщик и файл SHA-256 в `app\build\installer`. Для просмотра без автоматического подключения используйте `pvpnass.exe --no-autoconnect`.

</details>

<details>
<summary>Android</summary>

Потребуются JDK 21, Android SDK 37, Build Tools 36.1.0 и NDK 28.2.13676358. Укажите JAVA_HOME и ANDROID_HOME. Для собственной отладочной версии выполните

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build.ps1 -Platform android -Mode debug
```

Для сборки с `-Mode release` нужен ваш ключ PKCS12 с именем записи `pvpnass`. Пароли контейнера и ключа должны совпадать. Файлы подписи хранятся за пределами проекта, пути заданы в [настройках Gradle](app/android/app/build.gradle.kts). Библиотека Android собирается из [Go-моста](native/xray-bridge). Результат появится в `app\build\app\outputs\flutter-apk`. APK с вашей подписью не сможет обновить официальную сборку поверх неё.

</details>

## English

PVPNASS is a free, open-source Xray client for Windows and Android. Use a subscription from a provider you trust. The current stable release is **1.0.8**. If the previous Android version cannot finish the upgrade, download the APK here, open it in Downloads and choose **Update**. Keep the existing app and subscription. Android may ask for confirmation. Paste a subscription link or use a QR code to get started. Settings appear after import. On Android, if the VPN is on but pages do not load, try the matching automatic JSON profile when offered. Initial requests can time out on some networks. Wait a few seconds and retry. Single-file transfer speeds can vary. Check background operation after locking the screen if your device restricts background apps. To manage or remove a subscription, open the side menu. Select **Settings → About → What’s new** to read the release notes offline.

- **Windows 10 (1809+) / 11 x64** · [Installer](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-windows-x64-setup.exe) · [ZIP](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-windows-x64.zip) · [Checksums](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/SHA256SUMS.txt). Exit the old client from the tray first. The installer is unsigned and includes the Visual C++ runtime. The optional TUN service is selected by default and requires administrator approval. Deselect it for System Proxy only.
- **Android 7+** · [ARM64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-arm64-v8a.apk) · [32-bit ARM](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-armeabi-v7a.apk) · [x86-64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-x86_64.apk) · [Checksums](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/SHA256SUMS.txt). Install one APK. Most phones use ARM64. Update in place to keep your data. After updating, connect once from the app to refresh the Quick Settings tile.

Import a trusted subscription, choose a server and press the power button. On Android approve the VPN prompt. JSON routing rules can send traffic directly. Switching servers interrupts the tunnel briefly. Check your report before sharing. Keep credentials, QR codes and profiles out of [public issues](https://github.com/asseriess000-sys/PVPNASS/issues).

### New in 1.0.8

- Preview a photo or short video as a background. Save separate day and night themes, customise the connection button and control seasonal decorations.
- **Sticker privacy.** When you choose to load a public sticker pack by link, stickerapi.sbs processes the pack name and file IDs. Local files do not use this service. No Telegram sign-in is required.
- Protect your local backup with a password. Keep the password in a safe place. Subscription refresh, routing and latency settings can be adjusted per provider.
- Choose local proxy ports, UDP rules and a startup server. Android can run VPN and proxy together and refresh subscriptions in the background if you enable it.
- Open About for live session statistics, log retention and searchable offline help.

### Install or update

Disconnect first. For Windows, run the installer or extract the entire ZIP into a new folder. The optional TUN service needs administrator rights. On Android, install one APK over the previous version. Most modern phones use ARM64. Compare your download with [SHA-256 checksums](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/SHA256SUMS.txt). Open About to check for version 1.0.8.

Press and hold a server and choose “View JSON” to compare a provider profile with the configuration sent to Xray. Keep both documents private. You can also transfer seven interface and latency settings without including subscription links or keys.

## Лицензия / License

[GPL-3.0-or-later](LICENSE) · [Лицензии компонентов / Third-party notices](app/assets/licenses) · [Xray-core 26.11.9](https://github.com/XTLS/Xray-core/tree/v26.11.9)

### FFmpegKit / FFmpeg

[Исходники и инструкции по сборке / Sources and build instructions](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-media-sources.zip) · [Android](app/assets/licenses/FFmpegKit-Android.txt) · [Windows](app/assets/licenses/FFmpegKit-Windows.txt)

Для работы с видео используются библиотеки FFmpeg n9.1 и FFmpegKit 9.1 Video. Исходники и скрипты изменений доступны в отдельном архиве этого выпуска. Лицензии также доступны в разделе «О приложении».

Video processing uses FFmpeg n9.1 and FFmpegKit 9.1 Video. The linked release archive includes source packages, scripts for vendor modifications, notices and build instructions. The application source and build scripts are available at [v1.0.8](https://github.com/asseriess000-sys/PVPNASS/tree/v1.0.8). Use your own signing key for a personal Android build.
