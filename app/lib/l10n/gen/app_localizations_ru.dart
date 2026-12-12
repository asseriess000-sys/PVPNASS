// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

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
  String get dnsHint =>
      'Вводите по одному адресу в строке. Если включены правила JSON, приоритет у DNS из профиля.';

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
      'Нажмите звезду рядом с сервером, чтобы добавить его сюда.';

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
  String get pingMode => 'GET через прокси';

  @override
  String get pingKeep => 'Одно соединение (Keepalive)';

  @override
  String get pingFresh => 'Новое соединение';

  @override
  String get pingWarmHint =>
      'После первого GET замеряем задержку на том же соединении. Время первого запроса не учитываем.';

  @override
  String get pingFreshHint =>
      'Каждый GET включает время установки нового соединения через сервер.';

  @override
  String get pingHint =>
      'Показываем медиану времени ответа www.gstatic.com/generate_204 по HTTPS. При изменении настроек прежние замеры сбрасываются.';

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
  String get balancedProfile => 'Автовыбор · JSON';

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
  String get advancedLater =>
      'Профили mux и fragment будут доступны на этапе расширенных функций.';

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
      'Для полной конфигурации по умолчанию действуют маршруты и DNS из JSON. Если выключить эту опцию, приложение возьмёт только основной сервер и применит выбранные ниже правила.';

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
  String get introTitle => 'Добро пожаловать в PVPNASS';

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
  String get muxLabel => 'Объединять потоки (mux)';

  @override
  String get fragmentLabel => 'Фрагментировать исходящие пакеты';

  @override
  String get portLabel => 'Порт SOCKS вне TUN (0 — автоматически)';

  @override
  String get logLevel => 'Уровень журнала ядра';

  @override
  String get geoHint =>
      'Базы geoip.dat и geosite.dat поставляются с версией ядра.';

  @override
  String get releaseHint =>
      'Ссылка на обновления появится после первой публикации.';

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
}
