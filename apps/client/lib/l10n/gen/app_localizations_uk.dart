// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'Sviniarski Systems';

  @override
  String get motto => 'SYSTEMS';

  @override
  String get navDashboard => 'Головна';

  @override
  String get navRooms => 'Кімнати';

  @override
  String get navDevices => 'Пристрої';

  @override
  String get navAutomations => 'Сцени';

  @override
  String get navIntegrations => 'Інтеграції';

  @override
  String get navSettings => 'Налаштування';

  @override
  String get navMenu => 'Меню';

  @override
  String get a11yTitle => 'Доступність';

  @override
  String get a11yTextSize => 'Розмір тексту';

  @override
  String get a11yTextSmaller => 'Зменшити текст';

  @override
  String get a11yTextLarger => 'Збільшити текст';

  @override
  String get a11yTextReset => 'Стандартний розмір тексту';

  @override
  String get a11yUnderline => 'Підкреслювати весь текст';

  @override
  String get a11yHighContrast => 'Високий контраст (жовтий на чорному)';

  @override
  String get a11yReduceMotion => 'Зменшити анімацію';

  @override
  String get themeLabel => 'Тема';

  @override
  String get themeSystem => 'Системна';

  @override
  String get themeLight => 'Світла';

  @override
  String get themeDark => 'Темна';

  @override
  String get themeBlack => 'Чорна (OLED)';

  @override
  String get accentLabel => 'Колір акценту';

  @override
  String get languageLabel => 'Мова';

  @override
  String get loginTitle => 'Ласкаво просимо додому';

  @override
  String get loginSubtitle =>
      'Один акаунт. Усі ваші пристрої. На кожному екрані.';

  @override
  String get email => 'Електронна пошта';

  @override
  String get password => 'Пароль';

  @override
  String get signIn => 'Увійти';

  @override
  String get signUp => 'Створити акаунт';

  @override
  String get noAccount => 'Немає акаунта? Створіть його';

  @override
  String get haveAccount => 'Вже маєте акаунт? Увійдіть';

  @override
  String get signOut => 'Вийти';

  @override
  String get demoModeBanner =>
      'Демо-режим: бекенд Supabase ще не налаштовано. Можна увійти з будь-якою адресою електронної пошти.';

  @override
  String get authErrorGeneric =>
      'Не вдалося увійти. Перевірте дані та спробуйте ще раз.';

  @override
  String get emailInvalid => 'Введіть правильну адресу електронної пошти';

  @override
  String get passwordTooShort => 'Пароль має містити щонайменше 8 символів';

  @override
  String get checkEmailConfirm =>
      'Перевірте пошту – ми надіслали посилання для підтвердження.';

  @override
  String dashboardGreeting(String name) {
    return 'Добрий день, $name';
  }

  @override
  String get dashboardSubtitle => 'Ваш дім в одному місці.';

  @override
  String get statDevices => 'Пристрої';

  @override
  String get statRooms => 'Кімнати';

  @override
  String get statIntegrations => 'Інтеграції';

  @override
  String get statAutomations => 'Автоматизації';

  @override
  String get dashboardEmptyTitle => 'Ваш дім чекає на підключення';

  @override
  String get dashboardEmptyBody =>
      'Підключіть акаунти Supla та eWeLink. Пристрої обох систем з’являться тут разом – у кімнатах, сценах і автоматизаціях.';

  @override
  String get dashboardIdeaTitle => 'Чого не вміє жоден інший застосунок';

  @override
  String get dashboardIdeaBody =>
      'Датчик Supla може увімкнути реле Sonoff. Одна сцена «Виходжу» вимкне все – незалежно від бренду.';

  @override
  String get integrationsTitle => 'Інтеграції';

  @override
  String get integrationsSubtitle =>
      'Підключіть акаунт один раз – він буде доступний на всіх ваших пристроях.';

  @override
  String get integrationSuplaDesc =>
      'Польська домашня автоматика: реле, жалюзі, ворота, термометри, лічильники.';

  @override
  String get integrationEwelinkDesc =>
      'Пристрої Sonoff та сумісні з eWeLink: розетки, вимикачі, датчики.';

  @override
  String get statusNotConnected => 'Не підключено';

  @override
  String get statusComingSoon => 'Незабаром';

  @override
  String get connect => 'Підключити';

  @override
  String get connectComingSoon =>
      'Підключення до цього сервісу з’явиться в наступній версії.';

  @override
  String get comingSoonTitle => 'Цей розділ у розробці';

  @override
  String get comingSoonBody =>
      'Він з’явиться, коли ви підключите перші інтеграції.';

  @override
  String get assistantTitle => 'Асистент';

  @override
  String get assistantOpen => 'Відкрити асистента';

  @override
  String get assistantClose => 'Закрити асистента';

  @override
  String get assistantGreeting =>
      'Привіт! Допоможу керувати домом і знайти потрібне. Спробуйте: «запусти сцену На добраніч», «увімкни світло у вітальні», «покажи кухню», «підключити Supla», «високий контраст».';

  @override
  String get assistantHint => 'Напишіть, що шукаєте…';

  @override
  String get assistantSend => 'Надіслати';

  @override
  String get assistantNotUnderstood =>
      'Я ще цього не розумію. Спробуйте простіше, напр. «увімкни світло на кухні» або «запусти сцену На добраніч».';

  @override
  String assistantNavigating(String target) {
    return 'Переходимо до: $target';
  }

  @override
  String get assistantDone => 'Готово!';

  @override
  String get settingsAccount => 'Акаунт';

  @override
  String get settingsAppearance => 'Вигляд і доступність';

  @override
  String get settingsAbout => 'Про застосунок';

  @override
  String settingsVersion(String version) {
    return 'Версія $version';
  }

  @override
  String updateAvailable(String version) {
    return 'Доступна нова версія $version';
  }

  @override
  String get updateDownload => 'Завантажити';

  @override
  String get devicesEmptyTitle => 'Пристроїв ще немає';

  @override
  String get devicesEmptyBody =>
      'Підключіть інтеграцію – і пристрої з’являться тут автоматично.';

  @override
  String get filterAll => 'Усі';

  @override
  String get deviceOffline => 'Офлайн';

  @override
  String get deviceOn => 'Увімкнено';

  @override
  String get deviceOff => 'Вимкнено';

  @override
  String get brightnessLabel => 'Яскравість';

  @override
  String positionOpen(int value) {
    return 'Відкрито $value%';
  }

  @override
  String get actionOpen => 'Відкрити';

  @override
  String get actionClose => 'Закрити';

  @override
  String get actionStop => 'Стоп';

  @override
  String get actionOpenClose => 'Відкрити / закрити';

  @override
  String get stateClosed => 'Закрито';

  @override
  String get stateOpen => 'Відкрито';

  @override
  String humidityLabel(String value) {
    return 'Вологість $value%';
  }

  @override
  String get powerLabel => 'Поточна потужність';

  @override
  String get commandFailed => 'Не вдалося надіслати команду';

  @override
  String get statusConnected => 'Підключено';

  @override
  String get statusError => 'Помилка синхронізації';

  @override
  String get disconnect => 'Відключити';

  @override
  String disconnectConfirm(String provider) {
    return 'Відключити $provider? Його пристрої зникнуть із застосунку (у $provider нічого не зміниться).';
  }

  @override
  String devicesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count пристрою',
      many: '$count пристроїв',
      few: '$count пристрої',
      one: '1 пристрій',
      zero: 'немає пристроїв',
    );
    return '$_temp0';
  }

  @override
  String connectTitle(String provider) {
    return 'Підключити $provider';
  }

  @override
  String connectOAuth(String provider) {
    return 'Увійти через $provider';
  }

  @override
  String get connectOAuthHint =>
      'Найпростіше: увійдіть в акаунт і підтвердьте доступ.';

  @override
  String oauthSoon(String provider) {
    return 'Вхід через $provider скоро буде доступний.';
  }

  @override
  String oauthUnavailable(String provider) {
    return 'Вхід через $provider стане доступним після реєстрації застосунку. Поки що використайте токен нижче.';
  }

  @override
  String get orUseToken => 'або вставте особистий токен';

  @override
  String get tokenLabel => 'Токен доступу';

  @override
  String get suplaTokenHelp =>
      'Supla Cloud → Мій акаунт → Інтеграції → Токени доступу. Позначте: канали (читання і виконання дій), пристрої (читання), акаунт (читання).';

  @override
  String get tokenInvalid => 'Це не схоже на токен Supla';

  @override
  String get cancel => 'Скасувати';

  @override
  String connectedSnack(String provider) {
    return '$provider підключено';
  }

  @override
  String connectFailed(String reason) {
    return 'Не вдалося підключити: $reason';
  }

  @override
  String get errTokenRejected => 'Supla відхилила токен – перевірте дозволи';

  @override
  String get errHubUnreachable => 'немає зв’язку з Hub';

  @override
  String get yourDevices => 'Ваші пристрої';

  @override
  String get seeAll => 'Переглянути всі';

  @override
  String accountLabel(String label) {
    return 'Акаунт: $label';
  }

  @override
  String assistantDeviceDone(String device) {
    return '$device: готово';
  }

  @override
  String get integrationDemoDesc =>
      'Демо-пристрої – спробуйте застосунок, перш ніж підключати власні.';

  @override
  String get roleOwner => 'Власник';

  @override
  String get roleAdmin => 'Адміністратор';

  @override
  String get roleMember => 'Мешканець';

  @override
  String get roleGuest => 'Гість (лише перегляд)';

  @override
  String get roleChild => 'Дитина';

  @override
  String get cmdOn => 'Увімкнути';

  @override
  String get cmdOff => 'Вимкнути';

  @override
  String get cmdToggle => 'Перемкнути';

  @override
  String cmdBrightness(int value) {
    return 'Яскравість $value%';
  }

  @override
  String get cmdOpen => 'Повністю відкрити';

  @override
  String get cmdClose => 'Повністю закрити';

  @override
  String get delete => 'Видалити';

  @override
  String get save => 'Зберегти';

  @override
  String get rename => 'Перейменувати';

  @override
  String get nameRequired => 'Введіть назву';

  @override
  String get genericError => 'Щось пішло не так. Спробуйте ще раз.';

  @override
  String get iconLabel => 'Іконка';

  @override
  String get addRoom => 'Додати кімнату';

  @override
  String get roomName => 'Назва кімнати';

  @override
  String get noRoom => 'Без кімнати';

  @override
  String get roomsEmptyTitle => 'Кімнат ще немає';

  @override
  String get roomsEmptyBody =>
      'Додайте кімнати й призначте їм пристрої – їх буде легше знайти, а асистент зрозуміє «покажи кухню».';

  @override
  String roomActive(int count) {
    return 'активні: $count';
  }

  @override
  String get roomNotFound => 'Кімнату не знайдено.';

  @override
  String get roomEmpty => 'У цій кімнаті ще немає пристроїв.';

  @override
  String get assignDevices => 'Призначити пристрої';

  @override
  String deleteRoomConfirm(String name) {
    return 'Видалити кімнату $name? Пристрої залишаться, але без кімнати.';
  }

  @override
  String get deviceOptions => 'Параметри пристрою';

  @override
  String get renameDevice => 'Перейменувати';

  @override
  String get deviceName => 'Назва пристрою';

  @override
  String get favoriteAdd => 'Додати до улюблених';

  @override
  String get favoriteRemove => 'Видалити з улюблених';

  @override
  String get favoritesTitle => 'Улюблені';

  @override
  String get moveToRoom => 'Перемістити до кімнати';

  @override
  String get scenesTitle => 'Сцени';

  @override
  String get scenesSubtitle =>
      'Один дотик – багато пристроїв одночасно, незалежно від бренду.';

  @override
  String get scenesEmptyTitle => 'Сцен ще немає';

  @override
  String get scenesEmptyBody =>
      'Створіть сцену, наприклад «На добраніч» – вона вимкне світло й закриє жалюзі одним дотиком.';

  @override
  String get newScene => 'Нова сцена';

  @override
  String get editScene => 'Редагувати сцену';

  @override
  String get sceneName => 'Назва сцени';

  @override
  String get sceneActions => 'Що має статися';

  @override
  String get sceneFromCurrent => 'Заповнити поточним станом';

  @override
  String get sceneFromCurrentHint =>
      'Налаштуйте дім як вам подобається й збережіть це як сцену одним натисканням.';

  @override
  String get sceneNoActions => 'Виберіть принаймні один пристрій.';

  @override
  String sceneActionsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дії',
      many: '$count дій',
      few: '$count дії',
      one: '1 дія',
      zero: 'немає дій',
    );
    return '$_temp0';
  }

  @override
  String sceneRan(String name) {
    return 'Сцену «$name» запущено';
  }

  @override
  String sceneRanPartial(String name, int failed, int total) {
    return 'Сцена «$name»: $failed з $total команд не виконано';
  }

  @override
  String deleteSceneConfirm(String name) {
    return 'Видалити сцену $name?';
  }

  @override
  String get automationsComingTitle => 'Автоматизації – незабаром';

  @override
  String get automationsComingBody =>
      'Правила «якщо → то» між брендами, напр. датчик Supla вмикає розетку Sonoff.';

  @override
  String get settingsHome => 'Дім і мешканці';

  @override
  String get homeName => 'Назва дому';

  @override
  String get homesLabel => 'Ваші доми';

  @override
  String get membersTitle => 'Мешканці';

  @override
  String get you => '(ви)';

  @override
  String get removeMember => 'Видалити з дому';

  @override
  String removeMemberConfirm(String name) {
    return 'Видалити $name з дому?';
  }

  @override
  String get inviteMember => 'Запросити мешканця';

  @override
  String get inviteRole => 'Яка роль?';

  @override
  String get inviteCodeTitle => 'Код запрошення';

  @override
  String get inviteCodeBody =>
      'Передайте цей код. Його вводять у Налаштуваннях → Приєднатися до дому. Одноразовий, дійсний 7 днів.';

  @override
  String get copy => 'Копіювати';

  @override
  String get copied => 'Скопійовано';

  @override
  String get joinHome => 'Приєднатися до дому';

  @override
  String get inviteCodeLabel => 'Код запрошення';

  @override
  String get joinedHome => 'Ви приєдналися до дому';

  @override
  String get inviteInvalid => 'Код недійсний, використаний або прострочений.';

  @override
  String get leaveHome => 'Покинути дім';

  @override
  String leaveHomeConfirm(String name) {
    return 'Покинути $name? Ви втратите доступ до його пристроїв.';
  }

  @override
  String assistantSceneDone(String name) {
    return 'Запускаю сцену «$name»';
  }

  @override
  String get assistantSubtitle => 'ШІ · без ваших персональних даних';

  @override
  String get assistantThinking => 'Думаю…';

  @override
  String get assistantRateLimited =>
      'Забагато запитань одночасно – спробуйте за кілька хвилин.';

  @override
  String get assistantAiUnavailable =>
      'ШІ-асистент тимчасово недоступний. Прості команди працюють.';

  @override
  String get assistantNoPermission => 'У вас немає дозволу керувати цим домом.';

  @override
  String assistantActionsFailed(int count) {
    return 'Не вдалося виконати команд: $count';
  }

  @override
  String get gateClosed => 'Зачинено';

  @override
  String get gateOpen => 'Відчинено';

  @override
  String get gatePartial => 'Частково відчинено';

  @override
  String get gateUnknown => 'Стан невідомий (немає датчика)';

  @override
  String get actionStep => 'Крок';

  @override
  String get actionStepHint =>
      'Кожне натискання: відкрити → стоп → закрити → стоп';

  @override
  String get commandSent => 'Команду надіслано';

  @override
  String get calibrating => 'Калібрування…';

  @override
  String get detectedYes => 'Виявлено';

  @override
  String get detectedNo => 'Не виявлено';

  @override
  String get colorLabel => 'Колір';

  @override
  String get chooseColor => 'Виберіть колір';

  @override
  String get energyTotal => 'Спожита енергія';

  @override
  String get energyReturned => 'Віддана енергія';

  @override
  String get energyReactive => 'Реактивна енергія';

  @override
  String get costLabel => 'Вартість';

  @override
  String get pricePerUnit => 'Ціна за одиницю';

  @override
  String get readingsTitle => 'Показники';

  @override
  String get phasesTitle => 'Фази';

  @override
  String phaseLabel(int n) {
    return 'Фаза $n';
  }

  @override
  String get voltageLabel => 'Напруга';

  @override
  String get currentLabel => 'Струм';

  @override
  String get reactivePower => 'Реактивна потужність';

  @override
  String get apparentPower => 'Повна потужність';

  @override
  String get powerFactor => 'Коефіцієнт потужності (cos φ)';

  @override
  String get phaseAngle => 'Фазовий кут';

  @override
  String get frequencyLabel => 'Частота';

  @override
  String get meterReading => 'Показник лічильника';

  @override
  String get impulses => 'Імпульси';

  @override
  String get impulsesPerUnit => 'Імпульсів на одиницю';

  @override
  String get rawState => 'Стан пристрою';

  @override
  String rawStateCount(int count) {
    return 'Деталі: $count значень';
  }

  @override
  String get details => 'Деталі';

  @override
  String get deviceOnline => 'Онлайн';

  @override
  String get historyTitle => 'Історія';

  @override
  String get range24h => '24 год';

  @override
  String get range7d => '7 днів';

  @override
  String get range30d => '30 днів';

  @override
  String get noHistory =>
      'Історії ще немає. Показники зберігаються кожні 5 хвилин – графік скоро з’явиться.';

  @override
  String get dailyUsage => 'Щоденне споживання';

  @override
  String get usedInRange => 'Спожито за період';

  @override
  String get averageLabel => 'Середнє';

  @override
  String get minLabel => 'Мінімум';

  @override
  String get maxLabel => 'Максимум';

  @override
  String get forecastTitle => 'Прогноз споживання';

  @override
  String get todayLabel => 'Сьогодні';

  @override
  String get monthLabel => 'Цей місяць';

  @override
  String get forecastLabel => 'прогноз';

  @override
  String get soFarLabel => 'Досі';

  @override
  String get confidenceLow => 'Орієнтовний прогноз – менше тижня історії.';

  @override
  String get confidenceMedium => 'Прогноз покращиться після 3 тижнів історії.';

  @override
  String get partialHistoryNote =>
      'Історія охоплює лише частину місяця, тож «досі» може бути заниженим.';

  @override
  String get anomaliesTitle => 'Незвичне споживання';

  @override
  String get noAnomalies => 'Незвичного споживання за цей період немає.';

  @override
  String anomalyDetail(String peak, String expected) {
    return 'Пік $peak, зазвичай у цей час $expected';
  }

  @override
  String get phasesChart => 'Фази в часі';

  @override
  String get dailyCounter => 'Щоденне споживання';

  @override
  String get dailyTemperature => 'Денна температура (мін–макс)';

  @override
  String get humidityChart => 'Вологість';

  @override
  String get profileTitle => 'Типовий день (середня потужність щогодини)';

  @override
  String get weekdays => 'Будні';

  @override
  String get weekend => 'Вихідні';

  @override
  String get analyticsUnavailable => 'Аналітика тимчасово недоступна.';

  @override
  String get openSettings => 'Налаштування акаунта';

  @override
  String get changePhoto => 'Змінити фото';

  @override
  String get removePhoto => 'Видалити фото';

  @override
  String get photoHint => 'PNG, JPG або WebP, макс. 2 МБ. Бачать мешканці.';

  @override
  String get photoTooLarge => 'Фото завелике (макс. 2 МБ).';

  @override
  String get photoUpdated => 'Фото збережено';

  @override
  String get nickname => 'Нікнейм';

  @override
  String get nicknameHint => 'Так вас бачитимуть мешканці';

  @override
  String get nicknameInvalid => 'Нікнейм має містити 2–40 символів';

  @override
  String get saved => 'Збережено';

  @override
  String get changeEmail => 'Змінити e-mail';

  @override
  String get newEmail => 'Нова адреса e-mail';

  @override
  String emailChangeSent(String email) {
    return 'Ми надіслали посилання на $email. Адреса зміниться після переходу за ним (може знадобитися підтвердження і на поточній адресі).';
  }

  @override
  String get changePassword => 'Змінити пароль';

  @override
  String get currentPassword => 'Поточний пароль';

  @override
  String get newPassword => 'Новий пароль';

  @override
  String get repeatPassword => 'Повторіть новий пароль';

  @override
  String get passwordsDontMatch => 'Паролі не збігаються';

  @override
  String get wrongPassword => 'Поточний пароль неправильний';

  @override
  String get passwordChanged => 'Пароль змінено';

  @override
  String get syncedSettingsNote =>
      'Вигляд, доступність, мова та вибраний дім зберігаються в акаунті – однакові на кожному пристрої.';

  @override
  String get continueWithGoogle => 'Продовжити з Google';

  @override
  String get orDivider => 'або';

  @override
  String get googleUnavailableDemo =>
      'Вхід через Google, Facebook і Microsoft працює після підключення сервера облікових записів (Supabase).';

  @override
  String get twoFactorTitle => 'Двоетапний вхід';

  @override
  String get twoFactorPrompt =>
      'Введіть 6-значний код із застосунку автентифікації (напр. Google Authenticator).';

  @override
  String get twoFactorCode => 'Код із застосунку';

  @override
  String get twoFactorVerify => 'Підтвердити';

  @override
  String get twoFactorInvalid =>
      'Код неправильний або застарів. Спробуйте новий.';

  @override
  String get twoFactorCodeFormat => 'Код має 6 цифр';

  @override
  String get twoFactorUseOtherAccount => 'Увійти в інший обліковий запис';

  @override
  String get securityTitle => 'Безпека';

  @override
  String get twoFactorOn =>
      'Увімкнено – під час входу попросимо код із застосунку.';

  @override
  String get twoFactorOff =>
      'Вимкнено – для входу достатньо пароля або облікового запису Google.';

  @override
  String get twoFactorEnable => 'Увімкнути';

  @override
  String get twoFactorDisable => 'Вимкнути';

  @override
  String get twoFactorStep1 =>
      'Встановіть застосунок автентифікації, напр. Google Authenticator або Microsoft Authenticator.';

  @override
  String get twoFactorStep2 =>
      'Відскануйте QR-код у застосунку або введіть ключ вручну.';

  @override
  String get twoFactorStep3 => 'Введіть 6-значний код, який покаже застосунок.';

  @override
  String get twoFactorSecret => 'Ключ';

  @override
  String get twoFactorCopy => 'Копіювати ключ';

  @override
  String get twoFactorCopied => 'Ключ скопійовано';

  @override
  String get twoFactorOpenApp => 'Відкрити в застосунку';

  @override
  String get twoFactorEnabledMsg => 'Двоетапний вхід увімкнено';

  @override
  String get twoFactorDisabledMsg => 'Двоетапний вхід вимкнено';

  @override
  String get twoFactorDisableConfirm =>
      'Вимкнути двоетапний вхід? Тоді для входу вистачить лише пароля.';

  @override
  String get twoFactorDemo =>
      'Доступно після підключення сервера облікових записів (Supabase).';

  @override
  String get twoFactorDisableNeedsCode =>
      'Щоб підтвердити, що це ви, введіть поточний код із застосунку автентифікації.';

  @override
  String get setPassword => 'Встановити пароль';

  @override
  String get noPasswordYet =>
      'Немає – ви входите через Google, Facebook або Microsoft';

  @override
  String get setPasswordIntro =>
      'Встановіть пароль, щоб входити також через e-mail. Для безпеки ми надішлемо код на e-mail вашого облікового запису.';

  @override
  String get sendEmailCode => 'Надіслати код';

  @override
  String get emailCodeSent =>
      'Ми надіслали код на e-mail вашого облікового запису. Введіть його нижче разом із новим паролем.';

  @override
  String get emailCode => 'Код з e-mail';

  @override
  String get wrongEmailCode => 'Код з e-mail неправильний або застарів';

  @override
  String get navHistory => 'Історія';

  @override
  String get historySubtitle => 'Хто, що і коли – останні 7 днів.';

  @override
  String get historyFilterActions => 'Дії';

  @override
  String get historyFilterStates => 'Стани';

  @override
  String get historyFilterChanges => 'Зміни';

  @override
  String get historyEmpty => 'Немає записів за останні 7 днів.';

  @override
  String get historyToday => 'Сьогодні';

  @override
  String get historyYesterday => 'Вчора';

  @override
  String get historySystem => 'Пристрій';

  @override
  String get historySomeone => 'Хтось';

  @override
  String get historyAssistant => 'через асистента';

  @override
  String get historyOnline => 'Зʼєднання відновлено';

  @override
  String get historyOffline => 'Зʼєднання втрачено';

  @override
  String get historyNoRoom => 'без кімнати';

  @override
  String historySceneRun(String name) {
    return 'Запущено сцену «$name»';
  }

  @override
  String historyRoomCreated(String name) {
    return 'Додано кімнату «$name»';
  }

  @override
  String historyRoomRenamed(String from, String to) {
    return 'Кімнату «$from» перейменовано на «$to»';
  }

  @override
  String historyRoomDeleted(String name) {
    return 'Видалено кімнату «$name»';
  }

  @override
  String historySceneCreated(String name) {
    return 'Додано сцену «$name»';
  }

  @override
  String historySceneUpdated(String name) {
    return 'Змінено сцену «$name»';
  }

  @override
  String historySceneDeleted(String name) {
    return 'Видалено сцену «$name»';
  }

  @override
  String historyDeviceRenamed(String from, String to) {
    return '«$from» перейменовано на «$to»';
  }

  @override
  String historyDeviceMoved(String device, String room) {
    return '$device → $room';
  }

  @override
  String historyMemberJoined(String name) {
    return '$name приєднується до дому';
  }

  @override
  String historyMemberRemoved(String name) {
    return 'Видалено з дому: $name';
  }

  @override
  String historyMemberRole(String name, String role) {
    return '$name: нова роль – $role';
  }

  @override
  String historyInviteCreated(String role) {
    return 'Створено запрошення ($role)';
  }

  @override
  String historyHomeRenamed(String to) {
    return 'Дім перейменовано на «$to»';
  }

  @override
  String historyIntegrationConnected(String provider) {
    return 'Підключено $provider';
  }

  @override
  String historyIntegrationDisconnected(String provider) {
    return 'Відключено $provider';
  }

  @override
  String get historyShowMore => 'Показати старіші';

  @override
  String get emailNotConfirmed =>
      'Цей обліковий запис ще не підтверджено. Перейдіть за посиланням з листа або надішліть його ще раз.';

  @override
  String get resendConfirmation => 'Надіслати лист ще раз';

  @override
  String get confirmationResent =>
      'Ми надіслали нове посилання. Перевірте також папку «Спам».';

  @override
  String get emailRateLimited =>
      'Уже надіслано кілька листів – спробуйте ще раз за кілька хвилин.';

  @override
  String get noticeNow => 'щойно';

  @override
  String get noticeMemberJoined => 'приєднався(-лася) до дому';

  @override
  String noticeYouJoined(String home) {
    return 'Ви приєдналися до дому «$home»';
  }

  @override
  String get historyTabUsers => 'Користувачі';

  @override
  String historyMemberLeft(String name) {
    return '$name залишає дім';
  }

  @override
  String get noticeMemberLeft => 'залишив(-ла) дім';

  @override
  String noticeMemberRemoved(String name) {
    return 'видалив(-ла) з дому: $name';
  }

  @override
  String noticeRoleChanged(String name, String role) {
    return 'змінив(-ла) роль: $name – $role';
  }

  @override
  String noticeYourRole(String role) {
    return 'змінив(-ла) вашу роль на: $role';
  }

  @override
  String noticeYouLeft(String home) {
    return 'Ви залишили дім «$home»';
  }

  @override
  String noticeYouWereRemoved(String home) {
    return 'Вас видалено з дому «$home»';
  }

  @override
  String noticeYouRemoved(String name) {
    return 'ви видалили з дому: $name';
  }

  @override
  String noticeYouChangedRole(String name, String role) {
    return 'ви змінили роль: $name – $role';
  }

  @override
  String noticeHomeRenamed(String home) {
    return 'перейменував(-ла) дім на «$home»';
  }

  @override
  String noticeYouRenamedHome(String home) {
    return 'ви перейменували дім на «$home»';
  }

  @override
  String get termsTitle => 'Умови використання';

  @override
  String get termsAcceptPrefix => 'Користуючись застосунком, ви приймаєте';

  @override
  String get termsOnlyInEnglish =>
      'Наразі умови доступні англійською. Обов’язковою є польська версія.';

  @override
  String get trademarkNotice =>
      'Sviniarski Systems підключається до SUPLA та eWeLink лише через їхні офіційні API, після вашої авторизації. SUPLA, eWeLink та інші знаки належать їхнім власникам; застосунок з ними не пов’язаний.';

  @override
  String get openSourceLicenses => 'Ліцензії з відкритим кодом';

  @override
  String get privacyTitle => 'Політика конфіденційності';

  @override
  String get continueWithFacebook => 'Продовжити з Facebook';

  @override
  String get continueWithMicrosoft => 'Продовжити з Microsoft';

  @override
  String get socialNoEmail =>
      'Ця платформа не передала адресу e-mail, а обліковий запис у застосунку прив’язаний до e-mail. Увійдіть іншим способом або додайте e-mail у налаштуваннях платформи.';

  @override
  String get checkingAccount => 'Перевірка облікового запису…';

  @override
  String linkTitle(String provider) {
    return 'Під’єднати вхід через $provider';
  }

  @override
  String linkPrompt(String email, String provider) {
    return 'Обліковий запис $email уже існує. Щоб надалі входити в нього через $provider, один раз введіть його пароль.';
  }

  @override
  String get linkConfirm => 'Під’єднати й увійти';

  @override
  String get linkWrongPassword => 'Неправильний пароль.';

  @override
  String get linkTooManyAttempts =>
      'Забагато спроб. Спробуйте ще раз через 15 хвилин.';

  @override
  String get createPasswordTitle => 'Встановіть пароль облікового запису';

  @override
  String createPasswordPrompt(String email) {
    return 'Обліковий запис $email готовий. Встановіть пароль: ним можна входити й через e-mail, а під час під’єднання інших платформ він підтверджує, що це ви.';
  }

  @override
  String get createPasswordSave => 'Зберегти пароль і продовжити';

  @override
  String get signInMethods => 'Способи входу';

  @override
  String get navAdvanced => 'Розширені';

  @override
  String get navRules => 'Автоматизації';

  @override
  String get more => 'Більше';

  @override
  String get edit => 'Редагувати';

  @override
  String get deviceRemoved => 'видалений пристрій';

  @override
  String get forgotPassword => 'Забули пароль?';

  @override
  String get resetPasswordDialogBody =>
      'Введіть e-mail облікового запису — ми надішлемо посилання для встановлення нового пароля.';

  @override
  String get resetPasswordSend => 'Надіслати посилання';

  @override
  String get resetLinkSent =>
      'Якщо обліковий запис із цією адресою існує, ми надіслали посилання для встановлення нового пароля.';

  @override
  String get resetPasswordTitle => 'Встановіть новий пароль';

  @override
  String resetPasswordPrompt(String email) {
    return 'Введіть новий пароль для $email.';
  }

  @override
  String get resetPasswordSave => 'Зберегти новий пароль';

  @override
  String get resetSamePassword =>
      'Новий пароль має відрізнятися від попереднього.';

  @override
  String get trigTurnsOn => 'увімкнеться';

  @override
  String get trigTurnsOff => 'вимкнеться';

  @override
  String get trigOpens => 'відкриється';

  @override
  String get trigCloses => 'закриється';

  @override
  String get trigDetects => 'виявить (напр. рух)';

  @override
  String get trigClears => 'перестане виявляти';

  @override
  String get trigAbove => 'перевищить';

  @override
  String get trigBelow => 'опуститься нижче';

  @override
  String get everyDay => 'Щодня';

  @override
  String whenDevice(String device, String what) {
    return 'Коли $device $what';
  }

  @override
  String get automationsSubtitle =>
      'Правила «якщо → то» для всіх пристроїв: у визначений час або коли щось змінюється вдома.';

  @override
  String get newAutomation => 'Нова автоматизація';

  @override
  String get editAutomation => 'Редагувати автоматизацію';

  @override
  String get automationsEmptyTitle => 'Автоматизацій ще немає';

  @override
  String get automationsEmptyBody =>
      'Наприклад: о 22:00 закрити ролети або увімкнути світло на під’їзді, коли відчиняється брама.';

  @override
  String onlyBetween(String from, String to) {
    return 'Лише $from–$to';
  }

  @override
  String lastRun(String time) {
    return 'Востаннє: $time';
  }

  @override
  String get automationsCloudNote =>
      'Автоматизації працюють у хмарі — навіть коли застосунок закрито. Кожен запуск видно в Історії.';

  @override
  String get deleteAutomationTitle => 'Видалити автоматизацію?';

  @override
  String deleteAutomationBody(String name) {
    return 'Автоматизація «$name» перестане працювати.';
  }

  @override
  String get automationNeedsValue => 'Введіть порогове значення.';

  @override
  String get automationNeedsTrigger =>
      'Виберіть, коли має спрацювати автоматизація.';

  @override
  String get automationNeedsAction => 'Виберіть принаймні одну дію.';

  @override
  String get automationName => 'Назва автоматизації';

  @override
  String get automationEnabled => 'Увімкнена';

  @override
  String get automationWhen => 'Коли';

  @override
  String get triggerSchedule => 'О певній годині';

  @override
  String get triggerDevice => 'Коли пристрій';

  @override
  String get atTime => 'Година';

  @override
  String get everyDayHint => 'Без вибраних днів = щодня.';

  @override
  String get noWatchableDevices =>
      'Немає пристроїв, стан яких можна відстежувати.';

  @override
  String get thresholdValue => 'Значення';

  @override
  String get automationCondition => 'Умова';

  @override
  String get automationConditionHint =>
      'Необов’язково — напр. світло від датчика руху лише ввечері.';

  @override
  String get onlyBetweenToggle => 'Лише в певні години';

  @override
  String get fromTime => 'Від';

  @override
  String get toTime => 'До';

  @override
  String get automationDo => 'Що зробити';

  @override
  String get runScenes => 'Запустити сцени';

  @override
  String get controlDevices => 'Керувати пристроями';

  @override
  String historyAutomationRun(String name) {
    return 'Автоматизація «$name» спрацювала';
  }

  @override
  String historyAutomationPartial(String name, int failed) {
    return 'Автоматизація «$name»: $failed дій не вдалося';
  }

  @override
  String get deleteAccountTitle => 'Видалити обліковий запис';

  @override
  String get deleteAccount => 'Видалити обліковий запис…';

  @override
  String get deleteAccountInfo =>
      'Видаляє обліковий запис, профіль і фото. Будинки, де ви єдиний учасник, зникнуть разом із пристроями й історією; спільний будинок перейде до іншого учасника.';

  @override
  String get deleteAccountWarning =>
      'Цю дію не можна скасувати. Підключення SUPLA і eWeLink у ваших будинках буде видалено разом із ними.';

  @override
  String get deleteAccountConfirm =>
      'Розумію — видалити обліковий запис назавжди';

  @override
  String get deleteAccountForever => 'Видалити назавжди';

  @override
  String get termsUpdatedTitle => 'Ми оновили правила користування';

  @override
  String termsUpdatedBody(String date) {
    return 'З $date діє нова версія правил. Що змінилося:';
  }

  @override
  String get termsAccept => 'Приймаю';

  @override
  String get voiceListening => 'Слухаю…';

  @override
  String get voiceSpeak => 'Скажіть команду';

  @override
  String get voiceStop => 'Припинити слухати';

  @override
  String get voiceRepliesOn => 'Читати відповіді вголос';

  @override
  String get voiceRepliesOff => 'Не читати відповіді';

  @override
  String historyAutomationCreated(String name) {
    return 'Створено автоматизацію «$name»';
  }

  @override
  String historyAutomationUpdated(String name) {
    return 'Змінено автоматизацію «$name»';
  }

  @override
  String historyAutomationDeleted(String name) {
    return 'Видалено автоматизацію «$name»';
  }

  @override
  String historyAutomationEnabled(String name) {
    return 'Увімкнено автоматизацію «$name»';
  }

  @override
  String historyAutomationDisabled(String name) {
    return 'Вимкнено автоматизацію «$name»';
  }

  @override
  String get integrationImouDesc =>
      'Камери та реєстратори Imou: перегляд наживо й знімок на плитці брами чи гаража.';

  @override
  String get integrationHikvisionDesc =>
      'Камери та реєстратори Hikvision (Hik-Connect): перегляд наживо й знімок під час керування брамою.';

  @override
  String get cameraOffline => 'Камера офлайн.';

  @override
  String get cameraNoImage => 'Не вдалося отримати зображення.';

  @override
  String get cameraImage => 'Зображення з камери';

  @override
  String get cameraLive => 'НАЖИВО';

  @override
  String get chartPickDate => 'Вибрати день';

  @override
  String chartUntil(String date) {
    return 'До $date';
  }

  @override
  String get chartBackToNow => 'Повернутися до зараз';

  @override
  String get chartZoomIn => 'Збільшити (Ctrl + коліщатко миші)';

  @override
  String get chartZoomOut => 'Зменшити';

  @override
  String get chartZoomReset => 'Увесь діапазон';

  @override
  String get chartPanLeft => 'Раніше';

  @override
  String get chartPanRight => 'Пізніше';

  @override
  String get layoutEdit => 'Змінити розташування';

  @override
  String get layoutDone => 'Готово';

  @override
  String get layoutReset => 'Відновити типове';

  @override
  String get layoutResize => 'Змінити розмір плитки';

  @override
  String get layoutHint =>
      'Перетягніть плитку на місце іншої, щоб змінити порядок. Усі плитки однакового розміру. Розташування зберігається у вашому обліковому записі.';

  @override
  String get liveClosed => 'Зачинено';

  @override
  String get liveOpen => 'Відчинено';

  @override
  String get liveOpening => 'Відчиняється…';

  @override
  String get liveClosing => 'Зачиняється…';

  @override
  String liveStopped(int p) {
    return 'Зупинено · відчинено на $p%';
  }

  @override
  String get liveUnknown => 'Стан невідомий';

  @override
  String get liveShutterClosed => 'Закрито';

  @override
  String get liveShutterOpen => 'Відкрито';

  @override
  String liveShutterPartial(int p) {
    return 'Закрито на $p%';
  }

  @override
  String get liveShutterUp => 'Відкривається…';

  @override
  String get liveShutterDown => 'Закривається…';

  @override
  String get liveNextUp => '↑ вгору';

  @override
  String get liveNextDown => '↓ вниз';

  @override
  String get liveNextStop => '■ стоп';

  @override
  String get travelTitle => 'Час відчинення';

  @override
  String get travelHint =>
      'Скільки триває повне відчинення. З цього плитка рахує положення під час руху (датчик повідомляє лише відчинено / зачинено).';

  @override
  String travelSeconds(int s) {
    return '$s с';
  }

  @override
  String get cameraWatchLive => 'Дивитися наживо';

  @override
  String get cameraRefresh => 'Оновити зображення';

  @override
  String get cameraShow => 'Показати зображення з камери';

  @override
  String get previewCamera => 'Камера перегляду';

  @override
  String get previewCameraHint =>
      'Після команди (напр. відкрити браму) плитка 30 с показує цю камеру.';

  @override
  String get previewCameraNone => 'Без камери';

  @override
  String get imouNotConfigured => 'Обліковий запис Imou не налаштовано в Hub.';

  @override
  String camerasAssigned(int count) {
    return 'Призначено камер: $count';
  }

  @override
  String get assignCamerasTitle => 'Камери в цьому будинку';

  @override
  String get assignCamerasHint =>
      'Виберіть камери з вашого облікового запису інсталятора, які бачитимуть мешканці.';

  @override
  String get noInstallerCameras =>
      'В обліковому записі інсталятора немає камер. Додайте їх у застосунку виробника (напр. Imou Life).';

  @override
  String get assignCameras => 'Призначити камери';

  @override
  String get changeCameras => 'Змінити камери';

  @override
  String get camerasByInstaller => 'Камери підключає інсталятор Sviniarski.';

  @override
  String get connectImouAccount => 'Під’єднати обліковий запис Imou';

  @override
  String get imouLoginUnavailable => 'Вхід через Imou ще не ввімкнено.';

  @override
  String get imouConnectTitle => 'Обліковий запис Imou';

  @override
  String imouConnectedResult(int count, String snapshot) {
    return 'Під’єднано. Камер: $count. $snapshot';
  }

  @override
  String get imouSnapshotOk => 'Зображення з камер працюють.';

  @override
  String imouSnapshotFailed(String code) {
    return 'Imou не надає зображення для цього підключення (код $code).';
  }

  @override
  String imouConnectedNoList(String code) {
    return 'Під’єднано, але Imou не дозволив отримати список камер (код $code).';
  }

  @override
  String get imouCodeInvalid =>
      'Вхід Imou минув або був перерваний. Спробуйте ще раз.';

  @override
  String get ok => 'OK';

  @override
  String get liveStoppedShort => 'Зупинено';

  @override
  String get tileOpenLabel => 'відкрито';

  @override
  String get tileHistoryActions => 'Дії';

  @override
  String get tileHistoryStates => 'Стани датчика';

  @override
  String get tileHistoryEmpty => 'Немає записів за останні 7 днів.';

  @override
  String get tileCameraPreview => 'Перегляд';

  @override
  String travelAuto(int s, int n) {
    return 'Виміряно автоматично з датчика: $s с (останні проїзди: $n).';
  }

  @override
  String travelSystem(int open, int close) {
    return 'З налаштувань системи: відкриття $open с, закриття $close с.';
  }

  @override
  String travelDefault(int s) {
    return 'Типово $s с. Після кількох закриттів із датчиком застосунок сам виміряє час.';
  }

  @override
  String get travelManual => 'Встановлено вручну.';

  @override
  String get travelUseAuto => 'Оцінювати автоматично';

  @override
  String get startupTitle => 'Стартова вкладка';

  @override
  String get startupRemember => 'Відкривати вибрану вкладку під час запуску';

  @override
  String get startupRememberOn =>
      'Після запуску застосунок відкриє вкладку, вибрану нижче.';

  @override
  String get startupRememberOff =>
      'Вимкнено — застосунок завжди відкриває головну.';

  @override
  String get startupLast => 'Остання відкрита вкладка';

  @override
  String get startupLastHint => 'Продовжуйте з того місця, де зупинилися.';

  @override
  String get startupFavorite => 'Улюблена вкладка';

  @override
  String get startupFavoriteHint =>
      'Завжди та сама вкладка, незалежно від того, де ви зупинилися.';

  @override
  String get startupFavoriteTab => 'Улюблена вкладка';
}
