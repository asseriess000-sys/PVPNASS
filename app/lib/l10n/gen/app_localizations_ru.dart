// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String routeUpdateChoice(String name) {
    return 'Профиль «$name» уже сохранён';
  }

  @override
  String get routeUpdateCopy => 'Создать копию';

  @override
  String get routeUpdateReplace => 'Заменить профиль';

  @override
  String get routeUpdateReuse => 'Использовать сохранённый';

  @override
  String get routeUpdateSame =>
      'Правила и порядок совпадают. Привязки сохранятся.';

  @override
  String routeUpdateDetails(int count) {
    return 'Изменённых позиций в сохранённом профиле · $count';
  }

  @override
  String get routeUpdatePolicy => 'Изменятся параметры маршрутизации.';

  @override
  String get routeUpdateBefore => 'Было';

  @override
  String get routeUpdateAfter => 'Станет';

  @override
  String get routeUpdateStore => 'Заменить только сохранённый профиль';

  @override
  String get routeUpdateApply => 'Заменить и применить';

  @override
  String routeUpdateNotice(String name) {
    return 'Предыдущая версия профиля «$name» будет заменена.';
  }

  @override
  String get routeUpdateInactive => 'Общие правила останутся прежними.';

  @override
  String get pairServerPrepare => 'Принять сервер';

  @override
  String get pairServerOnly => 'Только один сервер';

  @override
  String get pairServerGuide =>
      'На телефоне откройте меню сервера и выберите «Ссылка, QR и отправка» → «На телефон или Android TV».';

  @override
  String get pairServerScan =>
      'На втором устройстве откройте импорт по QR, нажмите «С другого устройства» и выберите «Только один сервер». Оба устройства должны быть в одной сети без VPN.';

  @override
  String pairServerAllow(String address) {
    return 'Отправить исходную конфигурацию сервера на $address? Сверьте цифры под QR. Получатель получит ключи доступа. Ссылка подписки и отдельные настройки провайдера не передаются.';
  }

  @override
  String get pairServerSent =>
      'Сервер передан. Подтвердите добавление на втором устройстве.';

  @override
  String pairServerReceived(String protocol) {
    return 'Получен сервер $protocol. Добавляйте его, только если доверяете отправителю. Подключение останется выключенным.';
  }

  @override
  String get pairServerRejected =>
      'Нужна поддерживаемая ссылка или JSON одного сервера до 60 КБ. Профили с несколькими серверами и входящими подключениями не передаются.';

  @override
  String get pairWrongKind =>
      'Типы данных не совпадают. На втором устройстве выберите приём сервера или подписки и покажите новый QR.';

  @override
  String get nodeExportClipboard =>
      'Другие приложения и синхронизированные устройства могут прочитать буфер обмена.';

  @override
  String get nodeExportSystem =>
      'Выбранное приложение получит исходную конфигурацию и сможет её сохранить.';

  @override
  String get nodeExportQr =>
      'Любой, кто увидит код, сможет скопировать настройки. Код скроется через две минуты или при сворачивании приложения.';

  @override
  String get televisionAction => 'На ТВ с INCY';

  @override
  String get televisionHint =>
      'По коду с экрана ТВ через сторонний сервис. Нужно подключение PVPNASS.';

  @override
  String get televisionCodeInfo =>
      'Подключите PVPNASS на телефоне. Введите 8 символов с экрана своего ТВ в INCY. Подходят заглавные латинские буквы, кроме I и O, и цифры от 2 до 9.';

  @override
  String get televisionPrivacy =>
      'Сторонний сервис check.incytv.com увидит код и IP-адрес выхода. Сначала мы запросим параметры передачи. На этом шаге ссылка останется на телефоне.';

  @override
  String get televisionCode => 'Код с ТВ';

  @override
  String get televisionOpen => 'Запросить параметры';

  @override
  String get televisionOpening => 'Запрашиваем параметры передачи…';

  @override
  String get televisionReview =>
      'ТВ, на котором показан код, получит доступ к подписке и сможет сохранить ссылку. Провайдер может засчитать ТВ как новое устройство.';

  @override
  String get televisionPayload =>
      'Через check.incytv.com пройдёт зашифрованная основная ссылка. Отправляйте её, только если доверяете сервису. Не используйте чужой код.';

  @override
  String get televisionConfirm =>
      'Это мой ТВ. Введённый код всё ещё на его экране.';

  @override
  String get televisionSend => 'Передать подписку';

  @override
  String get televisionSending =>
      'Передаём ссылку. Если прервать отправку, ссылка всё равно может дойти.';

  @override
  String get televisionAccepted =>
      'Сервис принял передачу. Проверьте в INCY на ТВ, появилась ли подписка.';

  @override
  String get televisionInvalid =>
      'Проверьте код на экране ТВ и формат ссылки подписки.';

  @override
  String get televisionExpired =>
      'Срок передачи истёк. Получите новый код на ТВ.';

  @override
  String get televisionUsed =>
      'Этот код уже использован. Проверьте подписку на ТВ.';

  @override
  String get televisionLimited =>
      'Слишком много попыток. Подождите и получите новый код на ТВ.';

  @override
  String get televisionChanged =>
      'Для передачи нужно действующее подключение PVPNASS на телефоне. Проверьте его и начните заново.';

  @override
  String get televisionCancelled => 'Передача отменена.';

  @override
  String get televisionUnknown =>
      'Неизвестно, дошла ли ссылка. Проверьте подписку на ТВ, прежде чем отправлять ещё раз.';

  @override
  String get televisionFailed => 'Не удалось завершить передачу.';

  @override
  String get televisionSourceChanged =>
      'Подписка изменилась или ссылка скрыта. Снова откройте нужную подписку.';

  @override
  String get televisionInvalidLink =>
      'Нужна основная HTTPS-ссылка с публичным адресом до 8 КиБ без имени пользователя и пароля перед адресом.';

  @override
  String get televisionAlternative =>
      'Без стороннего сервиса доступна передача по QR-коду в меню подписки.';

  @override
  String get pairReceive => 'С другого устройства';

  @override
  String get pairSend => 'На телефон или Android TV';

  @override
  String get pairSendHint => 'Сканировать одноразовый QR из PVPNASS';

  @override
  String get pairPrepare => 'Принять подписку';

  @override
  String get pairPrepareBody =>
      'Отключите VPN на обоих устройствах и подключите их к одной доверенной сети Wi-Fi или Ethernet. Для приёма откроется локальный порт на две минуты. Показать код можно только отправителю.';

  @override
  String get pairPrepareAction => 'Показать код';

  @override
  String get pairScreenGuide =>
      'В PVPNASS на другом устройстве откройте подписку. Выберите «Передать на другое устройство или ТВ» → «На телефон или Android TV».';

  @override
  String pairCount(String time) {
    return 'Код действует ещё $time';
  }

  @override
  String get pairCompare => 'Сверьте код';

  @override
  String pairAllow(String address) {
    return 'Отправить ссылку подписки на $address? Код должен совпадать с цифрами под QR на вашем устройстве. Получатель сможет пользоваться подпиской.';
  }

  @override
  String get pairConfirm => 'Код совпадает, отправить';

  @override
  String get pairSent =>
      'Ссылка передана. Подтвердите её добавление на втором устройстве.';

  @override
  String get pairReceived =>
      'Получена ссылка от другого устройства. Проверьте адрес перед добавлением.';

  @override
  String get pairNetwork =>
      'Нужна общая сеть Wi-Fi или Ethernet с локальным адресом IPv4. Отключите VPN на обоих устройствах.';

  @override
  String get pairChanged =>
      'Сеть изменилась. Подключите оба устройства к одной сети и получите новый код.';

  @override
  String get pairInvalid =>
      'Нужен QR из PVPNASS. На принимающем устройстве откройте импорт по QR и выберите «С другого устройства».';

  @override
  String get pairExpired =>
      'Код истёк. Проверьте часы на обоих устройствах и покажите новый код.';

  @override
  String get pairFailed =>
      'Нет подтверждения передачи. Проверьте второе устройство и доступ между устройствами в сети.';

  @override
  String get pairRejected =>
      'Передача отклонена. Используйте свежий код и одну ссылку подписки по HTTPS.';

  @override
  String get pairNotAvailable =>
      'Не удалось защитить код от снимков. Повторите попытку на устройстве с защитой экрана.';

  @override
  String get pairScanTitle => 'QR с другого устройства';

  @override
  String get pairScanIntro =>
      'На втором устройстве откройте PVPNASS → QR-код → «С другого устройства». Подключитесь к одной сети Wi-Fi и отключите VPN на обоих устройствах.';

  @override
  String get pingV2Filter => 'Фильтр по результату пинга';

  @override
  String get pingV2FilterAll => 'Любой результат';

  @override
  String get commandsStatus => 'Состояние подключения';

  @override
  String get commandsStatusLocal =>
      'Показано только на этом устройстве. Приложение, открывшее ссылку, не получит данные сеанса.';

  @override
  String get pingV2Check => 'Доступность';

  @override
  String get pingV2Reachable => 'Доступен';

  @override
  String get pingV2Unreachable => 'Нет ответа';

  @override
  String get pingV2Unmeasured => 'Ещё не проверяли';

  @override
  String get pingV2Stale => 'Замер устарел';

  @override
  String get pingV2ShowTime => 'Показывать время проверки';

  @override
  String pingV2At(String date, String time) {
    return 'Проверка $date в $time';
  }

  @override
  String get pingV2CheckHint =>
      'Галочка означает, что получен ответ, даже если задержка высокая. Восклицательный знак означает, что ответа нет. Часы отмечают устаревшие данные.';

  @override
  String get pingV2Hint =>
      'Через 5 минут замер устаревает и больше не влияет на подбор быстрого сервера. Чтобы увидеть дату и точное время, удерживайте строку сервера или результат на главной карточке. На ПК используйте правую кнопку мыши.';

  @override
  String get activeCheckDirect =>
      'Профиль отправляет этот адрес напрямую. Запрос остановлен. Выберите другой адрес в настройках пинга.';

  @override
  String get activeCheckBlocked =>
      'Проверка остановлена правилами профиля. Выберите другой адрес пинга.';

  @override
  String get activeCheckTimeout =>
      'Сайт не успел ответить. Попробуйте ещё раз или увеличьте время ожидания пинга.';

  @override
  String get activeCheckInactive =>
      'Соединение изменилось. Повторите проверку, когда VPN подключится.';

  @override
  String get activeCheckInvalid =>
      'Проверьте адрес и время ожидания в настройках пинга.';

  @override
  String get activeCheckLimit =>
      'Достигнут лимит TCP-соединений. Повторите проверку чуть позже.';

  @override
  String get activeCheckNoReply =>
      'Нет ожидаемого ответа от сайта через профиль. Попробуйте другой адрес пинга.';

  @override
  String get activeCheckDirectShort => 'Прямой маршрут';

  @override
  String get activeCheckBlockedShort => 'Запрет в профиле';

  @override
  String get activeCheckTimeoutShort => 'Время истекло';

  @override
  String get activeCheckInactiveShort => 'Смена соединения';

  @override
  String get activeCheckInvalidShort => 'Ошибка настроек';

  @override
  String get activeCheckLimitShort => 'Лимит соединений';

  @override
  String get activeCheckNoReplyShort => 'Нет нужного ответа';

  @override
  String get activeCheckCollapse => 'Свернуть';

  @override
  String get activeCheckFailedShort => 'Сбой проверки';

  @override
  String get replaceCleanup =>
      'Прежняя подписка сохранена. Не удалось удалить часть новых записей из защищённого хранилища.';

  @override
  String get studioColorField => 'Цвет в формате HEX';

  @override
  String get studioColorHue => 'Оттенок';

  @override
  String get studioColorSat => 'Насыщенность';

  @override
  String get studioColorLight => 'Яркость';

  @override
  String get studioColorOrigin => 'Вернуть исходный цвет';

  @override
  String get studioColorExact => 'Точная настройка';

  @override
  String get studioColorError => 'Введите шесть цифр или букв от A до F';

  @override
  String get studioColorPick => 'Свой цвет';

  @override
  String get studioColorMix => 'Палитра';

  @override
  String get studioColorCanvas =>
      'Слева направо меняется насыщенность, сверху вниз уменьшается яркость. Для точного выбора раскройте ползунки.';

  @override
  String get studioPhotoPosition => 'Положение фона';

  @override
  String get studioPhotoPositionHint =>
      'Сдвигайте фон пальцем и меняйте масштаб двумя пальцами или ползунками. Эскиз учитывает пропорции экрана.';

  @override
  String get studioPhotoScale => 'Увеличение';

  @override
  String get studioPhotoHoriz => 'По горизонтали';

  @override
  String get studioPhotoVert => 'По вертикали';

  @override
  String get studioCustomGradient => 'Свой градиент';

  @override
  String get studioGradientFrom => 'Начальный цвет';

  @override
  String get studioGradientTo => 'Конечный цвет';

  @override
  String get studioGradientRotate => 'Поворот';

  @override
  String get studioGradientSwap => 'Поменять цвета местами';

  @override
  String get studioGradientBlend => 'Интенсивность градиента';

  @override
  String replacePaused(int count) {
    return 'Подписок, у которых изменятся серверы правил · $count. Их личные профили маршрутов будут отвязаны, а правила поставлены на паузу.';
  }

  @override
  String get studioButtonBadge => 'Сезонное украшение кнопки';

  @override
  String get studioFrame => 'Оформление стикера';

  @override
  String get studioFrameTheme => 'Как в теме';

  @override
  String get studioFrameFree => 'Без рамки';

  @override
  String get studioFrameCircle => 'Круг';

  @override
  String get studioFrameTile => 'Скруглённая плитка';

  @override
  String get replaceAddress => 'Сменить ссылку подписки';

  @override
  String get replaceHint =>
      'Проверьте новую ссылку и сравните списки серверов перед заменой.';

  @override
  String get replaceIdle =>
      'Сначала отключите VPN или прокси PVPNASS. Приложение сохранит текущую ссылку.';

  @override
  String get replaceNew => 'Новая ссылка HTTPS';

  @override
  String get replaceInvalid =>
      'Введите полную ссылку HTTPS без логина, пароля и фрагмента после #. Перенаправления при проверке запрещены.';

  @override
  String get replacePrivacy =>
      'Берите новую ссылку только у своего провайдера. Текущая ссылка и её токен не подставляются.';

  @override
  String replaceHost(String host) {
    return 'Получатель запроса · $host';
  }

  @override
  String get replaceHwid =>
      'После нажатия «Проверить» этот сервер получит HWID и сведения об устройстве. Проверьте домен.';

  @override
  String get replaceNoHwid => 'Для этой подписки отправка HWID выключена.';

  @override
  String get replaceAgent =>
      'Сервер также получит ваш собственный User-Agent этой подписки.';

  @override
  String get replaceBusy =>
      'Подписка уже проверяется или обновляется. Повторите после завершения.';

  @override
  String get replaceDuplicate => 'Эта ссылка уже принадлежит другой подписке.';

  @override
  String get replaceUnchanged => 'Эта ссылка уже используется. Введите новую.';

  @override
  String get replaceStale =>
      'Данные изменились во время проверки. Откройте карточку заново.';

  @override
  String get replacePreview => 'Заменить ссылку и список серверов?';

  @override
  String replaceSummary(int kept, int added, int removed) {
    return 'Останутся · $kept. Добавятся · $added. Будут удалены · $removed.';
  }

  @override
  String replaceProfiles(int changed, int profiles) {
    return 'Изменятся среди сохранённых · $changed. Профилей JSON в новом списке · $profiles.';
  }

  @override
  String replaceLost(int count) {
    return 'Из избранного будут удалены серверы · $count.';
  }

  @override
  String get replaceSelection =>
      'Текущего сервера в новом списке нет. После замены выберите другой.';

  @override
  String get replaceFallback => 'Прежний запасной адрес будет удалён.';

  @override
  String get replaceFallbackNew =>
      'Провайдер прислал новый запасной адрес на этом же домене и порту.';

  @override
  String get replaceEffects =>
      'Личные настройки и порядок подписок сохранятся. Профили провайдера и правила из JSON могут измениться. Проверьте их перед подключением.';

  @override
  String get replaceApply => 'Заменить ссылку';

  @override
  String get replaceDone => 'Ссылка и список серверов обновлены.';

  @override
  String get replaceInterrupted =>
      'Проверка прервана. Прежняя ссылка сохранена.';

  @override
  String get muxTcpLimit => 'TCP-потоков на соединение';

  @override
  String get muxTcpHelp =>
      'От 128 до 1024. Меньшее число ядро автоматически повышает до 128.';

  @override
  String get muxUdpMode => 'Потоки UDP (XUDP)';

  @override
  String get muxUdpSkip => 'Без объединения';

  @override
  String get muxUdpShare => 'Вместе с TCP';

  @override
  String get muxUdpSeparate => 'Отдельно';

  @override
  String get muxUdpLimit => 'UDP-потоков на соединение (1–1024)';

  @override
  String get muxQuicPolicy => 'QUIC и другой UDP на порту 443';

  @override
  String get muxQuicSkip => 'Без Mux';

  @override
  String get muxQuicAllow => 'Как остальной UDP';

  @override
  String get muxQuicReject => 'Блокировать';

  @override
  String get muxUdpInactive =>
      'Настройки XUDP сохранены. Сейчас действует блокировка UDP.';

  @override
  String get fragmentBytes => 'Размер фрагмента в байтах';

  @override
  String get fragmentDelay => 'Пауза между фрагментами в мс';

  @override
  String get fragmentFormat =>
      'Можно ввести число или диапазон через дефис. Размер от 1 до 16384 байт, пауза от 0 до 1000 мс. Длинные паузы могут помешать подключению.';

  @override
  String get studioDemoTip =>
      'Нажмите на кнопку, чтобы сменить состояние. VPN не запустится.';

  @override
  String get studioDemoPlan => 'Пробная подписка';

  @override
  String get studioDemoTraffic => '12,4 из 50 ГиБ';

  @override
  String get studioDemoMode => 'Пример интерфейса';

  @override
  String get scheduleTitle => 'Расписание подписок';

  @override
  String get scheduleHint =>
      'Следующее обновление, отложенные повторы и ручное обновление нескольких подписок.';

  @override
  String get scheduleDue => 'Пора обновить';

  @override
  String get scheduleBackground => 'Обновлять в фоне на Android';

  @override
  String get scheduleBackgroundHint =>
      'Android может обновлять подписки без открытого окна, когда PVPNASS отключён. Время зависит от сети, батареи и ограничений системы.';

  @override
  String get scheduleConsent =>
      'Провайдеры будут получать обычные запросы подписок, включая включённые для них заголовки устройства. Возможен расход мобильного трафика. VPN и замеры в фоне не запускаются. Подписки с ручным обновлением пропускаются.';

  @override
  String get scheduleUnmetered => 'Только сети без лимита трафика';

  @override
  String get scheduleUnmeteredHint =>
      'Ограничение действует только для фоновых заданий Android. Тип сети определяет система.';

  @override
  String get scheduleUnavailable =>
      'Android не подтвердил расписание. Откройте настройки батареи приложения и попробуйте ещё раз.';

  @override
  String get scheduleDelayed =>
      'Во время сеанса автоматические обновления ожидают отключения.';

  @override
  String scheduleNext(String value) {
    return 'Следующее обновление · $value';
  }

  @override
  String scheduleRetry(String value) {
    return 'Повтор не ранее $value';
  }

  @override
  String scheduleLast(String value) {
    return 'Успешное обновление · $value';
  }

  @override
  String scheduleAttempt(String value) {
    return 'Последняя попытка · $value';
  }

  @override
  String get schedulePending => 'Первое обновление ещё не выполнено';

  @override
  String get scheduleFromProvider => 'Интервал провайдера';

  @override
  String get scheduleFromPersonal => 'Личный интервал';

  @override
  String get scheduleFromGlobal => 'Общий интервал';

  @override
  String get scheduleEmpty =>
      'Пока нет подписок. Они появятся здесь после добавления.';

  @override
  String get scheduleAll => 'Выбрать все';

  @override
  String get scheduleClear => 'Снять выбор';

  @override
  String get scheduleErrors => 'С ошибками';

  @override
  String scheduleRefresh(int count) {
    return 'Обновить выбранные · $count';
  }

  @override
  String get scheduleConfirm => 'Обновить выбранные подписки сейчас?';

  @override
  String scheduleDetails(int count) {
    return 'Выбрано подписок · $count. Приложение запросит у провайдеров актуальные списки. При ошибке прежний список сохранится. Расписание продолжится с момента успешного обновления.';
  }

  @override
  String scheduleProgress(int done, int total) {
    return 'Завершено $done из $total';
  }

  @override
  String scheduleResults(int ok, int failed, int skipped) {
    return 'Обновлено · $ok. Ошибок · $failed. Пропущено · $skipped.';
  }

  @override
  String get scheduleStopped =>
      'Обновление остановлено. Уже полученные списки сохранены.';

  @override
  String get scheduleActive =>
      'Отключите VPN или прокси PVPNASS перед обновлением нескольких подписок.';

  @override
  String scheduleSource(String name) {
    return 'Настройки подписки $name';
  }

  @override
  String get scheduleRecheck => 'Перечитать расписание';

  @override
  String get scheduleStop => 'Остановить обновление';

  @override
  String get activeCheck => 'Проверить соединение';

  @override
  String get activeCheckTitle => 'Проверка активного соединения';

  @override
  String get activeCheckNote =>
      'Показывать на главном экране кнопку для разового HTTPS-запроса через действующий профиль. Адрес и время ожидания берутся из настроек пинга. Результат относится только к этому адресу.';

  @override
  String activeChecked(int ms) {
    return 'Есть ответ · $ms мс';
  }

  @override
  String get activeCheckFailed =>
      'Нет ответа через профиль. Проверьте адрес пинга и правила маршрутов.';

  @override
  String get activeCheckAgain => 'Проверить ещё раз';

  @override
  String get activeCheckCancel => 'Прервать проверку';

  @override
  String get activeCheckWaiting => 'Проверяем соединение…';

  @override
  String get providerOptionsProfileEditor =>
      'Здесь вы меняете общие правила. Для выбранной подписки есть свои настройки маршрутов.';

  @override
  String get providerOptionsProfileActive =>
      'Для этой подписки мои правила включены';

  @override
  String get providerOptionsProfileInactive =>
      'Для этой подписки мои правила приостановлены';

  @override
  String get studioEarlier => 'Переместить выше';

  @override
  String get studioFoldersHelp =>
      'Открывайте нужную папку серверов с главного экрана. При встроенном списке папки уже доступны над ним.';

  @override
  String backupHiddenUrls(int count) {
    return 'Скрытых адресов подписок в копии · $count. Любой, у кого есть файл и пароль, сможет получить эти ссылки. После переноса приложение продолжит скрывать их до получения новых настроек от провайдера.';
  }

  @override
  String get studioMatte => 'Матовая';

  @override
  String studioNameNotice(String name) {
    return 'Черновик «$name»';
  }

  @override
  String get studioLeaveEdit => 'Оставить как обычную тему';

  @override
  String get geoDataUnknownRule =>
      'В этой версии геобазы нет указанной категории. Выберите доступную категорию или уберите неизвестный тег.';

  @override
  String get studioPair => 'Разные темы днём и ночью';

  @override
  String get studioPairHint =>
      'Переключайте день и ночь в предпросмотре и оформляйте каждый вариант отдельно. Для автоматической смены выберите «Как в системе» или расписание в настройках интерфейса.';

  @override
  String studioPairActive(String mode) {
    return 'Сейчас меняете оформление для режима «$mode».';
  }

  @override
  String get studioPairReady => 'Оба варианта сохранятся вместе';

  @override
  String get studioPairMirror => 'Скопировать в другой режим';

  @override
  String studioPinnedTheme(String name) {
    return 'Выбрана тема «$name»';
  }

  @override
  String get studioButtonHint =>
      'Выберите картинку или анимацию для каждого состояния.';

  @override
  String get studioQuickPing => 'Пинг сервера';

  @override
  String get studioQuickRoutes => 'Профили маршрутов';

  @override
  String get studioQuickFolders => 'Быстрый доступ к папкам';

  @override
  String get studioGrid => 'Каталог кнопок';

  @override
  String get geoDataNetworks => 'Сети GeoIP';

  @override
  String get geoDataDomains => 'Домены GeoSite';

  @override
  String get geoDataHelp =>
      'Геобазы обновляются вместе с приложением. Для проверки и установки используйте раздел обновлений PVPNASS.';

  @override
  String get geoOnlineTitle => 'Обновить GeoIP и GeoSite';

  @override
  String get geoOnlineSource =>
      'Источник — XTLS/Xray-rules-dat на GitHub. GeoIP Lite и GeoSite Standard загружаются вместе.';

  @override
  String get geoOnlineHelp =>
      'GeoIP и GeoSite помогают выбрать маршрут для сети или сайта. Приложение проверяет размер, SHA-256 и наличие категорий встроенного каталога.';

  @override
  String get geoOnlineHint =>
      'Проверить выпуск XTLS, обновить обе базы или вернуться к предыдущему комплекту.';

  @override
  String get geoOnlineCheckHint =>
      'Проверка сверяет размер и SHA-256. Встроенные файлы сравниваются с комплектом приложения, рабочие — с выбранным выпуском. Подключение сохраняется.';

  @override
  String get geoOnlineMismatch => 'Файл отличается от выбранного выпуска';

  @override
  String get geoOnlineApp =>
      'Встроенный комплект меняется при обновлении приложения.';

  @override
  String get geoOnlineBundled => 'Выбран встроенный комплект';

  @override
  String get geoOnlineSelected => 'Выбран выпуск от';

  @override
  String get geoOnlinePrevious => 'Предыдущий выпуск от';

  @override
  String get geoOnlineOffered => 'Доступен выпуск от';

  @override
  String get geoOnlineCheck => 'Проверить геобазы на GitHub';

  @override
  String get geoOnlineChecking => 'Проверка выпуска XTLS…';

  @override
  String get geoOnlineInstalling => 'Загрузка и проверка обеих баз…';

  @override
  String get geoOnlineInstall => 'Скачать и выбрать';

  @override
  String get geoOnlineApprove =>
      'Обновление может изменить маршруты для отдельных сайтов и сетей. При активном соединении запросы пройдут через текущий профиль. Новая пара вступит в силу при следующем подключении.';

  @override
  String get geoOnlineRestore => 'Вернуть предыдущую пару';

  @override
  String get geoOnlineReset => 'Вернуть встроенные базы';

  @override
  String get geoOnlineUndoHint =>
      'Изменение коснётся обеих баз со следующего подключения. Текущий сеанс продолжит работать. Возврат отключит автоматическое обновление геобаз.';

  @override
  String get geoOnlinePending =>
      'Текущий сеанс продолжает использовать прежние файлы. Подключитесь снова, когда будете готовы.';

  @override
  String get geoOnlineFallback =>
      'Выбранная пара не прошла проверку. Приложение вернулось к резервному комплекту.';

  @override
  String get geoOnlineSaved => 'Выбор сохранён';

  @override
  String get geoOnlineCurrent => 'Более нового подходящего выпуска нет';

  @override
  String get geoOnlineCancelled => 'Операция отменена. Выбор не изменён.';

  @override
  String get geoOnlineBusy =>
      'Соединение или версия изменились. Дождитесь завершения переключения и проверьте выпуск снова.';

  @override
  String get geoOnlineInvalid =>
      'Не удалось подтвердить выпуск или целостность файлов. Прежняя пара сохранена.';

  @override
  String get geoOnlineIncompatible =>
      'В выпуске отсутствует категория из встроенного каталога. Прежняя пара сохранена.';

  @override
  String get geoOnlineNetwork =>
      'Не удалось завершить проверку. Проверьте соединение и повторите попытку.';

  @override
  String get geoOnlineStorage =>
      'Не удалось сохранить обе базы. Проверьте доступное место и повторите попытку.';

  @override
  String get geoSchedule => 'Автообновление геобаз';

  @override
  String get geoScheduleHelp =>
      'Android может отложить обновление из-за экономии заряда или ограничений сети. Возврат прежней пары отключит расписание геобаз и сохранит настройки подписок.';

  @override
  String get geoScheduleOff => 'Выключено';

  @override
  String get geoScheduleDay => 'Каждый день';

  @override
  String get geoScheduleThree => 'Каждые 3 дня';

  @override
  String get geoScheduleWeek => 'Каждые 7 дней';

  @override
  String get geoScheduleMonth => 'Каждые 30 дней';

  @override
  String get geoSchedulePrompt =>
      'PVPNASS будет проверять GitHub и автоматически выбирать новые проверенные базы XTLS. Для загрузки нужна безлимитная сеть. При активном соединении запросы пройдут через текущий профиль. Когда VPN выключен, приложение обратится к GitHub напрямую. Новые правила маршрутизации вступят в силу при следующем подключении.';

  @override
  String get geoScheduleAccept => 'Включить расписание';

  @override
  String get geoScheduleLast => 'Последняя проверка по расписанию';

  @override
  String get geoScheduleBusy => 'Идёт фоновая проверка геобаз';

  @override
  String get geoScheduleError =>
      'Не удалось сохранить настройку. Откройте раздел снова и проверьте расписание.';

  @override
  String get geoAgent => 'Короткий User-Agent';

  @override
  String get geoAgentHelp =>
      'Короткий вариант скрывает от GitHub название системы. Обе строки исключают HWID, модель телефона и данные подписки.';

  @override
  String get geoDataTitle => 'Геобазы Xray';

  @override
  String get geoDataSummary =>
      'Проверка GeoIP и GeoSite, поиск категорий для правил';

  @override
  String get geoDataIntro =>
      'GeoIP объединяет IP-сети, а GeoSite — домены. Категорию можно добавить в селектор вместо списка адресов.';

  @override
  String geoDataVersion(String version, String date) {
    return 'Комплект Xray $version · версия проверена $date';
  }

  @override
  String geoDataCount(int count) {
    return 'Категорий · $count';
  }

  @override
  String geoDataRows(int count) {
    return 'Записей · $count';
  }

  @override
  String geoDataSize(String value) {
    return 'Ожидаемый размер · $value байт';
  }

  @override
  String geoDataCurrent(String value) {
    return 'Размер файла · $value байт';
  }

  @override
  String get geoDataExpected => 'Ожидаемый SHA-256';

  @override
  String get geoDataActual => 'Полученный SHA-256';

  @override
  String get geoDataStatus => 'Проверка файлов';

  @override
  String get geoDataBundle => 'В приложении';

  @override
  String get geoDataWorking => 'Рабочая копия Android';

  @override
  String get geoDataCheck => 'Проверить файлы';

  @override
  String get geoDataCheckHint =>
      'Проверка сравнивает размер и SHA-256 с комплектом приложения. Она не изменяет файлы или подключение.';

  @override
  String get geoDataNotChecked => 'Проверка не запускалась';

  @override
  String get geoDataChecking => 'Чтение файла';

  @override
  String get geoDataGood => 'Размер и SHA-256 совпадают';

  @override
  String get geoDataInvalid => 'Файл отличается от комплекта приложения';

  @override
  String get geoDataFailed => 'Файл не удалось проверить';

  @override
  String get geoDataPending =>
      'Рабочая копия этой версии ещё не подготовлена. Она появится при запуске ядра.';

  @override
  String get geoDataWarning =>
      'Проверьте обновления приложения или переустановите его из доверенного выпуска. Перед переустановкой сохраните резервную копию.';

  @override
  String get geoDataUpdates => 'Обновления геобаз';

  @override
  String get geoDataUpdatesHint =>
      'Новые базы поставляются с обновлениями приложения. Загрузка файлов по сторонним ссылкам исключена.';

  @override
  String get geoDataChoose => 'Выбрать категорию';

  @override
  String get geoDataFind => 'Поиск категорий';

  @override
  String get geoDataFindHint =>
      'Введите имя или часть тега, например google или geoip:ru. Поиск работает без сети.';

  @override
  String get geoDataAll => 'Все категории';

  @override
  String get geoDataUnknown =>
      'В комплекте этой версии совпадений нет. Проверьте имя категории.';

  @override
  String get geoDataTagHint =>
      'Тег с @ задаёт подгруппу доменов. Число записей относится к встроенной версии базы.';

  @override
  String get geoDataEmpty =>
      'Файлы доступны только в сборках для Android и Windows.';

  @override
  String geoDataProgress(int progress) {
    return 'Проверка · $progress%';
  }

  @override
  String get geoDataCancel => 'Остановить проверку';

  @override
  String get geoDataStopped => 'Проверка остановлена';

  @override
  String get geoDataComplete => 'Проверка завершена';

  @override
  String get geoDataTagLimit =>
      'В одной группе может быть до 256 адресов или категорий. Сократите список или создайте ещё одну группу.';

  @override
  String get studioTelegram => 'Стикеры из Telegram';

  @override
  String get studioTelegramNote =>
      'В Telegram откройте набор, нажмите «Поделиться» и скопируйте ссылку. Подойдут и наборы эмодзи.';

  @override
  String get studioTelegramPrivacy =>
      'При загрузке сторонний сервис stickerapi.sbs получит имя набора и номера запрошенных файлов. Доступ к аккаунту и чатам не нужен. Файл с устройства можно выбрать без сети.';

  @override
  String get studioTelegramInput => 'Ссылка или имя набора';

  @override
  String get studioTelegramExample => 'Например, t.me/addstickers/…';

  @override
  String get studioTelegramFetch => 'Загрузить набор';

  @override
  String get studioTelegramLinkError =>
      'Нужна ссылка на набор стикеров или эмодзи из Telegram.';

  @override
  String get studioTelegramMissing =>
      'Набор не найден или в нём нет доступных стикеров.';

  @override
  String get studioTelegramNetwork =>
      'Нет ответа от сервиса стикеров. Попробуйте позже или выберите файл.';

  @override
  String get studioTelegramRate =>
      'Сервис попросил подождать. Повторите через минуту.';

  @override
  String get studioTelegramOversize =>
      'Этот набор или стикер слишком большой. Попробуйте другой.';

  @override
  String get studioTelegramPick =>
      'Сначала выберите состояние кнопки, затем стикер. Для подключения можно оставить обычную анимацию.';

  @override
  String studioTelegramCount(int count) {
    return 'Стикеров в наборе · $count';
  }

  @override
  String studioTelegramItem(int number, String format) {
    return 'Стикер $number · $format';
  }

  @override
  String get studioTelegramStill => 'Картинка';

  @override
  String get studioTelegramVector => 'Анимация TGS';

  @override
  String get studioTelegramVideo => 'Видео WebM';

  @override
  String get studioTelegramChoose => 'Добавить на кнопку';

  @override
  String get studioTelegramAnother => 'Другой набор';

  @override
  String get studioTelegramShared => 'Стикер из файла';

  @override
  String get studioTelegramShareHint =>
      'Выберите, когда показывать стикер. Изменения появятся в предпросмотре.';

  @override
  String get studioTelegramEvery => 'Во всех состояниях';

  @override
  String get studioTelegramLocal => 'Выбрать файл';

  @override
  String get studioTelegramClear => 'Очистить выбор';

  @override
  String get studioTelegramSelected => 'Стикер выбран';

  @override
  String get studioTelegramTry => 'Повторить загрузку';

  @override
  String get studioTelegramLoading => 'Подготовка стикера…';

  @override
  String get studioMediaHelp =>
      'Фото и WebP до 10 МБ, видео или GIF до 25 МБ. Для фона берём первые 6 секунд, для кнопки — 4 секунды. Звук не сохраняется.';

  @override
  String get studioDimming => 'Затемнение фона';

  @override
  String get studioPhotoMotion => 'Анимация фона';

  @override
  String get studioButtonMotion => 'Анимация стикеров';

  @override
  String get studioArtScale => 'Размер стикера';

  @override
  String get studioMyButtons => 'Мои кнопки';

  @override
  String get studioButtonSave => 'Сохранить кнопку';

  @override
  String get studioButtonName => 'Название кнопки';

  @override
  String get studioButtonReuse =>
      'Сохраняются вид, размер и три состояния. Кнопку можно использовать в любой теме.';

  @override
  String get studioButtonEmpty => 'Здесь появятся ваши кнопки.';

  @override
  String get studioCopy => 'Создать копию';

  @override
  String get studioUpdate => 'Обновить из предпросмотра';

  @override
  String studioReplace(String name) {
    return 'Заменить «$name» вариантом из предпросмотра?';
  }

  @override
  String get studioNew => 'Своя тема';

  @override
  String get studioNewHint =>
      'Начните с текущего оформления. Название и копия останутся в разделе «Мои».';

  @override
  String get studioMyHint =>
      'Выберите вариант, чтобы примерить. Для применения нажмите «Сохранить» вверху.';

  @override
  String get studioCompare => 'Сравнить день и ночь';

  @override
  String get studioCompareHelp =>
      'Перетаскивайте границу, чтобы сравнить освещение.';

  @override
  String get studioCompareSlide => 'Граница дневной и ночной темы';

  @override
  String get studioExpandPreview => 'Развернуть предпросмотр';

  @override
  String get studioShrinkPreview => 'Свернуть предпросмотр';

  @override
  String get studioShortcuts => 'Быстрые действия на главной';

  @override
  String get studioFolders => 'Папки на главной';

  @override
  String get studioShortcutHint =>
      'Переход к поиску, пингу и настройкам без открытия меню.';

  @override
  String get studioAllButtons => 'Все кнопки';

  @override
  String get studioButtonEffects => 'Свет и формы';

  @override
  String get studioButtonFaces => 'Персонажи';

  @override
  String get studioLocalOnly => 'Без сети';

  @override
  String get studioButtonAdded => 'Кнопка сохранена в «Мои»';

  @override
  String get studioThemeAdded => 'Тема сохранена в «Мои»';

  @override
  String get studioConfirmBack => 'Закрыть без сохранения изменений?';

  @override
  String get studioKeepEditing => 'Продолжить настройку';

  @override
  String get studioDiscard => 'Не сохранять';

  @override
  String get providerOptionsProfile => 'Профиль маршрутизации';

  @override
  String get providerOptionsProfileShared => 'Общие правила приложения';

  @override
  String get providerOptionsProfileHelp =>
      'Выберите сохранённый профиль. Группы, их порядок и маршрут для остальных адресов будут действовать только для этой подписки.';

  @override
  String get providerOptionsProfileNone =>
      'Сначала сохраните или импортируйте профиль в разделе «Селекторы».';

  @override
  String providerOptionsProfileUse(String name) {
    return 'Применить «$name» к этой подписке?';
  }

  @override
  String get providerOptionsProfileLeave => 'Вернуться к общим правилам?';

  @override
  String get providerOptionsProfileLeaveHint =>
      'Эта подписка снова будет использовать общие группы и маршрут для остальных адресов. Сохранённый профиль останется в приложении.';

  @override
  String get providerOptionsProfileStale =>
      'Не удалось проверить профиль или его серверы. Откройте «Селекторы» и проверьте все выходы.';

  @override
  String providerOptionsProfileBound(String name) {
    return 'Маршруты · $name';
  }

  @override
  String providerOptionsProfilePaused(String name) {
    return 'Приостановлен · $name';
  }

  @override
  String get providerOptionsProfileDetached =>
      'Профиль или его серверы изменились. Привязка снята, мои правила приостановлены. Проверьте маршруты в настройках подписки.';

  @override
  String providerOptionsProfileConfirm(int count) {
    return 'Подписок с этим профилем · $count. При удалении или изменении профиля привязки будут сняты, а их собственные правила приостановлены. Новые правила нужно выбрать вручную.';
  }

  @override
  String get providerOptionsProfileEnable =>
      'Включатся мои правила для этой подписки. Другие подписки и общие правила останутся без изменений.';

  @override
  String get providerOptionsProfileDirect =>
      'В профиле есть прямые маршруты. Адреса из этих групп могут узнать ваш настоящий IP.';

  @override
  String get alwaysManaged =>
      'Постоянным VPN управляет Android. Для отключения откройте системные настройки VPN.';

  @override
  String get alwaysOpen => 'Постоянный VPN · Настройки Android';

  @override
  String get policyUdp => 'Блокировать UDP';

  @override
  String get policyUdpHint =>
      'Блокирует UDP в туннеле и на локальных входах, кроме DNS на порту 53. Действует и поверх JSON подписки. Игры, звонки и видео могут перестать работать.';

  @override
  String get policySniff => 'Использовать имя только для маршрутов';

  @override
  String get policySniffHint =>
      'Обычно Xray сохраняет исходный IP. Если выключить, он сможет подключаться по распознанному имени сайта. Это может изменить адрес назначения.';

  @override
  String get policyLan => 'Маршрут локальной сети';

  @override
  String get policyLanAuto => 'По общему правилу';

  @override
  String get policyLanProxy => 'Через прокси';

  @override
  String get policyLanDirect => 'Напрямую';

  @override
  String get policyLanHint =>
      'Отдельное правило для частных адресов и локальных доменов. Применяется после селекторов при маршрутизации по правилам приложения. Напрямую означает, что запросы к этим адресам пойдут в обход прокси.';

  @override
  String get policyLanExcluded =>
      'Android исключает локальную сеть из VPN. Чтобы направить её через прокси, отключите обход локальной сети в исключениях IP.';

  @override
  String get policyServerIp => 'Приоритет IP сервера';

  @override
  String get policyIpAuto => 'Автоматически';

  @override
  String get policyIp4 => 'Сначала IPv4';

  @override
  String get policyIp6 => 'Сначала IPv6';

  @override
  String get policyIpHelp =>
      'Для доменного имени сервера Xray сначала запросит адрес выбранного типа. На готовые IP и явно заданную в JSON стратегию эта настройка не влияет. Для двух типов адресов оставьте оба в настройках DNS.';

  @override
  String get policyIpResolution =>
      'При ручном выборе приоритета адрес сервера определяет Xray.';

  @override
  String get policyAppOnly =>
      'Маршрут локальной сети, распознавание имён и селекторы настроены для правил приложения. Для выбранного сервера сейчас действуют правила JSON.';

  @override
  String get decorStudent => 'День студента';

  @override
  String get decorStudentDate => '25 января';

  @override
  String get decorYouth => 'День молодёжи';

  @override
  String get decorFather => 'День отца';

  @override
  String get styleLiveRates => 'Скорость на главном экране';

  @override
  String get styleLiveRatesHint =>
      'Во время подключения показывать скорость загрузки и отправки. На статистику и уведомления это не влияет.';

  @override
  String get providerOptionsOrder => 'Порядок подписок';

  @override
  String providerOptionsPosition(int position, int total) {
    return 'Позиция $position из $total';
  }

  @override
  String providerOptionsMove(String name) {
    return 'Переместить подписку «$name»';
  }

  @override
  String get providerOptionsMoveFirst => 'В начало списка';

  @override
  String get providerOptionsMoveUp => 'Выше';

  @override
  String get providerOptionsMoveDown => 'Ниже';

  @override
  String get providerOptionsMoveLast => 'В конец списка';

  @override
  String get providerOptionsShare => 'Передать на другое устройство или ТВ';

  @override
  String get providerOptionsShareHint =>
      'Посмотреть ссылку, скопировать её или передать через QR-код или системное меню.';

  @override
  String get providerOptionsSharePrivacy =>
      'Ссылка даёт доступ к вашей подписке. Передавайте её только на свои устройства. Проверьте получателя. Приложение или устройство, которое вы выберете, сможет сохранить ссылку.';

  @override
  String get providerOptionsShareMenu => 'Открыть системное меню «Поделиться»';

  @override
  String get providerOptionsShareTarget =>
      'Выберите устройство или приложение, которое принимает текстовые ссылки. Поддержка ТВ зависит от доступных получателей.';

  @override
  String get providerOptionsShareQr =>
      'Отсканируйте код на своём устройстве. Любой, кто его увидит, сможет получить ссылку.';

  @override
  String get providerOptionsShareNoMenu =>
      'На этом устройстве доступна передача через QR-код.';

  @override
  String get providerOptionsShareFailed =>
      'Не удалось открыть системное меню. Попробуйте QR-код.';

  @override
  String get providerOptionsShareNoUrl =>
      'Не удалось получить ссылку этой подписки.';

  @override
  String get providerOptionsShareQrFailed =>
      'Ссылка слишком длинная для QR-кода или код создать не удалось.';

  @override
  String get providerOptionsCompact => 'Компактная кнопка подключения';

  @override
  String get providerOptionsDnsPreset => 'Cloudflare и Google · DoH';

  @override
  String get providerOptionsCommon => 'Общее';

  @override
  String get providerOptionsTitle => 'Настройки подписки';

  @override
  String get providerOptionsHint =>
      'Для этой подписки можно настроить обновления, пинг, DNS, маршруты и вид на главном экране.';

  @override
  String providerOptionsInherited(String value) {
    return 'Общее значение · $value';
  }

  @override
  String providerOptionsLocal(String value) {
    return 'Для этой подписки · $value';
  }

  @override
  String get providerOptionsHelp =>
      'Изменения сохраняются сразу. Общие значения меняются вместе с настройками приложения.';

  @override
  String providerOptionsCount(int count) {
    return 'Индивидуальные настройки · $count';
  }

  @override
  String get providerOptionsReset => 'Вернуть общие значения';

  @override
  String get providerOptionsResetHint =>
      'Индивидуальные значения этой подписки будут удалены. Общие параметры запуска, DNS, пинга и маршрутов снова начнут действовать. Серверы, HWID и User-Agent сохранятся.';

  @override
  String get providerOptionsConflict =>
      'Подписка или её настройки изменились. Проверьте текущие значения и повторите действие.';

  @override
  String get providerOptionsDamaged =>
      'Настройки подписки повреждены. Ваши правила приостановлены. Сбросьте параметры этой подписки, чтобы продолжить.';

  @override
  String get providerOptionsHalf => '30 минут';

  @override
  String get providerOptionsHalfSchedule => 'Автообновление · 30 мин';

  @override
  String get providerOptionsByHours => 'Другой интервал в часах';

  @override
  String get providerOptionsInterval => 'Интервал от 1 до 730 часов';

  @override
  String get providerOptionsIntervalHelp =>
      'Расписание работает, пока приложение запущено и нет активного подключения. Ручной режим отменяет и обновление при запуске.';

  @override
  String get providerOptionsTimeoutDefault =>
      '10 с на соединение и 20 с на ответ';

  @override
  String get providerOptionsTimeout => 'Время ожидания от 5 до 60 секунд';

  @override
  String get providerOptionsHide => 'Скрыть на главном экране';

  @override
  String get providerOptionsHideHint =>
      'Скрывает карточку и встроенный список. Кнопка подключения и выбранный сервер остаются. В разделе «Серверы» доступны все узлы.';

  @override
  String get providerOptionsExpand => 'Не сворачивать сводку';

  @override
  String get providerOptionsExpandHint =>
      'Если на экране есть сводка, она останется развёрнутой.';

  @override
  String get providerOptionsRemote => 'DNS и маршруты';

  @override
  String get providerOptionsRemoteHint =>
      'Серверы DNS и правила из JSON подписки сохраняют приоритет, если он включён. Свои значения действуют со следующего подключения.';

  @override
  String get providerOptionsDnsTitle => 'DNS или DoH по одному адресу в строке';

  @override
  String get providerOptionsDnsHint =>
      'Можно указать до 16 адресов. Оставьте поле пустым, чтобы вернуться к общим настройкам DNS.';

  @override
  String get providerOptionsStartConfirm =>
      'Разрешить подключение при запуске?';

  @override
  String get providerOptionsStartHint =>
      'Если выбран сервер этой подписки, приложение при следующем запуске попытается установить соединение.';

  @override
  String providerOptionsHost(String host) {
    return 'Свой адрес · $host';
  }

  @override
  String get providerOptionsCustomDns => 'Свои адреса DNS';

  @override
  String providerOptionsDnsCount(int count) {
    return 'Адресов DNS · $count';
  }

  @override
  String get providerOptionsCustomTimeout => 'Своё время ожидания';

  @override
  String get providerOptionsResetDone =>
      'Для этой подписки действуют общие настройки.';

  @override
  String get androidChoiceHint =>
      'Случайный и самый быстрый сервер выбираются в активной подписке по успешным замерам за последние 5 минут. Если подходящих нет, останется текущий.';

  @override
  String get androidChoiceHelp =>
      'При запуске можно оставить последний сервер или выбрать случайный либо самый быстрый. Для выбора используются только готовые успешные замеры совместимых серверов этой подписки за последние 5 минут.';

  @override
  String get startChoice => 'Сервер при запуске';

  @override
  String get startLast => 'Последний выбранный';

  @override
  String get startFastest => 'С наименьшим пингом';

  @override
  String get startRandom => 'Случайный';

  @override
  String get startChoiceHint =>
      'Выбор ограничен активной подпиской. Для наименьшего пинга берётся недавний успешный замер. Если его нет, останется выбранный сервер.';

  @override
  String get startRulesHint =>
      'Настройки запуска подписки действуют, если при открытии выбран её сервер.';

  @override
  String get timeoutRequest => 'Тайм-аут запроса подписки';

  @override
  String get timeoutRequestHint =>
      'От 5 до 60 секунд. Пустое поле оставляет стандартное время ожидания.';

  @override
  String get decorTitle => 'Сезоны и праздники';

  @override
  String get decorAuto => 'По календарю';

  @override
  String get decorManual => 'Мой выбор';

  @override
  String get decorOff => 'Выкл.';

  @override
  String decorTeam(String date) {
    return 'Сегодня · $date';
  }

  @override
  String get decorNone => 'Без украшений';

  @override
  String get decorNote =>
      'Оформление меняется по местной дате. В праздники вместо сезона появляются особые детали.';

  @override
  String get decorPinned =>
      'Оформление останется таким до вашего следующего выбора.';

  @override
  String get decorOffNote => 'Сохраняются цвета и эффекты вашей темы.';

  @override
  String get decorLevel => 'Количество деталей';

  @override
  String get decorQuiet => 'Минимум';

  @override
  String get decorNormal => 'Обычно';

  @override
  String get decorRich => 'Ярко';

  @override
  String get decorMoving => 'Движение и мерцание';

  @override
  String get decorPaused =>
      'Сейчас украшения неподвижны. Проверьте анимации, качество эффектов и системную настройку уменьшения движения.';

  @override
  String get decorSeasons => 'Времена года';

  @override
  String get decorHolidays => 'Праздничные дни';

  @override
  String get decorBrowse =>
      'Нажмите на карточку для просмотра. Изменения появятся в приложении после сохранения.';

  @override
  String get decorCustomize => 'Выбрать праздники';

  @override
  String get decorAll => 'Все праздники';

  @override
  String get decorOnlySeasons => 'Только сезоны';

  @override
  String get decorSkipHint =>
      'Снимите отметку, чтобы в этот день оставить сезонное оформление. Если даты совпадут, подойдёт следующий выбранный праздник.';

  @override
  String decorCount(int count, int total) {
    return 'Выбрано праздников · $count из $total';
  }

  @override
  String get decorViewing => 'Предпросмотр';

  @override
  String decorShow(String name) {
    return 'Закрепить · $name';
  }

  @override
  String decorActive(String name) {
    return 'Сейчас · $name';
  }

  @override
  String get decorCustomizing => 'Посмотреть все варианты';

  @override
  String get decorSkipDisabled => 'В календаре отключено';

  @override
  String get decorSaved => 'Оформление сохранено';

  @override
  String get decorSave => 'Применить';

  @override
  String get decorWinter => 'Зима';

  @override
  String get decorWinterDate => 'Декабрь – февраль';

  @override
  String get decorSpring => 'Весна';

  @override
  String get decorSpringDate => 'Март – май';

  @override
  String get decorSummer => 'Лето';

  @override
  String get decorSummerDate => 'Июнь – август';

  @override
  String get decorAutumn => 'Осень';

  @override
  String get decorAutumnDate => 'Сентябрь – ноябрь';

  @override
  String get decorNewYear => 'Новый год';

  @override
  String get decorNewYearDate => '10 декабря – 14 января';

  @override
  String get decorChristmas => 'Рождество';

  @override
  String get decorChristmasDate => '6–7 января';

  @override
  String get decorOldNewYear => 'Старый Новый год';

  @override
  String get decorOldNewYearDate => '13–14 января';

  @override
  String get decorHearts => 'День влюблённых';

  @override
  String get decorHeartsDate => '14 февраля';

  @override
  String get decorDefender => 'День защитника Отечества';

  @override
  String get decorDefenderDate => '23 февраля';

  @override
  String get decorMaslenitsa => 'Масленица';

  @override
  String get decorTulips => 'Международный женский день';

  @override
  String get decorTulipsDate => '8 марта';

  @override
  String get decorSpace => 'День космонавтики';

  @override
  String get decorSpaceDate => '12 апреля';

  @override
  String get decorEaster => 'Пасха';

  @override
  String get decorMayDay => 'Праздник Весны и Труда';

  @override
  String get decorMayDayDate => '1 мая';

  @override
  String get decorVictory => 'День Победы';

  @override
  String get decorVictoryDate => '9 мая';

  @override
  String get decorChildhood => 'День защиты детей';

  @override
  String get decorChildhoodDate => '1 июня';

  @override
  String get decorRussia => 'День России';

  @override
  String get decorRussiaDate => '12 июня';

  @override
  String get decorFamily => 'День семьи, любви и верности';

  @override
  String get decorFamilyDate => '8 июля';

  @override
  String get decorSchool => 'День знаний';

  @override
  String get decorSchoolDate => '1 сентября';

  @override
  String get decorUnity => 'День народного единства';

  @override
  String get decorUnityDate => '4 ноября';

  @override
  String get decorMother => 'День матери';

  @override
  String get winPortsHelp =>
      'Порты доступны программам на этом компьютере по адресу 127.0.0.1. Системный прокси Windows остаётся прежним. После запуска откройте «Доступ к прокси» на главном экране.';

  @override
  String get winPortsAuto =>
      'Введите 0 для автоматического выбора или укажите разные порты от 1024 до 65535.';

  @override
  String get backupResetPhone =>
      'На Android вернётся стандартный значок и отключится обновление подписок при закрытом окне. Существующие команды Tasker потеряют доступ.';

  @override
  String get backupRestorePhone =>
      'После замены данных прежние команды Tasker потеряют доступ. Для новых подписок обновление при закрытом окне потребуется включить заново.';

  @override
  String get backupPhoneIncomplete =>
      'Данные изменены. Проверьте доступ Tasker и значок приложения. Android не подтвердил сброс всех системных параметров.';

  @override
  String routingImportOldGroup(int number, String name, String option) {
    return 'Группа $number · $name · $option';
  }

  @override
  String routingImportOldList(int count) {
    return 'Заменяемые группы · $count';
  }

  @override
  String get routingImportNames =>
      'Домен без префикса, domain: и *. включают поддомены. Префикс full: задаёт точное совпадение.';

  @override
  String routingImportOrder(int count) {
    return 'Порядок правил · $count';
  }

  @override
  String get routingImportEnable =>
      'При применении ваши правила снова включатся.';

  @override
  String get routingImportSaveTitle => 'Сохранить профиль?';

  @override
  String get routingImportNoSelection => 'Выберите файл или вставьте текст.';

  @override
  String get routingExportWarning =>
      'Открывайте ссылку только в нужном приложении. Оно может сразу включить первый профиль.';

  @override
  String get proxyCreateAccess => 'Сгенерировать логин и пароль';

  @override
  String get proxyReveal => 'Показать пароль';

  @override
  String get proxyConceal => 'Скрыть пароль';

  @override
  String get proxyPortConflict =>
      'Для SOCKS5, HTTP и локального DNS нужны разные порты. Измените порт DNS или прокси.';

  @override
  String get dynamicMtu => 'Авто по сети';

  @override
  String get dynamicMtuHint =>
      'Размер пакета определяется при подключении по параметрам сети телефона.';

  @override
  String get proxyAccessWhere => 'Как дать доступ другому устройству';

  @override
  String get proxyAccessSteps =>
      'В режиме с прокси подключитесь и откройте «Доступ к прокси» на главном экране. Можно дать доступ одному устройству в доверенной сети Wi-Fi или через точку доступа телефона.';

  @override
  String get routingImportTitle => 'Импорт маршрутов';

  @override
  String get routingSourceHint =>
      'Можно вставить HTTPS-ссылку на файл .json или .deeplink. Сначала подтвердите адрес сайта.';

  @override
  String routingSourceAsk(String host) {
    return 'Скачать правила с $host?';
  }

  @override
  String get routingSourceNotice =>
      'Прямой запрос без VPN. Сайт увидит ваш IP-адрес. Проверьте, что доверяете источнику. Правила можно будет изучить перед сохранением.';

  @override
  String get routingSourceDownload => 'Скачать';

  @override
  String get routingSourceBlocked =>
      'Прямая загрузка доступна только в открытом приложении при отключённом VPN. Если защита включена, выберите местный файл.';

  @override
  String get routingSourceFailed =>
      'Не удалось получить правила. Проверьте HTTPS-адрес и формат файла. Переходы на другой адрес запрещены.';

  @override
  String get routingSourceWatch => 'Проверять изменения';

  @override
  String get routingSourceHelp =>
      'По умолчанию сайт проверяется только в открытом приложении с выключенным VPN. На экране импорта можно отдельно разрешить фоновые проверки или отвязать сайт. Новые правила применяются с вашего согласия.';

  @override
  String get routingBackground => 'Проверять в фоне';

  @override
  String get routingBackgroundHelp =>
      'Фоновая проверка идёт напрямую при выключенном VPN в сети, которую Android считает безлимитной. Сайт видит ваш IP. Android может отложить проверку. Для замены правил потребуется ваше подтверждение.';

  @override
  String routingBackgroundConsent(String host, String period) {
    return 'Разрешить проверять $host каждые $period, даже когда приложение закрыто?';
  }

  @override
  String get routingBackgroundFailed =>
      'Не удалось включить фоновую проверку. Проверьте источник и повторите попытку.';

  @override
  String routingSourceConsent(String host, String period) {
    return 'Разрешить прямую проверку на $host каждые $period при открытом приложении и отключённом VPN. Если у набора был другой источник, он будет отвязан.';
  }

  @override
  String get routingSourceName =>
      'Для проверки изменений нужен профиль с собственным именем. При совпадении имён выберите существующий набор.';

  @override
  String get routingSourceRemove => 'Отвязать источник';

  @override
  String routingSourceKeep(String name) {
    return 'Автопроверки для «$name» прекратятся. Сохранённые правила останутся на устройстве.';
  }

  @override
  String get routingSourceChanged => 'Есть изменения. Проверьте новые правила.';

  @override
  String get routingSourceSame => 'Изменений нет';

  @override
  String routingSourceChecked(String date) {
    return 'Последняя проверка $date';
  }

  @override
  String get routingSourceAuto =>
      'Источник предлагает автопроверку. Выберите интервал, если хотите её включить.';

  @override
  String get routingImportHint =>
      'Вставьте ссылку Happ, INCY или PVPNASS либо откройте файл JSON. Перед сохранением проверьте все правила.';

  @override
  String get routingImportInput => 'Ссылка или текст JSON';

  @override
  String get routingImportInvalid =>
      'Проверьте ссылку и содержимое JSON. Файл должен быть в кодировке UTF-8.';

  @override
  String get routingImportUnsupported =>
      'Профиль содержит неизвестные правила или неподдерживаемый порядок. Импорт отменён целиком.';

  @override
  String get routingImportLarge =>
      'Здесь можно открыть JSON до 1 МБ или ссылку до 2 МБ. Уместится до 24 групп по 256 адресов.';

  @override
  String get routingImportEmpty => 'В профиле нет правил для сайтов или IP.';

  @override
  String get routingImportGeoError =>
      'В локальных геобазах нет одной из категорий профиля. Импорт отменён.';

  @override
  String get routingImportGeo =>
      'Категории GeoSite и GeoIP проверены по встроенным базам. Другие базы не загружаются.';

  @override
  String routingImportIgnored(String fields) {
    return 'Пропускаем поля стороннего профиля · $fields';
  }

  @override
  String get routingImportOnAdd =>
      'Автор ссылки предлагает включить правила сразу. Решение за вами.';

  @override
  String get routingImportDefault => 'Импортированные маршруты';

  @override
  String get routingImportPrevious => 'До импорта';

  @override
  String get routingImportReview => 'Проверка правил';

  @override
  String routingImportReviewName(String name) {
    return 'Новый профиль «$name»';
  }

  @override
  String routingImportGroup(int number, String label, int count) {
    return '$number. $label · Адресов $count';
  }

  @override
  String routingImportPolicy(String destination, String strategy) {
    return 'Остальные адреса · $destination\nОпределение IP · $strategy';
  }

  @override
  String get routingImportBypass =>
      'Внимание! Все адреса без совпадений пойдут в обход VPN. Сайты смогут увидеть ваш настоящий IP.';

  @override
  String routingImportPreserve(String previous) {
    return 'Прежние группы будут сохранены в профиле «$previous».';
  }

  @override
  String routingImportChanges(int oldCount) {
    return 'При применении заменятся все текущие группы ($oldCount) и включатся ваши правила. Изменения вступят в силу при следующем подключении.';
  }

  @override
  String get routingImportPriority =>
      'DNS, исключения и фильтры сохранятся. Правила из JSON подписки по-прежнему имеют приоритет.';

  @override
  String get routingImportManual =>
      'DNS, исключения и фильтры сохранятся. Правила из JSON подписки останутся выключенными.';

  @override
  String routingImportFilters(String option, String preset) {
    return 'Фильтр рекламы до групп · $option\nПосле групп · $preset';
  }

  @override
  String get routingImportNoPreset => 'Без дополнительных исключений';

  @override
  String get routingImportCurrent => 'Сейчас';

  @override
  String get routingImportNext => 'После применения';

  @override
  String routingImportReplace(String name) {
    return 'Применить профиль «$name»?';
  }

  @override
  String get routingImportStore => 'Только сохранить';

  @override
  String routingImportStoreDetail(String name) {
    return 'Профиль «$name» появится в списке. Текущие маршруты останутся прежними.';
  }

  @override
  String get routingImportApply => 'Сохранить и применить';

  @override
  String get routingImportAnother => 'Выбрать другой профиль';

  @override
  String get routingImportProfiles => 'Обмен с Happ и INCY';

  @override
  String get routingExportTitle => 'Экспорт маршрутов';

  @override
  String get routingExportWhat =>
      'Файл или ссылка откроют доступ к адресам сайтов, IP, порядку правил, способу определения IP и маршруту по умолчанию. Ссылки не зашифрованы.';

  @override
  String get routingExportWithout =>
      'Названия групп, сведения о серверах, DNS, правила подписки, фильтры и исключения останутся в приложении.';

  @override
  String get routingExportNotSupported =>
      'Формат Happ и INCY не сохраняет отдельные серверы, выключенные группы или чередующиеся действия. Для такого набора используйте файл PVPNASS.';

  @override
  String routingExportLink(String app) {
    return 'Скопировать ссылку для $app';
  }

  @override
  String get routingExportFile => 'Сохранить файл JSON';

  @override
  String get routingExportLinkLimit =>
      'Для большого профиля доступен только файл JSON.';

  @override
  String get routingExportFormat => 'Формат для Happ и INCY';

  @override
  String get routingImportMissingPolicy =>
      'В старом наборе нет маршрута по умолчанию. Для остальных адресов будет выбран основной сервер VPN.';

  @override
  String get routingEnableLocal => 'Включить мои правила';

  @override
  String get routingDefaultDirect => 'Остальные адреса напрямую';

  @override
  String get routingDefaultHint =>
      'Если совпадений нет, соединения обойдут VPN. Адреса для прокси задайте в селекторах. Приоритет JSON подписки сохраняется.';

  @override
  String get routingConfirmDirect =>
      'Разрешить обход VPN для остальных адресов?';

  @override
  String get routingPaused =>
      'Селекторы и выбор прямого выхода приостановлены. Сохранённые профили остаются на устройстве.';

  @override
  String get commandsTitle => 'Схемы URL и команды';

  @override
  String get commandsHint =>
      'Нажмите на ссылку, чтобы скопировать. Для изменения подключения или настроек потребуется подтверждение. Команда статуса только показывает состояние.';

  @override
  String get commandsStart => 'Запустить выбранное подключение';

  @override
  String get commandsStop => 'Остановить подключение';

  @override
  String get commandsToggle => 'Переключить подключение';

  @override
  String get commandsImport => 'Добавить подписку';

  @override
  String get commandsImportCode => 'Импортировать конфигурацию Base64';

  @override
  String get commandsRoute => 'Импортировать правила маршрутизации';

  @override
  String get commandsPause => 'Приостановить мои правила';

  @override
  String get commandsConfirm => 'Команда из внешнего приложения';

  @override
  String get commandsNeedServer => 'Сначала выберите сервер в приложении.';

  @override
  String get commandsInUse =>
      'Состояние уже изменилось. Проверьте подключение на главной.';

  @override
  String get commandsExample =>
      'Вместо URL_ENCODED укажите закодированную ссылку, вместо BASE64 — содержимое профиля в Base64.';

  @override
  String get commandsCopied => 'Команда скопирована';

  @override
  String get commandsOffNote =>
      'Профили останутся на устройстве. Персональные правила перестанут действовать со следующего подключения. Правила из JSON подписки сохранят приоритет.';

  @override
  String get backupTitle => 'Резервная копия';

  @override
  String get backupHint =>
      'Перенесите подписки, серверы, правила и оформление на другое устройство. Файл откроется только с паролем.';

  @override
  String get backupExport => 'Создать копию';

  @override
  String get backupRestore => 'Восстановить';

  @override
  String get backupImport => 'Из резервной копии';

  @override
  String get backupShort => 'Из копии';

  @override
  String get profileFileAction => 'Серверы без ссылки на подписку';

  @override
  String get profileFileHint =>
      'Сохранить файл с паролем для другого устройства Android.';

  @override
  String profileFileSummary(int count, int profiles) {
    return 'Серверов для переноса · $count. Из них полных профилей Xray · $profiles.';
  }

  @override
  String get profileFileWarning =>
      'В файл войдут ключи доступа к серверам и правила маршрутизации. Ими сможет воспользоваться любой, у кого есть файл и пароль. Храните пароль отдельно. На другом устройстве выберите «Импорт серверов» → «Открыть файл».';

  @override
  String get profileFileLocal =>
      'Серверы добавятся без автообновления. Подписки и настройки останутся прежними.';

  @override
  String get profileFilePassword => 'Пароль файла';

  @override
  String get profileFileOpen => 'Открыть файл серверов';

  @override
  String get profileFilePreview => 'Проверить серверы';

  @override
  String get profileFileBlocked =>
      'Не удалось безопасно сохранить файл. Проверьте, нет ли в профилях вложенных ссылок, данных доступа к подписке или неподдерживаемых параметров.';

  @override
  String get profileFileLarge =>
      'В файл помещается до 4096 серверов. Размер файла должен быть меньше 5 МиБ.';

  @override
  String get profileFileInvalid =>
      'Не удалось прочитать набор серверов. Выберите файл серверов, сохранённый в PVPNASS.';

  @override
  String get configZipInvalid =>
      'Не удалось открыть ZIP. Выберите до 64 файлов настроек без папок и паролей. Упакуйте ссылки HTTPS отдельно от серверов. Пределы размера — 5 МиБ для архива и 10 МиБ для содержимого.';

  @override
  String get backupPassword => 'Пароль копии';

  @override
  String get backupConfirm => 'Повторите пароль';

  @override
  String get backupRequired =>
      'От 12 до 256 символов. Сохраните пароль отдельно. Восстановить его нельзя.';

  @override
  String get backupMismatch => 'Пароли различаются. Повторите пароль.';

  @override
  String get backupBadPassword =>
      'Введите от 12 до 256 символов. Пробелы по краям не входят в минимум.';

  @override
  String get backupSave => 'Зашифровать и сохранить';

  @override
  String get backupOpen => 'Открыть копию';

  @override
  String get backupOpenHint =>
      'Выбирайте только свою копию PVPNASS. После ввода пароля можно проверить состав и отменить замену.';

  @override
  String backupAt(String date, String clock, String bytes) {
    return '$date в $clock · $bytes байт';
  }

  @override
  String backupCounts(int subs, int servers, int profiles) {
    return 'Подписки $subs · Серверы $servers · Профили JSON $profiles';
  }

  @override
  String backupItems(int stars, int folders, int routes) {
    return 'Избранное $stars · Папки $folders · Правила и наборы $routes';
  }

  @override
  String backupMore(int settings, int pictures) {
    return 'Настройки $settings · Изображения $pictures';
  }

  @override
  String get backupPrivate =>
      'В копию войдут ссылки подписок и ключи серверов. Файл и пароль храните раздельно.';

  @override
  String get backupLocal =>
      'Проверьте восстановленные маршруты перед подключением. В профилях может быть прямой выход. На устройстве останутся его HWID, автозапуск, параметры локального прокси и разрешения Android. Резервные адреса подписок и личные адреса пинга и DNS для отдельных подписок не переносятся.';

  @override
  String backupWillReplace(int subs, int servers) {
    return 'Сейчас на устройстве подписок $subs, серверов $servers. Копия заменит их вместе с папками, правилами, DNS и оформлением. Отменить замену нельзя. Если для подписок уже наступил срок обновления, открытое приложение может сразу запросить их у провайдеров с учётом настроек HWID.';
  }

  @override
  String get backupReplace => 'Заменить данные';

  @override
  String get backupPreparing => 'Подготовка копии…';

  @override
  String get backupChecking => 'Проверка копии…';

  @override
  String get backupWriting => 'Сохранение данных…';

  @override
  String get backupComplete =>
      'Данные восстановлены. Проверьте правила и приложения перед подключением.';

  @override
  String get backupCleanup =>
      'Данные изменены. Часть старых секретов не удалось удалить из хранилища устройства.';

  @override
  String get backupRestart =>
      'Данные изменены. Перезапустите приложение, чтобы обновить оформление.';

  @override
  String get backupInvalid =>
      'Не удалось проверить состав копии. Проверьте файл, привязки правил и настройки.';

  @override
  String get backupUnsupported =>
      'Эта версия копии не поддерживается. Проверьте обновления PVPNASS.';

  @override
  String get backupLarge => 'Размер копии не должен превышать 32 МиБ.';

  @override
  String get backupLocked =>
      'Неверный пароль или файл повреждён. Проверьте пароль и копию.';

  @override
  String get backupEmpty => 'Сначала добавьте подписку или сервер.';

  @override
  String get backupMissing =>
      'Не удалось прочитать ссылку подписки. Неполная копия не сохранена.';

  @override
  String get backupChanged =>
      'Данные изменились во время проверки. Откройте предпросмотр заново.';

  @override
  String get backupActive => 'Отключите VPN и прокси, затем повторите попытку.';

  @override
  String get backupStorage =>
      'Не удалось прочитать или сохранить данные. Проверьте доступ и свободное место.';

  @override
  String get backupReset => 'Сбросить настройки';

  @override
  String get backupResetHint =>
      'Вернуть стандартное оформление, параметры подключения и проверки задержки.';

  @override
  String backupResetCount(int count) {
    return 'Будут сброшены параметры приложения ($count), включая личные настройки подписок. Удалятся резервные адреса подписок, результаты замеров и ручные пароли прокси.';
  }

  @override
  String get backupResetKeep =>
      'Сохранятся язык, подписки, профили, серверы, метки, избранное, папки, правила, сохранённые темы и HWID. Автозапуск системы, разрешения, уведомления и настройки журнала останутся прежними.';

  @override
  String get backupResetDone => 'Стандартные настройки восстановлены.';

  @override
  String get backupDefaults => 'Уже действуют стандартные настройки.';

  @override
  String get styleAmoled => 'Чёрный фон AMOLED';

  @override
  String get styleAmoledNote =>
      'В тёмном режиме скрывает фоновый рисунок. Сцена и эффекты сохраняются в теме.';

  @override
  String get styleDynamic => 'Цвета обоев Android';

  @override
  String get styleHoliday => 'Праздничные огни';

  @override
  String get stylePower => 'Кнопка подключения';

  @override
  String get stylePowerClassic => 'Обычная';

  @override
  String get stylePowerSmall => 'Компактная';

  @override
  String get styleOnePage => 'Серверы на главной';

  @override
  String get stylePin => 'Закрепить подключение и подписку';

  @override
  String get stylePinHint =>
      'Прокручивается только список серверов. На коротком экране у блока подключения есть собственная прокрутка.';

  @override
  String get styleIcon => 'Значок приложения';

  @override
  String get styleIconNote =>
      'Обновление ярлыка может занять несколько секунд. На некоторых устройствах его потребуется заново добавить на главный экран.';

  @override
  String get styleIconBase => 'Классика';

  @override
  String get styleIconAurora => 'Аметист';

  @override
  String get styleIconMint => 'Мята';

  @override
  String get providerDisabledAlerts =>
      'Результат виден в приложении. Чтобы получать уведомления, разрешите их в настройках Android.';

  @override
  String get providerOnStart => 'Обновлять при запуске';

  @override
  String get expiryReminderSetting => 'Напоминать об окончании подписок';

  @override
  String get expiryReminderHint =>
      'Приблизительно за три дня до сохранённой даты Android покажет напоминание без имени провайдера и адреса. Интернет не нужен, время доставки зависит от настроек телефона.';

  @override
  String get providerNotice => 'Уведомлять об обновлении подписок';

  @override
  String get providerTestStart => 'Пинг при запуске';

  @override
  String get providerTestRefresh => 'Пинг после обновления';

  @override
  String get providerTestHelp =>
      'Проверки отправляют запросы и расходуют трафик. Они запускаются только на телефоне при открытом приложении и выключенном VPN. Остановить можно кнопкой замера.';

  @override
  String providerRefreshDone(int count) {
    return 'Подписок обновлено · $count';
  }

  @override
  String get providerNewDefaults => 'Для новых подписок';

  @override
  String get providerNewHelp =>
      'У сохранённых подписок остаются свои значения. Их можно изменить в параметрах каждой подписки.';

  @override
  String get providerAllowCopies => 'Разрешать копии одной подписки';

  @override
  String get providerCopiesHelp =>
      'Если выключено, повторный импорт обновляет существующую подписку. Копии обновляются независимо.';

  @override
  String get providerSort => 'Порядок серверов по умолчанию';

  @override
  String get providerPerRow => 'Свои настройки подписок';

  @override
  String get providerReminder => 'Обновления подписок';

  @override
  String get combinedMode => 'VPN и прокси';

  @override
  String get combinedHint =>
      'VPN защищает выбранные приложения. Локальные порты принимают подключения с паролем на этом устройстве. Доступ извне включается отдельно.';

  @override
  String get httpEnabled => 'Отдельный порт HTTP';

  @override
  String get manualAccess => 'Свой логин и пароль';

  @override
  String get manualHint =>
      'Логин от 3 до 48 знаков. Используйте латинские буквы, цифры, точку, дефис или подчёркивание. Пароль от 12 до 96 печатных знаков ASCII без пробелов.';

  @override
  String get autoAccess => 'Новые данные для каждого запуска';

  @override
  String get proxyUsername => 'Логин прокси';

  @override
  String get proxyPasscode => 'Пароль прокси';

  @override
  String get proxyChangeAuth => 'Заменить логин и пароль';

  @override
  String get dnsFromProfile => 'Использовать DNS из JSON';

  @override
  String get dnsFromProfileHint =>
      'Действует вместе с правилами подписки. Если отключить, сохранится маршрутизация провайдера, а DNS возьмётся из этого раздела.';

  @override
  String get dnsEndpoint => 'Разрешать адрес сервера через Xray';

  @override
  String get dnsEndpointHint =>
      'В режиме VPN и TUN это происходит автоматически. Для имени сервера используется прямой DNS, чтобы избежать замкнутого маршрута.';

  @override
  String get dnsLoopback => 'Локальный DNS на телефоне';

  @override
  String get dnsLoopbackHint =>
      'При подключённом VPN программы на этом устройстве смогут отправлять DNS-запросы по TCP и UDP на 127.0.0.1. Укажите свободный порт от 1024 до 65535.';

  @override
  String get dnsListenPort => 'Локальный порт DNS';

  @override
  String get coreIdle => 'Тайм-аут простоя соединений, с';

  @override
  String get coreIdleHint =>
      'От 30 до 3600 секунд без обмена данными. Пустое поле оставляет стандартное время Xray. Применяется при следующем подключении.';

  @override
  String get tunnelMemory => 'Память ядра на главной';

  @override
  String tunnelMemoryValue(int value) {
    return 'Ядро · $value МиБ';
  }

  @override
  String get pingDisplay => 'Вид результата';

  @override
  String get pingDigits => 'Время';

  @override
  String get pingBars => 'Шкала';

  @override
  String get pingCombined => 'Шкала и время';

  @override
  String get pingDot => 'Точка';

  @override
  String get pingAddress => 'Свой адрес проверки';

  @override
  String get pingAddressHint =>
      'Укажите небольшой HTTPS-ресурс без параметров и личных данных. Принимается ответ 2xx до 64 КиБ без перенаправлений.';

  @override
  String get pingExact => 'Свой тайм-аут в секундах (1–20)';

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
  String importAccepted(int accepted, int rejected) {
    return 'Сохранено серверов — $accepted. Пропущено записей — $rejected.';
  }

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
  String get tipWallpaper =>
      'Приложение возьмёт основной цвет из обоев телефона. При смене обоев оттенок может измениться.';

  @override
  String get tipHaptic =>
      'Телефон слегка вибрирует при нажатии важных кнопок. Отключите отклик, если он отвлекает.';

  @override
  String get tipFolders =>
      'Выберите папки над списком серверов и расставьте их в удобном порядке. Сами серверы останутся на месте.';

  @override
  String get tipFilter =>
      'Скрывайте неподходящие серверы в списке по выбранным условиям. Активное соединение сохранится.';

  @override
  String get tipSwipeFolders =>
      'Переходите между папками жестом влево или вправо по списку серверов.';

  @override
  String get tipPowerSize =>
      'Компактная кнопка освободит больше места для сведений о подключении и списка серверов.';

  @override
  String get tipExpanded =>
      'Сводка подписки останется открытой, чтобы сразу видеть лимит и срок действия, если их передал провайдер.';

  @override
  String get tipInline =>
      'Нажатие на подписку сворачивает список, а на флаг или название выбирает сервер. Для замера нажмите на молнию или время отклика справа.';

  @override
  String get tipGlass =>
      'Чем выше качество, тем сильнее нагрузка на графику. Если прокрутка замедляется, снизьте качество или выберите автоматическую настройку.';

  @override
  String get tipMotion =>
      'Панели и экраны будут плавно сменять друг друга. Выключите анимации, если движение мешает.';

  @override
  String get tipAndroidMode =>
      'VPN направляет трафик выбранных программ через туннель. В режиме «Только прокси» соединение используют лишь программы, в которых вы настроили прокси.';

  @override
  String get tipWindowsMode =>
      'Системный прокси работает с программами, которые учитывают его настройки. Для перехвата трафика других программ выберите TUN, для ручной настройки программ используйте порты.';

  @override
  String get tipSocks =>
      'Включает локальный прокси SOCKS5 для программ на этом устройстве. Укажите его адрес, порт и пароль в нужной программе.';

  @override
  String get tipHttp =>
      'Отдельный порт HTTP пригодится для программы, которая поддерживает только этот вид прокси. Для него можно задать свой пароль.';

  @override
  String get tipSocksPort =>
      'Программа должна подключаться к этому порту SOCKS5. Выберите свободный номер, отличный от порта HTTP.';

  @override
  String get tipHttpPort =>
      'Укажите этот порт в программе с поддержкой HTTP-прокси. Выберите свободный номер, отличный от порта SOCKS5.';

  @override
  String get tipAutoConnect =>
      'При открытии приложение попробует подключиться к выбранному серверу. Проверьте выбор сервера перед включением.';

  @override
  String get tipStartChoice =>
      'При запуске можно оставить последний сервер, выбрать случайный или самый быстрый в подписке. Без свежего замера для быстрого выбора останется текущий сервер.';

  @override
  String get tipConfirmSwitch =>
      'Приложение спросит разрешение перед сменой активного сервера. Пока соединение меняется, трафик может идти напрямую.';

  @override
  String get tipRestoreSwitch =>
      'Если новый сервер не запустится, приложение попробует снова подключиться к предыдущему. Возврат тоже может не сработать.';

  @override
  String get tipMtu =>
      'Это наибольший размер пакета в туннеле. Если часть сайтов не загружается, попробуйте автоматический выбор или меньшее значение.';

  @override
  String get tipMetered =>
      'Android сообщит программам, что трафик ограничен. Некоторые программы станут реже обновляться в фоне.';

  @override
  String get tipStartup =>
      'Приложение откроется после входа в Windows. Чтобы оно также подключалось к серверу, включите автоподключение.';

  @override
  String get tipTray =>
      'Оставляет соединение активным и убирает окно в область уведомлений. Чтобы вернуться, нажмите значок приложения.';

  @override
  String get tipRegisterLinks =>
      'Разрешает Windows открывать ссылки PVPNASS в этом приложении. Проверяйте источник ссылки перед импортом.';

  @override
  String get tipHelper =>
      'Служба нужна для работы TUN в Windows. При установке система попросит разрешение администратора.';

  @override
  String get tipPingMethod =>
      'GET и HEAD проверяют ответ сайта через сервер. TCP и ICMP проверяют доступность самого сервера и не гарантируют работу сайтов.';

  @override
  String get tipAndroidPingMethod =>
      'GET и HEAD проверяют сайт через сервер, а TCP и ICMP — сам сервер. Оценка по HTTP (≈) показывает время GET, делённое на 3,3.';

  @override
  String get tipPingService =>
      'Выберите сайт, по ответу которого приложение сравнит серверы. Если сайт недоступен, замер может не получиться даже на рабочем сервере.';

  @override
  String get tipPingMode =>
      'Выберите, когда открывать новое соединение для замера. Повторное использование соединения помогает оценить задержку без времени на запуск.';

  @override
  String get tipPingSamples =>
      'Несколько измерений помогают сгладить случайные скачки задержки. Чем больше запросов, тем дольше проверка и выше расход трафика.';

  @override
  String get tipPingTimeout =>
      'Это время ожидания всей серии запросов к одному серверу. Слишком короткий срок может скрыть медленные серверы.';

  @override
  String get tipPingDisplay =>
      'Выберите, как отмечать задержку и доступность в списке. Способ измерения останется прежним.';

  @override
  String get tipPingTime =>
      'Рядом с результатом будет видно, когда прошла проверка. Так проще заметить устаревшие измерения.';

  @override
  String get tipActiveCheck =>
      'Добавляет на главный экран проверку одного сайта через действующее соединение. Запрос отправляется при нажатии и расходует трафик.';

  @override
  String get tipProfileRules =>
      'Правила из JSON профиля определяют, какие сайты открываются через VPN, какие напрямую, а какие блокируются. Включите их, если провайдер настроил маршруты для вас.';

  @override
  String get tipLocalRules =>
      'Применяет ваши правила к подходящему трафику. Можно временно отключить их без удаления.';

  @override
  String get tipDefaultDirect =>
      'Соединения без совпадений пойдут в обход VPN, если действуют ваши правила. Укажите нужные сайты в правилах для прокси до включения.';

  @override
  String get tipSelectors =>
      'Выберите, какие сайты открывать через прокси, какие напрямую, а какие блокировать. Ошибка в правиле может отправить трафик в обход VPN.';

  @override
  String get tipBlockAds =>
      'Блокирует известные рекламные домены по списку GeoSite. Некоторые сайты могут перестать работать правильно.';

  @override
  String get tipBlockUdp =>
      'Блокирует пакеты UDP, кроме DNS на порту 53, даже при использовании правил подписки. Звонки, видео и игры могут перестать работать.';

  @override
  String get tipRouteOnly =>
      'Xray использует распознанное имя сайта для выбора маршрута, сохраняя исходный IP. Если выключить, адрес назначения может измениться.';

  @override
  String get tipResolveRoutes =>
      'Выберите, когда искать IP сайта для проверки правил. Дополнительные запросы DNS могут замедлить открытие сайта.';

  @override
  String get tipDefaultRoutes =>
      'Выберите, какие адреса смогут идти напрямую при использовании правил приложения. Напрямую означает, что эти соединения обойдут VPN.';

  @override
  String get tipLan =>
      'Укажите, как открывать адреса домашней или рабочей сети. Прямой доступ обходит прокси и может понадобиться для принтера или роутера.';

  @override
  String get tipDirectProcesses =>
      'Перечислите имена программ Windows по одному в строке. Их соединения будут обходить VPN.';

  @override
  String get tipServerIp =>
      'При поиске IP сервера по имени Xray сначала попробует выбранный тип адреса. Сохраните автоматический выбор, если не знаете, какой тип доступен в сети.';

  @override
  String get tipResolveServer =>
      'Xray сам найдёт IP сервера через прямой DNS. Это полезно, если другие программы на устройстве не могут определить адрес.';

  @override
  String get tipDnsPort =>
      'На этот локальный порт программы отправят запросы DNS. Укажите свободный номер, отличный от портов прокси.';

  @override
  String get tipDnsQuery =>
      'Задаёт, какие адреса сайтов запрашивать у DNS. Выбор одного типа может сделать часть сайтов недоступной.';

  @override
  String get tipDnsPresets =>
      'Выбранный вариант заменит список DNS для VPN. Обычный UDP не шифрует запросы.';

  @override
  String get tipDirectDns =>
      'Этот сервер DNS обрабатывает запросы напрямую, в том числе для поиска адреса VPN. Выбирайте доверенную службу.';

  @override
  String get tipRemoteDns =>
      'Укажите по одному серверу DNS для туннеля в строке. Если эти серверы недоступны, сайты по имени могут не открыться.';

  @override
  String get tipWidget =>
      'Виджет открывает выбранный экран без подключения. Кнопка справа останавливает VPN или прокси на разблокированном телефоне, а постоянным VPN управляет Android.';

  @override
  String get tipNotificationServer =>
      'Имя сервера будет видно в уведомлении. Выключите, если не хотите показывать его на экране блокировки.';

  @override
  String get tipNotificationSpeed =>
      'Показывает в уведомлении текущую скорость приёма и передачи данных. Так можно проверить активность, не открывая приложение.';

  @override
  String get tipSpeedIcon =>
      'Суммарная скорость появится на значке в строке состояния. На маленьком экране цифры могут быть плохо видны.';

  @override
  String get tipNotificationDelay =>
      'Показывает в уведомлении последний измеренный пинг. Включение не запускает новые замеры.';

  @override
  String get tipNotificationSwitch =>
      'Добавляет в уведомление действие для смены сервера. При смене соединение может ненадолго прерваться.';

  @override
  String get tipBoot =>
      'После перезагрузки телефона приложение попробует восстановить VPN. Для этого Android должен разрешать работу в фоне.';

  @override
  String get tipInterval =>
      'Приложение само проверит, изменился ли список серверов, и обновит его. Более частые проверки расходуют больше трафика.';

  @override
  String get tipTimeout =>
      'Столько секунд приложение ждёт ответ при загрузке подписки. Если сеть медленная, попробуйте увеличить время.';

  @override
  String get tipRefreshStart =>
      'Приложение проверит список серверов при запуске. Это расходует трафик даже без подключения к VPN.';

  @override
  String get tipSubscriptionNotices =>
      'Показывает результат фонового обновления подписок. Так вы узнаете об изменениях или сбое загрузки.';

  @override
  String get tipTestStart =>
      'При запуске приложение проверит задержку серверов, если VPN выключен. Проверка расходует трафик.';

  @override
  String get tipTestRefresh =>
      'После обновления серверов приложение проверит их задержку при выключенном VPN. Проверка расходует трафик.';

  @override
  String get tipSort =>
      'Выберите порядок по имени, задержке или списку провайдера. Смена порядка сохранит выбранный сервер.';

  @override
  String get tipHwid =>
      'При получении подписки провайдер увидит идентификатор устройства. Без него некоторые провайдеры отклоняют запрос.';

  @override
  String get tipAgent =>
      'Это имя программы в запросах подписки. Меняйте его по инструкции провайдера, чтобы получить подходящий формат списка.';

  @override
  String get tipIdle =>
      'Через указанное число секунд без передачи данных Xray закроет неактивное соединение. Слишком малое значение может прерывать работу программ.';

  @override
  String get tipMemory =>
      'Показывает в приложении, сколько памяти занимает работающее ядро. Здесь можно заметить рост потребления во время соединения.';

  @override
  String get tipPort =>
      'Windows будет использовать этот порт локального прокси. Укажите ноль, чтобы приложение выбрало свободный порт само.';

  @override
  String get tipFragment =>
      'Xray разделит начало защищённого соединения на части для поддерживаемых серверов. Если подключение ухудшилось, выключите опцию и переподключитесь.';

  @override
  String get tipFragmentBytes =>
      'Размер части можно указать числом или диапазоном. Очень мелкие части могут замедлить подключение.';

  @override
  String get tipFragmentDelay =>
      'Укажите паузу в миллисекундах между частями. Большая пауза увеличивает время подключения.';

  @override
  String get tipMux =>
      'Объединяет несколько потоков в одном соединении с поддерживаемым сервером. Если загрузки замедлятся, выключите и переподключитесь.';

  @override
  String get tipMuxTcp =>
      'Ограничивает число потоков TCP в одном соединении. При большой нагрузке потоки могут мешать друг другу.';

  @override
  String get tipMuxUdp =>
      'Потоки UDP можно объединить с TCP, вести отдельно или оставить без объединения. Если звонки прерываются, попробуйте отключить объединение UDP.';

  @override
  String get tipMuxUdpLimit =>
      'Ограничивает число потоков UDP в одном соединении. Чем их больше, тем сильнее на них повлияет обрыв соединения.';

  @override
  String get tipMuxQuic =>
      'Выберите, как передавать UDP на порту 443, которым часто пользуются браузеры. Блокировка может замедлить или нарушить загрузку сайтов.';

  @override
  String get tipLog =>
      'Подробный журнал помогает разобраться в сбоях, но может содержать адреса. После проверки верните обычный уровень.';

  @override
  String get settingsNetworkGroup => 'Сеть и проверка связи';

  @override
  String get tipAdvancedNetwork =>
      'Откройте настройки задержки, маршрутов и DNS. Изменения сетевых правил применятся при следующем подключении.';

  @override
  String get tipOkHttp =>
      'При ошибке прямой загрузки попробуйте HTTP/1.1. При включённом VPN запросы идут через активный профиль.';

  @override
  String get tipAndroidApps =>
      'Выберите, какие приложения используют VPN. Приложения вне списка защиты могут отправлять данные напрямую.';

  @override
  String get tipAndroidAppsMode =>
      'Можно пропускать через VPN все приложения, только отмеченные или все кроме отмеченных. Проверьте режим перед сохранением.';

  @override
  String get tipAndroidSystem =>
      'В списке появятся системные приложения Android. Меняйте их маршрут осторожно, чтобы службы телефона не перестали работать.';

  @override
  String get tipNativeLimits =>
      'Ограничьте память ядра и число открытых соединений, если телефон перегружен. Слишком низкие значения могут замедлить связь.';

  @override
  String get tipMemoryLimit =>
      'Ядро будет стараться уложиться в этот объём памяти. Лимит можно превысить, а слишком низкое значение замедлит работу.';

  @override
  String get tipFlowLimit =>
      'При достижении лимита новые соединения этого типа будут отклонены. Введите ноль, чтобы снять ограничение.';

  @override
  String get tipScreenStop =>
      'Когда экран блокируется, VPN отключится и трафик сможет идти напрямую. После разблокировки подключитесь снова вручную.';

  @override
  String get tipTile =>
      'Плитка в шторке позволяет управлять VPN без открытия приложения. Если Android не добавляет её автоматически, перетащите плитку в меню изменения быстрых настроек.';

  @override
  String get tipTileDetails =>
      'Имя сервера и состояние соединения будут видны в шторке. Выключите эту настройку, чтобы скрыть их.';

  @override
  String get tipPinWidget =>
      'Виджет даёт быстрый доступ к VPN с главного экрана. Если телефон не предложит установить его, добавьте его через меню виджетов.';

  @override
  String get tipAutomation =>
      'Tasker сможет включать и выключать VPN без подтверждения. Ссылки команд содержат секретный ключ, храните их в тайне.';

  @override
  String get tipSeparateAuth =>
      'Для SOCKS5 и HTTP можно задать разные данные доступа. Для остальных портов приложение создаёт пароль автоматически.';

  @override
  String get tipManualAuth =>
      'Задайте собственные логин и пароль для прокси. Не используйте пароль от другой учётной записи.';

  @override
  String get tipProxyUser =>
      'Введите это имя в программе, которая подключится к прокси. Оно должно совпадать с сохранённым здесь.';

  @override
  String get tipProxyPassword =>
      'Этот пароль потребуется программам для доступа к прокси. Используйте генератор, если нужен новый пароль.';

  @override
  String get tipSchedule =>
      'Здесь видно, когда обновятся подписки и какие попытки отложены. Можно сразу обновить выбранные подписки.';

  @override
  String get tipRefreshBackground =>
      'Android сможет проверять подписки, пока приложение закрыто. Ограничения питания могут отложить проверку.';

  @override
  String get tipDensity =>
      'Измените высоту строк, чтобы видеть больше серверов или сделать нажатие удобнее.';

  @override
  String get tipSeason =>
      'Приложение может менять оформление по календарю или показывать выбранную сцену постоянно. Выключите оформление, чтобы оставить только основную тему.';

  @override
  String get tipSeasonLevel =>
      'Выберите, сколько деталей появится в сцене. Если прокрутка замедлится, уменьшите их количество.';

  @override
  String get tipSeasonMotion =>
      'Включает движение деталей сцены. Для неподвижного фона выключите эффект или используйте уменьшение движения в системе.';

  @override
  String get tipRecord =>
      'Выберите, какие события приложение сохранит в журнале. Подробные записи могут содержать адреса, проверьте их перед отправкой.';

  @override
  String get tipRetention =>
      'Выберите, как долго хранить историю событий. При сокращении срока старые записи удалятся после подтверждения.';

  @override
  String get tipFallback =>
      'При временной ошибке приложение сможет запросить подписку по другому адресу. Задайте его только по инструкции провайдера.';

  @override
  String get tipOrder =>
      'Измените место подписки в списке. Текущий сервер и подключение сохранятся.';

  @override
  String get tipHiddenHome =>
      'Скрывает сводку и встроенный список этой подписки. Её серверы остаются доступны через общий список.';

  @override
  String get tipSelectorEnabled =>
      'Включайте или приостанавливайте эту группу, сохраняя адреса и выбранное действие. При совпадении важен порядок групп.';

  @override
  String get tipSelectorName =>
      'Дайте группе понятное название, чтобы найти её среди других правил. Название применяется только для отображения.';

  @override
  String get tipSelectorAction =>
      'Задайте действие для адресов этой группы. Прямой доступ отправляет трафик в обход VPN.';

  @override
  String get tipSelectorTarget =>
      'Для этих адресов будет использоваться выбранный сервер. Если он исчезнет из подписки, проверьте правило перед подключением.';

  @override
  String get tipSelectorSites =>
      'Укажите сайты, IP или категории по одному в строке. Перед подключением проверьте совпадение на примере адреса.';

  @override
  String get tipSelectorProfile =>
      'Выберите набор правил для этой подписки. Если приоритет JSON включён, сначала действуют правила профиля.';

  @override
  String get tipProxyPeer =>
      'Укажите IPv4 доверенного устройства в этой сети, чтобы разрешить ему доступ на 15 минут. Используйте защищённую сеть, поскольку пароль прокси передаётся без шифрования.';

  @override
  String get tipGateway =>
      'Найдите шлюз в сведениях о Wi-Fi на втором устройстве. Ошибка в адресе помешает использовать точку доступа.';

  @override
  String get tipRouteUpdate =>
      'Сохраните копию, если хотите сначала проверить новые правила. При замене изменения затронут подписки, использующие этот набор.';

  @override
  String get tipPreferences =>
      'Сохраните настройки интерфейса и замеров или перенесите их на другое устройство. В этот файл не входят подписки и адреса серверов.';

  @override
  String get tipLockedProfile =>
      'Для изменения или удаления этого профиля сначала отключитесь от сервера.';

  @override
  String get tipBusyPing =>
      'Проверка станет доступна, когда завершится текущий замер или обновление.';

  @override
  String optionHelpTitle(String title) {
    return 'Справка о «$title»';
  }

  @override
  String get connectionRetry => 'Повторить';

  @override
  String get connectionFix => 'Исправить';

  @override
  String get androidPreviousUnsupported =>
      'Параметры предыдущего сервера не поддерживаются. Повторите подключение с выбранным сервером.';

  @override
  String get androidRecentResults =>
      'Для выбора используются замеры за последние 5 минут.';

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
      'Android не смог начать установку. Открыть проверенный файл в системном установщике? Повторно скачивать его не придётся.';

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
  String get releaseVerified => 'Файл проверен. Ждём ответа установщика…';

  @override
  String get themePackIn => 'Импорт темы';

  @override
  String get themePackOut => 'Экспорт темы';

  @override
  String get themePackInfo =>
      'В файл войдут оформление и выбранные изображения. Если вы разделили день и ночь, сохранятся оба варианта. После импорта проверьте тему в предпросмотре.';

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
  String get backgroundWorkTitle => 'Работа в фоне';

  @override
  String get backgroundWorkHint => 'Разрешения, батарея и состояние службы';

  @override
  String get backgroundWorkHelp =>
      'Если VPN отключается при блокировке экрана, проверьте, разрешает ли телефон приложению работать в фоне.';

  @override
  String get backgroundVpn => 'Согласие на VPN';

  @override
  String get backgroundVpnHelp =>
      'При подключении Android может попросить разрешение и отключить другой VPN. Здесь можно открыть системные настройки VPN.';

  @override
  String get backgroundVpnActive => 'Получено для текущего туннеля';

  @override
  String get backgroundVpnDenied =>
      'Последний запрос отклонён или доступ отозван. Подключитесь снова.';

  @override
  String get backgroundVpnPending => 'Android проверит доступ при подключении';

  @override
  String get backgroundNotificationsHelp =>
      'Уведомление позволяет отключить VPN из шторки. Даже если его скрыть, служба может продолжить работу.';

  @override
  String get backgroundNotificationsOff => 'Уведомления приложения отключены';

  @override
  String get backgroundNotificationsOn => 'Уведомления разрешены';

  @override
  String get backgroundChannelOff => 'Канал уведомлений VPN отключён';

  @override
  String get backgroundBatteryHelp =>
      'Энергосбережение может ограничить работу VPN во сне. Снятие ограничений увеличивает расход батареи.';

  @override
  String get backgroundOptimized => 'Оптимизация Android действует';

  @override
  String get backgroundRestricted => 'Android ограничивает работу в фоне';

  @override
  String get backgroundExempt => 'Исключение из оптимизации Android';

  @override
  String get backgroundBatteryXiaomi =>
      'На Xiaomi откройте «Питание» → «Сведения о батарее» → «Контроль активности». Проверьте режим «Нет ограничений».';

  @override
  String get backgroundPowerSaving => 'Включена экономия энергии';

  @override
  String get backgroundAutostart => 'Автозапуск';

  @override
  String get backgroundAutostartHelp =>
      'Прошивка может запрещать запуск приложения в фоне. Для восстановления VPN после перезагрузки отдельно включите эту настройку в PVPNASS.';

  @override
  String get backgroundXiaomiStart =>
      'На Xiaomi найдите PVPNASS в списке «Автозапуск в фоновом режиме».';

  @override
  String get backgroundCheckSettings => 'Проверить в настройках';

  @override
  String get backgroundFallback =>
      'Открыты сведения о PVPNASS. Проверьте параметр вручную.';

  @override
  String get backgroundUnavailable =>
      'Android не вернул данные. Повторите проверку или откройте нужную настройку.';

  @override
  String get backgroundLoading => 'Чтение настроек Android…';

  @override
  String get backgroundDiagnostics => 'Состояние VPN';

  @override
  String get backgroundSampled => 'Данные на';

  @override
  String get backgroundWifiTitle => 'Предлагать смену сервера по Wi-Fi';

  @override
  String get backgroundWifiHelp =>
      'После перехода с мобильной сети на Wi-Fi нажмите на подсказку в шторке, чтобы открыть список серверов. Решение о смене принимаете вы.';

  @override
  String get backgroundWifiHint =>
      'Только уведомление при переходе с мобильной сети на Wi-Fi';

  @override
  String get backgroundWifiDenied => 'Для подсказок разрешите уведомления VPN';

  @override
  String get reserveTitle => 'Резервный сервер';

  @override
  String get reserveHelp =>
      'Для текущего VPN можно выбрать один сервер из той же подписки. Ручная остановка или смена сервера отменяет разрешение.';

  @override
  String get reserveDisabled =>
      'Выключено. Подключите VPN из подписки без локальных портов.';

  @override
  String get reserveOff => 'Выключено. Выбрать для этого сеанса';

  @override
  String get reserveEmpty => 'В этой подписке нет другого подходящего сервера.';

  @override
  String get reserveWifi => 'Перейти при устойчивом Wi-Fi';

  @override
  String get reserveWifiHelp =>
      'Отсчёт начинается, когда Android подтверждает доступ к интернету по Wi-Fi, в том числе если телефон уже подключён. При потере или смене сети отсчёт начнётся заново.';

  @override
  String get reserveDelay => 'Ожидание на Wi-Fi';

  @override
  String get reserveDelayHelp =>
      'Выберите от 1 до 20 минут непрерывного Wi-Fi. При спящем экране Android может отложить проверку.';

  @override
  String get reserveRecovery => 'Перейти при сбое Xray';

  @override
  String get reserveRecoveryHelp =>
      'Сервер сменится после четырёх неудачных попыток восстановить Xray при доступной сети. Медленный сайт или пропажа сигнала сами по себе смену не вызывают.';

  @override
  String get reserveConsent => 'Разрешить одну автоматическую попытку';

  @override
  String get reserveEffect =>
      'Будут действовать правила выбранного профиля. При неудаче приложение попытается вернуть рабочий сервер или оставит трафик VPN заблокированным.';

  @override
  String get reserveDuration =>
      'Разрешение действует до первой попытки или остановки VPN. При новом подключении останется прежний выбор.';

  @override
  String get reserveArm => 'Разрешить на один раз';

  @override
  String get reserveCancel => 'Отменить автопереход';

  @override
  String get reserveFailed =>
      'Автопереход не выполнен. Проверьте состояние VPN.';

  @override
  String get reserveUsedWifi => 'Выбран резервный сервер по Wi-Fi';

  @override
  String get reserveUsedRecovery => 'Xray запущен с резервным сервером';

  @override
  String get reserveWifiOnly => 'Сервер подходит только для Wi-Fi.';

  @override
  String get reservePending => 'Смена сервера уже запланирована';

  @override
  String get reserveCheckAction => 'Проверить отказ сейчас';

  @override
  String get reserveCheckHelp =>
      'Можно разово разрешить переход на резерв, если через VPN долго нет ответов и две проверки не прошли. Проверка доступна на Wi-Fi при открытом экране.';

  @override
  String get reserveCheckTitle => 'Разрешить проверку и переход?';

  @override
  String get reserveCheckConsent =>
      'Если на рабочем Wi-Fi VPN несколько раз отправит данные без ответа, приложение проверит два сайта по HTTPS через VPN. При двух сбоях на одном маршруте оно автоматически попробует перейти на выбранный сервер один раз.';

  @override
  String get reserveCheckLimits =>
      'Действует только в этом сеансе. Ответ, смена сети или уход с экрана отменяют проверку.';

  @override
  String get reserveCheckConfirm => 'Разрешить один раз';

  @override
  String get reserveCheckWaiting =>
      'Оставьте экран открытым. До 12 секунд наблюдаем за трафиком VPN, затем при необходимости проверим два сайта.';

  @override
  String get reserveCheckReply => 'Есть ответ. Оставили текущий сервер.';

  @override
  String get reserveCheckNoTraffic =>
      'Мало исходящего трафика для проверки. Сервер не изменился.';

  @override
  String get reserveCheckUnknown =>
      'Сбой не подтверждён. Нужен рабочий Wi-Fi и один маршрут VPN для обеих проверок.';

  @override
  String get reserveCheckCancelled => 'Проверка отменена. Сервер не изменился.';

  @override
  String get reserveCheckSwitched => 'VPN перешёл на резерв до конца сеанса.';

  @override
  String get backgroundExcludedHelp =>
      'Исключённое приложение выходит в интернет напрямую и может потерять доступ к сети при системной блокировке.';

  @override
  String get androidCleanupFailed =>
      'Не удалось подтвердить остановку. Откройте сведения о PVPNASS, нажмите «Остановить» и заново откройте приложение.';

  @override
  String get androidOtherVpn =>
      'Проверьте, не подключён ли другой VPN. PVPNASS не отключает его автоматически.';

  @override
  String get androidSwitchIncompatible =>
      'Настройки подключения изменились. Чтобы применить их, отключите VPN или прокси вручную и подключитесь заново.';

  @override
  String get androidSwitchUnconfirmed =>
      'Android не подтвердил смену сервера. Проверьте состояние VPN перед новой попыткой.';

  @override
  String get backgroundDiagnosticHelp =>
      'Здесь показано состояние телефона, а ответ сайта через профиль можно проверить кнопкой «Проверить соединение» на главном экране. Если кнопки нет, включите её в разделе «Пинг серверов».';

  @override
  String get backgroundService => 'Служба VPN';

  @override
  String get backgroundCore => 'Ядро Xray';

  @override
  String get backgroundTunnel => 'Интерфейс TUN';

  @override
  String get backgroundNetwork => 'Сеть для туннеля';

  @override
  String get backgroundNotification => 'Уведомление в системе';

  @override
  String get backgroundRunning => 'Работает';

  @override
  String get backgroundStopped => 'Остановлено';

  @override
  String get backgroundOpen => 'Открыт';

  @override
  String get backgroundClosed => 'Закрыт';

  @override
  String get backgroundReady => 'Выбрана';

  @override
  String get backgroundWaiting => 'Ожидание сети';

  @override
  String get backgroundPosted => 'Зарегистрировано';

  @override
  String get backgroundNotPosted => 'Уведомления нет';

  @override
  String get backgroundUnknown => 'Нет данных';

  @override
  String get backgroundEvents => 'События за последний час';

  @override
  String get backgroundEventsHelp =>
      'Здесь остаются до 16 событий, пока работает процесс приложения. Ссылки и адреса не записываются.';

  @override
  String get backgroundLastExit =>
      'Последнее завершение приложения по данным Android';

  @override
  String get backgroundStarted => 'Туннель и Xray запущены';

  @override
  String get backgroundOffline => 'Потеря сети или запуск без сети';

  @override
  String get backgroundRetry => 'Перезапуск ядра';

  @override
  String get backgroundCoreLost => 'Ядро не ответило';

  @override
  String get backgroundTunLost => 'Интерфейс TUN потерян';

  @override
  String get backgroundRevoked => 'Android отозвал VPN';

  @override
  String get backgroundManualStop => 'Команда отключить VPN';

  @override
  String get backgroundScreenStop => 'Остановка по блокировке экрана';

  @override
  String get backgroundRemoved => 'Окно убрано из недавних';

  @override
  String get backgroundDestroyed => 'Android остановил службу';

  @override
  String get backgroundNotifyFailed => 'Не удалось обновить уведомление';

  @override
  String get backgroundStartFailed => 'Не удалось запустить службу';

  @override
  String get backgroundCheckOk => 'Сайт ответил при ручной проверке';

  @override
  String get backgroundCheckFailed =>
      'Ручная проверка не подтвердила ответ сайта';

  @override
  String get backgroundCheckDirect =>
      'Проверка остановлена из-за прямого маршрута';

  @override
  String get backgroundCheckBlocked => 'Проверку заблокировали правила';

  @override
  String get backgroundRestoreSkipped =>
      'Автоматическое восстановление отменено';

  @override
  String get backgroundExitMemory => 'Android освободил память';

  @override
  String get backgroundExitCrash => 'Сбой приложения';

  @override
  String get backgroundExitHang => 'Приложение не отвечало';

  @override
  String get backgroundExitPermission => 'Изменились разрешения';

  @override
  String get backgroundExitUpdate => 'Установка обновления';

  @override
  String get backgroundExitUser =>
      'По запросу пользователя или при замене приложения';

  @override
  String get backgroundExitOther => 'Другая или неизвестная причина';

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
  String get androidDnsBootstrap => 'DNS для имени VPN-сервера';

  @override
  String get androidDnsBootstrapHint =>
      'Введите публичный IP или адрес DoH с IP и путём /dns-query. Запрос идёт напрямую до установки туннеля, а пустое поле возвращает обычный выбор DNS.';

  @override
  String get androidDnsSplit => 'Прямой DNS для прямых сайтов';

  @override
  String get androidDnsSplitHint =>
      'Для явно указанных прямых доменов запросы пойдут напрямую, по умолчанию через 77.88.8.8. При конфликте с правилами VPN или блокировки запрос останется в туннеле.';

  @override
  String get androidDnsHosts => 'Локальные DNS-записи';

  @override
  String get androidDnsHostsHint =>
      'В каждой строке введите точное имя сайта и публичный IP через пробел, до 32 строк. Не указывайте имя самого VPN-сервера.';

  @override
  String get androidDnsFake => 'Виртуальные адреса FakeDNS';

  @override
  String get androidDnsFakeHint =>
      'В режиме VPN без локального прокси и DNS-порта Xray подставляет временные адреса для определения домена. После отключения VPN часть сайтов может быть недоступна до очистки кеша DNS.';

  @override
  String get androidDnsFakeOff =>
      'FakeDNS действует только в режиме VPN без локальных портов.';

  @override
  String get androidDnsLocalHint =>
      'Раздельный DNS и FakeDNS работают с локальными правилами. По умолчанию полный JSON подписки сохраняет свои DNS и правила.';

  @override
  String get androidDnsImported => 'Отключить DNS из импорта';

  @override
  String get androidDnsImportedHint =>
      'Импортированные адреса действуют только с подтверждённым набором правил. Изменение личных адресов DNS также отменит это разрешение.';

  @override
  String get androidDnsApprove => 'Применить DNS вместе с правилами';

  @override
  String get androidDnsConsent =>
      'Выбранные службы DNS увидят запрашиваемые имена, а локальные записи могут менять адреса сайтов. Проверьте значения до применения, особенно адреса прямых запросов.';

  @override
  String get androidDnsOnlyApply =>
      'DNS действует только с этим набором при применении. Сохранение копии без активации не переносит настройки DNS.';

  @override
  String get androidDnsRevoke =>
      'При применении прежнее разрешение на DNS из импорта будет сброшено.';

  @override
  String get dnsScope =>
      'Эти параметры определяют, где искать адреса сайтов. Выбор IPv4 или IPv6 для DNS не блокирует соединения по другим IP.';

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
      'Не удалось прочитать файл. Подойдут PNG, JPEG, WebP, TGS, GIF, MP4 или WebM. Проверьте размер и формат.';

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
  String get appearanceHueHelp =>
      'Выберите оттенок на полосе цветов. Для точного совпадения можно ввести шесть цифр и букв от A до F в поле HEX.';

  @override
  String get appearanceSaturationHelp =>
      'Уменьшайте насыщенность, чтобы приблизить цвет к серому. Увеличивайте её, чтобы сделать его сочнее.';

  @override
  String get appearanceLightnessHelp =>
      'Чем меньше значение, тем ближе цвет к чёрному. Для белого выберите 100 % яркости и 0 % насыщенности.';

  @override
  String get appearancePositionHelp =>
      'Ползунки двигают видимую область фотографии. При 50 % она расположена по центру. Сначала увеличьте масштаб, если края уже видны.';

  @override
  String get reduceTransparency => 'Уменьшить прозрачность';

  @override
  String get opaqueSurfaceHelp =>
      'Карточки, подсказки и меню станут непрозрачными, чтобы текст было легче читать. Выключите эту настройку, чтобы вернуть прозрачность выбранной темы.';

  @override
  String get resetAppearance => 'Сбросить оформление';

  @override
  String get resetAppearanceConfirm =>
      'Вернуть тёмную «Ауру», обычный размер текста и стандартные эффекты? Язык, значок, подписки, правила и библиотека тем сохранятся.';

  @override
  String get resetAppearanceDone => 'Стандартное оформление восстановлено';

  @override
  String get appearanceLanguageHelp =>
      'Выберите язык приложения. В системном режиме он следует языку устройства.';

  @override
  String get appearanceBrightnessHelp =>
      'Выберите постоянную яркость, режим устройства или расписание. В студии можно подготовить разные темы для дня и ночи.';

  @override
  String get appearanceScheduleHelp =>
      'Укажите, когда начинать светлую и тёмную тему по местному времени. Время начала дня и ночи должно различаться.';

  @override
  String get appearanceSizeHelp =>
      'Размер меняется только в приложении и учитывает увеличение текста в системе. На маленьком экране крупные подписи могут занять несколько строк.';

  @override
  String get appearanceStudioHelp =>
      'Сравните темы на примере главного экрана. Изменения применятся после сохранения.';

  @override
  String get appearanceAccentHelp =>
      'Выберите цвет кнопок и выделения. Для читаемости подпись может быть немного светлее или темнее.';

  @override
  String get appearanceAccentOverride =>
      'Сейчас используется цвет устройства. Отключите системный акцент в оформлении, чтобы увидеть выбранный цвет в приложении.';

  @override
  String get appearanceOpacityOverride =>
      'Карточки останутся непрозрачными, пока включено уменьшение прозрачности или выбран минимальный уровень эффектов.';

  @override
  String get appearanceMotionOverride =>
      'Движение отключено. Проверьте анимации в настройках устройства и уровень эффектов в приложении.';

  @override
  String get appearanceColorHelp =>
      'Задайте цвет активного подключения или подписи. Проверьте, как он выглядит на светлом и тёмном фоне.';

  @override
  String get appearanceBlackHelp =>
      'В тёмном режиме основа станет чёрной. Чтобы также скрыть рисунок, включите чёрный фон в оформлении.';

  @override
  String get appearanceCardsHelp =>
      'Выберите материал для карточек и меню. Матовые поверхности остаются непрозрачными даже на ярких обоях.';

  @override
  String get appearanceRadiusHelp =>
      'Настройте форму карточек, меню и диалогов. Скругление не меняет размер кнопок.';

  @override
  String get appearanceBlurHelp =>
      'Упрощённое размытие заменяет стекло непрозрачной поверхностью. Попробуйте его, если прокрутка замедляется.';

  @override
  String get appearanceGlassHelp =>
      'Чем выше значение, тем заметнее фон сквозь карточки. Уменьшите прозрачность, если текст трудно прочитать.';

  @override
  String get appearanceImageHelp =>
      'Выберите свой фон или готовую сцену. Проверьте подписи и кнопку на полном экране.';

  @override
  String get appearanceGradientHelp =>
      'Подберите два цвета, направление и насыщенность заливки. В светлом режиме фон дополнительно осветляется.';

  @override
  String get appearancePictureHelp =>
      'Сдвиг и масштаб меняют кадр, а затемнение помогает прочитать подписи. Исходная картинка сохранится.';

  @override
  String get appearanceAnimationHelp =>
      'Движение видно при работе с приложением. В покое и при отключённых анимациях рисунок остаётся неподвижным.';

  @override
  String get appearanceAnimationHelpAndroid =>
      'Анимация продолжается без касаний, пока приложение открыто. При сворачивании или блокировке экрана она приостанавливается.';

  @override
  String get appearancePowerHelp =>
      'Выберите вид и размер кнопки подключения. В предпросмотре её можно нажать без запуска VPN.';

  @override
  String get appearanceFrameHelp =>
      'Выберите рамку и масштаб изображения кнопки. Осмотрите все три состояния перед сохранением.';

  @override
  String get appearanceBadgeHelp =>
      'В праздничные дни на кнопке появится украшение выбранного сезона. Отключите его, если оно закрывает рисунок.';

  @override
  String get appearanceDynamicHelp =>
      'Пока VPN выключен, персонаж остаётся серым. Цвет вернётся при подключении.';

  @override
  String get appearanceLayoutHelp =>
      'Выберите главную с большой кнопкой или с отдельными панелями. Можно вернуться к прежнему виду в любой момент.';

  @override
  String get appearanceHomeHelp =>
      'Показывает этот элемент на главном экране. Скрытие меняет только вид и не влияет на подключение.';

  @override
  String get appearanceTimerHelp =>
      'Задаёт вид цифр на таймере текущего сеанса. Время подключения от этого не меняется.';

  @override
  String get appearancePairHelp =>
      'Можно настроить день и ночь отдельно. Для автоматической смены укажите расписание или выберите режим устройства.';

  @override
  String get appearanceThemePrevious => 'Предыдущая тема';

  @override
  String get appearanceThemeNext => 'Следующая тема';

  @override
  String get appearanceThemeDraft => 'Моя настройка';

  @override
  String appearanceThemeLabels(String scene, String power) {
    return 'Фон «$scene», кнопка «$power»';
  }

  @override
  String get themeWallpaper => 'Фоновое изображение или видео';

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
      'Xray читает имя сайта из HTTP, TLS и QUIC для правил приложения. Без распознавания часть правил по доменам может не сработать.';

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
      'Один из портов занят. Проверьте порты прокси в «Подключении» и порт локального DNS.';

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
      'Прокси используют только те программы, в которых вы его указали. После запуска откройте «Доступ к прокси» на главном экране.';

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
      'Прокси остановлен. Данные доступны только при подключении.';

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
      'При смене сервера закроется доступ к прокси по Wi-Fi. Если пароль создавался автоматически, он сменится.';

  @override
  String get androidProxyConfirm =>
      'Приложение спросит разрешение перед сменой сервера. Это поможет случайно не прервать доступ к прокси.';

  @override
  String get androidSwitchFaq =>
      'При смене совместимых серверов VPN-туннель остаётся открытым, но данные могут ненадолго перестать передаваться. Включите подтверждение смены, чтобы случайно не переключиться. Можно разрешить одну попытку возврата к прежнему серверу при ошибке. Если изменились системные параметры VPN, приложение предложит отключиться и подключиться заново. В режиме «Только прокси» VPN-туннеля нет.';

  @override
  String get proxyStart => 'Запустить прокси';

  @override
  String get proxyStop => 'Остановить прокси';

  @override
  String get androidDenied =>
      'Разреши VPN в системном окне и повтори подключение.';

  @override
  String get androidRevoked =>
      'Android отозвал разрешение VPN. Проверьте другой VPN или системные настройки и подключитесь снова.';

  @override
  String get androidMissing =>
      'Обнови список приложений для VPN. Одно из них удалено.';

  @override
  String get androidListImport => 'Импорт списка приложений';

  @override
  String get androidListHint =>
      'Вставьте имена пакетов через запятую или с новой строки. Подойдут TXT, CSV, Base64 с префиксом base64: и HTTPS-ссылка на файл TXT или CSV.';

  @override
  String get androidListHelp =>
      'Добавление сохранит прежние отметки, а замена оставит только приложения из списка. «Обратный выбор» отметит все доступные приложения вне списка, включая системные, без смены режима VPN.';

  @override
  String get androidListBad =>
      'Проверьте имена пакетов и режим VPN. Допускаются до 512 записей и 64 КиБ. Весь список отклонён.';

  @override
  String get androidListMissing =>
      'Android не видит часть пакетов. Список не применён. Проверьте установку приложений и повторите попытку.';

  @override
  String get androidListAllow =>
      'Только отмеченные приложения пойдут через VPN. Остальные окажутся вне туннеля.';

  @override
  String get androidListDeny =>
      'Отмеченные приложения окажутся вне туннеля. Все остальные пойдут через VPN.';

  @override
  String get androidListSet => 'Заменить';

  @override
  String get androidListInvert => 'Обратный выбор';

  @override
  String get androidListChange => 'Изменить выбор';

  @override
  String get androidListDraft =>
      'Проверьте выбор и нажмите «Сохранить». Изменения вступят в силу при следующем подключении.';

  @override
  String androidListDownload(String host) {
    return 'Скачать список с $host?';
  }

  @override
  String androidListAddCount(String count) {
    return 'Будут отмечены ($count)';
  }

  @override
  String androidListRemoveCount(String count) {
    return 'Будут сняты отметки ($count)';
  }

  @override
  String androidListTotal(String count, String system) {
    return 'Всего выбрано $count, из них системных $system';
  }

  @override
  String get androidApps => 'Приложения для VPN';

  @override
  String get androidAll => 'Все';

  @override
  String get androidOnly => 'Только выбранные';

  @override
  String get androidExcept => 'Все, кроме выбранных';

  @override
  String get androidAppsOutsideSelected =>
      'При следующем подключении для отмеченных приложений возможен прямой доступ в сеть. Если Android блокирует соединения без VPN, они могут остаться без интернета.';

  @override
  String get androidAppsOutsideOthers =>
      'При следующем подключении приложения без отметки могут выйти в сеть напрямую. Если Android блокирует соединения без VPN, они могут остаться без интернета.';

  @override
  String get androidAppsProtection => 'Проверить защиту Android';

  @override
  String get androidAppsActive => 'При запуске текущего VPN';

  @override
  String get androidAppsChanged =>
      'Сейчас на экране другой выбор. Чтобы применить его, сохраните изменения и переподключитесь.';

  @override
  String get androidAppsMatched =>
      'Режим и список приложений совпадают с выбором на экране.';

  @override
  String get androidAppsNoSession =>
      'Список действующего VPN недоступен. Подключитесь в режиме VPN и повторите проверку.';

  @override
  String get androidAppsLockHint =>
      'В настройках постоянного VPN можно включить «Блокировать соединения без VPN» для всего профиля Android. Если снять блокировку, у исключённых приложений снова возможен прямой доступ в сеть.';

  @override
  String get androidAppsShared =>
      'У приложений с общим системным идентификатором может быть один маршрут. После переустановки приложения переподключите VPN.';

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
      'Подписки обновляются между подключениями. Для работы без открытого окна включите фоновые обновления в расписании.';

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
  String get updateBeta => 'Получать бета-версии';

  @override
  String get updateBetaHelp =>
      'Попробуйте новые функции раньше. В тестовых версиях чаще встречаются ошибки.';

  @override
  String get updateAutoHelp =>
      'PVPNASS периодически проверяет выпуски на GitHub. Скачать и установить их можно только по вашей команде.';

  @override
  String get releaseStable => 'Стабильная версия';

  @override
  String get releasePreview => 'Тестовая версия';

  @override
  String get releaseAwaitStable =>
      'У вас тестовая версия. Мы оставим её до выхода следующей подходящей стабильной версии.';

  @override
  String releaseSize(String size) {
    return '$size МБ';
  }

  @override
  String get releaseLater => 'Позже';

  @override
  String get releaseConfirm => 'Установить обновление?';

  @override
  String get releaseConfirmed =>
      'Подпись APK, версия и SHA-256 проверены. Установку нужно подтвердить в Android.';

  @override
  String get releasePermission =>
      'Чтобы продолжить, разрешите установку из PVPNASS в настройках Android. После этого вернитесь в приложение.';

  @override
  String get releaseInterruption =>
      'При замене приложения Android может прервать VPN. Пока VPN выключен, трафик может идти напрямую. Чтобы сохранить непрерывную защиту, выберите «Позже».';

  @override
  String get releaseProtected =>
      'Пока Android обновляет приложение, соединение может пропасть. Системная блокировка трафика без VPN останется включённой.';

  @override
  String get releaseProxyInterruption =>
      'Во время обновления прокси может остановиться. Проверьте подключение в использующих его приложениях или выберите «Позже».';

  @override
  String get releaseDisconnected =>
      'VPN выключен и после обновления останется выключенным.';

  @override
  String get releaseChannelChanged =>
      'Канал или файл изменился. Проверьте обновления ещё раз.';

  @override
  String get releaseStateChanged =>
      'Состояние VPN изменилось. Дождитесь окончания переключения и повторите попытку.';

  @override
  String get releaseSpace =>
      'Недостаточно места для обновления. Освободите место и повторите попытку.';

  @override
  String get releaseSigner =>
      'Подпись APK не подходит для обновления этого приложения. Не устанавливайте файл.';

  @override
  String get releasePackage =>
      'Этот файл не подходит для установленной версии PVPNASS. Проверьте обновления снова.';

  @override
  String get releaseSystem =>
      'Системный установщик недоступен. Проверьте настройки установки приложений.';

  @override
  String get releaseNoAccess =>
      'Android не разрешил установку из PVPNASS. Сменить это разрешение можно в настройках приложения.';

  @override
  String get releaseCancelled =>
      'Установка отменена. Можно повторить попытку позже.';

  @override
  String get releaseResultUnknown =>
      'Установка не подтверждена. Проверьте номер версии перед повторной попыткой.';

  @override
  String get releaseRestored =>
      'Обновление установлено. Проверили профили, правила, тему и канал обновлений.';

  @override
  String get releaseChanged =>
      'После обновления данные отличаются. Проверьте сервер, маршруты, оформление и канал обновлений перед подключением.';

  @override
  String get releaseReconnect => 'Подключиться снова';

  @override
  String get releaseStopped =>
      'Во время обновления соединение прервалось. Подключиться к прежнему серверу?';

  @override
  String get releaseLinuxHint =>
      'После проверки SHA-256 PVPNASS откроет пакет DEB в системном приложении. Завершите установку там и перезапустите PVPNASS.';

  @override
  String get releaseLinuxInstall =>
      'Перед открытием пакета PVPNASS отключит VPN. Трафик сможет идти напрямую. Если пакет не откроется, приложение попробует восстановить сеанс. Если нужна непрерывная защита, выберите «Позже».';

  @override
  String get releaseLinuxUnavailable =>
      'Не удалось открыть пакет DEB. Установите средство для работы с пакетами или скачайте файл с GitHub.';

  @override
  String get releaseLinuxActive =>
      'Не удалось безопасно завершить сеанс VPN. Проверьте состояние подключения и защиту при сбое. Установка отложена.';

  @override
  String get releaseAndroidRetry => 'Проверить и повторить';

  @override
  String get releaseTransfer => 'Скачать обновление';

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
  String get methodHttpEstimate => 'Оценка по HTTP';

  @override
  String get pingEstimateHint =>
      'Время GET через выбранный сервер делится на 3,3. Знак ≈ означает оценку. Сортировка, автовыбор и статистика используют полное время ответа. После перезапуска до следующей проверки показывается полное время.';

  @override
  String pingEstimateValue(int ms) {
    return '≈$ms мс';
  }

  @override
  String pingEstimateDetails(String estimate, String measured) {
    return 'Оценка по HTTP $estimate. Полное время GET $measured';
  }

  @override
  String get methodHead => 'HEAD';

  @override
  String get methodTcp => 'TCP';

  @override
  String get methodIcmp => 'ICMP';

  @override
  String get providerDetailsRoutes => 'Правила из подписки';

  @override
  String get providerDetailsReview =>
      'Просмотрите правила и решите, сохранить их или применить.';

  @override
  String providerDetailsProfile(int number) {
    return 'Профиль $number';
  }

  @override
  String get providerDetailsSkipped =>
      'Часть указаний пропущена. Принимается до 5 предложений общим объёмом до 64 КиБ. Для загрузки файла нужно подтверждение. Команды отключения игнорируются.';

  @override
  String get providerBannerNew => 'Новое сообщение провайдера';

  @override
  String get providerBannerOpen => 'Открыть сообщение';

  @override
  String get providerBannerAction => 'Открыть в браузере';

  @override
  String get providerHttpWarning =>
      'Этот сайт использует HTTP. Данные при передаче не шифруются.';

  @override
  String get providerBannerWarning =>
      'Ссылка от провайдера откроется во внешнем браузере. Проверьте адрес перед переходом.';

  @override
  String get providerBannerExpiry => 'Напоминание о сроке подписки';

  @override
  String get providerProposalOrder => 'Порядок из подписки';

  @override
  String get providerProposalInterval => 'Период из подписки';

  @override
  String get providerProposalOrderHelp =>
      'Закрепляет предложенный порядок только для этой подписки. Его можно изменить в меню сортировки серверов.';

  @override
  String get providerProposalIntervalHelp =>
      'Закрепляет предложенный период только для этой подписки и меняет расписание сетевых запросов. Чтобы следовать будущим изменениям, выберите «По данным провайдера».';

  @override
  String providerProposalReview(String current, String proposed) {
    return 'Текущее значение — $current. Закрепить «$proposed» для этой подписки?';
  }

  @override
  String get providerProposalPin => 'Закрепить';

  @override
  String get providerProposalManual =>
      'В ручном режиме период из подписки не используется.';

  @override
  String get replaceMessages =>
      'История объявлений старого адреса удалится. Для нового её можно включить заново.';

  @override
  String get providerProposalSaved => 'Значение сохранено для этой подписки';

  @override
  String get providerHistoryTitle => 'История объявлений';

  @override
  String get providerHistoryHint =>
      'Со следующего обновления хранить на этом устройстве до десяти последних объявлений основной HTTPS-подписки? В историю попадает только текст без ссылок и кнопок.';

  @override
  String get providerHistoryEnable => 'Начать сохранять';

  @override
  String get providerHistoryOff => 'Отключить и очистить';

  @override
  String get providerHistoryRemove =>
      'Удалить сохранённые объявления этой подписки и больше их не записывать? Текущий баннер останется в карточке.';

  @override
  String get providerHistoryEmpty =>
      'Пока нет подходящих объявлений. История пополнится при следующем обновлении подписки.';

  @override
  String get providerHistoryChanged =>
      'Подписка изменилась или получена без HTTPS. Закройте окно и проверьте источник.';

  @override
  String get providerDetailsInfo => 'Сведения провайдера';

  @override
  String get providerDetailsEmail => 'Написать в поддержку';

  @override
  String get providerDetailsEmailHint =>
      'Откроется пустое письмо. Отправьте его самостоятельно в почтовом приложении.';

  @override
  String get providerDetailsAnnouncement => 'Открыть объявление';

  @override
  String get providerDetailsChanged =>
      'Сведения изменились или недоступны. Обновите подписку и откройте карточку снова.';

  @override
  String get privateDisplayUnavailable =>
      'Система не подтвердила защиту от снимков. Проверьте, что экран видите только вы.';

  @override
  String get providerLinkView => 'Посмотреть свою ссылку';

  @override
  String get providerLinkDuration =>
      'Ссылка скроется через минуту или при переходе в другое окно. Копируйте её только на своём устройстве.';

  @override
  String get providerLinkCopyFailed =>
      'Ссылка недоступна или её не удалось скопировать. Откройте карточку снова.';

  @override
  String get helpProviderQuestion =>
      'Где найти контакты провайдера и правила из подписки?';

  @override
  String get helpProviderAnswer =>
      'В карточке подписки откройте «Сведения провайдера». Если указана почта, нажмите «Написать в поддержку». Откроется пустой черновик, отправить его можно вручную. В разделе «Правила из подписки» проверьте встроенные профили и выберите, сохранить их или применить. Кнопки появляются, когда провайдер передаёт эти данные. Внешние профили автоматически не загружаются.';

  @override
  String get wireguardInvalid => 'Не удалось прочитать профиль WireGuard';

  @override
  String get wireguardBatchPreview =>
      'Каждый профиль WireGuard добавит отдельный сервер. AllowedIPs ограничивает адреса внутри его туннеля. Каждый сервер использует DNS из своего профиля или настройки ядра по умолчанию.';

  @override
  String get wireguardCorrect =>
      'Нужен обычный файл .conf до 64 КиБ с одним Interface и одним Peer. Проверьте ключи, Address, Endpoint и AllowedIPs. Команды, неизвестные и повторяющиеся поля, AmneziaWG и несколько серверов не поддерживаются.';

  @override
  String get wireguardPreview =>
      'WireGuard · один сервер. AllowedIPs ограничивает адреса внутри туннеля. Для DNS внутри WireGuard используются IP из файла или стандартные адреса ядра. Системные параметры из файла не применяются.';

  @override
  String get helpWireguardQuestion => 'Как добавить WireGuard из файла .conf?';

  @override
  String get helpWireguardAnswer =>
      'В окне импорта нажмите «Открыть файл», выберите .conf и проверьте результат перед добавлением. Подходит один Interface и один Peer, обязательны оба ключа, Address, Endpoint и сети AllowedIPs. Можно задать до четырёх IP для DNS внутри WireGuard. Без них Xray использует собственные адреса Cloudflare. Команды, таблицы маршрутов, неизвестные поля и AmneziaWG не принимаются. Не отправляйте файл посторонним, в нём личный ключ.';

  @override
  String get helpTransportQuestion =>
      'Как приложение читает параметры сервера из ссылки?';

  @override
  String get helpTransportAnswer =>
      'Hysteria2 понимает список портов mport, интервал mportHopInt от 5 секунд и up/down в Мбит/с. Сервер может ограничить скорость. Приоритет у параметров самого профиля. Длина и интервал фрагментации из ссылки учитываются только при включённой фрагментации для совместимых серверов TLS и уступают вашим настройкам.';

  @override
  String get wizardCreate => 'Настроить вручную';

  @override
  String get wizardProtocol => 'Протокол сервера';

  @override
  String get wizardProtocolHint =>
      'Выберите протокол из инструкции провайдера.';

  @override
  String get wizardEndpoint => 'Адрес сервера';

  @override
  String get wizardName => 'Название';

  @override
  String get wizardAddress => 'Домен или IP-адрес';

  @override
  String get wizardPort => 'Порт';

  @override
  String get wizardID => 'Идентификатор UUID';

  @override
  String get wizardUser => 'Имя пользователя';

  @override
  String get wizardPassword => 'Пароль';

  @override
  String get wizardMethod => 'Шифр';

  @override
  String get wizardFlow => 'Режим Flow';

  @override
  String get wizardNetwork => 'Транспорт';

  @override
  String get wizardSecurity => 'Защита соединения';

  @override
  String get wizardSni => 'Имя сервера SNI';

  @override
  String get wizardFingerprint => 'Отпечаток TLS';

  @override
  String get wizardAlpn => 'Протоколы ALPN через запятую';

  @override
  String get wizardPublicKey => 'Публичный ключ REALITY';

  @override
  String get wizardShortId => 'Короткий ID';

  @override
  String get wizardSpiderX => 'Путь SpiderX';

  @override
  String get wizardPath => 'Путь запроса';

  @override
  String get wizardHost => 'Заголовок Host';

  @override
  String get wizardService => 'Имя сервиса gRPC';

  @override
  String get wizardAuthority => 'Значение Authority';

  @override
  String get wizardMode => 'Режим транспорта';

  @override
  String get wizardSeed => 'Пароль mKCP';

  @override
  String get wizardHeader => 'Вид заголовка';

  @override
  String get wizardObfsPassword => 'Пароль Salamander';

  @override
  String get wizardHopPorts => 'Порты и диапазоны через запятую';

  @override
  String get wizardHopInterval => 'Смена порта каждые N секунд';

  @override
  String get wizardUp => 'Отправка, Мбит/с';

  @override
  String get wizardDown => 'Загрузка, Мбит/с';

  @override
  String get wizardPrivateKey => 'Закрытый ключ устройства';

  @override
  String get wizardPeerKey => 'Публичный ключ сервера';

  @override
  String get wizardSharedKey => 'Общий ключ PSK';

  @override
  String get wizardAddresses => 'Адреса интерфейса в формате CIDR';

  @override
  String get wizardAllowedIPs => 'Разрешённые сети AllowedIPs';

  @override
  String get wizardDns => 'IP-адреса DNS через запятую';

  @override
  String get wizardMtu => 'Размер MTU';

  @override
  String get wizardKeepAlive => 'Интервал Keepalive в секундах';

  @override
  String get wizardReserved => 'Резервные байты через запятую';

  @override
  String get wizardDetails => 'Параметры подключения';

  @override
  String get wizardChoiceDefault => 'По умолчанию';

  @override
  String get wizardPlain => 'Без шифрования';

  @override
  String get wizardSecrets => 'Доступ';

  @override
  String get wizardShow => 'Показать значение';

  @override
  String get wizardHide => 'Скрыть значение';

  @override
  String get wizardHideSource => 'Скрыть исходник';

  @override
  String get wizardSource => 'Изменить исходник';

  @override
  String get manualTransport => 'Параметры транспорта';

  @override
  String get manualTransportIntro =>
      'Выберите выход по его номеру в JSON. Здесь видны уже настроенные параметры транспорта. Изменения останутся в черновике до проверки и сохранения.';

  @override
  String manualTransportTcp(int index) {
    return 'Выход $index · фрагментация TCP';
  }

  @override
  String manualTransportUdp(int index) {
    return 'Выход $index · шумовые пакеты UDP';
  }

  @override
  String get manualTransportRange =>
      'Введите число или диапазон через дефис. Чтобы не добавлять отсутствующий параметр, оставьте поле пустым.';

  @override
  String get manualSplitLimit => 'Число частей, максимум (1–256)';

  @override
  String get manualNoiseDelay => 'Пауза в мс (0–1000)';

  @override
  String get manualNoiseReset => 'Интервал сброса в секундах (1–86400)';

  @override
  String get manualNoiseHint =>
      'Здесь можно изменить только время. Содержимое пакетов и число записей останутся прежними.';

  @override
  String get manualTransportOther =>
      'В форме доступны одиночные параметры фрагментации TCP для TLS и время для одной числовой записи шума UDP в FinalMask. Остальные записи останутся прежними.';

  @override
  String get manualTransportUnchanged =>
      'Пока нет изменений. Измените значение или отмените правку.';

  @override
  String get manualTransportInvalid =>
      'Проверьте границы. Введите целые числа по возрастанию без пробелов.';

  @override
  String get manualTransportUnset => 'Не задано';

  @override
  String get manualTransportBound =>
      'Сервер может использоваться в правилах маршрутизации. Проверьте привязанные профили перед правкой. Изменения не сохранены.';

  @override
  String get wizardSourceHint =>
      'Исходник может содержать пароли и ключи. Откройте его, когда экран видите только вы.';

  @override
  String get wizardOnlySource =>
      'Этот профиль можно изменить целиком в исходном формате. Сохраните правила и дополнительные поля провайдера.';

  @override
  String get wizardSourceConflict =>
      'У формы и исходника отдельные черновики до закрытия окна. Сохранится только тот, который вы подтвердите.';

  @override
  String get wizardToForm => 'Вернуться к полям';

  @override
  String get wizardRequired =>
      'Заполните поля со звёздочкой. Остальные оставьте пустыми, если провайдер не указал значение.';

  @override
  String get wizardLocked =>
      'Параметры, связанные с другими полями профиля, можно изменить в исходнике.';

  @override
  String get wizardMissing => 'Заполните это поле.';

  @override
  String get wizardInvalid => 'Проверьте значение и его формат.';

  @override
  String get wizardBadAddress =>
      'Укажите домен или IP без схемы, пути и порта.';

  @override
  String get wizardBadPort => 'Введите целое число от 1 до 65535.';

  @override
  String get wizardBadCredential =>
      'Проверьте формат ключа или учётных данных. Уберите пробелы по краям.';

  @override
  String get wizardBadWireguard =>
      'Проверьте ключи, сети CIDR, IP-адреса DNS и параметры WireGuard.';

  @override
  String get wizardBadSource =>
      'Нужен один сервер без других записей или ошибок.';

  @override
  String get wizardRoundTrip =>
      'Не удалось сохранить все параметры. Проверьте поля или отредактируйте исходник. Прежняя запись не изменилась.';

  @override
  String get wizardReview => 'Проверка профиля';

  @override
  String get wizardNoConnection =>
      'Сервер сохранится на устройстве. Подключиться можно позже на главном экране.';

  @override
  String get wizardPlainWarning =>
      'Соединение с прокси без TLS. В этой сети могут быть видны передаваемые учётные данные.';

  @override
  String get wizardHttpHint =>
      'HTTP-прокси работает по TCP. Профиль сохранится в формате Xray JSON.';

  @override
  String get wizardAuthHint =>
      'Для доступа без пароля оставьте оба поля пустыми.';

  @override
  String get wizardHydraHint =>
      'Пример портов — 443,2000-2010. Интервал от 5 до 86400 секунд.';

  @override
  String get wizardWireHint =>
      'Укажите сети и адреса через запятую. AllowedIPs ограничивает адреса внутри туннеля. Параметры DNS действуют только внутри WireGuard.';

  @override
  String get wizardCheck => 'Проверить';

  @override
  String get wizardChanged => 'Запись успела измениться. Откройте её заново.';

  @override
  String get wizardCopyHint =>
      'Профиль сохранится отдельно. Сервер в подписке останется без изменений.';

  @override
  String get wizardManualQuestion => 'Как добавить сервер вручную?';

  @override
  String get wizardManualAnswer =>
      'Откройте «Импорт серверов» и нажмите «Настроить вручную». Выберите протокол и заполните поля со звёздочкой по инструкции провайдера. Проверьте адрес и подтвердите добавление. Для правки откройте меню сервера и выберите «Изменить». Сервер из подписки можно сохранить отдельной копией. Для сложного JSON доступен редактор исходника. На экране первого запуска доступны ссылка и QR-код подписки.';

  @override
  String get helpAddressQuestion => 'Как посмотреть ссылку на свою подписку?';

  @override
  String get helpAddressAnswer =>
      'В карточке подписки выберите «Передать на другое устройство или ТВ», затем «Посмотреть свою ссылку». Для скрытой ссылки выберите строку с замком и подтвердите разовый доступ. Окно закроется через минуту или при переходе в другое приложение. Ссылка даёт доступ к подписке, поэтому не публикуйте её.';

  @override
  String get providerPrivateTitle => 'Ссылка скрыта по просьбе провайдера';

  @override
  String get providerPrivateHint =>
      'Для просмотра ссылки, QR-кода или передачи потребуется подтверждение';

  @override
  String get providerPrivateBody =>
      'Провайдер просит не передавать эту ссылку. Получатель сможет пользоваться подпиской от вашего имени. Продолжайте только для личного просмотра или переноса на своё устройство. Разрешение действует один раз.';

  @override
  String get providerPrivateOnce => 'Продолжить один раз';

  @override
  String get fallbackAndroidScope =>
      'Введите полную ссылку HTTPS. Другой домен работает только при отключённом VPN. Ошибка сертификата или отказ в доступе исключают повторный запрос.';

  @override
  String get fallbackAndroidInvalid =>
      'Нужна полная ссылка HTTPS без имени, пароля и фрагмента после #. Для другого домена используйте обычное публичное имя и порт 443.';

  @override
  String get fallbackOtherHost => 'Запасной домен';

  @override
  String get fallbackApproveTitle => 'Доверять второму домену?';

  @override
  String get fallbackApproveText =>
      'При временном сбое приложение сможет запросить введённую ссылку, в том числе при автообновлении. Второй сайт увидит её целиком и сможет заменить серверы и их правила. Проверьте адрес у владельца подписки.';

  @override
  String get fallbackApprovePrivacy =>
      'Основная ссылка, идентификатор устройства и личные заголовки не передаются. Резерв работает только при отключённом VPN. Разрешение можно отозвать здесь.';

  @override
  String get fallbackAllow => 'Разрешить';

  @override
  String get fallbackTitle => 'Запасной адрес подписки';

  @override
  String get fallbackTile => 'Одна дополнительная попытка при временной ошибке';

  @override
  String get fallbackScope =>
      'Подойдёт полная ссылка HTTPS с тем же доменом и портом. При ошибке сертификата или отказе в доступе повторного запроса не будет. Ссылка хранится на этом устройстве.';

  @override
  String get fallbackHost => 'Домен подписки';

  @override
  String get fallbackProvider => 'Адрес получен из подписки';

  @override
  String get fallbackAutomatic => 'Адрес пока не задан';

  @override
  String get fallbackPersonal => 'Сохранён ваш адрес';

  @override
  String get fallbackInactive => 'Запасной адрес отключён';

  @override
  String get fallbackUnavailable =>
      'Для запасного адреса основная подписка должна использовать HTTPS.';

  @override
  String get fallbackInput => 'Новая ссылка HTTPS';

  @override
  String get fallbackManual => 'Свой адрес';

  @override
  String get fallbackDisable => 'Не использовать';

  @override
  String get fallbackReset => 'Из подписки';

  @override
  String get fallbackResetHint =>
      'Текущий запасной адрес будет удалён. При следующем обновлении основной сервер сможет указать новый.';

  @override
  String get fallbackDisableHint =>
      'Сохранённый адрес будет удалён. Адреса из подписки будут игнорироваться.';

  @override
  String get fallbackInvalid =>
      'Укажите другой путь на том же домене и порту HTTPS, без имени пользователя, пароля и фрагмента после #.';

  @override
  String get fallbackSaved => 'Настройки запасного адреса сохранены';

  @override
  String get fallbackUsed => 'Ответ получен по запасному адресу';

  @override
  String get statsTunnelTitle => 'Журнал туннеля';

  @override
  String get statsTunnelHint => 'Подключения, восстановление и ошибки';

  @override
  String get statsTunnelScope =>
      'Здесь видны только события подключения, без адресов и содержимого трафика. Уровень записи и срок хранения общие с журналом приложения.';

  @override
  String get statsTunnelClear => 'Удалить все события туннеля?';

  @override
  String get statsTunnelKeep =>
      'Удалятся и события, скрытые фильтром. Остальные записи журнала приложения сохранятся.';

  @override
  String get statsTunnelRecovery => 'Восстанавливаем соединение';

  @override
  String get statsTunnelWaiting =>
      'Соединение установлено, ответ пока не получен';

  @override
  String get statsTunnelResponse => 'Ответ получен';

  @override
  String get statsTitle => 'Статистика сеанса';

  @override
  String get statsSubtitle => 'Скорость, длительность и объём трафика';

  @override
  String get statsStart => 'Начало сеанса';

  @override
  String get statsDuration => 'Длительность';

  @override
  String get statsInactive =>
      'Во время подключения здесь появятся скорость и объём трафика.';

  @override
  String get statsNoData => 'Нет данных';

  @override
  String get statsActivity => 'Скорость передачи';

  @override
  String get statsCurrent => 'Сейчас';

  @override
  String statsMinutes(int count) {
    return '$count мин';
  }

  @override
  String get statsChartHint =>
      'Нажмите на график, чтобы увидеть скорость в выбранный момент. Разрывы означают, что показаний нет.';

  @override
  String get statsResetPoint => 'К текущим значениям';

  @override
  String get statsLocal =>
      'Только текущий сеанс. График хранится в памяти и очищается после отключения. Расход по подписке показывает провайдер.';

  @override
  String get statsRecording => 'Запись журнала';

  @override
  String get statsLogOff => 'Не записывать';

  @override
  String get statsLogErrors => 'Только ошибки';

  @override
  String get statsLogWarnings => 'Ошибки и предупреждения';

  @override
  String get statsLogInfo => 'Сведения, предупреждения и ошибки';

  @override
  String get statsLogDebug => 'Все события, включая отладку';

  @override
  String get statsRetention => 'Срок хранения';

  @override
  String get statsOneHour => '1 час';

  @override
  String get statsSixHours => '6 часов';

  @override
  String get statsOneDay => '24 часа';

  @override
  String get statsOneWeek => '7 дней';

  @override
  String get statsAllEntries => 'До заполнения журнала';

  @override
  String get statsLimit =>
      'Журнал занимает до 3 МиБ. При заполнении старые записи заменяются новыми.';

  @override
  String get statsRecordingOff =>
      'Запись выключена. Старые записи хранятся до истечения выбранного срока.';

  @override
  String get statsShorter => 'Сократить срок хранения?';

  @override
  String get statsPurgeHint =>
      'Записи старше выбранного срока будут удалены сразу. Вернуть их не получится.';

  @override
  String get statsClear => 'Очистить журнал';

  @override
  String get statsClearPrompt => 'Удалить все записи журнала?';

  @override
  String get statsClearHint =>
      'Удалятся и события туннеля, и записи, скрытые фильтром. Настройки и подписки сохранятся.';

  @override
  String get statsCleared => 'Журнал очищен';

  @override
  String statsCount(int shown, int total) {
    return 'Показано $shown из $total';
  }

  @override
  String get statsSettings => 'Настройки журнала';

  @override
  String get statsLogFilters => 'Показывать в журнале';

  @override
  String get helpTitle => 'Частые вопросы';

  @override
  String get helpSubtitle => 'Инструкции и переход к настройкам без интернета';

  @override
  String get androidHelpIntro =>
      'Задайте вопрос своими словами. Ответы и переходы к настройкам доступны без интернета.';

  @override
  String get androidHelpAsk => 'Найти ответ без интернета';

  @override
  String get androidHelpSearch => 'Спросить или найти';

  @override
  String get androidHelpAnswer => 'Ответ из справки на устройстве';

  @override
  String get androidHelpClarify => 'Подходят несколько тем. Выберите нужную.';

  @override
  String get helpSearch => 'Поиск по вопросам и ответам';

  @override
  String get helpNoResults => 'Совпадений нет. Попробуйте другое слово.';

  @override
  String get helpClear => 'Сбросить поиск';

  @override
  String get helpHome => 'К началу списка';

  @override
  String helpCount(int count) {
    return 'Найдено ответов · $count';
  }

  @override
  String get helpConnect => 'Подключение и скорость';

  @override
  String get helpSources => 'Подписки и серверы';

  @override
  String get helpRules => 'Маршруты и DNS';

  @override
  String get helpPhone => 'Возможности Android';

  @override
  String get helpDesktop => 'Возможности Windows';

  @override
  String get helpApp => 'Приложение и данные';

  @override
  String helpOpen(String title) {
    return 'Открыть раздел «$title»';
  }

  @override
  String get helpStartQuestion => 'Как подключиться в первый раз?';

  @override
  String get helpStartAnswer =>
      'Вставьте личную ссылку от провайдера на стартовом экране или добавьте подписку по QR-коду. Выберите сервер и нажмите кнопку подключения на главной. Для автоматического соединения выберите «Подключаться при запуске».';

  @override
  String get helpPhoneModesQuestion =>
      'Какой режим подключения выбрать на телефоне?';

  @override
  String get helpPhoneModesAnswer =>
      '«VPN на Android» направляет трафик выбранных приложений через службу VPN. При первом запуске Android попросит разрешение. «Только прокси» подходит для программ, в которых вы сами зададите адрес и порт. «VPN и прокси» совмещает оба варианта. Для смены режима сначала остановите подключение.';

  @override
  String get helpDesktopModesQuestion =>
      'Какой режим подключения выбрать в Windows?';

  @override
  String get helpDesktopModesAnswer =>
      '«Системный прокси» подходит для программ, которые используют настройки прокси Windows. Если программа их игнорирует, рассмотрите «Адаптер TUN». Для него нужна служба TUN. «Локальные порты» позволяют настроить прокси отдельно в одной программе.';

  @override
  String get helpNoReplyQuestion =>
      'Что делать, если подключение есть, а страницы не открываются?';

  @override
  String get helpNoReplyAnswer =>
      'Проверьте доступность нескольких сайтов и состояние сети на устройстве. В карточке подписки посмотрите срок действия и остаток трафика. Если провайдер сменил адреса, остановите подключение, обновите подписку и попробуйте другой сервер. При повторном сбое проверьте журнал приложения.';

  @override
  String get helpSwitchQuestion => 'Что происходит при смене сервера?';

  @override
  String get helpSwitchAnswer =>
      'При переключении VPN ненадолго отключается. В этот момент возможен прямой доступ в сеть. Чтобы избежать случайной смены, включите запрос подтверждения. Выберите «Вернуться к предыдущему серверу при ошибке запуска», чтобы приложение попробовало восстановить прежнее подключение.';

  @override
  String get helpPingQuestion => 'Почему пинг есть, а сайт недоступен?';

  @override
  String get helpPingAnswer =>
      'TCP проверяет доступность порта сервера, ICMP ждёт ответ от его адреса. Оба замера идут напрямую. Для проверки пути через прокси выберите GET или HEAD и сервис HTTPS. В списке видна медиана замеров. Маленькая задержка сама по себе не гарантирует быструю загрузку.';

  @override
  String get helpTestsQuestion => 'Чем отличаются Keepalive, Default и Double?';

  @override
  String get helpTestsAnswer =>
      'Keepalive сначала прогревает соединение и затем использует его повторно. В режиме Default каждый замер включает открытие соединения. Double отправляет два запроса и учитывает второй. Если замеры обрываются, проверьте время на всю серию или уменьшите число запросов.';

  @override
  String get helpRefreshQuestion =>
      'Как обновлять список серверов автоматически?';

  @override
  String get helpRefreshAnswer =>
      'В поле «Период обновления» выберите интервал или «По данным провайдера». Для проверки при открытии приложения включите «Обновлять при запуске». Обновления по расписанию проходят между подключениями. В Windows оставьте PVPNASS открытым или сверните в трей. На Android для работы без открытого окна включите фоновое обновление в «Расписании подписок». В режиме «Только вручную» обновляйте список из карточки или отмечайте сразу несколько подписок в расписании.';

  @override
  String get helpFallbackQuestion =>
      'Как добавить запасную ссылку для обновления подписки?';

  @override
  String get helpFallbackAnswer =>
      'В карточке подписки откройте «Запасной адрес подписки» и выберите «Свой адрес». Вставьте полную ссылку HTTPS с тем же доменом и портом. При временной ошибке обновления приложение попробует этот адрес один раз. Чтобы удалить ссылку, выберите «Не использовать». Вариант «Из подписки» разрешит провайдеру снова задать адрес при обновлении. Запасная ссылка не переносится в резервную копию.';

  @override
  String get helpFilterQuestion => 'Почему фильтр скрывает часть серверов?';

  @override
  String get helpFilterAnswer =>
      'Откройте «Фильтр по сети и трафику» и проверьте, включено ли скрытие серверов с исчерпанным лимитом. Приложение берёт данные о расходе при обновлении подписки. Провайдер может запретить фильтрацию для своей подписки. Выбор сервера при фильтрации сохраняется.';

  @override
  String get helpFilterPhone =>
      'Если включено «Учитывать текущую сеть», серверы с метками only WiFi и only Mobile видны в подходящей сети. Когда тип сети неизвестен, видны обе группы.';

  @override
  String get helpIdentityQuestion =>
      'Почему провайдер сообщает, что приложение не поддерживается?';

  @override
  String get helpIdentityAnswer =>
      'Некоторые провайдеры проверяют идентификатор устройства (HWID) и название клиента (User-Agent). Для сохранённой подписки проверьте эти параметры в её карточке и обновите список. Раздел «Для новых подписок» задаёт начальные значения. Личную ссылку и HWID не публикуйте.';

  @override
  String get helpJsonQuestion => 'Где посмотреть JSON сервера?';

  @override
  String get helpJsonAnswer =>
      'Нажмите значок информации в строке сервера или удерживайте строку. Выберите «Посмотреть JSON». Если доступны обе версии, сравните «Исходный JSON профиля» и «Конфигурация для Xray». Вторая показывает параметры следующего запуска. В тексте могут быть ключи доступа.';

  @override
  String get helpFoldersQuestion => 'Как вернуть исчезнувшую папку серверов?';

  @override
  String get helpFoldersAnswer =>
      'Откройте «Вид и порядок папок», включите нужную папку и проверьте её положение в списке. Если серверов по-прежнему не видно, очистите поиск и проверьте фильтр по подписке. Порядок серверов по умолчанию задаётся в обновлениях подписок.';

  @override
  String get helpPriorityQuestion => 'Почему мои правила не применяются?';

  @override
  String get helpPriorityAnswer =>
      'При включённом пункте «Использовать правила из JSON» приоритет получает профиль провайдера, если он есть. Чтобы проверить собственные селекторы, выключите этот пункт, активируйте «Включить мои правила» и подключитесь заново. Учтите, что маршруты могут измениться.';

  @override
  String get helpImportQuestion => 'Как перенести правила маршрутизации?';

  @override
  String get helpImportAnswer =>
      'Откройте «Импорт маршрутов» и выберите файл JSON или вставьте ссылку с правилами. Перед сохранением проверьте, какие адреса пойдут напрямую, через прокси или будут заблокированы. В «Селекторах» можно проверить свои группы сайтов. Переподключитесь после изменения правил.';

  @override
  String get helpDnsQuestion =>
      'Как изменить DNS, сохранив маршруты провайдера?';

  @override
  String get helpDnsAnswer =>
      'Оставьте включёнными правила из JSON в маршрутизации. В разделе «Серверы DNS» выключите «Использовать DNS из JSON». Выберите готовый DNS для VPN или введите адреса по одному в строке. Переподключитесь. Выбор IPv4 или IPv6 для поиска адресов сам по себе не блокирует другие соединения.';

  @override
  String get helpAppsQuestion =>
      'Как включить VPN только для части приложений?';

  @override
  String get helpAppsAnswer =>
      'В режиме с VPN откройте «Приложения для VPN». Выберите «Только выбранные» и отметьте нужные приложения. Для обратного правила выберите «Все, кроме выбранных». Сохраните изменения и переподключитесь. В режиме «Только прокси» этой настройки нет.';

  @override
  String get helpLanQuestion =>
      'Как открыть принтер в домашней сети при включённом VPN?';

  @override
  String get helpLanAnswer =>
      'В режиме с VPN откройте «Исключённые маршруты». Для одного устройства добавьте только его локальный IP и переподключитесь. «Исключить локальные сети» охватывает больше адресов. Они обходят VPN и правила подписки. Системная блокировка соединений без VPN может отключить исключения.';

  @override
  String get helpProcessesQuestion => 'Как вывести отдельную программу из TUN?';

  @override
  String get helpProcessesAnswer =>
      'В поле «В обход TUN» укажите имена исполняемых файлов по одному в строке и переподключитесь. Проверьте точное имя процесса в диспетчере задач Windows. Исключённые программы смогут обращаться к сети напрямую.';

  @override
  String get helpTileQuestion => 'Как добавить плитку VPN в шторку?';

  @override
  String get helpTileAnswer =>
      'Сначала один раз успешно подключитесь из приложения. Откройте «Плитка быстрых настроек» и следуйте подсказке Android. На старых версиях добавьте PVPNASS через редактор плиток в шторке. Здесь же можно скрыть на плитке имя сервера. После изменения сетевых правил снова подключитесь из приложения.';

  @override
  String get helpAutoTestQuestion =>
      'Как отключить автоматический пинг на телефоне?';

  @override
  String get helpAutoTestAnswer =>
      'Выключите «Пинг при запуске» и «Пинг после обновления». Если оставить их включёнными, проверки расходуют трафик. Они выполняются при открытом приложении и выключенном VPN. Текущую проверку можно остановить кнопкой замера.';

  @override
  String get helpScreenQuestion =>
      'Почему VPN отключается при блокировке экрана?';

  @override
  String get helpScreenAnswer =>
      'Проверьте «Отключать VPN при блокировке экрана». Разблокировка сама VPN не запускает. В разделе «Система → Работа в фоне» проверьте батарею, автозапуск и состояние службы. Удержание процессора действует до 10 минут после подключения и повышает расход батареи.';

  @override
  String get helpShareQuestion =>
      'Как дать другому устройству доступ через прокси?';

  @override
  String get helpShareAnswer =>
      'Включите режим с прокси, подключитесь и откройте «Доступ к прокси» на главной. Используйте доверенную сеть Wi-Fi или точку доступа телефона. Укажите IPv4 второго устройства и разрешите доступ на 15 минут. На втором устройстве укажите показанный адрес, внешний порт, логин и пароль. После работы закройте доступ.';

  @override
  String get helpTaskerQuestion => 'Как остановить команды Tasker?';

  @override
  String get helpTaskerAnswer =>
      'Откройте «Команды Tasker без окна приложения» и нажмите «Отозвать доступ». Старые ссылки перестанут работать. Для продолжения автоматизации с новым ключом скопируйте новые команды в Tasker. Ссылки команд дают доступ к управлению подключением, храните их в тайне.';

  @override
  String get helpMemoryQuestion =>
      'Что означают пределы памяти и соединений Xray?';

  @override
  String get helpMemoryAnswer =>
      'Откройте «Память и соединения Xray». Предел памяти относится к ядру и может быть превышен. При слишком низком значении связь может замедлиться. При достижении предела потоков TCP или UDP ядро отклонит новые соединения до освобождения места. Ноль снимает ограничение потоков.';

  @override
  String get helpPinQuestion =>
      'Как закрепить подключение над списком серверов?';

  @override
  String get helpPinAnswer =>
      'Включите «Серверы на главной». Появится переключатель «Закрепить подключение и подписку». Включите его, чтобы прокручивался список серверов. На коротком экране у блока подключения может быть своя прокрутка.';

  @override
  String get helpTunQuestion => 'Где проверить службу TUN?';

  @override
  String get helpTunAnswer =>
      'Остановите подключение и откройте раздел «Подключение». В строке службы TUN виден её статус. Если предлагается установка или обновление, подтвердите действие в Windows только для своей проверенной копии PVPNASS. После завершения проверьте статус ещё раз.';

  @override
  String get helpPortsQuestion =>
      'Как настроить прокси для одной программы в Windows?';

  @override
  String get helpPortsAnswer =>
      'Выберите «Локальные порты». Оставьте 0 для автоматического выбора или укажите разные порты SOCKS5 и HTTP от 1024 до 65535. Подключитесь и откройте «Доступ к прокси» на главной. В нужной программе введите адрес 127.0.0.1, порт выбранного протокола и данные доступа.';

  @override
  String get helpLaunchQuestion =>
      'Почему приложение открывается при входе в Windows?';

  @override
  String get helpLaunchAnswer =>
      '«Запускать при входе в Windows» открывает приложение после входа в систему. «Подключаться при запуске» включает выбранный сервер при старте приложения. Можно оставить автозапуск программы и выключить автоматическое подключение.';

  @override
  String get helpThemeQuestion =>
      'Как изменить тему или уменьшить нагрузку от эффектов?';

  @override
  String get helpThemeAnswer =>
      'Выберите светлую, тёмную или системную тему. Для смены оформления откройте «Темы и кнопки». Для более простого отображения выберите низкий уровень эффектов стекла и отключите анимации. Если пропала фоновая картинка в тёмной теме, проверьте «Чёрный фон AMOLED».';

  @override
  String get helpBackupQuestion =>
      'Как перенести подписки на другое устройство?';

  @override
  String get helpBackupAnswer =>
      'В разделе «Резервная копия» выберите «Создать копию» и задайте пароль. Сохраните его отдельно от файла. На другом устройстве нажмите «Восстановить», укажите файл и пароль. Проверьте состав копии перед заменой местных данных. Обычный JSON из «Переноса настроек» не содержит подписок.';

  @override
  String get helpResetQuestion =>
      'Останутся ли подписки после сброса настроек?';

  @override
  String get helpResetAnswer =>
      'Кнопка «Сбросить настройки» возвращает стандартные параметры подключения и оформления. Подписки, избранное, папки, правила и сохранённые темы останутся. Удалятся результаты замеров, запасные адреса подписок и сохранённые пароли прокси. Перед подтверждением проверьте список изменений.';

  @override
  String get helpStatsQuestion =>
      'Почему статистика отличается от расхода подписки?';

  @override
  String get helpStatsAnswer =>
      'Вернитесь в «О приложении» и откройте «Статистика сеанса». Здесь видны скорость и объём с начала текущего подключения. Нажмите на график, чтобы проверить отдельный момент. История очищается при отключении. Суммарный расход по подписке сообщает провайдер.';

  @override
  String get helpLogsQuestion => 'Как сохранить журнал или выключить запись?';

  @override
  String get helpLogsAnswer =>
      'В разделе «О приложении» откройте «Журнал приложения». Для событий подключения есть отдельный «Журнал туннеля». Введите часть сообщения. Перед сохранением проверьте текст отчёта. В общих настройках журналов задайте срок хранения или выберите «Не записывать». Чтобы удалить старые записи, нажмите корзину и подтвердите очистку.';

  @override
  String get helpReleaseQuestion => 'Где проверить обновления приложения?';

  @override
  String get helpReleaseAnswer =>
      'Откройте «Обновления приложения» и нажмите «Проверить обновления». Для проверки нужен интернет. Чтобы видеть только стабильные выпуски, выключите «Получать бета-версии». Список серверов обновляется отдельно в карточке подписки.';

  @override
  String get helpSeasonsQuestion =>
      'Как включить сезонное оформление и выбрать праздники?';

  @override
  String get helpSeasonsAnswer =>
      'Откройте «Сезоны и праздники». Режим «По календарю» учитывает местную дату. В пункте «Выбрать праздники» оставьте нужные события или только сезоны. Нажмите на карточку для предпросмотра. В режиме «Мой выбор» можно закрепить один вариант. Для отключения выберите «Выкл.». Нажмите «Применить».';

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
  String get nativeRoutes => 'Исключённые маршруты';

  @override
  String get nativeLan => 'Исключить локальные сети';

  @override
  String get nativeLanHint =>
      'Частные IPv4-сети и локальные адреса IPv6 пойдут напрямую. Служебные адреса VPN и его DNS останутся в туннеле.';

  @override
  String get nativeRouteHint =>
      'По одному IP или подсети в строке, до 32 строк. Например, 192.168.1.0/24 или 2001:db8::/32.';

  @override
  String nativeRouteError(int line) {
    return 'Проверьте строку $line. Укажите IP или адрес сети с маской от /8. Служебные адреса VPN исключать нельзя.';
  }

  @override
  String get nativeRouteLimit => 'Не более 32 адресов или подсетей.';

  @override
  String get nativeLegacyRoutes =>
      'Эта версия Android не сможет применить столько маршрутов. Сократите список исключений.';

  @override
  String get nativeRouteWarning =>
      'Исключённые адреса обойдут VPN и правила подписки. При системной блокировке соединений без VPN исключения отключаются.';

  @override
  String nativeRouteCount(int count) {
    return 'Дополнительных маршрутов · $count';
  }

  @override
  String get nativeAndroid10 =>
      'Доступно с Android 10, когда приложение может проверить блокировку VPN.';

  @override
  String get nativeMemory => 'Память и соединения Xray';

  @override
  String get nativeMemoryDesc => 'Лимит памяти';

  @override
  String get nativeMemoryHint =>
      'Ядро старается уложиться в выбранный объём. Этот лимит не учитывает интерфейс приложения и может быть превышен. При низком значении память очищается чаще, что может замедлить связь.';

  @override
  String nativeMiB(int size) {
    return '$size МиБ';
  }

  @override
  String get nativeMiBRate => 'МиБ/с';

  @override
  String get nativeGiBRate => 'ГиБ/с';

  @override
  String get nativeNoLimit => 'Без ограничений';

  @override
  String get nativeTcp => 'Потоки TCP';

  @override
  String get nativeUdp => 'Потоки UDP';

  @override
  String get nativeFlowsHint =>
      'От 1 до 65 535. Ноль снимает ограничение. При достижении лимита новые соединения отклоняются до освобождения места.';

  @override
  String get nativeFlowError => 'Введите целое число от 0 до 65 535.';

  @override
  String nativeStats(int memory, int tcp, int udp) {
    return 'Сейчас · $memory МиБ · TCP $tcp · UDP $udp';
  }

  @override
  String get nativeWake => 'Удерживать процессор до 10 минут';

  @override
  String get nativeScreenStop => 'Отключать VPN при блокировке экрана';

  @override
  String get nativeWakeHint =>
      'В первые 10 минут после подключения процессор сможет работать при погашенном экране. Батарея разрядится быстрее, а ограничения Android сохранятся.';

  @override
  String get nativeScreenWarning =>
      'После блокировки приложения смогут выходить в интернет без VPN. Автоматического подключения при разблокировке нет. При включённом в Android постоянном VPN настройка не действует.';

  @override
  String nativeExclusive(String other) {
    return 'Включение этой настройки отключит «$other».';
  }

  @override
  String get nativeApplyNext =>
      'Изменения вступят в силу при следующем подключении.';

  @override
  String get nativeConfirm => 'Включить';

  @override
  String get nativeQuickTile => 'Плитка быстрых настроек';

  @override
  String get nativeTileAdd => 'Добавить плитку в шторку';

  @override
  String get nativeTileManual =>
      'Откройте шторку Android, выберите изменение плиток и перетащите PVPNASS в активную область.';

  @override
  String get nativeTileDone => 'Плитка PVPNASS добавлена.';

  @override
  String get nativeTileExists => 'Плитка PVPNASS уже добавлена.';

  @override
  String get nativeTileDetails => 'Показывать на плитке сервер и статус';

  @override
  String get nativeTilePrivacy =>
      'При выключенной настройке на плитке останется только название приложения.';

  @override
  String get nativeSpeedIcon => 'Суммарная скорость на значке уведомления';

  @override
  String nativeSingleEndpoint(String host, int socks) {
    return '$host\nПорт SOCKS5 · $socks';
  }

  @override
  String get nativeHotspot => 'Точка доступа телефона';

  @override
  String get nativeHotspotHint =>
      'Включите защищённую точку доступа Android и подключите к ней второе устройство. В его настройках Wi-Fi найдите адрес шлюза и собственный IPv4.';

  @override
  String get nativeGateway => 'Адрес шлюза на втором устройстве';

  @override
  String get nativeHotspotError =>
      'Проверьте точку доступа, адрес шлюза и интернет на телефоне. Если Android не подтверждает интерфейс раздачи, доступ остаётся закрытым.';

  @override
  String nativeShareTime(String time) {
    return 'До отключения · $time';
  }

  @override
  String get nativeShareKind => 'Доступ с другого устройства';

  @override
  String get nativeAutomation => 'Команды Tasker без окна приложения';

  @override
  String get nativeAutomationHint =>
      'Последний успешный VPN можно включать и выключать без подтверждения.';

  @override
  String get nativeAutomationAllow => 'Разрешить команды Tasker';

  @override
  String get nativeAutomationWarning =>
      'В каждой ссылке есть секретный ключ команды. Любой, кто получил ссылку, сможет выполнить эту команду на вашем телефоне. Не пересылайте ссылки. Они могут сохраниться в буфере обмена и журналах Android или Tasker.';

  @override
  String get nativeAutomationRequirements =>
      'Сначала подключитесь к VPN в приложении и разрешите уведомления. Команды работают на разблокированном телефоне. При постоянном VPN и блокировке соединений без него отключение запрещено. Android может ограничить фоновый запуск.';

  @override
  String get nativeAutomationHow =>
      'В Tasker выберите «Отправить намерение» (Send Intent), действие android.intent.action.VIEW, пакет online.pvpnass.client и цель Activity. Нажмите на команду ниже, вставьте ссылку в поле Data и очистите буфер обмена.';

  @override
  String get nativeAutomationStart => 'Подключить VPN';

  @override
  String get nativeAutomationStop => 'Отключить VPN';

  @override
  String get nativeAutomationToggle => 'Переключить VPN';

  @override
  String get nativeAutomationRotate => 'Сменить ключ';

  @override
  String get nativeAutomationRotateHint =>
      'Все прежние ссылки перестанут работать. Скопируйте новые команды в Tasker.';

  @override
  String get nativeAutomationRevoke => 'Отозвать доступ';

  @override
  String get nativeAutomationRevoked =>
      'Доступ отозван. Старые ссылки больше не действуют.';

  @override
  String get nativeAutomationRotated =>
      'Ключ изменён. Замените ссылки в Tasker.';

  @override
  String get nativeAutomationError =>
      'Не удалось выполнить действие. Проверьте доступ к хранилищу ключей и буферу обмена.';

  @override
  String get nativeAutomationVpnOnly =>
      'Чтобы включить команды Tasker, выберите режим VPN или VPN с прокси. Здесь можно отозвать прежний доступ.';

  @override
  String get okHttpLabel => 'Режим совместимости OkHttp 4.12.1';

  @override
  String get okHttpHint =>
      'Для прямой загрузки подписок использовать только HTTP/1.1. При включённом VPN действует маршрут активного профиля.';

  @override
  String get nativeSocksEnabled => 'Включить порт SOCKS5';

  @override
  String get nativeKeepPort => 'Оставьте хотя бы один порт для прокси.';

  @override
  String get nativeMixedPort =>
      'Порт SOCKS5 также принимает HTTP с тем же паролем. Для другого пароля используйте отдельный порт HTTP.';

  @override
  String get nativeSeparateProxy => 'Разные данные для портов';

  @override
  String get nativeSeparateProxyHint =>
      'Выберите, для какого порта задать свои данные. Для остальных пароль создаётся автоматически. Без пароля подключиться нельзя.';

  @override
  String get nativeSocksManual => 'Свои данные для SOCKS5';

  @override
  String get nativeHttpManual => 'Свои данные для HTTP';

  @override
  String get nativeCommonProxyReset =>
      'Сохранённые данные обоих портов будут удалены. Новые общие логин и пароль будут создаваться автоматически при каждом подключении.';

  @override
  String nativeHttpEndpoint(String host, int http) {
    return '$host\nПорт HTTP · $http';
  }

  @override
  String get nativePinWidget => 'Добавить виджет на главный экран';

  @override
  String get nativeWidgetRequest =>
      'Android попросит подтвердить добавление. Виджет показывает последний известный статус и открывает приложение без подключения.';

  @override
  String get nativeWidgetManual =>
      'Удерживайте пустое место на главном экране и выберите «Виджеты» → PVPNASS.';

  @override
  String get networkFilterLabel => 'Фильтр по сети и трафику';

  @override
  String get networkFilterOff => 'Показывать все серверы';

  @override
  String get networkFilterNetwork => 'Учитывать текущую сеть';

  @override
  String get networkFilterNetworkHint =>
      'В названии или тегах only WiFi означает Wi-Fi и Ethernet, а only Mobile — мобильную сеть. Если тип сети неизвестен, видны оба варианта.';

  @override
  String get networkFilterQuota => 'Скрывать серверы с исчерпанным лимитом';

  @override
  String get networkFilterQuotaShort => 'По остатку трафика';

  @override
  String get networkFilterQuotaHint =>
      'Учитывается общий лимит подписки по данным провайдера на момент обновления. Безлимитные подписки и серверы без данных о расходе остаются видимыми.';

  @override
  String get networkFilterSelection =>
      'Фильтры меняют только список. Выбранный сервер и подключение сохраняются.';

  @override
  String get networkFilterWifi => 'Сеть Wi-Fi';

  @override
  String get networkFilterMobile => 'Мобильная сеть';

  @override
  String get networkFilterEthernet => 'Проводная сеть Ethernet';

  @override
  String get networkFilterUnknown => 'Тип сети неизвестен';

  @override
  String get networkFilterMetered => 'Лимитная сеть';

  @override
  String get networkFilterUnmetered => 'Без лимита по данным Android';

  @override
  String get networkFilterWifiWarning =>
      'У выбранного сервера метка only WiFi. В текущей сети он может не работать.';

  @override
  String get networkFilterMobileWarning =>
      'У выбранного сервера метка only Mobile. В текущей сети он может не работать.';

  @override
  String get networkFilterQuotaWarning =>
      'По данным провайдера, трафик подписки выбранного сервера закончился.';

  @override
  String get networkFilterPaused => 'Фильтр временно приостановлен';

  @override
  String networkFilterHidden(int count) {
    return 'Скрыто фильтром · $count';
  }

  @override
  String get networkFilterSelected => 'Выбранный сервер скрыт фильтром';

  @override
  String get networkFilterResume => 'Вернуть фильтр';

  @override
  String get networkFilterShowAll => 'Показать все серверы';

  @override
  String get nativeActiveOutbounds => 'Активные выходы';

  @override
  String get nativeActiveOutboundsHint =>
      'Показывать номера выходов в JSON и число открытых потоков. Одновременно могут использоваться несколько выходов.';

  @override
  String get nativeNoOutbounds => 'Нет активных потоков через прокси';

  @override
  String nativeOutboundCount(int index, int count) {
    return 'Выход №$index · потоков $count';
  }

  @override
  String nativeOutboundMore(int count) {
    return 'Ещё выходов · $count';
  }

  @override
  String get nativeStickerEmpty => 'Стикер не выбран';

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
  String get sortRecommended => 'Как рекомендует провайдер';

  @override
  String get measureAndPick => 'Измерить и выбрать';

  @override
  String get measureAndPickHint =>
      'Проверить подходящие серверы в этом списке и выбрать наименьшую задержку. Подключение не запустится.';

  @override
  String get pickRecentHint =>
      'Уже подключено. Выбор по замерам за последние 5 минут. Смена сервера ненадолго прервёт соединение.';

  @override
  String get serverListChanged =>
      'Список серверов изменился. Выберите сервер ещё раз.';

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
      'Маршруты из JSON подписки получают приоритет. Источник DNS можно выбрать отдельно. Если JSON нет или опция выключена, действуют параметры сервера и правила приложения.';

  @override
  String get connectionSummary => 'Запуск и смена сервера';

  @override
  String get routingProvider =>
      'У выбранного сервера есть JSON. При следующем подключении Xray возьмёт из него маршруты. DNS можно выбрать отдельно в разделе DNS. Чтобы применить правила приложения, выключите эту опцию.';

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
      'Для каждой подписки можно отдельно задать время обновления, HWID, User-Agent, пинг, DNS и вид на главном экране.';

  @override
  String get muxLabel => 'Объединять потоки (Mux)';

  @override
  String get muxHint =>
      'Объединяет потоки в одном соединении. По умолчанию только TCP. Сервер должен поддерживать Mux. Работает с обычными ссылками VMess и VLESS по TCP без Vision, REALITY и масок. Правила JSON и замеры не меняются. При замедлении загрузок отключите Mux и переподключитесь.';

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
      'PVPNASS проверит SHA-256, подпись и совместимость APK. После загрузки вы сможете установить обновление или отложить его.';

  @override
  String get appTitle => 'PVPNASS';

  @override
  String get appSubtitle => 'Прокси клиент';

  @override
  String get homeEmptyTitle => 'Добавить подписку';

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
  String get failSubEncryptedTitle =>
      'Провайдер прислал зашифрованную подписку';

  @override
  String get failSubRouteTitle => 'Маршрут подписки изменился или недоступен';

  @override
  String get failSubRedirectTitle => 'Небезопасное перенаправление подписки';

  @override
  String get failSubRedirectAction =>
      'Переход передал бы ссылку или пароль другому сайту. Попросите у провайдера прямую ссылку.';

  @override
  String get failSubActiveTitle =>
      'Обновление затрагивает активное подключение';

  @override
  String get failSubActiveAction =>
      'Текущий профиль сохранён. Отключите VPN, когда будете готовы, и обновите подписку ещё раз.';

  @override
  String get failSubRouteAction =>
      'Дождитесь завершения переключения VPN и повторите загрузку. Для активного профиля нужна публичная HTTPS-ссылка.';

  @override
  String get failSubEncryptedAction =>
      'Попросите у провайдера обычную ссылку для Xray или открытый JSON.';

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
  String importUnsupportedSchemes(String names) {
    return 'Эта версия Xray не поддерживает $names. Попросите у провайдера ссылку для совместимого протокола.';
  }

  @override
  String get importUnsupportedHysteria =>
      'Для Hysteria 2 нужна отдельная ссылка от провайдера.';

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

  @override
  String get linuxHelperProtocol => 'Протокол помощника TUN';

  @override
  String get linuxLicensesSummary =>
      'Клиент и помощник · GPL-3.0-or-later / Xray · MPL-2.0';

  @override
  String get linuxTunnelInfo =>
      'Системный туннель работает с IPv4 и IPv6. Подтвердите запрос polkit, чтобы помощник настроил маршруты и DNS.';

  @override
  String get linuxProtectOnCrash => 'Блокировать трафик при сбое ядра';

  @override
  String get linuxProtectHint =>
      'Если Xray не перезапустится, трафик останется заблокированным до отключения. Выход из приложения снимет защиту.';

  @override
  String get linuxLaunch => 'Запускать при входе в систему';

  @override
  String get linuxLaunchHint =>
      'Окно PVPNASS откроется после входа в систему. Для запуска VPN включите автоподключение отдельно.';

  @override
  String get linuxTrayHint =>
      'Сворачивание сохраняет подключение. Откройте окно из трея или меню приложений. Закрытие окна и команда «Выход» отключают VPN.';

  @override
  String get linuxNoTray =>
      'Системный трей не найден. Сверните окно на панель задач и откройте его из меню приложений. Закрытие окна отключает VPN.';

  @override
  String get linuxPerAppInfo =>
      'Правила по приложениям требуют доступа к чужим процессам. Используйте правила для сайтов и IP-адресов.';

  @override
  String get linuxDnsInfo =>
      'Для DNS укажите IP-адреса, в том числе в ссылках HTTPS. Так запросы не замкнутся внутри туннеля.';

  @override
  String get linuxMissing =>
      'Помощник TUN не найден. Переустановите пакет PVPNASS и polkit.';

  @override
  String get linuxDenied =>
      'Система не дала разрешение. Проверьте запрос polkit и повторите подключение.';

  @override
  String get linuxBusy =>
      'Туннель или сетевое правило уже заняты. Проверьте другие VPN перед повторной попыткой.';

  @override
  String get linuxNoTun =>
      'Туннель недоступен. Проверьте доступ к /dev/net/tun.';

  @override
  String get linuxNoDns =>
      'Не удалось настроить DNS. Проверьте systemd-resolved и DNS профиля.';

  @override
  String get linuxCleanupFailed =>
      'Остановка туннеля не подтверждена. Проверьте маршруты и DNS перед новым подключением.';

  @override
  String get linuxUnsupported =>
      'Часть правил профиля не поддерживается. Проверьте DNS и правила по приложениям или выберите другой сервер.';

  @override
  String get linuxWaiting => 'Нет сети. Ожидаем восстановления связи…';

  @override
  String get linuxRecovering => 'Восстанавливаем работу ядра VPN…';

  @override
  String get linuxBlocked =>
      'Трафик заблокирован после сбоя. Отключите VPN, чтобы снять блокировку.';

  @override
  String get linuxHelpTunnel => 'Как включить системный туннель?';

  @override
  String get linuxHelpWindow => 'Что произойдёт при закрытии окна?';

  @override
  String get linuxHelpRouting => 'Какие правила можно выбрать?';

  @override
  String get linuxSwitchHint =>
      'При смене сервера VPN-туннель остаётся открытым. Передача данных может ненадолго приостановиться.';

  @override
  String get linuxConfirmSwitch =>
      'Приложение спросит разрешение перед сменой сервера. Пока новый сервер запускается, VPN-туннель остаётся открытым.';

  @override
  String get linuxRestoreSwitch =>
      'Если новый сервер не запустится, приложение один раз попробует вернуть прежний. Если ни один сервер не работает, трафик останется заблокированным до отключения.';

  @override
  String get linuxSwitchUnconfirmed =>
      'Помощник не подтвердил смену сервера. Отключите VPN перед новой попыткой.';
}
