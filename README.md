# PVPNASS

VPN-клиент на базе [Xray-core](https://github.com/XTLS/Xray-core) для Android и Windows. Вставьте ссылку от провайдера или отсканируйте QR-код, выберите сервер и нажмите кнопку подключения. Интерфейс доступен на русском и английском языках.

**[Скачать APK для большинства телефонов (ARM64)](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-arm64-v8a.apk)** · [Стабильная 1.0.8](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.8) · [Что изменилось](CHANGELOG.md) · [English](#english)

<p align="center">
  <img src="docs/screenshots/android-109/welcome.png" width="31%" alt="Как добавить подписку на первом экране">
  <img src="docs/screenshots/android-109/home.png" width="31%" alt="Подключение с таймером, выбранным сервером и кнопкой проверки">
  <img src="docs/screenshots/android-109/servers.png" width="31%" alt="Выбор сервера после обновления подписки">
</p>

Снимки сделаны на Xiaomi 12 с демонстрационными данными в **1.0.9-beta.1**. [Настройки](docs/screenshots/android-109/settings.png) · [Подтверждение установки](docs/screenshots/android-109/update.png)

**[Тестовая версия для Android 1.0.9-beta.1](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.9-beta.1-android)** · [ARM64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.9-beta.1-android/PVPNASS-1.0.9-beta.1-android-arm64-v8a.apk) · [ARM 32-бит](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.9-beta.1-android/PVPNASS-1.0.9-beta.1-android-armeabi-v7a.apk) · [x86-64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.9-beta.1-android/PVPNASS-1.0.9-beta.1-android-x86_64.apk) · [SHA-256](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.9-beta.1-android/SHA256SUMS.txt)

В бете обновлены главный экран и настройки. «Малина» сохраняет красный акцент и новую круглую кнопку. Анимация идёт, пока приложение открыто. Предварительная версия может содержать ошибки. Если хотите остаться на стабильном канале, используйте 1.0.8.

Чтобы выбирать серверы прямо на главной, найдите в настройках «Серверы на главной». Нажмите на название подписки, чтобы свернуть её список, или на флаг или название сервера, чтобы выбрать его. Молния рядом с подпиской проверит её серверы. Для одного сервера нажмите на время отклика или молнию в его строке. [Примеры на тестовых данных в «Ауре»](app/test/app/goldens/home-servers-ru-390.png) и [«Малине»](app/test/app/goldens/home-servers-berry-ru-390.png).

## Где скачать

| Платформа | Стабильная 1.0.8 | Требования |
| --- | --- | --- |
| Android | [ARM64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-arm64-v8a.apk) · [ARM 32-бит](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-armeabi-v7a.apk) · [x86-64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-x86_64.apk) | Android 7 и новее, только один подходящий APK |
| Windows | [Установщик](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-windows-x64-setup.exe) · [ZIP](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-windows-x64.zip) | Windows 10 версии 1809 и новее, x64. Установщик без цифровой подписи |
| Linux | Пакет пока не опубликован | Работа приостановлена |

[Контрольные суммы SHA-256](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/SHA256SUMS.txt) · [Все выпуски](https://github.com/asseriess000-sys/PVPNASS/releases)

## Первое подключение на Android

1. Скачайте подходящий APK и откройте его из «Загрузок». Если телефон запросит разрешение на установку из этого источника, дайте его только на время установки. Для сохранения данных выберите «Обновить» поверх прежней версии.
2. Выберите язык. Вставьте личную ссылку от своего провайдера или отсканируйте его QR-код. Подтвердите добавление. После первого импорта появятся настройки.
3. Откройте список серверов и нажмите на нужный. Если провайдер выдаёт полный JSON с правилами, оставьте его включённым. У ряда провайдеров простая ссылка с тем же названием не даёт доступа к интернету.
4. Нажмите кнопку подключения. Подтвердите создание VPN в Android. Уведомления понадобятся для управления из шторки. Разрешение на них запрашивается отдельно.
5. Нажмите «Проверить соединение». Чтобы сменить сервер, откройте список и один раз нажмите на другую строку. Передача данных может ненадолго приостановиться.

**Форматы.** Поддерживаются открытые подписки, списки ссылок, Base64 и полные конфигурации Xray JSON. Среди протоколов есть VLESS, VMess, Trojan, Shadowsocks, Hysteria 2, WireGuard, SOCKS и HTTP-прокси. Совместимость зависит от транспорта и параметров. Для SSR, TUIC, Hysteria 1 и закрытых форматов запросите у провайдера совместимую конфигурацию.

**Правила.** Удерживайте строку сервера и выберите «Посмотреть JSON», чтобы сравнить исходный профиль и конфигурацию для Xray. Провайдер может отправлять часть трафика напрямую или блокировать её. Проверяйте источники и правила перед импортом.

## Xiaomi и работа в фоне

В 1.0.9 откройте **Настройки → Система → Работа в фоне**. Проверьте согласие на VPN и состояние уведомлений. Если соединение останавливается после блокировки, на HyperOS 3 проверьте два пункта.

- Из «Оптимизация батареи» перейдите в карточку приложения и откройте «Питание → Сведения о батарее → Контроль активности». Режим «Нет ограничений» может увеличить расход заряда.
- Из «Автозапуск» откройте «Автозапуск в фоновом режиме». Проверьте положение переключателя у PVPNASS. На других прошивках названия могут отличаться.

После возврата приложение повторно запрашивает доступные статусы. Если система скрывает значение, проверьте его вручную. [Подробная памятка](docs/learn/background-109.md)

## Обновление Android

Для перехода с официальной 1.0.8 сначала сохраните резервную копию. Когда можно прервать соединение, отключите VPN и откройте **Настройки → О приложении**. Включите **Включать бета-версии** и нажмите **Проверить обновления**. Если скачивание недоступно, откройте подходящий APK из раздела беты выше и выберите **Обновить**. Сохраняйте установленное приложение и его данные. Если Android не принимает подпись, остановите установку.

В 1.0.9 откройте **Настройки → Обновления приложения**. По умолчанию доступны стабильные версии. Переключатель «Получать бета-версии» добавляет тестовые выпуски. Клиент предлагает самую новую совместимую версию. Если выключить переключатель на бете, более старая стабильная версия не заменит её.

Поиск и загрузка при активном VPN используют его правила. Перед установкой клиент проверяет пакет. Нажмите «Позже», чтобы продолжить работу. Android может прервать связь при установке. Дождитесь системного подтверждения, затем проверьте фактическую версию и состояние VPN. При отмене вернитесь в PVPNASS и при необходимости нажмите «Подключиться снова».

[Ветка release](https://github.com/asseriess000-sys/PVPNASS/tree/release) хранит принятый код. В [ветке beta](https://github.com/asseriess000-sys/PVPNASS/tree/beta) идут проверки. Для обновлений клиент читает опубликованные выпуски GitHub. Тестовые APK из Actions имеют временную подпись и не подходят для обновления основной установки.

## Приватность

Ссылка подписки, JSON, QR-код и резервная копия могут давать доступ к аккаунту. Храните их отдельно от скриншотов и журналов. Не отправляйте их в открытые обсуждения. При обновлении подписки запрос получает провайдер, в том числе идентификатор устройства для панели. Поиск выпусков обращается к GitHub. При переходе в поддержку или личный кабинет проверьте адрес во внешнем браузере.

## Частые вопросы

**Почему при подключении сайт не открылся?** Проверьте обычную сеть, срок действия подписки и результат «Проверить соединение». Если у сервера есть стрелка с двумя вариантами, попробуйте «Автовыбор | JSON». Обычная ссылка и полный профиль могут вести по разным маршрутам.

**Что делать, если обновление подписки не удалось?** Проверьте соединение и повторите обновление в параметрах подписки. При повреждённом ответе сохраните прежние профили. Не удаляйте подписку ради повторной загрузки.

**Как проверить скачанный APK?** Сравните результат команды `Get-FileHash .\PVPNASS-1.0.8-android-arm64-v8a.apk -Algorithm SHA256` в PowerShell со строкой этого файла в списке сумм. Подставьте имя своей сборки. Если сумма отличается, удалите только скачанный файл и повторите загрузку из официального выпуска.

**Где сообщить об ошибке?** Воспользуйтесь [шаблоном](.github/ISSUE_TEMPLATE/bug_report.md). Укажите версии, условия и шаги на вымышленных данных.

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

## Установка стабильной версии Windows

Перед обновлением отключитесь и закройте PVPNASS через значок в трее. Скачайте EXE, сверьте сумму и откройте мастер. Windows может показать предупреждение SmartScreen. В комплект включены библиотеки Visual C++.

Установка или обновление службы TUN выбраны по умолчанию. Служба требует прав администратора. Если нужен только системный прокси, снимите флажок TUN. Для ZIP распакуйте всю папку и запустите `pvpnass.exe`. Службу можно установить позже в настройках подключения.

## Обратная связь

[Сообщить об ошибке](https://github.com/asseriess000-sys/PVPNASS/issues) · [Конфиденциальное сообщение о безопасности](SECURITY.md)

Укажите версию приложения, ОС, шаги и результат. Уберите из сообщений и снимков ссылки подписок, QR-коды, ключи, полные профили и личные данные. Перед отправкой журнала проверьте его содержимое в предпросмотре.

## Сборка из исходников

Для Android в этой ветке используйте те же команды и версии инструментов. Исходники стабильной версии соответствуют тегу выпуска.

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

Enable **Servers on home screen** in Settings. Tap a subscription to collapse its list, a flag or name to select a server, and the lightning bolt or latency value to run a check.

The stable Android release is **1.0.8**. [Android 1.0.9-beta.1](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.9-beta.1-android) is an optional preview. To try it from 1.0.8, back up your data, disconnect when it is safe to do so and enable beta releases under **Settings → About**. Check for updates or install the matching APK over your existing app. The screenshots above show a test subscription on a Xiaomi 12. In the new Android client, open **Settings → App updates** to select a channel. Wait for a compatible stable update if you turn beta updates off. Android may interrupt the VPN when it installs an update. Select “Later” to keep the current session.

PVPNASS is a free, open-source Xray client for Windows and Android. Use a subscription from a provider you trust. The current stable release is **1.0.8**. If the previous Android version cannot finish the upgrade, download the APK here, open it in Downloads and choose **Update**. Keep the existing app and subscription. Android may ask for confirmation. Paste a subscription link or use a QR code to get started. Settings appear after import. On Android, if the VPN is on but pages do not load, try the matching automatic JSON profile when offered. Initial requests can time out on some networks. Wait a few seconds and retry. Single-file transfer speeds can vary. Check background operation after locking the screen if your device restricts background apps. To manage or remove a subscription, open the side menu. Select **Settings → About → What’s new** to read the release notes offline.

- **Windows 10 (1809+) / 11 x64** · [Installer](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-windows-x64-setup.exe) · [ZIP](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-windows-x64.zip) · [Checksums](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/SHA256SUMS.txt). Exit the old client from the tray first. The installer is unsigned and includes the Visual C++ runtime. The optional TUN service is selected by default and requires administrator approval. Deselect it for System Proxy only.
- **Android 7+** · [ARM64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-arm64-v8a.apk) · [32-bit ARM](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-armeabi-v7a.apk) · [x86-64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-android-x86_64.apk) · [Checksums](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/SHA256SUMS.txt). Install one APK. Most phones use ARM64. Update in place to keep your data. After updating, connect once from the app to refresh the Quick Settings tile.

Import a trusted subscription, choose a server and press the power button. On Android approve the VPN prompt. JSON routing rules can send traffic directly. Traffic may pause briefly when switching servers. Check your report before sharing. Keep credentials, QR codes and profiles out of [public issues](https://github.com/asseriess000-sys/PVPNASS/issues).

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

[Android 1.0.9-beta.1 · Исходники и инструкции / Sources and build instructions](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.9-beta.1-android/PVPNASS-1.0.9-beta.1-android-media-sources.zip) · [Архив 1.0.8 / 1.0.8 archive](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-media-sources.zip) · [Android](app/assets/licenses/FFmpegKit-Android.txt) · [Windows](app/assets/licenses/FFmpegKit-Windows.txt)

Для работы с видео используются библиотеки FFmpeg n9.1 и FFmpegKit 9.1 Video. Исходники и скрипты изменений доступны в отдельном архиве этого выпуска. Лицензии также доступны в разделе «О приложении».

Video processing uses FFmpeg n9.1 and FFmpegKit 9.1 Video. The linked release archive includes source packages, scripts for vendor modifications, notices and build instructions. The application source and build scripts are available at [v1.0.9-beta.1-android](https://github.com/asseriess000-sys/PVPNASS/tree/v1.0.9-beta.1-android) and [v1.0.8](https://github.com/asseriess000-sys/PVPNASS/tree/v1.0.8). Use your own signing key for a personal Android build.
