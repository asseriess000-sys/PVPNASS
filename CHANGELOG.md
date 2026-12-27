# История выпусков PVPNASS

## [1.0.9-beta.1](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.9-beta.1-android) · Android · 27 декабря 2026 / 27 December 2026

- При переключении сервера в совместимом режиме Android сохраняет VPN-интерфейс. В настройках можно проверить фоновую работу.
- Приоритет полного JSON сохраняется при автоподборе и при появлении полного профиля после первой загрузки. Явный выбор отдельного варианта остаётся доступен.
- При повторном импорте и обновлении приложения сохраняются профиль и параметры оформления. Повреждённые ответы не стирают рабочие правила.
- Настройки сгруппированы, добавлены поиск, подсказки и предпросмотр. Ссылка поддержки открывается с подтверждением.
- В режиме «Серверы на главной» подписки сворачиваются по отдельности. Выбор доступен по флагу и названию, поиск видит и свёрнутые группы. Справа можно измерить задержку.
- «Малина» открывает новый главный экран с малиновым акцентом. На видимом экране анимация продолжается без касаний, при сворачивании приостанавливается.
- Появился отдельный раздел обновлений. Выбор канала, получение метаданных и загрузка APK доступны во время VPN. Установка требует подтверждения и может прервать связь.

[Изменения на русском и английском](app/assets/releases/1.0.9-beta.1.md) · [Инструкция для Android](README.md)

## [1.0.8](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.8) · 21 декабря 2026 / 21 December 2026

### Новое

- **Резервная копия** — сохраните подписки, серверы и настройки в зашифрованный файл. Для восстановления нужен ваш пароль.
- **Свои темы** — соберите дневной и ночной варианты, выберите фон из фото или короткого видео и посмотрите результат на весь экран. Темой можно поделиться в одном файле.
- **Кнопки со стикерами** — назначьте картинки для трёх состояний. На Android отправьте файл из Telegram через «Поделиться». Набор по публичной ссылке загружается через stickerapi.sbs только по вашей команде.
- **Сезоны и праздники** — четыре времени года и двадцать праздников меняют оформление по местному календарю. Можно оставить любимый вариант, убрать отдельные даты или отключить движение.
- **VPN и прокси одновременно** — на Android можно включить локальные порты вместе с туннелем, оставить только SOCKS5 и выбрать свой логин и пароль.
- **Главный экран** — настройте быстрые действия, папки, компактную кнопку, список серверов под ней и чёрный фон для OLED. На Android можно сменить значок и взять цвета системы.
- **Маршруты** — импорт наборов правил с проверкой перед применением. Можно временно отключить свои правила.

### Улучшения

- **Пинг** — собственный адрес HTTPS, время ожидания от 1 до 20 секунд и пять вариантов отображения результата.
- **Подписки** — для каждой доступны свои параметры обновления, сортировки, пинга и маршрутов. На Android можно разрешить обновления в фоне.
- **Подключение** — настройте порты локального прокси, правила для UDP, проверку текущего соединения и выбор сервера при запуске. Для совместимых ссылок доступны Mux и Fragment.
- **Туннель Android** — настройка DNS, исключений IP, работы при блокировке, ограничений памяти и числа соединений.
- **Статистика** — график скорости за текущий сеанс и выбор срока хранения журнала.

### Исправления

- **Маршрутизация** — если домен отсутствует в списке, режим поиска по IP теперь даёт ядру выполнить вторую проверку.

### New

- **Encrypted backup** — save subscriptions, servers and settings to a password-protected file. Keep the password for restoring it.
- **Custom themes** — design separate day and night layouts, add a photo or short video, then preview your theme in full screen. Share both designs in one file.
- **Sticker buttons** — pick pictures for three connection states. On Android share a file from Telegram. Public pack links use stickerapi.sbs only when you choose to load a pack.
- **Seasons and holidays** — four seasons and twenty holidays follow your local calendar. Keep a favourite design, skip dates or turn off motion.
- **VPN and proxy together** — on Android you can run local ports alongside the tunnel, keep only SOCKS5 and set your own username and password.
- **Home screen** — set up shortcuts, folders, a compact button, inline servers and an OLED black background. Android also supports app icons and the system accent.
- **Routing** — review imported rules before applying them and pause your custom rules at any time.

### Improvements

- **Latency** — custom HTTPS target, timeouts from 1 to 20 seconds and five ways to display the result.
- **Subscriptions** — each provider can have its own refresh, sorting, latency and routing settings. Android can refresh providers in the background if enabled.
- **Connection** — choose local proxy ports, UDP rules, active session checks and startup server selection. Mux and Fragment are available for compatible links.
- **Android tunnel** — DNS settings, IP exclusions, screen lock behaviour, memory and connection limits.
- **Statistics** — a speed chart for the current session and log retention controls.

### Fixes

- **Routing** — after a domain miss, IPIfNonMatch now allows a second pass over IP rules.

[Исходники FFmpegKit и лицензии / FFmpegKit sources and licenses](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.8/PVPNASS-1.0.8-media-sources.zip)

## [1.0.7](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.7) · 21 декабря 2026

### Новое

- **Просмотр конфигурации Xray** — удерживайте строку сервера и выберите «Посмотреть JSON». Для обычной ссылки можно увидеть полную конфигурацию с вашими настройками. Исходный JSON от панели доступен отдельно, если она его прислала.
- **Подписки в UTF-16** — приложение читает ответы с меткой порядка байтов (BOM).
- **Проверка подписки** — в параметрах подписки нажмите «Проверить без сохранения». Сравните число серверов и правил. Если приложение нашло недостающие JSON, их можно добавить к совпавшим ссылкам.
- **Выбор сервера** — нажмите «Измерить и выбрать», чтобы найти подходящий сервер с наименьшей задержкой в текущем списке. Во время сеанса приложение использует недавние замеры.
- **Правила сайтов** — в разделе «Маршрутизация → Селекторы» можно сохранять наборы правил. При переносе на другое устройство выберите серверы заново. По умолчанию правила из JSON провайдера имеют приоритет.
- **Режим «Только прокси» на Android** — для отдельных приложений доступны SOCKS5 и HTTP по паролю. Этот режим не создаёт VPN для всего телефона. В доверенной сети Wi-Fi можно открыть доступ одному адресу на 15 минут.

### Улучшения

- **Смена сервера** — нажмите на другой профиль при включённом VPN. Если нажать несколько раз подряд, приложение учтёт последний выбор. На Android оно проверит профиль до остановки VPN. Во время переключения трафик может ненадолго пойти напрямую.
- **Смена сети на Android** — приложение замечает смену IP-адреса даже в одной сети Wi-Fi. После длительной потери сети оно повторно запускает ядро при возвращении связи.
- **Выбор приложений на Android** — ищите по названию или имени пакета. Если Android не показывает ранее выбранное приложение, можно обновить список или вручную снять отметку.

### Исправления

- **Профили подписки** — улучшен поиск JSON с правилами провайдера для обычных ссылок. Если при обновлении панель не вернула прежние профили для этих ссылок, приложение сохраняет предыдущую версию подписки.
- **Пинг на Android** — замеры через Xray выполняются в отдельном процессе. Настройки DNS и выходов тестового подключения отделены от действующего сеанса VPN.

### New

- **Xray configuration preview** — press and hold a server and choose “View JSON” to see the full configuration built from a link and your settings. If the panel supplied a JSON profile, you can view the original separately.
- **UTF-16 subscriptions** — the app reads responses with a byte order mark (BOM).
- **Subscription check** — choose “Check without saving” in subscription settings to compare server and rule counts. You can add missing JSON profiles to matching links.
- **Server selection** — use “Measure and select” to choose a compatible server with the lowest latency in the current list. During a session the app uses recent measurements.
- **Site rules** — save sets of rules under Routing → Selectors. Select the servers again after importing a set on another device. Provider JSON rules take priority by default.
- **Proxy only on Android** — individual apps can use password-protected SOCKS5 and HTTP. This mode does not start a device-wide VPN. On trusted Wi-Fi you can allow one address to connect for 15 minutes.

### Improvements

- **Server switching** — tap another profile while the VPN is on. If you tap several profiles in quick succession, the app uses your last choice. Android checks the new profile before stopping the VPN. Traffic may briefly go directly to the internet during the switch.
- **Network changes on Android** — the app detects IP address changes even on the same Wi-Fi network. After a prolonged network outage, it restarts the core when the network returns.
- **App selection on Android** — search by app name or package name. If Android no longer lists a selected app, you can refresh the list or deselect it manually.

### Fixes

- **Subscription profiles** — improved matching of provider JSON rules to server links. If a refresh omits the JSON profiles previously supplied for those links, the app keeps the previous subscription.
- **Latency tests on Android** — Xray tests run in a separate process to keep their DNS settings and outbound connections separate from the active VPN session.

## [1.0.6](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.6) · 20 декабря 2026

### Новое

- **Первый запуск** — выберите язык, вставьте ссылку или используйте QR-код. Проверьте адрес провайдера перед добавлением. После импорта можно сразу нажать кнопку подключения.
- **Оформление** — окна и меню учитывают стиль карточек, скругление и уровень эффектов. Матовые темы обходятся без размытия.

### Улучшения

- **Смена сети на Android** — при смене Wi-Fi или переходе на мобильную сеть приложение сохраняет таймер и проверяет, к какой сети привязан VPN. Открытые соединения могут прерваться.
- **Пинг** — названия Keepalive, Default и Double одинаковы во всех языках. Для TCP и ICMP доступен запасной IP-адрес. На Android при смене сети проверка останавливается.
- **Подписки** — большие ответы обрабатываются отдельно от интерфейса. Запросы к одной панели могут использовать общее соединение.

### Исправления

- **Загрузка страниц** — исправлено зависание соседних запросов во время медленной загрузки на Android в профилях VLESS с WebSocket, TLS, Mux и отдельным XUDP.
- **Работа в фоне** — на Android смахивание окна не останавливает службу VPN. Ошибка при обновлении скорости в уведомлении больше не прерывает сеанс.
- **Мобильный интернет** — в совместимых группах автовыбора ответ сервера без передачи данных в туннель больше не завершает подбор сам по себе.
- **Ссылки** — параметры вложенной подписки и символ @ в настройках транспорта больше не меняют адрес назначения.
- **Статус VPN** — если через восемь секунд после начала передачи нет входящих данных, приложение покажет, что ждёт ответ. Для ссылки с парным профилем можно выбрать автовыбор JSON.

### New

- **First launch** — choose a language, paste a subscription link or use a QR code. Check the provider address before adding it. The first usable server is ready to connect.
- **Appearance** — menus and dialogs follow the card style, corner radius and effects setting. Matte themes skip blur.

### Improvements

- **Network changes on Android** — the app keeps the session timer and checks the network used by the VPN when switching between Wi-Fi networks or to mobile data. Open connections may be interrupted.
- **Latency** — Keepalive, Default and Double have the same names in both languages. TCP and ICMP can try an alternate IP address. Android stops a running test when the network changes.
- **Subscriptions** — large responses are parsed off the UI thread. Requests to the same panel can reuse a connection.

### Fixes

- **Page loads** — fixed a stall affecting other requests during a slow download on Android for VLESS profiles using WebSocket, TLS, Mux and separate XUDP.
- **Background operation** — swiping the app away on Android leaves the VPN service running. A failed notification speed refresh no longer ends the session.
- **Mobile data** — for compatible automatic groups, a server reply with no tunnel delivery no longer stops selection on its own.
- **Links** — nested subscription parameters and @ signs in transport settings no longer change the destination.
- **VPN status** — if no data comes back within eight seconds of sending traffic, the app shows that it is waiting for a reply. A matching automatic JSON profile can be selected when available.

| Платформа | 1.0.5 | 1.0.6 |
| --- | --- | --- |
| Windows x64 | 1.0.5+13 | 1.0.6+15 |
| Android ARM64 | 2013 | 2015 |
| Android ARMv7 | 1013 | 1015 |
| Android x86-64 | 4013 | 4015 |

В некоторых сетях возможны задержки первых запросов и нестабильная скорость одиночных загрузок.

## [1.0.5](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.5) · 20 декабря 2026

### Новое

- **Параметры подписки** — в одной карточке видны название, количество серверов и расход трафика. Ниже расположены срок действия, время обновления и действия с подпиской.

### Улучшения

- **Мобильная сеть Android** — для совместимых JSON с одной группой автовыбора приложение использует серверы провайдера без фоновых запросов к проверочному сайту. Если данные уходят без ответа, следующие соединения могут перейти на другой сервер той же группы.
- **Смена сети** — при возврате на Wi-Fi снова действует исходный автовыбор подписки. Ручной замер доступности остаётся по запросу.

### Исправления

- **Малина** — с главного экрана убрана лишняя кнопка оформления.
- **Цвета тем** — окно обновления, первый запуск и карточки используют цвета выбранной темы.

### New

- **Subscription details** — see the name, server count and traffic usage together. Expiration, refresh times and subscription actions appear below.

### Improvements

- **Cellular data on Android** — compatible JSON profiles with one automatic selection group use provider servers without background requests to a test site. If traffic goes unanswered, new connections can use the next server in the same group.
- **Network changes** — returning to Wi-Fi restores the provider’s original selection policy. Manual latency tests remain available.

### Fixes

- **Berry** — removed the duplicate appearance shortcut from the home screen.
- **Theme colors** — updates, the welcome screen and cards follow the selected theme.

| Платформа | 1.0.4 | 1.0.5 |
| --- | --- | --- |
| Windows x64 | 1.0.4+12 | 1.0.5+13 |
| Android ARM64 | 2012 | 2013 |
| Android ARMv7 | 1012 | 1013 |
| Android x86-64 | 4012 | 4013 |

Сохранённые профили не меняются. Поведение в сети конкретного оператора требует проверки с SIM-картой.

## [1.0.4](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.4) · 20 декабря 2026

### Новое

- **Удалить подписку** — откройте боковое меню и выберите подписку. Приложение покажет её название и попросит подтвердить удаление с устройства. Подписка у провайдера сохранится.
- **Параметры подписки** — обновление, переименование и дополнительные настройки доступны из бокового меню. Отдельная вкладка «Подписки» больше не нужна.

### Улучшения

- **Установка на Android** — если автоматическая установка не удалась, можно передать уже проверенный APK системному установщику без повторного скачивания.
- **Меньше лишней работы** — приложение считает серверы только для открытой подписки. При передаче файла системному установщику клиент не записывает вторую копию APK в сессию установки.

### Исправления

- **Обновление на Xiaomi** — на устройствах Xiaomi, Redmi и POCO приложение открывает стандартное окно подтверждения Android сразу после проверки пакета.
- **Активное подключение** — перед удалением используемой подписки приложение попросит отключиться. Остальные подписки и отдельно добавленные серверы остаются на устройстве.

### New

- **Remove subscription** — select a subscription from the side menu and confirm its name. Removal affects this device only. Your plan stays active with the provider.
- **Subscription details** — refresh, rename and edit a subscription from the side menu. The separate Subscriptions tab is gone.

### Improvements

- **Android installer** — if automatic installation fails, open the verified APK in the system installer without downloading it again.
- **Less work** — the app counts servers only for the selected subscription. When handing the APK to the system installer, it skips copying the file into a separate installation session.

### Fixes

- **Xiaomi updates** — Xiaomi, Redmi and POCO devices open Android’s confirmation screen directly after package verification.
- **Active connections** — disconnect before removing a subscription that is in use. Other subscriptions and manually added servers remain on the device.

| Платформа | 1.0.3 | 1.0.4 |
| --- | --- | --- |
| Windows x64 | 1.0.3+11 | 1.0.4+12 |
| Android ARM64 | 2011 | 2012 |
| Android ARMv7 | 1011 | 1012 |
| Android x86-64 | 4011 | 4012 |

Если старый клиент не может завершить установку, откройте APK из загрузок и нажмите «Обновить». Удалять прежнюю версию не нужно.

## [1.0.3](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.3) · 20 декабря 2026

### Новое

- **Первый запуск** — вставьте ссылку прямо на приветственном экране или откройте сканер QR-кодов. Перед сохранением можно проверить состав подписки.
- **Что нового** — откройте список изменений в разделе «О приложении» даже без интернета.

### Улучшения

- **Обновления** — в окне видны обе версии. Список изменений прокручивается отдельно, а кнопка обновления остаётся под рукой.
- **Загрузка** — следите за процентами скачивания и проверкой файла. Имя пакета и SHA-256 можно посмотреть в подробностях.
- **Расход энергии** — на стартовом экране больше нет непрерывной фоновой анимации.

### Исправления

- **Ограничения GitHub** — если сервис просит подождать, приложение подскажет время следующей проверки и пропустит лишние запросы.
- **Повторная загрузка** — при превышении времени ожидания приложение останавливает передачу файла перед новой попыткой.

### New

- **Welcome screen** — paste a subscription link or open the QR scanner, then review the import before saving.
- **What’s new** — read the installed version’s release notes offline in About.

### Improvements

- **Update window** — compare versions and scroll through changes while the update button stays in view.
- **Download progress** — follow the download and file verification. Expand the details to see the file name and SHA-256.
- **Battery use** — the welcome screen no longer runs a continuous background animation.

### Fixes

- **GitHub request limits** — see when to retry. The app skips repeated checks during the waiting period.
- **Retrying downloads** — the app stops a timed-out transfer before the next attempt.

| Платформа | 1.0.2 | 1.0.3 |
| --- | --- | --- |
| Windows x64 | 1.0.2+10 | 1.0.3+11 |
| Android ARM64 | 2010 | 2011 |
| Android ARMv7 | 1010 | 1011 |
| Android x86-64 | 4010 | 4011 |

Переход на 1.0.3 показывает окно из вашей текущей версии. Новое оформление можно посмотреть сразу после установки в **Настройки → О приложении → Что нового**. Там доступны изменения установленной версии. Кнопка обновления появится при выходе следующей версии.

## [1.0.2](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.2) · 20 декабря 2026

- Плитка Android больше не запускает старую копию профиля после изменения его параметров или правил подписки. Первый запуск после обновления выполните из приложения. Изменения пинга и избранного не сбрасывают профиль.
- При перезапуске ядра после смены сети таймер Android сохраняет длительность сеанса.
- В меню выбора видны параметры ссылки и JSON. Если одна ссылка повторяется у нескольких серверов подписки, появляется подсказка.
- Исправлен выбор пакета при совпадении версий в двух тегах. Некорректный номер тега больше не прерывает проверку остальных обновлений.

| Платформа | 1.0.1 | 1.0.2 |
| --- | --- | --- |
| Windows x64 | 1.0.1+9 | 1.0.2+10 |
| Android ARM64 | 2009 | 2010 |
| Android 32-бит ARM | 1009 | 1010 |
| Android x86-64 | 4009 | 4010 |

## [1.0.1](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.1) · 20 декабря 2026

В Android вернулись цветные подписи протокола, транспорта и защиты. В обеих версиях уменьшена частота перерисовки декора и фоновых проверок. Служба Android обновляет статистику реже, когда приложение скрыто или экран выключен.

Изменён выбор DNS для адреса сервера в Android. Исправлен случай, когда запросы DNS шли на первый выход вместо общего балансировщика JSON. Проверка при ограничениях оператора остаётся открытой.

Кнопка «Обновить» в 1.0.1 загружает файл, проверяет SHA-256 и запускает установку. Android сверяет подпись и может попросить подтверждение. На Windows автоматически обновляется установленная версия, для ZIP открывается мастер. При переходе с 1.0.0 нужно открыть скачанный файл вручную.

| Платформа | 1.0.0 | 1.0.1 |
| --- | --- | --- |
| Windows x64 | 1.0.0+8 | 1.0.1+9 |
| Android ARM64 | 2008 | 2009 |
| Android 32-бит ARM | 1008 | 1009 |
| Android x86-64 | 4008 | 4009 |

## [1.0.0](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.0) · 19 декабря 2026

Первый стабильный выпуск для Windows 10/11 x64 и Android 7+. [Скачать для Windows](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0/PVPNASS-1.0.0-windows-x64-setup.exe) · [Скачать для Android ARM64](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0/PVPNASS-1.0.0-android-arm64-v8a.apk) · [Все контрольные суммы](https://github.com/asseriess000-sys/PVPNASS/releases/download/v1.0.0/SHA256SUMS.txt)

Интерфейс и функции сохранены из RC3. Изменились номер сборки, название в приложении и версия установщика. Один тег `v1.0.0` объединяет файлы обеих платформ. RC3 распознаёт этот выпуск как обновление, даже если бета-версии отключены.

| Вариант | RC3 | 1.0.0 |
| --- | --- | --- |
| Windows x64 | 1.0.0+7 | 1.0.0+8 |
| Android ARM64 | 2007 | 2008 |
| Android 32-бит ARM | 1007 | 1008 |
| Android x86-64 | 4007 | 4008 |

Для перехода откройте **Настройки → О приложении → Проверить обновления**. Скачайте и откройте проверенный файл. Сохраните прежнюю установку и выберите обновление поверх неё.

## 1.0.0-rc.3 · 19 декабря 2026

[Windows x64](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.0-rc.3-windows) · [Android 7+](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.0-rc.3-android)

Обе платформы используют общую версию интерфейса и сборку `1.0.0+7`.

### Оформление

- У студии появились категории и поиск по фону и кнопке. Доступны 77 готовых сочетаний, 47 сцен и 26 кнопок.
- В полноэкранной примерке можно сравнить состояния подключения, размеры кнопки и дневное и ночное оформление.
- Добавлены новые пейзажи, карбон, световые эффекты и движение слоёв. В каталоге при прокрутке отображаются неподвижные миниатюры.
- Убраны повторяющиеся названия, исправлено обрезание фильтров в узких окнах и добавлены подсказки для пустого избранного.

### Навигация и журнал

- Изменить порядок папок и плотность списка можно со страницы серверов и из настроек.
- Можно отменить снятие отметки «Избранное», даже если сервер исчез из текущего списка.
- Исправлена потеря фокуса при поиске настроек. Сохраняется введённый запрос при возврате из раздела.
- При копировании и сохранении журнала виден отфильтрованный отчёт. Отмена сохраняет прежнее содержимое буфера обмена.

### Обновление

Для Windows доступны EXE и ZIP. Для Android выпущены APK с кодами 1007 (ARM), 2007 (ARM64) и 4007 (x86-64). Файлы APK подписаны тем же ключом, что и Beta 1. На Android с момента Beta 1 также добавлены виджет, проверка обновлений и смена сервера во время подключения.

## Предыдущие выпуски

- [1.0.0-rc.2 для Windows](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v1.0.0-rc.2-windows) — меню, сортировка серверов, настройки масштаба и темы, переключение серверов.
- [0.1.0 Beta 1 для Android](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v0.1.0-beta.1-android) — первый открытый выпуск Android.
- [0.1.0 Beta 1 для Windows](https://github.com/asseriess000-sys/PVPNASS/releases/tag/v0.1.0-beta.1) — первый открытый выпуск Windows x64.
