/// Treść Regulaminu korzystania z aplikacji.
///
/// Ten sam tekst publikuje docs.sviniarskico.com/systems/terms – po zmianie
/// uruchom `node sites/build-docs.mjs` (CI i tak przebudowuje ją przy wdrożeniu).
///
/// Wersja polska jest wiążąca; angielska to tłumaczenie (pokazywane też
/// przy niemieckim i ukraińskim, dopóki nie ma ich tłumaczeń).
/// Przy każdej zmianie treści podnieś [termsVersionDate].
library;

const legalContactEmail = 'kontakt@sviniarskico.com';

/// Regulamin w serwisie dokumentów (ten sam tekst co poniżej).
const termsUrl = 'https://docs.sviniarskico.com/systems/terms';

/// Polityka prywatności – wspólna dla Sviniarski & Co., w serwisie dokumentów.
const privacyPolicyUrl = 'https://docs.sviniarskico.com/privacy';

/// Data wejścia w życie obecnej wersji (RRRR-MM-DD).
const termsVersionDate = '2026-11-25';

/// Co się zmieniło w tej wersji — pokazywane w prośbie o ponowną akceptację.
const termsChangesPl = 'Konto możesz teraz usunąć samodzielnie w Ustawieniach (Konto → Usuń konto). '
    'Dom, w którym są inni domownicy, przechodzi wtedy na jednego z nich.';
const termsChangesEn = 'You can now delete your account yourself in Settings (Account → Delete account). '
    'A home shared with other members is then handed over to one of them.';

class LegalSection {
  const LegalSection(this.title, this.paragraphs);
  final String title;
  final List<String> paragraphs;
}

class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.effectiveLabel,
    required this.intro,
    required this.sections,
  });
  final String title;
  final String effectiveLabel;
  final String intro;
  final List<LegalSection> sections;
}

/// Polska wersja dla `pl`, angielska dla pozostałych języków.
LegalDocument termsFor(String languageCode) =>
    languageCode == 'pl' ? termsPl : termsEn;

const termsPl = LegalDocument(
  title: 'Regulamin korzystania z aplikacji Sviniarski Systems',
  effectiveLabel: 'Obowiązuje od $termsVersionDate',
  intro:
      'Regulamin określa zasady korzystania z aplikacji Sviniarski Systems, '
      'w tym zasady świadczenia usług drogą elektroniczną w rozumieniu ustawy '
      'z dnia 18 lipca 2002 r. o świadczeniu usług drogą elektroniczną.',
  sections: [
    LegalSection('§1. Postanowienia ogólne', [
      'Usługodawcą jest Krzysztof Świniarski, działający pod nazwą Sviniarski & Co. '
          '(„Usługodawca”). Kontakt: $legalContactEmail.',
      'Aplikacja – oprogramowanie Sviniarski Systems dostępne w przeglądarce pod adresem '
          'systems.sviniarskico.com oraz jako aplikacja na urządzenia mobilne i komputery, '
          'wraz z serwerem pośredniczącym („Hub”).',
      'Użytkownik – osoba fizyczna, osoba prawna lub jednostka organizacyjna korzystająca z Aplikacji.',
      'Usługi zewnętrzne – platformy inteligentnego domu innych firm, w szczególności SUPLA '
          'i eWeLink, z którymi Użytkownik może połączyć Aplikację.',
      'Aplikacja jest obecnie udostępniana bezpłatnie, w fazie rozwojowej (beta). '
          'Zasady ewentualnych płatnych funkcji zostaną określone przed ich wprowadzeniem.',
    ]),
    LegalSection('§2. Zakres usług', [
      'Aplikacja umożliwia w szczególności: założenie i prowadzenie konta, tworzenie domów '
          'i zapraszanie do nich innych osób, łączenie kont w Usługach zewnętrznych, podgląd '
          'stanu i sterowanie urządzeniami, tworzenie pokoi i scen, przeglądanie historii '
          'zdarzeń oraz korzystanie z asystenta opartego na sztucznej inteligencji.',
      'Umowa o świadczenie usług zostaje zawarta z chwilą założenia konta i jest zawierana '
          'na czas nieokreślony.',
    ]),
    LegalSection('§3. Połączenie z SUPLA i eWeLink', [
      'Aplikacja łączy się z Usługami zewnętrznymi wyłącznie za pośrednictwem oficjalnych '
          'interfejsów programistycznych (API) udostępnianych przez ich operatorów: '
          'SUPLA Cloud API oraz eWeLink API (CoolKit Technologies).',
      'Połączenie następuje wyłącznie z inicjatywy Użytkownika i po jego autoryzacji na '
          'własnym koncie w danej Usłudze zewnętrznej (logowanie OAuth albo token wygenerowany '
          'przez Użytkownika). Aplikacja nie zna haseł Użytkownika do Usług zewnętrznych.',
      'Aplikacja nie obchodzi zabezpieczeń Usług zewnętrznych, nie korzysta z nieoficjalnych '
          'interfejsów i nie zawiera ani nie rozpowszechnia ich oprogramowania.',
      'Użytkownik może w każdej chwili odłączyć Usługę zewnętrzną w Aplikacji; dane dostępowe '
          'do niej są wtedy usuwane. Dostęp można też cofnąć w ustawieniach Usługi zewnętrznej.',
      'Korzystając z Usług zewnętrznych, Użytkownik podlega także ich regulaminom. '
          'Ich dostępność, działanie i zakres udostępnianych funkcji zależą od ich operatorów.',
      'Sviniarski Systems jest niezależnym produktem i nie jest powiązany z operatorami Usług '
          'zewnętrznych, nie jest przez nich sponsorowany ani zatwierdzony. Nazwy i logo SUPLA, '
          'eWeLink, SONOFF, Google i inne są znakami towarowymi ich właścicieli i są używane '
          'wyłącznie w celu wskazania usług, z którymi Aplikacja współpracuje.',
    ]),
    LegalSection('§4. Wymagania techniczne', [
      'Do korzystania z Aplikacji potrzebne są: urządzenie z dostępem do Internetu, aktualna '
          'przeglądarka internetowa albo obsługiwany system operacyjny, aktywny adres e-mail '
          'lub konto Google, a do sterowania urządzeniami – konto w Usłudze zewnętrznej.',
    ]),
    LegalSection('§5. Konto', [
      'Konto można założyć, podając adres e-mail i hasło, albo przez logowanie kontem Google. '
          'Z Aplikacji mogą korzystać osoby, które ukończyły 16 lat; osoby młodsze – za zgodą '
          'opiekuna prawnego.',
      'Użytkownik odpowiada za zachowanie w poufności swojego hasła i kodów weryfikacji '
          'dwuetapowej oraz za działania wykonane z jego konta. Zalecamy włączenie weryfikacji '
          'dwuetapowej.',
      'Właściciel domu decyduje, kogo zaprasza i jakie role nadaje członkom domu. Członkowie '
          'domu mogą sterować jego urządzeniami i widzą historię zdarzeń tego domu.',
    ]),
    LegalSection('§6. Zasady korzystania', [
      'Użytkownik zobowiązuje się korzystać z Aplikacji zgodnie z prawem, Regulaminem i dobrymi '
          'obyczajami, w szczególności nie dostarczać treści o charakterze bezprawnym '
          '(np. w nazwach, zdjęciach profilowych, wiadomościach do asystenta).',
      'Zabronione jest: próby uzyskania nieuprawnionego dostępu do kont, domów lub urządzeń '
          'innych osób, obchodzenie zabezpieczeń, nadmierne obciążanie Aplikacji (np. '
          'automatycznymi zapytaniami) oraz używanie Aplikacji do sterowania urządzeniami bez '
          'zgody ich właściciela.',
    ]),
    LegalSection('§7. Bezpieczeństwo sterowania urządzeniami', [
      'Aplikacja pozwala zdalnie sterować urządzeniami, takimi jak bramy, drzwi garażowe, '
          'rolety czy zasilanie. Przed uruchomieniem urządzenia, zwłaszcza bez widoku na nie, '
          'Użytkownik powinien upewnić się, że nie stworzy to zagrożenia dla ludzi, zwierząt '
          'ani mienia.',
      'Aplikacja nie jest systemem alarmowym, systemem bezpieczeństwa ani urządzeniem '
          'medycznym i nie powinna być jedynym sposobem obsługi urządzeń krytycznych.',
      'Asystent AI może błędnie zrozumieć polecenie. Użytkownik powinien sprawdzić, czy '
          'wykonane działanie jest zgodne z jego zamiarem.',
    ]),
    LegalSection('§8. Własność intelektualna', [
      'Aplikacja, w tym jej kod źródłowy, architektura, wygląd, interfejs, grafiki, logo '
          'oraz rozwiązania funkcjonalne, stanowi wyłączną własność Usługodawcy i jest '
          'chroniona prawem autorskim.',
      'Usługodawca udziela Użytkownikowi niewyłącznej, nieprzenoszalnej, odwołalnej licencji '
          'na korzystanie z Aplikacji wyłącznie w zakresie jej zwykłego przeznaczenia, na czas '
          'trwania umowy.',
      'Bez pisemnej zgody Usługodawcy zabronione jest kopiowanie, modyfikowanie, '
          'rozpowszechnianie, dekompilowanie lub odtwarzanie Aplikacji albo jej części oraz '
          'wykorzystywanie jej rozwiązań w innych produktach – z wyjątkiem przypadków, w których '
          'bezwzględnie obowiązujące przepisy prawa na to zezwalają.',
    ]),
    LegalSection('§9. Odpowiedzialność', [
      'Usługodawca dokłada starań, aby Aplikacja działała nieprzerwanie i bezpiecznie, '
          'jednak nie gwarantuje jej ciągłej dostępności. Możliwe są przerwy techniczne, '
          'w miarę możliwości zapowiadane z wyprzedzeniem.',
      'Usługodawca nie odpowiada za działanie, przerwy ani zmiany w Usługach zewnętrznych, '
          'za działanie samych urządzeń ani za skutki poleceń wydanych przez Użytkownika lub '
          'członków jego domu.',
      'Postanowienia Regulaminu nie wyłączają ani nie ograniczają odpowiedzialności '
          'Usługodawcy wobec konsumentów w zakresie, w jakim przepisy prawa nie pozwalają '
          'jej wyłączyć lub ograniczyć.',
    ]),
    LegalSection('§10. Dane osobowe', [
      'Administratorem danych osobowych Użytkowników jest Usługodawca. Dane przetwarzane są '
          'w celu świadczenia usług, zapewnienia bezpieczeństwa i kontaktu z Użytkownikiem, '
          'zgodnie z RODO. Szczegóły określa Polityka prywatności: $privacyPolicyUrl.',
      'Dane są przechowywane u zaufanych dostawców infrastruktury (m.in. Supabase, Cloudflare, '
          'Resend), z którymi Usługodawca ma umowy powierzenia przetwarzania danych.',
    ]),
    LegalSection('§11. Reklamacje', [
      'Reklamacje dotyczące działania Aplikacji można składać na adres $legalContactEmail, '
          'opisując problem i podając adres e-mail konta.',
      'Usługodawca rozpatruje reklamację w terminie 14 dni od jej otrzymania i odpowiada '
          'na adres e-mail, z którego ją wysłano.',
    ]),
    LegalSection('§12. Rozwiązanie umowy', [
      'Użytkownik może w każdej chwili zrezygnować z korzystania z Aplikacji i usunąć konto '
          'w Ustawieniach (Konto → Usuń konto) albo pisząc na adres $legalContactEmail. Konto i powiązane '
          'z nim dane zostaną usunięte, z wyjątkiem danych, które Usługodawca musi przechowywać na '
          'podstawie przepisów. Dom, w którym są inni domownicy, przechodzi na jednego z nich.',
      'Usługodawca może rozwiązać umowę z zachowaniem 14-dniowego okresu wypowiedzenia, '
          'a w przypadku rażącego naruszenia Regulaminu – ze skutkiem natychmiastowym, '
          'informując o tym Użytkownika e-mailem.',
    ]),
    LegalSection('§13. Zmiany Regulaminu i postanowienia końcowe', [
      'Usługodawca może zmienić Regulamin z ważnych przyczyn (np. zmiana przepisów, nowe '
          'funkcje, zmiana Usług zewnętrznych). O zmianie Użytkownik zostanie poinformowany '
          'co najmniej 14 dni przed jej wejściem w życie. Brak zgody na zmianę uprawnia do '
          'rozwiązania umowy.',
      'W sprawach nieuregulowanych stosuje się prawo polskie. Spory z konsumentami rozstrzygają '
          'sądy właściwe według przepisów ogólnych; konsument może też skorzystać z pozasądowych '
          'sposobów rozpatrywania reklamacji i dochodzenia roszczeń.',
    ]),
  ],
);

const termsEn = LegalDocument(
  title: 'Sviniarski Systems Terms of Use',
  effectiveLabel: 'Effective from $termsVersionDate',
  intro:
      'These Terms set out the rules for using the Sviniarski Systems application. '
      'This English version is a translation; in case of discrepancies, the Polish '
      'version prevails.',
  sections: [
    LegalSection('1. General provisions', [
      'The service provider is Krzysztof Świniarski, trading as Sviniarski & Co. '
          '(the "Provider"). Contact: $legalContactEmail.',
      'Application – the Sviniarski Systems software available in a web browser at '
          'systems.sviniarskico.com and as a mobile and desktop app, together with its '
          'intermediary server (the "Hub").',
      'User – any natural or legal person or organizational unit using the Application.',
      'External Services – smart-home platforms of other companies, in particular SUPLA '
          'and eWeLink, which the User may connect to the Application.',
      'The Application is currently provided free of charge, in a development (beta) phase. '
          'Terms for any paid features will be set out before they are introduced.',
    ]),
    LegalSection('2. Scope of services', [
      'The Application lets the User, in particular: create and manage an account, create '
          'homes and invite other people to them, connect External Service accounts, view the '
          'state of and control devices, create rooms and scenes, browse the event history and '
          'use an AI-based assistant.',
      'The agreement is concluded when the account is created and runs for an indefinite period.',
    ]),
    LegalSection('3. Connecting SUPLA and eWeLink', [
      'The Application connects to External Services only through the official application '
          'programming interfaces (APIs) published by their operators: the SUPLA Cloud API and '
          'the eWeLink API (CoolKit Technologies).',
      'A connection is made only at the User\'s initiative and after the User authorizes it with '
          'their own account in the External Service (OAuth sign-in or a token the User generates). '
          'The Application never learns the User\'s External Service passwords.',
      'The Application does not circumvent the security of External Services, does not use '
          'unofficial interfaces, and neither contains nor redistributes their software.',
      'The User can disconnect an External Service in the Application at any time; its access '
          'credentials are then deleted. Access can also be revoked in the External Service\'s settings.',
      'When using External Services the User is also bound by their terms. Their availability, '
          'operation and the features they expose depend on their operators.',
      'Sviniarski Systems is an independent product and is not affiliated with, sponsored or '
          'endorsed by the operators of External Services. SUPLA, eWeLink, SONOFF, Google and other '
          'names and logos are trademarks of their owners and are used only to identify the '
          'services the Application works with.',
    ]),
    LegalSection('4. Technical requirements', [
      'Using the Application requires a device with Internet access, an up-to-date web browser '
          'or a supported operating system, an active e-mail address or Google account and, to '
          'control devices, an account in an External Service.',
    ]),
    LegalSection('5. Account', [
      'An account can be created with an e-mail address and password or by signing in with Google. '
          'The Application may be used by people aged 16 or over; younger people only with the '
          'consent of a legal guardian.',
      'The User is responsible for keeping their password and two-step verification codes '
          'confidential and for actions taken from their account. We recommend turning on '
          'two-step verification.',
      'A home\'s owner decides whom to invite and which roles to give its members. Home members '
          'can control the home\'s devices and see its event history.',
    ]),
    LegalSection('6. Rules of use', [
      'The User agrees to use the Application in accordance with the law, these Terms and good '
          'practice, and in particular not to provide unlawful content (for example in names, '
          'profile pictures or messages to the assistant).',
      'It is forbidden to attempt unauthorized access to other people\'s accounts, homes or '
          'devices, to circumvent security measures, to overload the Application (for example '
          'with automated requests) or to control devices without their owner\'s consent.',
    ]),
    LegalSection('7. Safe device control', [
      'The Application lets the User control devices remotely, such as gates, garage doors, '
          'blinds or power. Before operating a device, especially without seeing it, the User '
          'should make sure this will not endanger people, animals or property.',
      'The Application is not an alarm system, a security system or a medical device and should '
          'not be the only way to operate critical devices.',
      'The AI assistant may misunderstand a request. The User should check that the action taken '
          'matches their intention.',
    ]),
    LegalSection('8. Intellectual property', [
      'The Application, including its source code, architecture, design, interface, graphics, '
          'logos and functional solutions, is the exclusive property of the Provider and is '
          'protected by copyright.',
      'The Provider grants the User a non-exclusive, non-transferable, revocable license to use '
          'the Application only for its ordinary purpose, for the duration of the agreement.',
      'Without the Provider\'s written consent, it is forbidden to copy, modify, distribute, '
          'decompile or reverse engineer the Application or any part of it, or to reuse its '
          'solutions in other products, except where mandatory law permits this.',
    ]),
    LegalSection('9. Liability', [
      'The Provider strives to keep the Application running continuously and securely but does '
          'not guarantee uninterrupted availability. Technical breaks may occur and will be '
          'announced in advance where possible.',
      'The Provider is not liable for the operation, outages or changes of External Services, '
          'for the operation of the devices themselves, or for the effects of commands given by '
          'the User or members of their home.',
      'Nothing in these Terms excludes or limits the Provider\'s liability towards consumers '
          'where the law does not allow it to be excluded or limited.',
    ]),
    LegalSection('10. Personal data', [
      'The Provider is the controller of Users\' personal data. Data is processed to provide the '
          'services, keep them secure and communicate with the User, in accordance with the GDPR. '
          'Details are set out in the Privacy Policy: $privacyPolicyUrl.',
      'Data is stored with trusted infrastructure providers (including Supabase, Cloudflare and '
          'Resend) under data processing agreements.',
    ]),
    LegalSection('11. Complaints', [
      'Complaints about the Application can be sent to $legalContactEmail, describing the problem '
          'and giving the account\'s e-mail address.',
      'The Provider handles a complaint within 14 days of receiving it and replies to the e-mail '
          'address it was sent from.',
    ]),
    LegalSection('12. Termination', [
      'The User may stop using the Application at any time and delete their account in Settings '
          '(Account → Delete account) or by writing to $legalContactEmail. A home shared with other members '
          'is handed over to one of them. The account and its data will be deleted, except data '
          'the Provider is required by law to keep.',
      'The Provider may terminate the agreement with 14 days\' notice or, in the event of a serious '
          'breach of these Terms, with immediate effect, informing the User by e-mail.',
    ]),
    LegalSection('13. Changes and final provisions', [
      'The Provider may change these Terms for valid reasons (for example changes in law, new '
          'features or changes in External Services). Users will be notified at least 14 days '
          'before a change takes effect. A User who does not accept the change may terminate the '
          'agreement.',
      'Polish law applies to matters not covered here. Disputes with consumers are resolved by '
          'the courts competent under general rules; consumers may also use out-of-court complaint '
          'and redress procedures.',
    ]),
  ],
);
