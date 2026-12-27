/// Выбирает только опубликованные ответы справки. Текст вопроса, история
/// и состояние подключения не передаются в сеть и не сохраняются на диске.
abstract final class AndroidHelpAnswers {
  // У каждой темы несколько групп синонимов. Для ответа должны встретиться
  // слова из всех групп. Несколько совпадений оставляем для уточнения.
  static const _topics = <String, List<String>>{
    'start': [
      'перв впервые начал запуск включ подключ start begin enable connect', // i18n-ignore search tokens
      'впн vpn раз впервые first', // i18n-ignore search tokens
    ],
    'noReply': [
      'интернет браузер страниц сайт сеть трафик internet brows page site web network', // i18n-ignore search tokens
      'не нет пропал недост завис отвал not doesn wont won isn fail offline lost without cannot no stopped', // i18n-ignore search tokens
    ],
    'switch': [
      'сервер стран узел локац регион выход server location region country node endpoint', // i18n-ignore search tokens
      'поменя смен измен переключ друг выбра change switch different another swap choose', // i18n-ignore search tokens
    ],
    'phoneModes': [
      'режим отлич разниц выбрать mode differ comparison', // i18n-ignore search tokens
      'прокси впн proxy vpn', // i18n-ignore search tokens
    ],
    'ping': [
      'пинг задерж ping latency icmp tcp', // i18n-ignore search tokens
      'измер провер высок медлен ответ работа measure check high slow test available', // i18n-ignore search tokens
    ],
    'tests': [
      'keepalive double default',
      'пинг задерж измер отлич ping latency measure differ', // i18n-ignore search tokens
    ],
    'autoTest': [
      'пинг замер ping measur', // i18n-ignore search tokens
      'авто отключ выключ запрет auto disable stop', // i18n-ignore search tokens
    ],
    'refresh': [
      'подписк список сервер subscription list server', // i18n-ignore search tokens
      'обнов освеж автомат refresh update auto', // i18n-ignore search tokens
    ],
    'fallback': [
      'ссылк адрес подписк link url address subscription', // i18n-ignore search tokens
      'запас резерв втор fallback alternate backup second', // i18n-ignore search tokens
    ],
    'identity': [
      'hwid устройств клиент приложен device client app', // i18n-ignore search tokens
      'ошиб неподдерж поддерж огранич лимит error support limit denied', // i18n-ignore search tokens
    ],
    'filter': [
      'сервер узл стран спис server node location list', // i18n-ignore search tokens
      'скры исчез пропал фильтр hidden missing disappear filter hide', // i18n-ignore search tokens
    ],
    'json': [
      'json конфиг config', // i18n-ignore search tokens
      'сервер исход посмот показ server original show view', // i18n-ignore search tokens
    ],
    'folders': [
      'папк групп folder group', // i18n-ignore search tokens
      'пропал вернут восстанов исчез скры missing recover show restore disappear', // i18n-ignore search tokens
    ],
    'priority': [
      'правил маршру route rout rule', // i18n-ignore search tokens
      'работа игнор примен приоритет work ignor appl priorit', // i18n-ignore search tokens
    ],
    'import': [
      'правил маршрут route rout rule', // i18n-ignore search tokens
      'перен загруз импорт файл добав transfer load import file add', // i18n-ignore search tokens
    ],
    'dns': [
      'днс dns doh fakedns', // i18n-ignore search tokens
      'измен смен настро свой подмен выбор помен добав сервер change configure switch own custom set add server', // i18n-ignore search tokens
    ],
    'apps': [
      'прилож программ браузер мессендж app apps browser program messenger', // i18n-ignore search tokens
      'только исключ отдельн обхо выбороч част одн одно одну only exclude split bypass specific certain one through', // i18n-ignore search tokens
    ],
    'lan': [
      'принтер локальн домашн роутер printer local lan router home', // i18n-ignore search tokens
      'сет подключ доступ вид откры работа network connect access open work vpn впн', // i18n-ignore search tokens
    ],
    'tile': [
      'шторк плитк быстр tile shortcut quick', // i18n-ignore search tokens
      'впн vpn добав панел настро add setting panel', // i18n-ignore search tokens
    ],
    'screen': [
      'экран сон спящ блокиров фон гаснет разбуд screen sleep lock background standby', // i18n-ignore search tokens
      'отключ обрыв теря пропад сбрас стоп работ выключ разрыв disconnect drop lost stop fail turn died', // i18n-ignore search tokens
    ],
    'share': [
      'раздат подел точк hotspot share tether', // i18n-ignore search tokens
      'впн интернет прокси доступ vpn access internet proxy', // i18n-ignore search tokens
    ],
    'tasker': [
      'tasker таскер', // i18n-ignore search tokens
      'команд настрой отключ command set disable', // i18n-ignore search tokens
    ],
    'memory': [
      'памят нагруз соедин memory ram connection', // i18n-ignore search tokens
      'лимит огранич расход много limit usage reduc high', // i18n-ignore search tokens
    ],
    'pin': [
      'закреп верх pin top', // i18n-ignore search tokens
      'кнопк подключ сервер button connect server', // i18n-ignore search tokens
    ],
    'theme': [
      'тем оформлен фон эффект theme color colour effect appearance', // i18n-ignore search tokens
      'включ отключ измен смен уменьш настро enable disable change set reduce', // i18n-ignore search tokens
    ],
    'backup': [
      'перен сохран копир восстанов копи backup transfer move save restore copy', // i18n-ignore search tokens
      'подписк телефон устройств настрой данные subscription phone device setting data', // i18n-ignore search tokens
    ],
    'reset': [
      'сброс заводск reset factory', // i18n-ignore search tokens
      'подписк данн настрой сохран удал subscription setting data keep remov', // i18n-ignore search tokens
    ],
    'stats': [
      'статист трафик счетчик stat traffic usage', // i18n-ignore search tokens
      'разн различ отлич совпад провайдер подписк differ match provider subscription', // i18n-ignore search tokens
    ],
    'logs': [
      'журнал логи логов лога log logs', // i18n-ignore search tokens
      'сохран найти посмот отключ запис отправ где save find export view disable record send where', // i18n-ignore search tokens
    ],
    'release': [
      'прилож клиент pvpnass верси пакет app client version apk', // i18n-ignore search tokens
      'обнов установ свеж beta бет update install latest release', // i18n-ignore search tokens
    ],
    'seasons': [
      'сезон празд снег season holiday snow', // i18n-ignore search tokens
      'оформлен включ отключ выбра настро effect enable disable choose set', // i18n-ignore search tokens
    ],
  };

  static Set<String> find(String text) {
    if (text.length > 300 ||
        text.contains(RegExp(r'[/:=@#%]|[\x00-\x1f]|\w{32,}'))) {
      return const {};
    }
    final words = text
        .toLowerCase()
        .replaceAll('ё', 'е') // i18n-ignore search normalization
        .split(RegExp('[^a-zа-я0-9]+')) // i18n-ignore search normalization
        .where((word) => word.length >= 2)
        .toSet();
    if (words.length < 2) return const {};
    bool matches(String term) => term.length <= 3
        ? words.contains(term)
        : words.any((word) => word.startsWith(term));
    final result = <String>{
      for (final topic in _topics.entries)
        if (topic.value.every((group) => group.split(' ').any(matches)))
          topic.key,
    };
    // Уточнённая тема приоритетнее общей. Не выдаём инструкцию по
    // первому запуску в ответ на вопрос о другом действии с VPN.
    if (result.contains('autoTest')) result.remove('ping');
    if (result.contains('dns') &&
        RegExp(
          r'\b(?:dns|doh)\b[ -]+(?:server|сервер)', // i18n-ignore search normalization
          caseSensitive: false,
        ).hasMatch(text)) {
      result.remove('switch');
    }
    if (result.length > 1) result.remove('start');
    return result;
  }
}
