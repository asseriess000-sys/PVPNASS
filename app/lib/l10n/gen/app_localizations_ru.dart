// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get androidDnsAutomatic =>
      'Автоматически · системный DNS для адресов VPN-серверов';

  @override
  String get androidDnsResetHint =>
      'Чтобы вернуть автоматический выбор, очистите поле прямого DNS и сохраните изменения.';

  @override
  String fillProfiles(int count) {
    return 'Добавить недостающие JSON ($count)';
  }

  @override
  String get fillExplanation =>
      'Исходные ссылки сохранятся. Профили с автовыбором появятся отдельным вариантом. Выберите нужный вариант и подключитесь заново.';

  @override
  String get formatChange =>
      'Провайдер изменил формат и список серверов. Ссылки на устройстве сохранены.';

  @override
  String get reviewFormat => 'Проверьте ответ перед ручным обновлением.';

  @override
  String get inspectSubscription => 'Проверить без сохранения';

  @override
  String get inspectNote =>
      'Проверка запрашивает подписку с текущими настройками. Серверы и правила на устройстве остаются прежними.';

  @override
  String inspectStored(Object profiles, Object rules, Object total) {
    return 'На устройстве • Серверы $total · JSON $profiles · Правила $rules';
  }

  @override
  String inspectResponse(Object profiles, Object rules, Object total) {
    return 'Ответ панели • Серверы $total · JSON $profiles · Правила $rules';
  }

  @override
  String inspectSupplement(Object count) {
    return 'Дополнительный запрос • $count JSON';
  }

  @override
  String get inspectNotFound =>
      'Дополнительный запрос не вернул профилей JSON. Проверьте у провайдера адрес подписки и формат для PVPNASS.';

  @override
  String get inspectLinks =>
      'Пришли только ссылки. Чтобы получить правила, запросите у провайдера подписку в формате Xray JSON.';

  @override
  String inspectMetadata(Object hwid, Object refill) {
    return 'Активный HWID в ответе — $hwid. Дата сброса трафика — $refill.';
  }

  @override
  String get inspectYes => 'есть';

  @override
  String get inspectNo => 'нет';

  @override
  String inspectFormat(Object format) {
    return 'Основной ответ • $format';
  }

  @override
  String get inspectPlain => 'Список ссылок';

  @override
  String get inspectRulesDisabled =>
      'Правила из JSON выключены в настройках маршрутизации.';

  @override
  String get inspectChange =>
      'Чтобы применить новые профили, нажмите «Обновить» и подключитесь заново.';

  @override
  String get androidAppsNoMatches =>
      'Приложения не найдены. Измените запрос или включите показ системных приложений.';

  @override
  String get androidAppsUnavailable =>
      'Не удалось загрузить список приложений. Обновите список или вернитесь к предыдущим настройкам.';

  @override
  String get androidAppsMissing =>
      'Android не вернул отмеченные пакеты. Обновите список или снимите отметки, чтобы убрать их из правила.';

  @override
  String get swapQueued => 'Смена сервера ожидает завершения текущего действия';

  @override
  String get swapInvalid =>
      'Профиль не прошёл проверку. Текущее подключение сохранено.';

  @override
  String get preparedJson => 'Конфигурация для Xray';

  @override
  String get generatedFromLink =>
      'Провайдер прислал ссылку. DNS и маршруты добавлены из настроек приложения.';

  @override
  String get preparedJsonInfo =>
      'Предпросмотр для следующего подключения. Входы и служебные параметры задаёт приложение.';

  @override
  String get previewPorts =>
      'Порты для примера. При запуске приложение выберет свободные порты.';

  @override
  String get damagedRefresh =>
      'В ответе есть повреждённые записи. Сохранена предыдущая версия подписки.';

  @override
  String invalidEntries(Object positions) {
    return 'Проверьте записи с номерами $positions.';
  }

  @override
  String get damagedAction =>
      'Проверьте формат у провайдера и повторите обновление.';

  @override
  String get partialProfile => 'Часть записей пропущена.';

  @override
  String get previewFailed =>
      'Не удалось подготовить профиль. Проверьте настройки маршрутов и формат JSON.';

  @override
  String scalePercent(int value) {
    return 'Размер текста · $value%';
  }

  @override
  String sampleTransfer(String unit) {
    return 'Скорость ↓ 2456  ↑ 310 $unit';
  }

  @override
  String get folderVisibility => 'Папки серверов';

  @override
  String get moveTabUp => 'Выше';

  @override
  String get moveTabDown => 'Ниже';

  @override
  String get orderTabsAction => 'Порядок';

  @override
  String get dayStartAt => 'Светлая тема с';

  @override
  String get nightStartAt => 'Тёмная тема с';

  @override
  String get differentTime => 'Выберите разное время для светлой и тёмной тем';

  @override
  String get sampleScale => 'Пример текста';

  @override
  String get smallerText => 'Уменьшить шрифт';

  @override
  String get largerText => 'Увеличить шрифт';

  @override
  String get settingsStyleTitle => 'Интерфейс';

  @override
  String get settingsSystemTitle => 'Система';

  @override
  String get alertLatency => 'Показывать последний пинг';

  @override
  String get alertSwitch => 'Кнопка смены сервера';

  @override
  String get shortcutTarget => 'По нажатию на виджет';

  @override
  String get widgetName => 'Виджет PVPNASS';

  @override
  String get alertSample => 'Предпросмотр уведомления';

  @override
  String get gestureLegend =>
      'Смахните строку вправо для пинга. Удерживайте её, чтобы открыть меню.';

  @override
  String get swapBusy => 'Подождите завершения текущего действия';

  @override
  String get swapNow => 'Сменить сервер';

  @override
  String get swapAsk => 'Запрашивать подтверждение при смене сервера';

  @override
  String get swapHint =>
      'При смене сервера VPN ненадолго отключается. В это время трафик может идти напрямую.';

  @override
  String get swapRestore =>
      'Вернуться к предыдущему серверу при ошибке запуска';

  @override
  String get swapReturned =>
      'Новый сервер не запустился. Восстановлено прежнее подключение.';

  @override
  String get swapError =>
      'Смена сервера не завершилась. Проверьте состояние подключения.';

  @override
  String get swapBad =>
      'Этот профиль недоступен. Текущее подключение сохранено.';

  @override
  String get adFilter => 'Блокировать рекламные домены по GeoSite';

  @override
  String get resolverMode => 'Определение IP для маршрутизации';

  @override
  String get resolverAuto => 'Автоматически';

  @override
  String get resolverNone => 'По домену';

  @override
  String get resolverMiss => 'Если нет совпадения';

  @override
  String get resolverDemand => 'Для правил по IP';

  @override
  String get meteredVpn => 'Отмечать VPN как лимитную сеть';

  @override
  String get mobileMtu => 'Размер пакета туннеля (MTU)';

  @override
  String get systemInstaller => 'Установщик Android';

  @override
  String get useInstaller => 'Открыть установщик';

  @override
  String get installFallback =>
      'Автоматическая установка не удалась. Открыть проверенный файл в системном установщике? Повторно скачивать его не придётся.';

  @override
  String get forgetSub => 'Удалить подписку';

  @override
  String get pickRemoval => 'Какую подписку удалить?';

  @override
  String get forgetWarning =>
      'С этого устройства исчезнут подписка и её серверы. Для повторного добавления понадобится ссылка. У провайдера подписка останется активной.';

  @override
  String get forgetActive => 'Сначала отключитесь от сервера этой подписки.';

  @override
  String get forgetDone => 'Подписка удалена с устройства';

  @override
  String get chooseSub => 'Выберите подписку';

  @override
  String get subDetails => 'Параметры подписки';

  @override
  String get subAdd => 'Добавить подписку';

  @override
  String get subCurrent => 'Выбрана';

  @override
  String get subKeep => 'Оставить';

  @override
  String get subGone => 'Список подписок изменился. Откройте меню заново.';

  @override
  String subNumber(String number) {
    return 'Подписка №$number';
  }

  @override
  String get releaseHistory => 'Что нового';

  @override
  String get releaseNew => 'Новое';

  @override
  String get releaseBetter => 'Улучшения';

  @override
  String get releaseFixes => 'Исправления';

  @override
  String releaseTag(String version) {
    return 'v$version';
  }

  @override
  String releaseHash(String checksum) {
    return 'SHA-256\n$checksum';
  }

  @override
  String releaseTo(String version) {
    return 'Обновить до v$version';
  }

  @override
  String get releaseDetails => 'Файл и проверка';

  @override
  String releaseLimited(String time) {
    return 'GitHub временно ограничил запросы. Повторите после $time.';
  }

  @override
  String get pingNetworkChanged => 'Сеть изменилась. Запустите замер заново.';

  @override
  String get welcomeLink => 'Ссылка на подписку';

  @override
  String get welcomeContinue => 'Продолжить';

  @override
  String get welcomeDescription =>
      'Вставьте ссылку от провайдера или используйте QR-код.';

  @override
  String get releaseCheckFile => 'Проверяем файл…';

  @override
  String get saveRelease => 'Обновить';

  @override
  String get releaseBusy => 'Отключите VPN в PVPNASS и повторите обновление.';

  @override
  String get releaseDownloadFailed =>
      'Не удалось скачать обновление. Проверьте сеть и свободное место.';

  @override
  String get releaseInstallFailed =>
      'Установка не завершена. Проверьте разрешение на установку или скачайте файл с GitHub.';

  @override
  String get releaseWindowsHint =>
      'После проверки SHA-256 приложение закроется, обновится и снова откроется. Для версии из ZIP откроется мастер установки.';

  @override
  String get releaseMismatch => 'Не удалось проверить файл. Он не сохранён.';

  @override
  String get releaseFetching => 'Скачивание обновления…';

  @override
  String get releaseVerified => 'SHA-256 совпала. Установка обновления…';

  @override
  String get themePackIn => 'Импорт темы';

  @override
  String get themePackOut => 'Экспорт темы';

  @override
  String get themePackInfo =>
      'Файл PVPNASS содержит текущий вариант оформления и выбранные изображения. Импорт открывает предпросмотр.';

  @override
  String get themePackError =>
      'Не удалось прочитать тему PVPNASS. Проверьте формат и размер файла.';

  @override
  String get themeDayCycle => 'Смена дня и ночи';

  @override
  String get selExamples =>
      'Например, example.org, *.example.net, 192.0.2.0/24, geosite:youtube, geoip:ru';

  @override
  String get scEmerald => 'Изумруд';

  @override
  String get scBusiness => 'Деловой';

  @override
  String get scDawn => 'Рассвет';

  @override
  String get scTitan => 'Титан';

  @override
  String get scTerminal => 'Терминал';

  @override
  String get scObsidian => 'Обсидиан';

  @override
  String get scGlass => 'Жидкое стекло';

  @override
  String get scSilk => 'Ночной шёлк';

  @override
  String get scGold => 'Золотой шёлк';

  @override
  String get scSapphire => 'Сапфировый шёлк';

  @override
  String get scTeal => 'Бирюзовая аура';

  @override
  String get scEsports => 'Киберспорт';

  @override
  String get scAlps => 'Альпы';

  @override
  String get scFrost => 'Зимняя сказка';

  @override
  String get scHoliday => 'Новый год';

  @override
  String get scForestLake => 'Лесное озеро';

  @override
  String get scFuji => 'Фудзи';

  @override
  String get scDolphin => 'Дельфины';

  @override
  String get scKitten => 'Пушистый кот';

  @override
  String get scDog => 'Щенок';

  @override
  String get scOwl => 'Сова';

  @override
  String get scEyes => 'Взгляд кошки';

  @override
  String get scCloud => 'Светлое стекло';

  @override
  String get studioDynamic => 'Кнопка в сцене';

  @override
  String get studioDay => 'День';

  @override
  String get studioNight => 'Ночь';

  @override
  String get studioCustom => 'Свои файлы';

  @override
  String get studioView => 'Полный экран';

  @override
  String get studioPhase => 'Смена состояния';

  @override
  String get selTitle => 'Селекторы';

  @override
  String get selProfiles => 'Профили маршрутизации';

  @override
  String get selSaveSet => 'Сохранить текущие правила в профиль';

  @override
  String get selSavedSets => 'Сохранено на устройстве';

  @override
  String get selSetName => 'Название профиля';

  @override
  String get selOverwrite => 'Заменить сохранённый профиль?';

  @override
  String get selSetSaved => 'Профиль сохранён';

  @override
  String get selSetLimit =>
      'Можно сохранить до 12 профилей общим размером до 4 МБ. Замените существующий профиль или удалите один из них.';

  @override
  String get selFileScope =>
      'Файл содержит списки сайтов и IP, действия, порядок и состояние групп. Названия профилей и групп, а также данные серверов остаются на устройстве. При импорте отдельные серверы нужно выбрать заново.';

  @override
  String get selFileInvalid =>
      'Выберите файл маршрутизации PVPNASS размером до 1 МБ с 1–24 корректными группами.';

  @override
  String get selFileError =>
      'Не удалось прочитать или сохранить файл маршрутизации.';

  @override
  String get selFileReview => 'Правила из файла';

  @override
  String selGroupNumber(int number) {
    return 'Группа $number';
  }

  @override
  String get selBind =>
      'Выберите сервер для каждой группы с отдельным выходом, включая выключенные группы.';

  @override
  String get selApply => 'Применить правила';

  @override
  String get selReplace => 'Заменить текущие правила?';

  @override
  String get selReplaceHint =>
      'Все текущие группы будут заменены, включая выключенные. Сохранённые профили останутся. Прямые маршруты идут в обход VPN. Новые правила действуют со следующего подключения, если сервер не использует правила JSON.';

  @override
  String get selApplied => 'Правила сохранены для следующего подключения';

  @override
  String get selOutdated =>
      'Правила или серверы изменились. Откройте профили маршрутизации заново и проверьте выбор.';

  @override
  String get selAction => 'Действие для группы';

  @override
  String get selPrimary => 'Через основной сервер VPN';

  @override
  String get selDirect => 'Напрямую';

  @override
  String get selBlock => 'Блокировать';

  @override
  String get selServer => 'Через отдельный сервер';

  @override
  String get selDirectHint =>
      'Соединения с этими адресами пойдут в обход VPN. Настройки DNS сохранятся.';

  @override
  String get selNew => 'Создать селектор';

  @override
  String get selName => 'Название группы';

  @override
  String get selHint =>
      'Правила для сайтов и IP действуют со следующего подключения. Правила из JSON имеют приоритет. Для отдельного сервера нужна обычная ссылка без балансировки.';

  @override
  String get selDest => 'Сервер для группы';

  @override
  String get selSites => 'Сайты, домены, IP и подсети';

  @override
  String get selMissing =>
      'Сервер удалён. Выберите другой или отключите группу.';

  @override
  String get selOrder => 'Действует первая подходящая группа.';

  @override
  String get selRuleTest => 'Проверка правил';

  @override
  String get selRuleHint =>
      'Введите домен или IP для проверки по этим группам без подключения. Проверка не запрашивает DNS и не учитывает исключения приложений и фильтр рекламы.';

  @override
  String get selCore => 'Проверку по геобазе выполняет ядро';

  @override
  String get selNone => 'Совпадений нет';

  @override
  String get selUp => 'Повысить приоритет';

  @override
  String get selDown => 'Понизить приоритет';

  @override
  String get selPaste => 'Вставить список';

  @override
  String get selAi => 'ИИ-сервисы';

  @override
  String get selVideo => 'Видео';

  @override
  String get selGames => 'Игры';

  @override
  String get selMusic => 'Музыка';

  @override
  String get selUnavailable => 'Нет доступных серверов с отдельной ссылкой';

  @override
  String get selCheck => 'Проверить';

  @override
  String get selDormant =>
      'Для выбранного сервера сейчас действуют правила JSON. Селекторы не применяются.';

  @override
  String get studioGallery => 'Темы';

  @override
  String get studioMine => 'Мои';

  @override
  String get studioStyle => 'Стиль';

  @override
  String get studioScreen => 'Экран';

  @override
  String get studioPalette => 'Цвета';

  @override
  String get studioSearch => 'Поиск тем';

  @override
  String get studioButtons => 'Кнопки';

  @override
  String get previewOff => 'Выкл';

  @override
  String get previewBusy => 'Подкл.';

  @override
  String get previewOn => 'Вкл';

  @override
  String get studioLive => 'Предпросмотр';

  @override
  String get studioGlass => 'Стекло';

  @override
  String get studioMinimal => 'Минимализм';

  @override
  String get studioSolid => 'Монолит';

  @override
  String get studioButtonSize => 'Размер кнопки VPN';

  @override
  String get studioTimer => 'Стиль таймера';

  @override
  String get studioThin => 'Тонкий';

  @override
  String get studioDigital => 'Техно';

  @override
  String get studioHeart => 'Сердце';

  @override
  String get studioSwitch => 'Рычаг';

  @override
  String get studioTorch => 'Факел';

  @override
  String get studioDuck => 'Уточка';

  @override
  String get studioGhost => 'Призрак';

  @override
  String get studioPanda => 'Панда';

  @override
  String get studioCat => 'Персик';

  @override
  String get studioSignal => 'Цвет при подключении';

  @override
  String get studioStatus => 'Цвет статуса';

  @override
  String get studioPanel => 'Стиль карточек';

  @override
  String get studioRounding => 'Скругление углов';

  @override
  String get studioOpacity => 'Прозрачность стекла';

  @override
  String get studioBorder => 'Контурный';

  @override
  String get studioSquare => 'Строгие';

  @override
  String get studioRound => 'Округлые';

  @override
  String get studioBlur => 'Упрощённое размытие';

  @override
  String get studioHidden => 'Статус подключения';

  @override
  String get studioScene => 'Фоны';

  @override
  String get studioFav => 'Избранные темы';

  @override
  String get studioFavEmpty =>
      'Нажмите на звезду в карточке темы, чтобы добавить её в избранное.';

  @override
  String get studioNoMatches =>
      'Подходящих тем нет. Измените запрос или фильтр.';

  @override
  String get scPolar => 'Полярная сова';

  @override
  String get scTawny => 'Лесная сова';

  @override
  String get scCarbon => 'Алый карбон';

  @override
  String get scCarbonGold => 'Золотой карбон';

  @override
  String get scAurora => 'Северное сияние';

  @override
  String get scKyoto => 'Киото';

  @override
  String get scPixel => 'Пиксельная ночь';

  @override
  String get scFireflies => 'Светлячки';

  @override
  String get studioBeams => 'Двойной свет';

  @override
  String get studioGrin => 'Зубастый смайл';

  @override
  String get studioBud => 'Кактус';

  @override
  String get studioSprite => 'Пиксель';

  @override
  String get studioBot => 'Робот';

  @override
  String get studioOrbit => 'Космонавт';

  @override
  String get studioGem => 'Кристалл';

  @override
  String get studioFox => 'Лисёнок';

  @override
  String get studioScenery => 'Пейзажи';

  @override
  String get studioPals => 'Персонажи';

  @override
  String get studioLighting => 'Свет и цвет';

  @override
  String get studioDepth => 'Движение слоёв';

  @override
  String get studioDepthHint =>
      'Мягкое смещение фона при касании или движении мыши';

  @override
  String get scGradient => 'Градиент';

  @override
  String get scMesh => 'Живой градиент';

  @override
  String get scCosmos => 'Космос';

  @override
  String get scSakura => 'Сакура';

  @override
  String get scTide => 'Волна';

  @override
  String get scMountain => 'Горы';

  @override
  String get scLake => 'Озеро';

  @override
  String get scSunset => 'Закат';

  @override
  String get scSnow => 'Снегопад';

  @override
  String get scMatrix => 'Матрица';

  @override
  String get scForest => 'Туманный лес';

  @override
  String get scRiver => 'Горная река';

  @override
  String get scPines => 'Хвойные вершины';

  @override
  String get scWinter => 'Зимний лес';

  @override
  String get scNeon => 'Неон-сити';

  @override
  String get scParis => 'Париж';

  @override
  String get scOrbit => 'Орбита Земли';

  @override
  String get scTokyo => 'Ночной Токио';

  @override
  String get scDubai => 'Дубай';

  @override
  String get scCity => 'Манхэттен';

  @override
  String get scNight => 'Ночной лес';

  @override
  String get scStars => 'Звёздное небо';

  @override
  String get scRetro => 'Ретро';

  @override
  String get scCyber => 'Киберпанк';

  @override
  String get scCyberRain => 'Цифровой дождь';

  @override
  String get scLoFi => 'Уютный вечер';

  @override
  String get scOcean => 'Океан';

  @override
  String get scLava => 'Лава';

  @override
  String get scSky => 'Высота';

  @override
  String get scPink => 'Сахарная вата';

  @override
  String get scPortal => 'Портал';

  @override
  String get autoFolder => 'Авто';

  @override
  String get mobileFolder => 'Мобильные';

  @override
  String get listDensity => 'Размер строк';

  @override
  String get listCompact => 'Компактный';

  @override
  String get listMedium => 'Средний';

  @override
  String get listRegular => 'Стандартный';

  @override
  String get listLarge => 'Крупный';

  @override
  String get sortLayout => 'Вид и сортировка';

  @override
  String get selectFavorites => 'Отметьте серверы сердцем';

  @override
  String get accountLink => 'Управление подпиской';

  @override
  String get lanRoute => 'Локальная сеть напрямую';

  @override
  String get batteryPage => 'Оптимизация батареи';

  @override
  String get batteryHelp => 'Открыть настройки энергосбережения Android';

  @override
  String get dnsWarning => 'Обычный UDP не шифрует запросы к резолверу.';

  @override
  String get fontSizeLabel => 'Размер текста';

  @override
  String get hapticLabel => 'Виброотклик';

  @override
  String get folderOrder => 'Порядок и видимость папок';

  @override
  String get swipeFolders => 'Листать папки свайпом';

  @override
  String get moreNodes => 'Остальные';

  @override
  String get queryHint => 'Поиск';

  @override
  String get notifySettings => 'Уведомление и запуск';

  @override
  String get folderHint =>
      'Листайте вкладки влево и вправо. Для действий с сервером удерживайте его строку.';

  @override
  String sourceName(String name) {
    return 'Подписка · $name';
  }

  @override
  String favoriteAdded(String name) {
    return '«$name» в избранном';
  }

  @override
  String favoriteRemoved(String name) {
    return '«$name» убран из избранного';
  }

  @override
  String get undoAction => 'Отменить';

  @override
  String get logsPreview => 'Предпросмотр журнала';

  @override
  String get logsReview =>
      'Проверьте текст перед отправкой. Ссылки и ключи скрыты, но в записях могут остаться имена и адреса.';

  @override
  String get folderChoices => 'Вид и порядок папок';

  @override
  String pingNode(String name) {
    return 'Измерить пинг для $name';
  }

  @override
  String pingNodeAgain(String name, int ms) {
    return '$name, $ms мс. Измерить ещё раз';
  }

  @override
  String get showAnnouncement => 'Развернуть объявление';

  @override
  String get foldAnnouncement => 'Свернуть объявление';

  @override
  String get auraLayout => 'Главный экран «Аура»';

  @override
  String get auraStyle => 'Аура';

  @override
  String get tapConnect => 'Нажмите для подключения';

  @override
  String get tapStop => 'Нажмите для отключения';

  @override
  String get expiryCaption => 'Срок действия';

  @override
  String get expiryEnded => 'Срок истёк';

  @override
  String get subCaption => 'Подписка';

  @override
  String get trafficCaption => 'Трафик';

  @override
  String get fastTab => 'Быстрые';

  @override
  String get auraMode => 'Вид главного экрана';

  @override
  String get flatLayout => 'Панели';

  @override
  String get addLocations => 'Добавить локации';

  @override
  String get getStarted => 'Добро пожаловать в PVPNASS';

  @override
  String get startHint =>
      'Добавьте ссылку на подписку или отсканируйте QR-код. Подойдёт подписка любого совместимого провайдера.';

  @override
  String get editInterface => 'Интерфейс';

  @override
  String get systemTitle => 'Система';

  @override
  String get updateData => 'Обновления и данные';

  @override
  String get displayTimer => 'Таймер подключения';

  @override
  String get displayInfo => 'Подсказка под кнопкой';

  @override
  String get displaySub => 'Карточка подписки';

  @override
  String get displayTraffic => 'Расход трафика';

  @override
  String get displayLogo => 'Логотип и версия';

  @override
  String get connectionNetwork => 'Подключение и сеть';

  @override
  String get dnsQuery => 'Какие адреса запрашивать у DNS';

  @override
  String get dnsBoth => 'IPv4 и IPv6';

  @override
  String get dnsV4 => 'Только IPv4';

  @override
  String get dnsV6 => 'Только IPv6';

  @override
  String get dnsScope =>
      'Для правил приложения. Встроенный DNS профиля имеет приоритет. Выбор адресов DNS не блокирует трафик по IP.';

  @override
  String get folderLte => 'Сеть LTE';

  @override
  String get folderMenu => 'Все папки';

  @override
  String get measuredHint =>
      'Выбор по последним замерам в этой папке. Подключение запускается кнопкой.';

  @override
  String get newFolder => 'Новая папка';

  @override
  String get editFolder => 'Изменить папку';

  @override
  String get folderName => 'Название папки';

  @override
  String get removeFolder => 'Удалить только папку';

  @override
  String get gameNodes => 'Игры';

  @override
  String get torrentNodes => 'Торренты';

  @override
  String get bestMeasured => 'Выбрать по пингу';

  @override
  String get quickMenu => 'Быстрое меню';

  @override
  String get themeStudio => 'Темы и кнопки';

  @override
  String get themeAccent => 'Цвет акцента';

  @override
  String get themeBackground => 'Фон';

  @override
  String get themePower => 'Кнопка подключения';

  @override
  String get themeWaves => 'Волны';

  @override
  String get themeOrbit => 'Орбиты';

  @override
  String get themeGlow => 'Свечение';

  @override
  String get themeFlat => 'Однотонный';

  @override
  String get themeBlack => 'Чистый чёрный (AMOLED)';

  @override
  String get themeCustom => 'Свой цвет (#RRGGBB)';

  @override
  String get themeShield => 'Щит';

  @override
  String get themeBolt => 'Молния';

  @override
  String get themeClassic => 'Классика';

  @override
  String get themePhoto => 'Своя картинка';

  @override
  String get themeImageError =>
      'Выберите PNG, JPEG или WebP до 10 МБ и 16 мегапикселей.';

  @override
  String get themeRed => 'Малина';

  @override
  String get themeBlue => 'Лазурь';

  @override
  String get themeMint => 'Мята';

  @override
  String get themeGold => 'Янтарь';

  @override
  String get themePurple => 'Аметист';

  @override
  String get themeRose => 'Роза';

  @override
  String get themePreset => 'Готовые темы';

  @override
  String get themeSaved => 'Мои темы';

  @override
  String get themeName => 'Название темы';

  @override
  String get themeSave => 'Сохранить тему';

  @override
  String get themeCustomize => 'Настроить';

  @override
  String get themePreview => 'Предпросмотр темы';

  @override
  String get themeWallpaper => 'Фоновая картинка';

  @override
  String get sysVpn => 'Системные настройки VPN';

  @override
  String get sysVpnHint =>
      'Здесь можно настроить постоянный VPN и блокировку соединений без VPN.';

  @override
  String get dnsPresets => 'Быстрый выбор DNS для VPN';

  @override
  String get notificationTitle => 'Уведомление VPN';

  @override
  String get showServer => 'Показывать сервер';

  @override
  String get showSpeed => 'Показывать скорость';

  @override
  String get licensesSummary => 'Клиент · GPL-3.0-or-later / Xray · MPL-2.0';

  @override
  String get copyJson => 'Скопировать JSON';

  @override
  String get sessionTime => 'Сеанс';

  @override
  String get rateDown => 'Приём';

  @override
  String get rateUp => 'Отдача';

  @override
  String get speedUnit => 'КиБ/с';

  @override
  String get linkPrivate =>
      'В конфигурации есть ключи доступа. Передавайте её только тем, кому доверяете.';

  @override
  String get versionSearch => 'версия сборка поддержка почта контакты';

  @override
  String get inputTooLarge => 'Размер текста не должен превышать 5 МиБ.';

  @override
  String get privateLink =>
      'Храните ссылку в тайне. Она даёт доступ к вашей подписке.';

  @override
  String get pasteLink => 'Вставить ссылку';

  @override
  String get qrImage => 'QR из картинки';

  @override
  String get settingsSearch => 'Поиск по настройкам';

  @override
  String get settingNone => 'Такой настройки нет. Попробуйте другое слово.';

  @override
  String get connectionMode => 'Режим подключения';

  @override
  String get routeDefault => 'Правила приложения';

  @override
  String get dnsHint => 'Вводите по одному адресу в строке.';

  @override
  String get detectDomains => 'Распознавать домены для правил';

  @override
  String get tunDetectDomains =>
      'В режиме TUN служба Windows всегда распознаёт домены для маршрутизации.';

  @override
  String get detectDomainsHint =>
      'Xray читает имя сайта из HTTP, TLS и QUIC, сохраняя исходный IP. Без распознавания часть правил по доменам может не сработать. Только для правил приложения.';

  @override
  String get resetValue => 'По умолчанию';

  @override
  String get noneSet => 'Исключений нет';

  @override
  String get developerEmail => 'Почта разработчика';

  @override
  String get copyVersions => 'Скопировать версии';

  @override
  String get appBuild => 'Сборка приложения';

  @override
  String get xrayApi => 'API Xray · в составе ядра';

  @override
  String get androidMode => 'VPN на Android';

  @override
  String get proxyOnly => 'Только прокси';

  @override
  String get proxyPortBusy =>
      'Один из портов занят. Выберите другие порты SOCKS5 и HTTP в разделе «Подключение».';

  @override
  String get proxyFailed =>
      'Не удалось запустить прокси. Проверьте порты и настройки выбранного сервера.';

  @override
  String get linkOptionsInactive =>
      'Параметры Fragment и Mux недоступны для этого подключения.';

  @override
  String get linkOptionsProfile =>
      'Fragment и Mux задаются в JSON провайдера. Приложение не изменяет их.';

  @override
  String get proxyDetails => 'Доступ к прокси';

  @override
  String get proxyRunning => 'Прокси включён · без VPN';

  @override
  String get proxyStopped => 'Только прокси · выключен';

  @override
  String get proxyHint =>
      'Трафик телефона не перехватывается. Настройте SOCKS5 или HTTP в нужном приложении. После запуска откройте «Доступ к прокси» на главной. При каждом запуске создаётся новый пароль.';

  @override
  String get proxyPortsHint =>
      'Выберите разные порты от 1024 до 65535. Поддерживаются TCP-соединения.';

  @override
  String proxySwitch(String mode) {
    return '$mode · Остановите подключение, чтобы сменить режим или порты.';
  }

  @override
  String proxyEndpoint(String host, int socks, int http) {
    return '$host\nПорт SOCKS5 · $socks\nПорт HTTP · $http';
  }

  @override
  String proxyTrustedPeer(String ip) {
    return 'IPv4 доверенного устройства · $ip';
  }

  @override
  String get proxySocks => 'Порт SOCKS5';

  @override
  String get proxyHttp => 'Порт HTTP';

  @override
  String get proxyLogin => 'Логин';

  @override
  String get proxyPassword => 'Пароль';

  @override
  String get proxySecret => 'Показать данные';

  @override
  String get proxyMask => 'Скрыть данные';

  @override
  String get proxyNotRunning =>
      'Прокси остановлен. При следующем запуске данные изменятся.';

  @override
  String get proxyWifi => 'Доступ по Wi-Fi';

  @override
  String get proxyLocal => 'На этом устройстве';

  @override
  String get proxyPeer => 'IPv4 доверенного устройства';

  @override
  String get proxyInvalidPeer =>
      'Укажите адрес другого устройства в этой же частной сети Wi-Fi.';

  @override
  String get proxyLimit =>
      'Только для одного адреса на 15 минут. Используйте доверенную частную сеть. SOCKS5 и HTTP не шифруют пароль. При смене сети или остановке прокси доступ закроется.';

  @override
  String get proxyDisable => 'Закрыть доступ';

  @override
  String get proxyEnable => 'Разрешить на 15 минут';

  @override
  String get proxyWifiError =>
      'Доступ не открыт. Проверьте подключение к частной сети Wi-Fi и повторите попытку.';

  @override
  String get proxyInactiveVpn =>
      'Плитка, запуск при загрузке, выбор приложений и системная блокировка относятся к режиму VPN.';

  @override
  String get proxyNoReply => 'Прокси пока не получил ответ';

  @override
  String get proxyLoad =>
      'Не удалось получить состояние. Откройте окно ещё раз.';

  @override
  String get proxySwap =>
      'При смене сервера изменится пароль прокси и закроется доступ по Wi-Fi.';

  @override
  String get proxyStart => 'Запустить прокси';

  @override
  String get proxyStop => 'Остановить прокси';

  @override
  String get androidDenied =>
      'Разреши VPN в системном окне и повтори подключение.';

  @override
  String get androidMissing =>
      'Обнови список приложений для VPN. Одно из них удалено.';

  @override
  String get androidApps => 'Приложения для VPN';

  @override
  String get androidAll => 'Все';

  @override
  String get androidOnly => 'Только выбранные';

  @override
  String get androidExcept => 'Все, кроме выбранных';

  @override
  String get androidSearch => 'Название или пакет';

  @override
  String get androidSystem => 'Показать системные';

  @override
  String get androidBoot => 'Восстанавливать активный VPN после перезагрузки';

  @override
  String get androidHint =>
      'При первом подключении Android запросит разрешение на VPN. Для кнопки отключения в шторке разреши уведомления.';

  @override
  String get androidRefresh =>
      'Подписки обновляются, пока приложение открыто и VPN отключён.';

  @override
  String get androidEmpty => 'Выбери хотя бы одно приложение.';

  @override
  String get androidFailure =>
      'Не удалось запустить VPN. Проверь профиль, разрешение и выбранные приложения.';

  @override
  String get helperProtocol => 'Протокол помощника Windows';

  @override
  String get localSchema => 'Схема локальной базы';

  @override
  String get distribution => 'Обновления';

  @override
  String get unknownVersion => 'Нет данных сборки';

  @override
  String get linkFailed =>
      'Не удалось открыть ссылку. Проверьте браузер по умолчанию.';

  @override
  String get clipboardError =>
      'Не удалось прочитать буфер. Вставьте ссылку в поле ввода.';

  @override
  String get partialImport =>
      'Часть подписок добавлена. В поле остались только необработанные ссылки.';

  @override
  String get uploadLabel => 'Отправлено';

  @override
  String get downloadLabel => 'Получено';

  @override
  String get remainingLabel => 'Осталось';

  @override
  String get usageDetails => 'Детали расхода';

  @override
  String get emptyFavorites =>
      'Здесь появятся серверы, которые вы отметите в списке.';

  @override
  String get resetFilters => 'Сбросить фильтры';

  @override
  String get fileSaved => 'Файл сохранён';

  @override
  String pingProgress(int done, int total) {
    return 'Остановить · $done/$total';
  }

  @override
  String get pingSettings => 'Пинг серверов';

  @override
  String get pingMethod => 'Метод';

  @override
  String get pingService => 'Сервис HTTPS';

  @override
  String get pingDouble => 'Double';

  @override
  String get pingDoubleHint =>
      'Для каждого замера открываем новое соединение через прокси. Из пары запросов учитываем только второй.';

  @override
  String get pingDirectHint =>
      'Прямой запрос к основному адресу профиля, без проверки маршрута через прокси. TCP проверяет порт, ICMP ждёт эхо-ответ. Сеть или устройство могут блокировать ICMP. Для серверов только с UDP выберите GET или HEAD.';

  @override
  String get quickPing => 'Пинг';

  @override
  String get viewJson => 'Посмотреть JSON';

  @override
  String get copyConfig => 'Копировать конфиг';

  @override
  String get nodeMore => 'Ссылка, QR и отправка';

  @override
  String get mbps => 'Мбит/с';

  @override
  String get appUpdates => 'Обновления приложения';

  @override
  String get updateAuto => 'Уведомлять о новых версиях автоматически';

  @override
  String get updateCheck => 'Проверить обновления';

  @override
  String get updateBeta => 'Включать бета-версии';

  @override
  String get updateFailed => 'Не удалось проверить GitHub. Повторите позже.';

  @override
  String get updateLatest => 'Установлена последняя версия';

  @override
  String get updateReady => 'Доступно обновление';

  @override
  String get updateDownload => 'Скачать с GitHub';

  @override
  String get updateInvalid => 'Не удалось найти подходящий файл с SHA-256.';

  @override
  String get serviceGoogle => 'Google';

  @override
  String get serviceCloudflare => 'Cloudflare';

  @override
  String get serviceApple => 'Apple';

  @override
  String get methodGet => 'GET';

  @override
  String get methodHead => 'HEAD';

  @override
  String get methodTcp => 'TCP';

  @override
  String get methodIcmp => 'ICMP';

  @override
  String get pingMode => 'Режим';

  @override
  String get pingKeep => 'Keepalive';

  @override
  String get pingFresh => 'Default';

  @override
  String get pingWarmHint =>
      'Один прогрев, затем замеры на том же соединении через прокси.';

  @override
  String get pingFreshHint =>
      'Каждый замер включает открытие нового соединения через прокси.';

  @override
  String get pingHint =>
      'Показываем медиану. При смене условий старые замеры сбрасываются.';

  @override
  String get pingSamples => 'Число замеров на сервер';

  @override
  String get pingTimeout => 'Время на всю серию запросов';

  @override
  String pingSeconds(int count) {
    return '$count с';
  }

  @override
  String get pingButton => 'Проверить пинг';

  @override
  String pingScope(int count) {
    return 'Проверить профили в списке · $count';
  }

  @override
  String get pingStop => 'Остановить';

  @override
  String pingSummary(int ok, int total) {
    return 'Ответили профили · $ok из $total';
  }

  @override
  String get pingRunning => 'Проверяем…';

  @override
  String get pingNone =>
      'Нет результатов. Проверьте сеть или увеличьте время на замер в настройках.';

  @override
  String get refreshSubscription => 'Обновить подписку';

  @override
  String refreshNamed(String name) {
    return 'Обновить подписку «$name»';
  }

  @override
  String refreshDone(String name) {
    return 'Подписка обновлена · $name';
  }

  @override
  String get refreshBusy => 'Обновляем…';

  @override
  String get refreshWarning =>
      'Обновление не удалось. Показаны сохранённые данные.';

  @override
  String autoInterval(int hours) {
    return 'Автообновление · $hours ч';
  }

  @override
  String trafficReset(String date) {
    return 'Сброс трафика $date';
  }

  @override
  String trafficSpent(String amount) {
    return 'Потрачено $amount';
  }

  @override
  String trafficLimit(String amount) {
    return 'Лимит · $amount';
  }

  @override
  String get trafficExhausted => 'Лимит трафика исчерпан';

  @override
  String trafficMeter(String used, String limit) {
    return 'Использовано $used из $limit';
  }

  @override
  String get trafficUnits => 'Б КиБ МиБ ГиБ ТиБ ПиБ ЭиБ';

  @override
  String get trafficSource =>
      'Расход по данным провайдера на момент обновления';

  @override
  String get sortTooltip => 'Сортировка серверов';

  @override
  String get sourceTooltip => 'Фильтр по подписке';

  @override
  String get copiedNotice => 'Скопировано';

  @override
  String get selectWhenIdle => 'Чтобы сменить сервер, отключитесь.';

  @override
  String get announcementTitle => 'Сообщение провайдера';

  @override
  String expiredOn(String date) {
    return 'Срок истёк $date';
  }

  @override
  String get recommendedTab => 'Рекомендуемые';

  @override
  String get noMeasurements =>
      'Измерьте задержку, чтобы увидеть самые быстрые серверы.';

  @override
  String get variantMenu => 'Варианты подключения';

  @override
  String get sharedProfileLink =>
      'Одна ссылка у нескольких серверов. Если она не работает, попробуйте «Автовыбор | JSON».';

  @override
  String get balancedProfile => 'Автовыбор | JSON';

  @override
  String get balancedShort => 'Автовыбор';

  @override
  String get favoritesTab => 'Избранное';

  @override
  String get sampleOffline =>
      'Это пример для просмотра. Для подключения импортируйте рабочий сервер.';

  @override
  String get measureLatency => 'Проверить задержку';

  @override
  String get probeFailed => 'Не удалось измерить';

  @override
  String get helperChecking => 'Проверяем службу TUN…';

  @override
  String get helperReady => 'Служба TUN готова';

  @override
  String get helperOutdated =>
      'Откройте настройки подключения и обновите службу TUN. Установщик уже в приложении.';

  @override
  String get helperSetupHint =>
      'Установщик входит в комплект. Windows запросит разрешение администратора.';

  @override
  String get helperWorking => 'Устанавливаем службу TUN…';

  @override
  String get helperFailed =>
      'Установка не завершена. Повторите её и подтвердите запрос Windows.';

  @override
  String get helperStopped => 'Восстановить службу TUN';

  @override
  String get helperRetry => 'Проверить службу TUN ещё раз';

  @override
  String get helperUnavailable =>
      'Служба TUN недоступна. Проверьте её состояние в настройках подключения.';

  @override
  String get tunProfileUnsupported =>
      'В профиле есть неподдерживаемые параметры. Выберите другой сервер или смените режим подключения.';

  @override
  String get installHelper => 'Установить службу TUN';

  @override
  String get updateHelper => 'Обновить службу TUN';

  @override
  String get directProcesses =>
      'В обход TUN · имена программ по одному в строке';

  @override
  String get demoHint =>
      'Деморежим · Трафик идёт через ваше текущее подключение';

  @override
  String get importTitle => 'Импорт серверов';

  @override
  String get inputLabel => 'Ссылки подписок или серверов';

  @override
  String get pasteAction => 'Вставить';

  @override
  String get sampleAction => 'Подставить пример';

  @override
  String get previewAction => 'Предпросмотр';

  @override
  String get addAction => 'Добавить';

  @override
  String serverCount(int count) {
    return 'Найдено серверов: $count';
  }

  @override
  String linkCount(int count) {
    return 'Подписок для загрузки: $count';
  }

  @override
  String get serverList => 'Серверы';

  @override
  String get chooseServer => 'Выберите сервер';

  @override
  String get statusOff => 'Отключено';

  @override
  String get statusBusy => 'Подключение…';

  @override
  String get statusNoReply => 'VPN включён, пока нет ответа';

  @override
  String get tryBalanced => 'Перейти на автовыбор JSON';

  @override
  String get statusOn => 'Подключено';

  @override
  String get statusStopping => 'Отключение…';

  @override
  String get statusFailed => 'Ошибка подключения';

  @override
  String get statusLost => 'Связь прервана';

  @override
  String get connectAction => 'Подключить';

  @override
  String get disconnectAction => 'Отключить';

  @override
  String trafficStats(String elapsed, int down, int up) {
    return '$elapsed   ↓ $down КиБ/с   ↑ $up КиБ/с';
  }

  @override
  String get portsMode => 'Локальные порты';

  @override
  String get appearance => 'Оформление';

  @override
  String get unsupportedServer =>
      'Такая конфигурация сервера не поддерживается.';

  @override
  String get storageFailed =>
      'Не удалось получить доступ к локальным данным. Повторите попытку.';

  @override
  String get searchServers => 'Поиск серверов';

  @override
  String get noResults => 'Серверы не найдены';

  @override
  String get favoriteAction => 'Избранное';

  @override
  String get sampleName => 'Демосервер';

  @override
  String get homeTab => 'Главная';

  @override
  String get subsTab => 'Подписки';

  @override
  String get settingsTab => 'Настройки';

  @override
  String get filesAction => 'Открыть файл';

  @override
  String get qrAction => 'Сканировать QR-код';

  @override
  String get qrError =>
      'Не удалось прочитать QR-код. Выберите чёткое изображение с одним кодом.';

  @override
  String get fileError =>
      'Не удалось прочитать файл. Выберите файл UTF-8 до 5 МиБ.';

  @override
  String get clipboardFound => 'Добавить ссылку из буфера';

  @override
  String get allGroups => 'Все';

  @override
  String get manualGroup => 'Вручную';

  @override
  String get sortOrder => 'Порядок провайдера';

  @override
  String get sortName => 'По имени';

  @override
  String get sortPing => 'По задержке';

  @override
  String sortForSubscription(String name) {
    return 'Порядок серверов в подписке «$name»';
  }

  @override
  String get sortInherit => 'Как в общем списке';

  @override
  String get measureAndPick => 'Измерить и выбрать';

  @override
  String get measureAndPickHint =>
      'Проверить подходящие серверы в этом списке и выбрать наименьшую задержку. Подключение не запустится.';

  @override
  String get pickRecentHint =>
      'Уже подключено. Выбор по замерам за последние 5 минут. Смена сервера ненадолго прервёт соединение.';

  @override
  String get pickNoRecent =>
      'Нет недавних замеров. Остановите текущее подключение и нажмите «Измерить и выбрать».';

  @override
  String get pickNoCompatible =>
      'Нет подходящих серверов с тем же источником правил. Сбросьте фильтр или выберите профиль вручную.';

  @override
  String get pickOutdated =>
      'Список, подключение или условия замера изменились. Повторите выбор.';

  @override
  String pickedServer(String name, int ms) {
    return 'Выбран сервер $name · $ms мс';
  }

  @override
  String get demoPing => 'Проверить задержку (демо)';

  @override
  String delayValue(int ms) {
    return '$ms мс';
  }

  @override
  String get detailsAction => 'Параметры сервера';

  @override
  String get editAction => 'Изменить';

  @override
  String get deleteAction => 'Удалить';

  @override
  String get deletePrompt => 'Удалить эту запись?';

  @override
  String get refreshAction => 'Обновить';

  @override
  String get renameAction => 'Переименовать';

  @override
  String get supportAction => 'Поддержка';

  @override
  String get pageAction => 'Сайт провайдера';

  @override
  String get neverExpires => 'Бессрочно';

  @override
  String get unlimitedData => 'Безлимитный трафик';

  @override
  String expiryDate(String date) {
    return 'Действует до $date';
  }

  @override
  String updatedDate(String date) {
    return 'Обновлено $date';
  }

  @override
  String trafficUsage(String used, String total) {
    return '$used из $total МиБ';
  }

  @override
  String get shareAction => 'Поделиться';

  @override
  String get copyAction => 'Скопировать';

  @override
  String get showQr => 'Показать QR-код';

  @override
  String get sourceLabel => 'Конфигурация';

  @override
  String get profileLink => 'Ссылка подключения';

  @override
  String get profileJson => 'Исходный JSON профиля';

  @override
  String get profileLinkOnly =>
      'Сохранена только ссылка. Для подключения используются настройки маршрутизации приложения.';

  @override
  String get saveAction => 'Сохранить';

  @override
  String get qualityLabel => 'Эффекты стекла';

  @override
  String get qualityAuto => 'Автоматически';

  @override
  String get qualityHigh => 'Высокие';

  @override
  String get qualityBalanced => 'Сбалансированные';

  @override
  String get qualityLow => 'Низкие';

  @override
  String get animationsLabel => 'Анимации';

  @override
  String get connectionSettings => 'Подключение';

  @override
  String get routingSettings => 'Маршрутизация';

  @override
  String get dnsSettings => 'Серверы DNS';

  @override
  String get updateSettings => 'Обновление подписок';

  @override
  String get advancedSettings => 'Дополнительно';

  @override
  String get aboutApp => 'О приложении';

  @override
  String get logsTitle => 'Журнал приложения';

  @override
  String get logsExport => 'Экспорт журнала';

  @override
  String get logsEmpty => 'Записей нет';

  @override
  String get logsNoMatches => 'По этим фильтрам записей нет.';

  @override
  String get logsSearch => 'Поиск по журналу';

  @override
  String get licensesAction => 'Лицензии';

  @override
  String get privacyText =>
      'Подписки и журналы хранятся на этом устройстве. Телеметрия отключена.';

  @override
  String get startupLabel => 'Запускать при входе в Windows';

  @override
  String get trayLabel => 'Свернуть в трей';

  @override
  String get showWindow => 'Открыть PVPNASS';

  @override
  String get quitApp => 'Выйти';

  @override
  String get globalRoute => 'Весь трафик';

  @override
  String get bypassRoute => 'Обход локальных адресов и российских доменов';

  @override
  String get systemProxyMode => 'Системный прокси';

  @override
  String get tunMode => 'Адаптер TUN';

  @override
  String get directDns => 'Прямой DNS';

  @override
  String get vpnDns => 'DNS через VPN';

  @override
  String get intervalLabel => 'Период обновления';

  @override
  String get providerDefault => 'По данным провайдера';

  @override
  String intervalHours(int hours) {
    return '$hours ч';
  }

  @override
  String get hwidLabel => 'Передавать идентификатор устройства (HWID)';

  @override
  String get hwidHint => 'Без HWID провайдер может отклонить запрос.';

  @override
  String get agentLabel => 'Свой User-Agent';

  @override
  String get networkPrefsHint =>
      'Изменения вступят в силу при следующем подключении.';

  @override
  String get routingHint =>
      'При следующем подключении маршруты и DNS из JSON подписки получат приоритет. Если JSON нет или опция выключена, действуют параметры сервера и правила приложения.';

  @override
  String get connectionSummary => 'Запуск и смена сервера';

  @override
  String get routingProvider =>
      'У выбранного сервера есть JSON. При следующем подключении Xray возьмёт маршруты и DNS из профиля. Чтобы применить правила приложения, выключите эту опцию.';

  @override
  String get routingLink =>
      'Для выбранного сервера есть только ссылка. При подключении Xray использует её параметры и правила приложения. Если появится JSON, он получит приоритет.';

  @override
  String get routingManual =>
      'При следующем подключении Xray использует основной сервер и правила приложения. Маршруты и DNS из JSON отключены.';

  @override
  String get useProfileRules => 'Использовать правила из JSON';

  @override
  String get routeProfile => 'Маршрутизация из JSON';

  @override
  String get routeApp => 'Маршрутизация приложения';

  @override
  String get refreshOff => 'Только вручную';

  @override
  String get refreshHint =>
      'Пока PVPNASS открыт, в том числе в трее, подписки обновляются в перерывах между подключениями.';

  @override
  String get failSubProfileTitle =>
      'Провайдер не вернул прежние профили JSON. Сохранена предыдущая версия подписки.';

  @override
  String get failSubProfileAction =>
      'Повторите обновление позже или уточните у провайдера, изменился ли формат подписки.';

  @override
  String get portUnavailable =>
      'Порт SOCKS недоступен. В дополнительных настройках выберите другой порт или укажите 0.';

  @override
  String get cleanupFailed =>
      'Не удалось подтвердить остановку. Проверьте настройки прокси и состояние TUN в Windows.';

  @override
  String get coreUnavailable =>
      'Помощник Windows недоступен или несовместим. Проверьте комплектность сборки PVPNASS.';

  @override
  String get autoConnect => 'Подключаться при запуске';

  @override
  String get coreVersion => 'Версия Xray-core';

  @override
  String get updateAction => 'Проверить обновления';

  @override
  String get introTitle => 'Добро пожаловать в PVPNASS';

  @override
  String get qrTooLong =>
      'Конфигурация слишком велика для QR-кода. Скопируйте её.';

  @override
  String get qrScreenHint =>
      'Сделайте снимок сочетанием Win + Shift + S и вставьте изображение сюда.';

  @override
  String get clipboardQr => 'Вставить изображение QR';

  @override
  String get logAll => 'Все уровни';

  @override
  String get logWarn => 'Предупреждения';

  @override
  String get logError => 'Ошибки';

  @override
  String get logInfo => 'Сведения';

  @override
  String get logDebug => 'Отладка';

  @override
  String get noSubscription => 'Подписок пока нет';

  @override
  String rowCount(int count) {
    return 'Серверов: $count';
  }

  @override
  String get dupNode => 'Такой сервер уже есть.';

  @override
  String get saveCopy => 'Сохранить как отдельный сервер';

  @override
  String get invalidSetting => 'Проверьте значение и попробуйте снова.';

  @override
  String get registerLinks =>
      'Открывать ссылки pvpnass в этой копии приложения';

  @override
  String get linksReady => 'Обработчик ссылок зарегистрирован';

  @override
  String get perAppLater => 'Выбор приложений появится в версии для Android.';

  @override
  String get providerSettingsHint =>
      'HWID и User-Agent настраиваются в карточке подписки.';

  @override
  String get muxLabel => 'Объединять потоки (Mux)';

  @override
  String get muxHint =>
      'При следующем подключении несколько TCP-потоков смогут использовать одно соединение. Только для обычных ссылок VMess и VLESS по TCP без Vision, REALITY и масок в ссылке. JSON, UDP и замеры не меняются. Нужна поддержка сервера. Если загрузки замедлятся, выключите Mux и переподключитесь.';

  @override
  String get fragmentLabel => 'Разделять приветствие TLS (Fragment)';

  @override
  String get fragmentInactive => 'Для этого сервера Fragment недоступен.';

  @override
  String get muxInactive => 'Для этого сервера Mux недоступен.';

  @override
  String get linkOptionsSaved =>
      'Включённые настройки действуют на других совместимых серверах. Их можно выключить здесь.';

  @override
  String get fragmentHint =>
      'Со следующего подключения разделяет первое сообщение TLS на основном сервере. Только для обычных ссылок VLESS, VMess и Trojan с TCP и TLS. Пропускает JSON, маски, flow, ECH и REALITY. При сбоях подключения выключите эту настройку.';

  @override
  String get portLabel => 'Порт SOCKS вне TUN (0 — автоматически)';

  @override
  String get logLevel => 'Уровень журнала ядра';

  @override
  String get geoHint =>
      'Базы geoip.dat и geosite.dat поставляются с версией ядра.';

  @override
  String get releaseHint =>
      'PVPNASS проверит SHA-256 и подпись APK и начнёт установку. Если Android запросит разрешение, разрешите установку из PVPNASS и вернитесь в приложение.';

  @override
  String get appTitle => 'PVPNASS';

  @override
  String get appSubtitle => 'Прокси клиент';

  @override
  String get homeEmptyTitle => 'Добавьте подписку';

  @override
  String get homeEmptyBody =>
      'Скопируйте ссылку на подписку у провайдера. Можно добавить и отдельный сервер.';

  @override
  String get settingsLanguage => 'Язык';

  @override
  String get languageSystem => 'Системный';

  @override
  String get languageRussian => 'Русский';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsTheme => 'Тема';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeSystem => 'Как в системе';

  @override
  String get errorUnexpectedTitle => 'Что-то пошло не так';

  @override
  String get errorUnexpectedBody =>
      'Ошибка записана в журнал. Перезапустите приложение; если повторится — отправьте журнал в поддержку.';

  @override
  String get errorPageNotFound => 'Страница не найдена';

  @override
  String versionLabel(String version) {
    return 'Версия $version';
  }

  @override
  String get failSubInvalidUrlTitle => 'Это не похоже на ссылку подписки';

  @override
  String get failSubInvalidUrlAction =>
      'Скопируйте ссылку целиком из личного кабинета — она начинается с https://';

  @override
  String get failSubNoConnectionTitle => 'Нет связи с сервером подписки';

  @override
  String get failSubNoConnectionAction =>
      'Проверьте подключение к интернету и попробуйте ещё раз.';

  @override
  String get failSubDnsFailureTitle => 'Не удалось найти сервер подписки';

  @override
  String get failSubDnsFailureAction =>
      'Проверьте ссылку на опечатки. Если всё верно, сеть может блокировать сайт — попробуйте другую сеть.';

  @override
  String get failSubTimeoutTitle => 'Сервер подписки не ответил вовремя';

  @override
  String get failSubTimeoutAction =>
      'Попробуйте чуть позже или переключитесь на другую сеть.';

  @override
  String get failSubTlsErrorTitle =>
      'Не удалось установить защищённое соединение';

  @override
  String get failSubTlsErrorAction =>
      'Возможно, ваша сеть вмешивается в соединение. Попробуйте другую сеть, например мобильный интернет.';

  @override
  String get failSubNotFoundTitle => 'Подписка не найдена';

  @override
  String get failSubNotFoundAction =>
      'Ссылка могла устареть или быть удалена. Скопируйте свежую ссылку у провайдера.';

  @override
  String get failSubForbiddenTitle => 'Доступ к подписке запрещён';

  @override
  String get failSubForbiddenAction =>
      'Возможно, подписка отключена. Напишите в поддержку провайдера.';

  @override
  String get failSubRateLimitedTitle => 'Слишком много запросов';

  @override
  String get failSubRateLimitedAction =>
      'Подождите несколько минут и попробуйте снова.';

  @override
  String get failSubServerErrorTitle => 'У сервера провайдера проблемы';

  @override
  String get failSubServerErrorAction =>
      'Это на стороне провайдера. Попробуйте позже.';

  @override
  String failSubHttpErrorTitle(int code) {
    return 'Неожиданный ответ сервера (код $code)';
  }

  @override
  String get failSubHttpErrorAction =>
      'Попробуйте позже. Если повторяется — напишите в поддержку провайдера.';

  @override
  String get failSubTooLargeTitle => 'Слишком большой ответ';

  @override
  String get failSubTooLargeAction =>
      'Это не похоже на подписку. Проверьте ссылку.';

  @override
  String get failSubEmptyResponseTitle => 'Подписка пустая';

  @override
  String get failSubEmptyResponseAction =>
      'Провайдер ничего не прислал. Напишите в поддержку.';

  @override
  String get failSubHtmlPageTitle => 'Вместо подписки пришла веб-страница';

  @override
  String get failSubHtmlPageAction =>
      'Скопируйте именно ссылку подписки (для VPN-приложений), а не адрес страницы.';

  @override
  String get failSubUnknownFormatTitle => 'Неизвестный формат подписки';

  @override
  String get failSubUnknownFormatAction =>
      'Убедитесь, что это ссылка подписки для приложений Xray/V2Ray.';

  @override
  String get failSubNoServersTitle => 'В подписке нет серверов';

  @override
  String get failSubNoServersAction => 'Напишите в поддержку провайдера.';

  @override
  String get failSubExpiredTitle => 'Срок подписки истёк';

  @override
  String get failSubExpiredAction =>
      'Продлите её у провайдера, затем обновите подписку.';

  @override
  String get failSubHwidNotSupportedTitle =>
      'Провайдер не принял идентификатор устройства';

  @override
  String get failSubHwidNotSupportedAction =>
      'Включите «Отправлять ID устройства (HWID)» в настройках подписки и обновите её.';

  @override
  String get failSubHwidLimitReachedTitle => 'Достигнут лимит устройств';

  @override
  String get failSubHwidLimitReachedAction =>
      'Удалите лишнее устройство в личном кабинете провайдера или попросите поддержку увеличить лимит.';

  @override
  String get failSubCancelledTitle => 'Отменено';

  @override
  String get failSubCancelledAction => 'Запрос отменён.';

  @override
  String get nodeIssueRemovedTransport =>
      'Сервер использует HTTP/2 или QUIC — их больше нет в ядре Xray. Попросите провайдера перевести сервер на XHTTP.';

  @override
  String get nodeIssueLegacyXtls =>
      'Сервер использует устаревший XTLS — ядро его больше не поддерживает.';

  @override
  String get nodeIssueShadowsocksPlugin =>
      'Плагины Shadowsocks не поддерживаются ядром Xray.';

  @override
  String get nodeIssuePlaintextProhibited =>
      'У сервера нет шифрования (нет TLS или REALITY). Ядро Xray отказывается от таких подключений, чтобы защитить ваши данные.';

  @override
  String get nodeIssueInsecureIgnored =>
      'Ссылка просит не проверять сертификат. Это больше не поддерживается: сервер заработает, только если у него настоящий сертификат.';

  @override
  String get nodeIssueVmessLegacyAlterId =>
      'Устаревшие настройки VMess (alterId). Сервер может не заработать.';

  @override
  String get failImportEmptyTitle => 'Нечего импортировать';

  @override
  String get failImportEmptyAction =>
      'Скопируйте ссылку подписки или сервера и попробуйте снова.';

  @override
  String get failImportUnsupportedLinkTitle =>
      'Этот протокол не поддерживается';

  @override
  String get failImportUnsupportedLinkAction =>
      'Поддерживаются: VLESS, VMess, Trojan, Shadowsocks, Hysteria2, WireGuard, SOCKS.';

  @override
  String get failImportEncryptedLinkTitle =>
      'Зашифрованная ссылка другого приложения';

  @override
  String get failImportEncryptedLinkAction =>
      'Её может открыть только то приложение, для которого она сделана. Попросите у провайдера обычную ссылку подписки.';

  @override
  String get failImportInvalidDeepLinkTitle => 'В ссылке нет адреса подписки';

  @override
  String get failImportInvalidDeepLinkAction =>
      'Скопируйте ссылку подписки напрямую у провайдера.';

  @override
  String get failImportNoServersTitle => 'Серверы не найдены';

  @override
  String get failImportNoServersAction =>
      'В данных нет серверов. Проверьте, что вы скопировали.';

  @override
  String get failImportUnknownFormatTitle => 'Не удалось распознать данные';

  @override
  String get failImportUnknownFormatAction =>
      'Вставьте ссылку подписки (https://…), ссылку сервера (vless://…) или файл конфигурации.';

  @override
  String get androidProtectionUnknown =>
      'Проверьте постоянный VPN и блокировку соединений без VPN в настройках Android.';

  @override
  String get androidProtectionOff =>
      'Постоянный VPN и блокировка соединений без VPN выключены.';

  @override
  String get androidProtectionAlways =>
      'Постоянный VPN включён. При обрыве возможны соединения без VPN.';

  @override
  String get androidProtectionLocked =>
      'Постоянный VPN включён. Android блокирует соединения без VPN.';

  @override
  String get androidProtectionWarning =>
      'Приложения, исключённые из VPN, могут остаться без интернета.';

  @override
  String get prefsTransfer => 'Перенос настроек';

  @override
  String get prefsScope =>
      'Размер текста, качество стекла, анимация, свайпы между папками, вибрация, число замеров пинга и тайм-аут. Без подписок и данных подключения.';

  @override
  String get prefsExport => 'Экспорт в файл';

  @override
  String get prefsImport => 'Импорт из файла';

  @override
  String get prefsConfirm => 'Применить настройки из файла?';

  @override
  String get prefsChange =>
      'Изменятся только параметры из файла. Если изменятся условия пинга, прежние замеры будут удалены.';

  @override
  String get prefsInvalid =>
      'Файл настроек повреждён, слишком большой или несовместим с этой версией.';

  @override
  String get prefsRestored => 'Настройки применены';
}
