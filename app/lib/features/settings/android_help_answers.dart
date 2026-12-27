/// Выбирает только опубликованные ответы справки. Текст вопроса, история
/// и состояние подключения не передаются в сеть и не сохраняются на диске.
abstract final class AndroidHelpAnswers {
  // У каждой темы несколько групп синонимов. Для ответа должны встретиться
  // слова из всех групп. Несколько совпадений оставляем для уточнения.
  static const _topics = <String, List<String>>{
    'start': [
      'перв впервые начал запуск включ подключ start begin enable connect',
      'впн vpn раз впервые first',
    ],
    'noReply': [
      'интернет браузер страниц сайт сеть трафик internet brows page site web network',
      'не нет пропал недост завис отвал not doesn wont won isn fail offline lost without cannot no stopped',
    ],
    'switch': [
      'сервер стран узел локац регион выход server location region country node endpoint',
      'поменя смен измен переключ друг выбра change switch different another swap choose',
    ],
    'phoneModes': [
      'режим отлич разниц выбрать mode differ comparison',
      'прокси впн proxy vpn',
    ],
    'ping': [
      'пинг задерж ping latency icmp tcp',
      'измер провер высок медлен ответ работа measure check high slow test available',
    ],
    'tests': [
      'keepalive double default',
      'пинг задерж измер отлич ping latency measure differ',
    ],
    'autoTest': [
      'пинг замер ping measur',
      'авто отключ выключ запрет auto disable stop',
    ],
    'refresh': [
      'подписк список сервер subscription list server',
      'обнов освеж автомат refresh update auto',
    ],
    'fallback': [
      'ссылк адрес подписк link url address subscription',
      'запас резерв втор fallback alternate backup second',
    ],
    'identity': [
      'hwid устройств клиент приложен device client app',
      'ошиб неподдерж поддерж огранич лимит error support limit denied',
    ],
    'filter': [
      'сервер узл стран спис server node location list',
      'скры исчез пропал фильтр hidden missing disappear filter hide',
    ],
    'json': [
      'json конфиг config',
      'сервер исход посмот показ server original show view',
    ],
    'folders': [
      'папк групп folder group',
      'пропал вернут восстанов исчез скры missing recover show restore disappear',
    ],
    'priority': [
      'правил маршру route rout rule',
      'работа игнор примен приоритет work ignor appl priorit',
    ],
    'import': [
      'правил маршрут route rout rule',
      'перен загруз импорт файл добав transfer load import file add',
    ],
    'dns': [
      'днс dns doh fakedns',
      'измен смен настро свой подмен выбор помен добав сервер change configure switch own custom set add server',
    ],
    'apps': [
      'прилож программ браузер мессендж app apps browser program messenger',
      'только исключ отдельн обхо выбороч част одн одно одну only exclude split bypass specific certain one through',
    ],
    'lan': [
      'принтер локальн домашн роутер printer local lan router home',
      'сет подключ доступ вид откры работа network connect access open work vpn впн',
    ],
    'tile': [
      'шторк плитк быстр tile shortcut quick',
      'впн vpn добав панел настро add setting panel',
    ],
    'screen': [
      'экран сон спящ блокиров фон гаснет разбуд screen sleep lock background standby',
      'отключ обрыв теря пропад сбрас стоп работ выключ разрыв disconnect drop lost stop fail turn died',
    ],
    'share': [
      'раздат подел точк hotspot share tether',
      'впн интернет прокси доступ vpn access internet proxy',
    ],
    'tasker': ['tasker таскер', 'команд настрой отключ command set disable'],
    'memory': [
      'памят нагруз соедин memory ram connection',
      'лимит огранич расход много limit usage reduc high',
    ],
    'pin': [
      'закреп верх pin top',
      'кнопк подключ сервер button connect server',
    ],
    'theme': [
      'тем оформлен фон эффект theme color colour effect appearance',
      'включ отключ измен смен уменьш настро enable disable change set reduce',
    ],
    'backup': [
      'перен сохран копир восстанов копи backup transfer move save restore copy',
      'подписк телефон устройств настрой данные subscription phone device setting data',
    ],
    'reset': [
      'сброс заводск reset factory',
      'подписк данн настрой сохран удал subscription setting data keep remov',
    ],
    'stats': [
      'статист трафик счетчик stat traffic usage',
      'разн различ отлич совпад провайдер подписк differ match provider subscription',
    ],
    'logs': [
      'журнал логи логов лога log logs',
      'сохран найти посмот отключ запис отправ где save find export view disable record send where',
    ],
    'release': [
      'прилож клиент pvpnass верси пакет app client version apk',
      'обнов установ свеж beta бет update install latest release',
    ],
    'seasons': [
      'сезон празд снег season holiday snow',
      'оформлен включ отключ выбра настро effect enable disable choose set',
    ],
  };

  static Set<String> find(String text) {
    if (text.length > 300 ||
        text.contains(RegExp(r'[/:=@#%]|[\x00-\x1f]|\w{32,}'))) {
      return const {};
    }
    final words = text
        .toLowerCase()
        .replaceAll('ё', 'е')
        .split(RegExp('[^a-zа-я0-9]+'))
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
          r'\b(?:dns|doh)\b[ -]+(?:server|сервер)',
          caseSensitive: false,
        ).hasMatch(text)) {
      result.remove('switch');
    }
    if (result.length > 1) result.remove('start');
    return result;
  }
}
