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
  String get motto => 'innovations for all generations';

  @override
  String get navDashboard => 'Головна';

  @override
  String get navRooms => 'Кімнати';

  @override
  String get navDevices => 'Пристрої';

  @override
  String get navAutomations => 'Автоматизації';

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
  String get a11yUnderline => 'Підкреслювати посилання та кнопки';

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
      'Привіт! Я допоможу знайти налаштування, перейти на екран або підключити застосунок. Спробуйте: «підключити Supla», «збільшити текст», «високий контраст».';

  @override
  String get assistantHint => 'Напишіть, що шукаєте…';

  @override
  String get assistantSend => 'Надіслати';

  @override
  String get assistantNotUnderstood =>
      'Я ще цього не розумію. Повноцінний ШІ-асистент з’явиться незабаром – поки що я вмію переходити між екранами та змінювати налаштування доступності.';

  @override
  String assistantNavigating(String target) {
    return 'Переходимо до: $target';
  }

  @override
  String get assistantDone => 'Готово!';

  @override
  String get assistantPreview => 'Попередня версія';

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
}
