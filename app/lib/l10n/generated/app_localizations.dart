import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('de', 'AT'),
    Locale('de', 'CH'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'WuselWall'**
  String get appTitle;

  /// No description provided for @unexpectedError.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred'**
  String get unexpectedError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server. Check your network and try again.'**
  String get errorNetwork;

  /// No description provided for @errorAuth.
  ///
  /// In en, this message translates to:
  /// **'You are not signed in, or your session has expired.'**
  String get errorAuth;

  /// No description provided for @errorPermission.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to do that.'**
  String get errorPermission;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'That could not be found.'**
  String get errorNotFound;

  /// No description provided for @errorConflict.
  ///
  /// In en, this message translates to:
  /// **'That clashes with something that already exists.'**
  String get errorConflict;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'That input is not valid.'**
  String get errorValidation;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorUnknown;

  /// No description provided for @configMissing.
  ///
  /// In en, this message translates to:
  /// **'This build is missing its configuration: {missing}'**
  String configMissing(String missing);

  /// No description provided for @registerAdult.
  ///
  /// In en, this message translates to:
  /// **'Adult'**
  String get registerAdult;

  /// No description provided for @registerKid.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get registerKid;

  /// No description provided for @registerKiosk.
  ///
  /// In en, this message translates to:
  /// **'Wall display'**
  String get registerKiosk;

  /// No description provided for @systemTitle.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemTitle;

  /// No description provided for @systemBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get systemBuild;

  /// No description provided for @systemEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get systemEnvironment;

  /// No description provided for @systemBackendUrl.
  ///
  /// In en, this message translates to:
  /// **'Backend URL'**
  String get systemBackendUrl;

  /// No description provided for @systemConnectivity.
  ///
  /// In en, this message translates to:
  /// **'Connectivity'**
  String get systemConnectivity;

  /// No description provided for @systemNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get systemNetwork;

  /// No description provided for @systemOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get systemOnline;

  /// No description provided for @systemOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get systemOffline;

  /// No description provided for @systemUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get systemUnknown;

  /// No description provided for @systemBackend.
  ///
  /// In en, this message translates to:
  /// **'Backend'**
  String get systemBackend;

  /// No description provided for @systemStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get systemStatus;

  /// No description provided for @systemStatusOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get systemStatusOk;

  /// No description provided for @systemDbVersion.
  ///
  /// In en, this message translates to:
  /// **'Database version'**
  String get systemDbVersion;

  /// No description provided for @systemServerTime.
  ///
  /// In en, this message translates to:
  /// **'Server time'**
  String get systemServerTime;

  /// No description provided for @setupHeadline.
  ///
  /// In en, this message translates to:
  /// **'Welcome to WuselWall'**
  String get setupHeadline;

  /// No description provided for @setupOfflineWelcome.
  ///
  /// In en, this message translates to:
  /// **'You’re offline. Connect to the internet to sign in, accept an invitation, or connect a shared device. These options will be available when you reconnect.'**
  String get setupOfflineWelcome;

  /// No description provided for @doorTagline.
  ///
  /// In en, this message translates to:
  /// **'The family plan for the kitchen wall'**
  String get doorTagline;

  /// No description provided for @setupHouseholdAction.
  ///
  /// In en, this message translates to:
  /// **'Start a new family'**
  String get setupHouseholdAction;

  /// No description provided for @wizardTitle.
  ///
  /// In en, this message translates to:
  /// **'New household'**
  String get wizardTitle;

  /// No description provided for @wizardCreate.
  ///
  /// In en, this message translates to:
  /// **'Create household'**
  String get wizardCreate;

  /// No description provided for @fieldSetupToken.
  ///
  /// In en, this message translates to:
  /// **'Setup token'**
  String get fieldSetupToken;

  /// No description provided for @fieldHouseholdName.
  ///
  /// In en, this message translates to:
  /// **'Household name'**
  String get fieldHouseholdName;

  /// No description provided for @fieldYourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get fieldYourName;

  /// No description provided for @fieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get fieldEmail;

  /// No description provided for @fieldPassword.
  ///
  /// In en, this message translates to:
  /// **'Password (at least 10 characters)'**
  String get fieldPassword;

  /// No description provided for @fieldPasswordSimple.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get fieldPasswordSimple;

  /// No description provided for @fieldPin.
  ///
  /// In en, this message translates to:
  /// **'6-digit PIN'**
  String get fieldPin;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInAction;

  /// No description provided for @enrolTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect this device'**
  String get enrolTitle;

  /// No description provided for @enrolBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the code shown on a device that is already connected.'**
  String get enrolBody;

  /// No description provided for @enrolCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Enrolment code'**
  String get enrolCodeLabel;

  /// No description provided for @enrolAction.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get enrolAction;

  /// No description provided for @errSetupTokenInvalid.
  ///
  /// In en, this message translates to:
  /// **'The setup key is not valid.'**
  String get errSetupTokenInvalid;

  /// No description provided for @errSetupClosed.
  ///
  /// In en, this message translates to:
  /// **'This system is already connected.'**
  String get errSetupClosed;

  /// No description provided for @errPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'The password needs at least 10 characters.'**
  String get errPasswordTooShort;

  /// No description provided for @errPinFormat.
  ///
  /// In en, this message translates to:
  /// **'The PIN must be exactly 6 digits.'**
  String get errPinFormat;

  /// No description provided for @errCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired.'**
  String get errCodeInvalid;

  /// No description provided for @errGuardianRequired.
  ///
  /// In en, this message translates to:
  /// **'Only a parent can do that.'**
  String get errGuardianRequired;

  /// No description provided for @errDeviceRevoked.
  ///
  /// In en, this message translates to:
  /// **'This device has been blocked.'**
  String get errDeviceRevoked;

  /// No description provided for @errActorRequired.
  ///
  /// In en, this message translates to:
  /// **'Tap your name first.'**
  String get errActorRequired;

  /// No description provided for @errNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name.'**
  String get errNameRequired;

  /// No description provided for @errInvalidLogin.
  ///
  /// In en, this message translates to:
  /// **'Email or password is wrong.'**
  String get errInvalidLogin;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// Heading of the sheet that asks for a time of day with an hour wheel and a minute wheel, where the field has no name of its own
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeWheelTitle;

  /// Screen-reader name of the hour wheel
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get timeWheelHour;

  /// Screen-reader name of the minute wheel
  ///
  /// In en, this message translates to:
  /// **'Minute'**
  String get timeWheelMinute;

  /// Screen-reader name of the wheel that chooses before or after noon on a 12-hour clock
  ///
  /// In en, this message translates to:
  /// **'AM or PM'**
  String get timeWheelPeriod;

  /// Chip under the time wheels: on, the minute wheel shows every minute instead of steps of five
  ///
  /// In en, this message translates to:
  /// **'Every minute'**
  String get timeWheelExact;

  /// Button that takes the time chosen on the wheels
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get timeWheelDone;

  /// No description provided for @shoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get shoppingTitle;

  /// No description provided for @shoppingAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get shoppingAddHint;

  /// No description provided for @shoppingQuantityHint.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get shoppingQuantityHint;

  /// No description provided for @shoppingEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to buy'**
  String get shoppingEmpty;

  /// No description provided for @shoppingFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish shopping'**
  String get shoppingFinish;

  /// No description provided for @shoppingFinishConfirm.
  ///
  /// In en, this message translates to:
  /// **'Finish this trip? Ticked items are removed, the rest stays on the list.'**
  String get shoppingFinishConfirm;

  /// No description provided for @shoppingFinished.
  ///
  /// In en, this message translates to:
  /// **'{bought} bought, {left} carried over'**
  String shoppingFinished(int bought, int left);

  /// No description provided for @actingWho.
  ///
  /// In en, this message translates to:
  /// **'Who are you?'**
  String get actingWho;

  /// Label of the button a person taps on a shared device or the wall when they are done: the device belongs to nobody again.
  ///
  /// In en, this message translates to:
  /// **'{name} is done'**
  String actingDone(String name);

  /// No description provided for @pinTitle.
  ///
  /// In en, this message translates to:
  /// **'Parent PIN'**
  String get pinTitle;

  /// No description provided for @pinPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN for {name}'**
  String pinPrompt(String name);

  /// No description provided for @settingsPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings PIN'**
  String get settingsPinTitle;

  /// No description provided for @settingsPinMissing.
  ///
  /// In en, this message translates to:
  /// **'Set a six-digit PIN in Account & security on your own phone first.'**
  String get settingsPinMissing;

  /// No description provided for @settingsPinLocked.
  ///
  /// In en, this message translates to:
  /// **'PIN locked. Sign in on your own phone to reset it.'**
  String get settingsPinLocked;

  /// No description provided for @settingsPinServerUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update your family server to use your Settings PIN here.'**
  String get settingsPinServerUpdate;

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. {left} attempts left.'**
  String pinWrong(int left);

  /// No description provided for @pinBackoff.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment.'**
  String get pinBackoff;

  /// No description provided for @pinLocked.
  ///
  /// In en, this message translates to:
  /// **'PIN locked. A parent must sign in to unlock it.'**
  String get pinLocked;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get settingsMembers;

  /// No description provided for @settingsDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get settingsDevices;

  /// No description provided for @addMember.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get addMember;

  /// No description provided for @addMemberSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A child, or someone without an account of their own'**
  String get addMemberSubtitle;

  /// No description provided for @memberName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get memberName;

  /// No description provided for @roleGuardian.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get roleGuardian;

  /// No description provided for @roleMember.
  ///
  /// In en, this message translates to:
  /// **'Other adult'**
  String get roleMember;

  /// No description provided for @addDevice.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get addDevice;

  /// No description provided for @deviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get deviceLabel;

  /// No description provided for @createCode.
  ///
  /// In en, this message translates to:
  /// **'Create code'**
  String get createCode;

  /// No description provided for @enrolmentCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enrolment code'**
  String get enrolmentCodeTitle;

  /// No description provided for @enrolmentCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Enter this code on the new device within 10 minutes. It works once.'**
  String get enrolmentCodeHint;

  /// No description provided for @thisDevice.
  ///
  /// In en, this message translates to:
  /// **'this device'**
  String get thisDevice;

  /// No description provided for @deviceRevoked.
  ///
  /// In en, this message translates to:
  /// **'blocked'**
  String get deviceRevoked;

  /// No description provided for @revoke.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get revoke;

  /// No description provided for @revokeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Block \"{device}\"? It loses access immediately.'**
  String revokeConfirm(String device);

  /// No description provided for @signOutDevice.
  ///
  /// In en, this message translates to:
  /// **'Sign out this device'**
  String get signOutDevice;

  /// No description provided for @classPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get classPersonal;

  /// No description provided for @classShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get classShared;

  /// No description provided for @classSharedHint.
  ///
  /// In en, this message translates to:
  /// **'Several people use it: tap a name to switch.'**
  String get classSharedHint;

  /// No description provided for @classKiosk.
  ///
  /// In en, this message translates to:
  /// **'Wall display'**
  String get classKiosk;

  /// No description provided for @systemDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get systemDevice;

  /// No description provided for @systemRegister.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get systemRegister;

  /// No description provided for @systemEnrolled.
  ///
  /// In en, this message translates to:
  /// **'Enrolled'**
  String get systemEnrolled;

  /// No description provided for @errRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a few minutes and try again.'**
  String get errRateLimited;

  /// No description provided for @errMfaRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the code from your authenticator app first.'**
  String get errMfaRequired;

  /// No description provided for @scanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get scanQr;

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan the setup code'**
  String get scanTitle;

  /// No description provided for @enrolmentQrLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code for the enrolment code'**
  String get enrolmentQrLabel;

  /// No description provided for @mfaTitle.
  ///
  /// In en, this message translates to:
  /// **'Second factor'**
  String get mfaTitle;

  /// No description provided for @mfaBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code from your authenticator app.'**
  String get mfaBody;

  /// No description provided for @mfaCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get mfaCodeLabel;

  /// No description provided for @mfaVerify.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get mfaVerify;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Name this device'**
  String get registerTitle;

  /// No description provided for @registerBody.
  ///
  /// In en, this message translates to:
  /// **'{name}, this phone is new to the household. Give it a name so you can recognise (and block) it later.'**
  String registerBody(String name);

  /// No description provided for @registerDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s phone'**
  String registerDefaultLabel(String name);

  /// No description provided for @registerAction.
  ///
  /// In en, this message translates to:
  /// **'Use this device'**
  String get registerAction;

  /// No description provided for @signInPasskey.
  ///
  /// In en, this message translates to:
  /// **'Sign in with passkey'**
  String get signInPasskey;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @totpTitle.
  ///
  /// In en, this message translates to:
  /// **'Two-factor sign-in'**
  String get totpTitle;

  /// No description provided for @totpOn.
  ///
  /// In en, this message translates to:
  /// **'On: a code is needed at every sign-in.'**
  String get totpOn;

  /// No description provided for @totpOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get totpOff;

  /// No description provided for @totpEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get totpEnable;

  /// No description provided for @totpDisable.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get totpDisable;

  /// No description provided for @totpScanBody.
  ///
  /// In en, this message translates to:
  /// **'Scan this code with an authenticator app, then enter the 6-digit code it shows.'**
  String get totpScanBody;

  /// No description provided for @totpQrLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code for setting up the authenticator app'**
  String get totpQrLabel;

  /// No description provided for @passkeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Passkey'**
  String get passkeyTitle;

  /// No description provided for @passkeyBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in with fingerprint or face instead of a password.'**
  String get passkeyBody;

  /// No description provided for @passkeyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get passkeyAdd;

  /// No description provided for @passkeyAdded.
  ///
  /// In en, this message translates to:
  /// **'Passkey added.'**
  String get passkeyAdded;

  /// No description provided for @shoppingHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get shoppingHistory;

  /// No description provided for @shoppingHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No finished trips yet'**
  String get shoppingHistoryEmpty;

  /// No description provided for @shoppingSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search or add'**
  String get shoppingSearchHint;

  /// No description provided for @shoppingTilesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tiles appear here once you have bought something. Type a name to add an item.'**
  String get shoppingTilesEmpty;

  /// No description provided for @shoppingInTrolley.
  ///
  /// In en, this message translates to:
  /// **'In the trolley ({count})'**
  String shoppingInTrolley(int count);

  /// No description provided for @shoppingUncategorised.
  ///
  /// In en, this message translates to:
  /// **'Uncategorised'**
  String get shoppingUncategorised;

  /// No description provided for @shoppingNewList.
  ///
  /// In en, this message translates to:
  /// **'New list'**
  String get shoppingNewList;

  /// No description provided for @shoppingListName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get shoppingListName;

  /// No description provided for @shoppingListKind.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get shoppingListKind;

  /// No description provided for @shoppingKindSupermarket.
  ///
  /// In en, this message translates to:
  /// **'Supermarket'**
  String get shoppingKindSupermarket;

  /// No description provided for @shoppingKindDrugstore.
  ///
  /// In en, this message translates to:
  /// **'Drugstore'**
  String get shoppingKindDrugstore;

  /// No description provided for @shoppingKindHardware.
  ///
  /// In en, this message translates to:
  /// **'Hardware store'**
  String get shoppingKindHardware;

  /// No description provided for @shoppingKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get shoppingKindOther;

  /// No description provided for @shoppingMakeDefault.
  ///
  /// In en, this message translates to:
  /// **'Make default list'**
  String get shoppingMakeDefault;

  /// No description provided for @shoppingEditItem.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get shoppingEditItem;

  /// No description provided for @shoppingSpecHint.
  ///
  /// In en, this message translates to:
  /// **'Note, e.g. organic or 500 g'**
  String get shoppingSpecHint;

  /// No description provided for @shoppingCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get shoppingCategory;

  /// No description provided for @shoppingRemoveOne.
  ///
  /// In en, this message translates to:
  /// **'One less'**
  String get shoppingRemoveOne;

  /// No description provided for @shoppingRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get shoppingRemoveItem;

  /// No description provided for @shoppingItemRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String shoppingItemRemoved(String name);

  /// No description provided for @shoppingUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get shoppingUndo;

  /// No description provided for @errListExists.
  ///
  /// In en, this message translates to:
  /// **'A list with that name already exists.'**
  String get errListExists;

  /// No description provided for @errSpecTooLong.
  ///
  /// In en, this message translates to:
  /// **'That note is too long (40 characters at most).'**
  String get errSpecTooLong;

  /// No description provided for @errKioskForbidden.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be done on the wall display.'**
  String get errKioskForbidden;

  /// No description provided for @shoppingCat_produce.
  ///
  /// In en, this message translates to:
  /// **'Fruit & vegetables'**
  String get shoppingCat_produce;

  /// No description provided for @shoppingCat_bakery.
  ///
  /// In en, this message translates to:
  /// **'Bread & bakery'**
  String get shoppingCat_bakery;

  /// No description provided for @shoppingCat_dairy.
  ///
  /// In en, this message translates to:
  /// **'Dairy & cheese'**
  String get shoppingCat_dairy;

  /// No description provided for @shoppingCat_meat_fish.
  ///
  /// In en, this message translates to:
  /// **'Meat & fish'**
  String get shoppingCat_meat_fish;

  /// No description provided for @shoppingCat_pantry.
  ///
  /// In en, this message translates to:
  /// **'Pantry'**
  String get shoppingCat_pantry;

  /// Seeded shopping category: crisps, biscuits and the like
  ///
  /// In en, this message translates to:
  /// **'Snacks'**
  String get shoppingCat_snacks;

  /// No description provided for @shoppingCat_frozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get shoppingCat_frozen;

  /// No description provided for @shoppingCat_drinks.
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get shoppingCat_drinks;

  /// No description provided for @shoppingCat_household.
  ///
  /// In en, this message translates to:
  /// **'Household'**
  String get shoppingCat_household;

  /// No description provided for @shoppingCat_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get shoppingCat_other;

  /// No description provided for @shoppingCat_care.
  ///
  /// In en, this message translates to:
  /// **'Body care'**
  String get shoppingCat_care;

  /// No description provided for @shoppingCat_baby.
  ///
  /// In en, this message translates to:
  /// **'Baby & children'**
  String get shoppingCat_baby;

  /// No description provided for @shoppingCat_cleaning.
  ///
  /// In en, this message translates to:
  /// **'Cleaning'**
  String get shoppingCat_cleaning;

  /// No description provided for @shoppingCat_health.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get shoppingCat_health;

  /// No description provided for @shoppingCat_tools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get shoppingCat_tools;

  /// No description provided for @shoppingCat_screws.
  ///
  /// In en, this message translates to:
  /// **'Screws & fixings'**
  String get shoppingCat_screws;

  /// No description provided for @shoppingCat_electrical.
  ///
  /// In en, this message translates to:
  /// **'Electrical'**
  String get shoppingCat_electrical;

  /// No description provided for @shoppingCat_garden.
  ///
  /// In en, this message translates to:
  /// **'Garden'**
  String get shoppingCat_garden;

  /// No description provided for @shoppingCreateTile.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}”'**
  String shoppingCreateTile(String name);

  /// No description provided for @shoppingTileOnList.
  ///
  /// In en, this message translates to:
  /// **'Already on the list'**
  String get shoppingTileOnList;

  /// No description provided for @shoppingAddedBy.
  ///
  /// In en, this message translates to:
  /// **'Added by {name}'**
  String shoppingAddedBy(String name);

  /// No description provided for @pinChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Parent PIN'**
  String get pinChangeTitle;

  /// No description provided for @pinChangeBody.
  ///
  /// In en, this message translates to:
  /// **'Set a new 6-digit PIN. This also unlocks a PIN that was locked by too many wrong tries.'**
  String get pinChangeBody;

  /// No description provided for @pinChangeAction.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get pinChangeAction;

  /// No description provided for @pinChangeField.
  ///
  /// In en, this message translates to:
  /// **'New PIN (6 digits)'**
  String get pinChangeField;

  /// No description provided for @pinChanged.
  ///
  /// In en, this message translates to:
  /// **'PIN changed.'**
  String get pinChanged;

  /// No description provided for @shoppingTripItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String shoppingTripItems(int count);

  /// Banner while the offline outbox holds changes the server has not confirmed yet
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to be sent} other{{count} changes waiting to be sent}}'**
  String shoppingPending(int count);

  /// No description provided for @shoppingItemPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be sent'**
  String get shoppingItemPending;

  /// No description provided for @errCategoryNotFound.
  ///
  /// In en, this message translates to:
  /// **'That category no longer exists. The change was not saved.'**
  String get errCategoryNotFound;

  /// No description provided for @errNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'That name is too long.'**
  String get errNameTooLong;

  /// No description provided for @errActorInvalid.
  ///
  /// In en, this message translates to:
  /// **'That person is no longer part of the household. The change was not saved.'**
  String get errActorInvalid;

  /// No description provided for @doorEmail.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account'**
  String get doorEmail;

  /// No description provided for @doorOr.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get doorOr;

  /// No description provided for @errSignupDisabled.
  ///
  /// In en, this message translates to:
  /// **'There is no WuselWall account for this address yet. Ask your family for an invitation, or start a new family.'**
  String get errSignupDisabled;

  /// No description provided for @errEmailExists.
  ///
  /// In en, this message translates to:
  /// **'This email address already belongs to another account.'**
  String get errEmailExists;

  /// No description provided for @signInMethodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-in'**
  String get signInMethodsTitle;

  /// No description provided for @signInMethodEmail.
  ///
  /// In en, this message translates to:
  /// **'Email code'**
  String get signInMethodEmail;

  /// No description provided for @boardWeekNumber.
  ///
  /// In en, this message translates to:
  /// **'Week {week}'**
  String boardWeekNumber(int week);

  /// No description provided for @boardToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get boardToday;

  /// No description provided for @boardNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get boardNow;

  /// No description provided for @boardNextUp.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get boardNextUp;

  /// No description provided for @boardThen.
  ///
  /// In en, this message translates to:
  /// **'then'**
  String get boardThen;

  /// No description provided for @boardInMinutes.
  ///
  /// In en, this message translates to:
  /// **'in {minutes} min'**
  String boardInMinutes(int minutes);

  /// No description provided for @boardInHours.
  ///
  /// In en, this message translates to:
  /// **'in {hours} h {minutes} min'**
  String boardInHours(int hours, int minutes);

  /// No description provided for @boardNothingMoreToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing else planned today'**
  String get boardNothingMoreToday;

  /// No description provided for @boardLastUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'last updated {time}'**
  String boardLastUpdatedAt(String time);

  /// No description provided for @boardOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection – this is the last known plan.'**
  String get boardOffline;

  /// No description provided for @boardLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the week …'**
  String get boardLoading;

  /// No description provided for @boardZoneWhere.
  ///
  /// In en, this message translates to:
  /// **'Who is where'**
  String get boardZoneWhere;

  /// No description provided for @boardZoneMeal.
  ///
  /// In en, this message translates to:
  /// **'Hot meal'**
  String get boardZoneMeal;

  /// No description provided for @boardMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get boardMorning;

  /// No description provided for @boardAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get boardAfternoon;

  /// No description provided for @boardEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get boardEvening;

  /// No description provided for @boardUntil.
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String boardUntil(String time);

  /// No description provided for @boardFrom.
  ///
  /// In en, this message translates to:
  /// **'from {time}'**
  String boardFrom(String time);

  /// No description provided for @boardAllDay.
  ///
  /// In en, this message translates to:
  /// **'all day'**
  String get boardAllDay;

  /// No description provided for @boardMoreEvents.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+1 more} other{+{count} more}}'**
  String boardMoreEvents(int count);

  /// No description provided for @boardMoreCount.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String boardMoreCount(int count);

  /// No description provided for @boardNoSchool.
  ///
  /// In en, this message translates to:
  /// **'free'**
  String get boardNoSchool;

  /// Wall board, a child's row: a school's own day off whose name does not fit the narrow day column (e.g. a floating holiday).
  ///
  /// In en, this message translates to:
  /// **'no school'**
  String get boardSchoolOff;

  /// No description provided for @boardCareUntil.
  ///
  /// In en, this message translates to:
  /// **'{label} until {time}'**
  String boardCareUntil(String label, String time);

  /// No description provided for @boardCareDefault.
  ///
  /// In en, this message translates to:
  /// **'Care'**
  String get boardCareDefault;

  /// No description provided for @boardBusyUntil.
  ///
  /// In en, this message translates to:
  /// **'Meetings until {time}'**
  String boardBusyUntil(String time);

  /// No description provided for @boardMealLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get boardMealLunch;

  /// No description provided for @boardMealDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get boardMealDinner;

  /// No description provided for @boardMealNothingPlanned.
  ///
  /// In en, this message translates to:
  /// **'nothing planned'**
  String get boardMealNothingPlanned;

  /// No description provided for @boardMealCook.
  ///
  /// In en, this message translates to:
  /// **'{name} cooks'**
  String boardMealCook(String name);

  /// No description provided for @boardMealGuests.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{+1 guest} other{+{count} guests}}'**
  String boardMealGuests(int count);

  /// No description provided for @boardEating.
  ///
  /// In en, this message translates to:
  /// **'{name} is eating'**
  String boardEating(String name);

  /// No description provided for @boardNotEating.
  ///
  /// In en, this message translates to:
  /// **'{name} is not eating'**
  String boardNotEating(String name);

  /// No description provided for @boardOpenToday.
  ///
  /// In en, this message translates to:
  /// **'Open today'**
  String get boardOpenToday;

  /// No description provided for @boardAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done today'**
  String get boardAllDone;

  /// No description provided for @boardShoppingList.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get boardShoppingList;

  /// No description provided for @boardNightMode.
  ///
  /// In en, this message translates to:
  /// **'Night view'**
  String get boardNightMode;

  /// No description provided for @boardBackToWeek.
  ///
  /// In en, this message translates to:
  /// **'Back to the week'**
  String get boardBackToWeek;

  /// No description provided for @boardShoppingAskAdult.
  ///
  /// In en, this message translates to:
  /// **'The shopping list is for the grown-ups. Tap your name.'**
  String get boardShoppingAskAdult;

  /// No description provided for @boardTentative.
  ///
  /// In en, this message translates to:
  /// **'not certain yet'**
  String get boardTentative;

  /// No description provided for @boardNoAppointments.
  ///
  /// In en, this message translates to:
  /// **'No appointments'**
  String get boardNoAppointments;

  /// No description provided for @boardSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get boardSchool;

  /// No description provided for @boardSchoolSpan.
  ///
  /// In en, this message translates to:
  /// **'School {span}'**
  String boardSchoolSpan(String span);

  /// No description provided for @boardNoSchoolToday.
  ///
  /// In en, this message translates to:
  /// **'No school'**
  String get boardNoSchoolToday;

  /// No description provided for @boardWeekend.
  ///
  /// In en, this message translates to:
  /// **'Weekend'**
  String get boardWeekend;

  /// No description provided for @boardWeekOf.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s week'**
  String boardWeekOf(String name);

  /// No description provided for @boardTimetableTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s timetable'**
  String boardTimetableTitle(String name);

  /// No description provided for @boardClass.
  ///
  /// In en, this message translates to:
  /// **'Class {label}'**
  String boardClass(String label);

  /// No description provided for @boardPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period {index}'**
  String boardPeriod(int index);

  /// No description provided for @boardBreak.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get boardBreak;

  /// No description provided for @boardLessonOver.
  ///
  /// In en, this message translates to:
  /// **'over'**
  String get boardLessonOver;

  /// No description provided for @boardLessonNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get boardLessonNow;

  /// No description provided for @boardLessonCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get boardLessonCancelled;

  /// No description provided for @boardLessonSubstituted.
  ///
  /// In en, this message translates to:
  /// **'Substitute'**
  String get boardLessonSubstituted;

  /// No description provided for @boardLessonRoomChange.
  ///
  /// In en, this message translates to:
  /// **'Room change'**
  String get boardLessonRoomChange;

  /// No description provided for @boardLessonExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra'**
  String get boardLessonExtra;

  /// No description provided for @boardPackTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Pack for tomorrow: {items}'**
  String boardPackTomorrow(String items);

  /// No description provided for @boardPackToday.
  ///
  /// In en, this message translates to:
  /// **'Pack for today: {items}'**
  String boardPackToday(String items);

  /// No description provided for @boardWholeWeek.
  ///
  /// In en, this message translates to:
  /// **'The whole week'**
  String get boardWholeWeek;

  /// No description provided for @boardMealWeek.
  ///
  /// In en, this message translates to:
  /// **'This week\'s meals'**
  String get boardMealWeek;

  /// No description provided for @boardBaseline.
  ///
  /// In en, this message translates to:
  /// **'Usually: {label}'**
  String boardBaseline(String label);

  /// No description provided for @boardNoDeviation.
  ///
  /// In en, this message translates to:
  /// **'as usual'**
  String get boardNoDeviation;

  /// No description provided for @boardCooking.
  ///
  /// In en, this message translates to:
  /// **'Cooking'**
  String get boardCooking;

  /// No description provided for @boardAppointmentsOf.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get boardAppointmentsOf;

  /// No description provided for @boardTasksOf.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s tasks'**
  String boardTasksOf(String name);

  /// No description provided for @boardTasksComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Tasks are not shown here.'**
  String get boardTasksComingSoon;

  /// No description provided for @presenceWorking.
  ///
  /// In en, this message translates to:
  /// **'At work'**
  String get presenceWorking;

  /// No description provided for @presenceHomeOffice.
  ///
  /// In en, this message translates to:
  /// **'Home office'**
  String get presenceHomeOffice;

  /// No description provided for @presenceTravel.
  ///
  /// In en, this message translates to:
  /// **'Travelling'**
  String get presenceTravel;

  /// No description provided for @presenceAway.
  ///
  /// In en, this message translates to:
  /// **'Away'**
  String get presenceAway;

  /// No description provided for @presenceOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get presenceOff;

  /// No description provided for @presenceChildcare.
  ///
  /// In en, this message translates to:
  /// **'Childcare'**
  String get presenceChildcare;

  /// No description provided for @errSettingInvalid.
  ///
  /// In en, this message translates to:
  /// **'That value is outside the allowed range.'**
  String get errSettingInvalid;

  /// No description provided for @errSettingUnknown.
  ///
  /// In en, this message translates to:
  /// **'That setting does not exist.'**
  String get errSettingUnknown;

  /// No description provided for @errSettingTarget.
  ///
  /// In en, this message translates to:
  /// **'That setting cannot be changed for this person or device.'**
  String get errSettingTarget;

  /// No description provided for @settingPickPersonFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose who you are first. Your own settings appear here then.'**
  String get settingPickPersonFirst;

  /// No description provided for @settingIsDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get settingIsDefault;

  /// No description provided for @settingIsCustom.
  ///
  /// In en, this message translates to:
  /// **'Customised'**
  String get settingIsCustom;

  /// No description provided for @settingReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get settingReset;

  /// No description provided for @settingOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingOn;

  /// No description provided for @settingOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingOff;

  /// No description provided for @settingFrom.
  ///
  /// In en, this message translates to:
  /// **'from'**
  String get settingFrom;

  /// No description provided for @settingTo.
  ///
  /// In en, this message translates to:
  /// **'to'**
  String get settingTo;

  /// No description provided for @settingIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get settingIncrease;

  /// No description provided for @settingDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get settingDecrease;

  /// No description provided for @settingDayPartsMorningEnds.
  ///
  /// In en, this message translates to:
  /// **'Morning until'**
  String get settingDayPartsMorningEnds;

  /// No description provided for @settingDayPartsEveningStarts.
  ///
  /// In en, this message translates to:
  /// **'Evening from'**
  String get settingDayPartsEveningStarts;

  /// No description provided for @settingUnitPoints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point} other{{count} points}}'**
  String settingUnitPoints(int count);

  /// No description provided for @settingUnitMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String settingUnitMinutes(int count);

  /// No description provided for @settingUnitSeconds.
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String settingUnitSeconds(int count);

  /// No description provided for @settingValueName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get settingValueName;

  /// No description provided for @settingValueInitial.
  ///
  /// In en, this message translates to:
  /// **'Initial'**
  String get settingValueInitial;

  /// No description provided for @settingValueDuty.
  ///
  /// In en, this message translates to:
  /// **'Duty'**
  String get settingValueDuty;

  /// No description provided for @settingValueBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get settingValueBonus;

  /// No description provided for @settingValueRequired.
  ///
  /// In en, this message translates to:
  /// **'Approval'**
  String get settingValueRequired;

  /// No description provided for @settingValueSelfServe.
  ///
  /// In en, this message translates to:
  /// **'Self-serve'**
  String get settingValueSelfServe;

  /// No description provided for @settingValueWholeFamily.
  ///
  /// In en, this message translates to:
  /// **'Whole family'**
  String get settingValueWholeFamily;

  /// No description provided for @settingValueAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get settingValueAll;

  /// No description provided for @settingValueNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get settingValueNone;

  /// No description provided for @settingValueLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get settingValueLunch;

  /// No description provided for @settingValueDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get settingValueDinner;

  /// No description provided for @settingBoardMemberLabelTitle.
  ///
  /// In en, this message translates to:
  /// **'Names on the board'**
  String get settingBoardMemberLabelTitle;

  /// No description provided for @settingBoardMemberLabelHelp.
  ///
  /// In en, this message translates to:
  /// **'A name reads better than an initial from two metres. Pick initials if visitors are often in the kitchen.'**
  String get settingBoardMemberLabelHelp;

  /// No description provided for @settingTasksDutyPointsTitle.
  ///
  /// In en, this message translates to:
  /// **'Points for a duty'**
  String get settingTasksDutyPointsTitle;

  /// No description provided for @settingTasksDutyPointsHelp.
  ///
  /// In en, this message translates to:
  /// **'Duties are expected of everyone, so they earn little or nothing. The streak is their reward.'**
  String get settingTasksDutyPointsHelp;

  /// No description provided for @settingTasksBonusPointsTitle.
  ///
  /// In en, this message translates to:
  /// **'Points for a bonus task'**
  String get settingTasksBonusPointsTitle;

  /// No description provided for @settingTasksBonusPointsHelp.
  ///
  /// In en, this message translates to:
  /// **'One bonus task buys the cheapest starter reward, so a younger child gets there within days.'**
  String get settingTasksBonusPointsHelp;

  /// No description provided for @settingTasksKindTitle.
  ///
  /// In en, this message translates to:
  /// **'New tasks are'**
  String get settingTasksKindTitle;

  /// No description provided for @settingTasksKindHelp.
  ///
  /// In en, this message translates to:
  /// **'A new chore is a duty unless someone deliberately makes it a bonus.'**
  String get settingTasksKindHelp;

  /// No description provided for @settingTasksVerificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Parents check chores'**
  String get settingTasksVerificationTitle;

  /// No description provided for @settingTasksVerificationHelp.
  ///
  /// In en, this message translates to:
  /// **'Checking turns every chore into an inspection, so use it only for valuable bonus tasks.'**
  String get settingTasksVerificationHelp;

  /// No description provided for @settingTasksJokersTitle.
  ///
  /// In en, this message translates to:
  /// **'Streak jokers per month'**
  String get settingTasksJokersTitle;

  /// No description provided for @settingTasksJokersHelp.
  ///
  /// In en, this message translates to:
  /// **'A joker keeps a streak alive on a missed day, so one sick day does not wipe out a three-week streak.'**
  String get settingTasksJokersHelp;

  /// No description provided for @settingTasksRewardApprovalTitle.
  ///
  /// In en, this message translates to:
  /// **'Rewards need approval'**
  String get settingTasksRewardApprovalTitle;

  /// No description provided for @settingTasksRewardApprovalHelp.
  ///
  /// In en, this message translates to:
  /// **'A parent approves each redemption with the PIN. Self-serve suits only trivial rewards.'**
  String get settingTasksRewardApprovalHelp;

  /// No description provided for @settingCalendarMembersEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Children edit their own events'**
  String get settingCalendarMembersEditTitle;

  /// No description provided for @settingCalendarMembersEditHelp.
  ///
  /// In en, this message translates to:
  /// **'Children create and edit events they attend themselves. Deleting someone else\'s event stays with the parents.'**
  String get settingCalendarMembersEditHelp;

  /// No description provided for @settingCalendarKeyDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'New events on the kitchen wall'**
  String get settingCalendarKeyDefaultTitle;

  /// No description provided for @settingCalendarKeyDefaultHelp.
  ///
  /// In en, this message translates to:
  /// **'Decides which new events appear on the kitchen wall without anyone ticking the box.'**
  String get settingCalendarKeyDefaultHelp;

  /// No description provided for @settingSchoolReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Children report timetable changes'**
  String get settingSchoolReportTitle;

  /// No description provided for @settingSchoolReportHelp.
  ///
  /// In en, this message translates to:
  /// **'Only parents maintain the timetable. With this on, a child can report a cancelled lesson for a parent to confirm.'**
  String get settingSchoolReportHelp;

  /// No description provided for @settingSchoolEquipmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Equipment hint for tomorrow'**
  String get settingSchoolEquipmentTitle;

  /// No description provided for @settingSchoolEquipmentHelp.
  ///
  /// In en, this message translates to:
  /// **'Shows what to bring tomorrow, such as sports kit, from tomorrow\'s subjects.'**
  String get settingSchoolEquipmentHelp;

  /// No description provided for @settingMealsSchoolDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Warm meal on school days'**
  String get settingMealsSchoolDayTitle;

  /// No description provided for @settingMealsSchoolDayHelp.
  ///
  /// In en, this message translates to:
  /// **'The warm meal on the kitchen wall. Both on means two warm meals, both off means none. On school days children often eat lunch at school or at after-school care.'**
  String get settingMealsSchoolDayHelp;

  /// No description provided for @settingMealsFreeDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Warm meal on free days'**
  String get settingMealsFreeDayTitle;

  /// No description provided for @settingMealsFreeDayHelp.
  ///
  /// In en, this message translates to:
  /// **'For weekends and holidays.'**
  String get settingMealsFreeDayHelp;

  /// No description provided for @settingMealsAwayTitle.
  ///
  /// In en, this message translates to:
  /// **'Away means not eating'**
  String get settingMealsAwayTitle;

  /// No description provided for @settingMealsAwayHelp.
  ///
  /// In en, this message translates to:
  /// **'Travelling or away over a meal\'s time marks that person as not eating, so most days need no input.'**
  String get settingMealsAwayHelp;

  /// No description provided for @settingMealsCareCutoffTitle.
  ///
  /// In en, this message translates to:
  /// **'Lunch cut-off for care'**
  String get settingMealsCareCutoffTitle;

  /// No description provided for @settingMealsCareCutoffHelp.
  ///
  /// In en, this message translates to:
  /// **'A child whose care runs past this time is out for lunch.'**
  String get settingMealsCareCutoffHelp;

  /// No description provided for @settingBoardRolloverTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen wall moves on'**
  String get settingBoardRolloverTitle;

  /// No description provided for @settingBoardRolloverHelp.
  ///
  /// In en, this message translates to:
  /// **'When the wall moves on to the coming week.'**
  String get settingBoardRolloverHelp;

  /// No description provided for @settingBoardDayPartsTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning, afternoon, evening'**
  String get settingBoardDayPartsTitle;

  /// No description provided for @settingBoardDayPartsHelp.
  ///
  /// In en, this message translates to:
  /// **'Where the day splits into morning, afternoon and evening on the board.'**
  String get settingBoardDayPartsHelp;

  /// No description provided for @settingDeviceNightHoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Night theme hours'**
  String get settingDeviceNightHoursTitle;

  /// No description provided for @settingDeviceNightHoursHelp.
  ///
  /// In en, this message translates to:
  /// **'When the wall display switches to its night colours.'**
  String get settingDeviceNightHoursHelp;

  /// No description provided for @settingDeviceIdleRevertTitle.
  ///
  /// In en, this message translates to:
  /// **'Back to the wall after'**
  String get settingDeviceIdleRevertTitle;

  /// No description provided for @settingDeviceIdleRevertHelp.
  ///
  /// In en, this message translates to:
  /// **'How long an opened profile or detail view stays open before the display goes back to the wall.'**
  String get settingDeviceIdleRevertHelp;

  /// No description provided for @settingMemberCompletionSoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound when a chore is ticked'**
  String get settingMemberCompletionSoundTitle;

  /// No description provided for @settingMemberCompletionSoundHelp.
  ///
  /// In en, this message translates to:
  /// **'Ticking a chore off makes a short sound. Switch it off if you do not want it.'**
  String get settingMemberCompletionSoundHelp;

  /// No description provided for @settingCalendarTentativeTitle.
  ///
  /// In en, this message translates to:
  /// **'Check uncertain events at'**
  String get settingCalendarTentativeTitle;

  /// No description provided for @settingCalendarTentativeHelp.
  ///
  /// In en, this message translates to:
  /// **'Asks whether a tentative entry is happening, so it does not stay uncertain until it starts.'**
  String get settingCalendarTentativeHelp;

  /// No description provided for @settingNotifyMorningTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning summary'**
  String get settingNotifyMorningTitle;

  /// No description provided for @settingNotifyMorningHelp.
  ///
  /// In en, this message translates to:
  /// **'Today\'s tasks and events for you. Pending redemptions appear here for parents.'**
  String get settingNotifyMorningHelp;

  /// No description provided for @settingNotifyEventReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder before events'**
  String get settingNotifyEventReminderTitle;

  /// No description provided for @settingNotifyEventReminderHelp.
  ///
  /// In en, this message translates to:
  /// **'A notification before an event starts. An event with a reminder of its own uses that one.'**
  String get settingNotifyEventReminderHelp;

  /// No description provided for @settingNotifyTaskVerifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'When a chore is verified'**
  String get settingNotifyTaskVerifiedTitle;

  /// No description provided for @settingNotifyTaskVerifiedHelp.
  ///
  /// In en, this message translates to:
  /// **'A notification when a parent checks a chore and its points are credited.'**
  String get settingNotifyTaskVerifiedHelp;

  /// No description provided for @settingNotifyRedemptionTitle.
  ///
  /// In en, this message translates to:
  /// **'When a reward is requested'**
  String get settingNotifyRedemptionTitle;

  /// No description provided for @settingNotifyRedemptionHelp.
  ///
  /// In en, this message translates to:
  /// **'An immediate notification when a child asks for a reward.'**
  String get settingNotifyRedemptionHelp;

  /// Care end next to notable lessons on the wall, e.g. 'Hort 15'
  ///
  /// In en, this message translates to:
  /// **'{label} {time}'**
  String boardCareShort(String label, String time);

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendarTitle;

  /// No description provided for @calendarDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get calendarDay;

  /// No description provided for @calendarThreeDays.
  ///
  /// In en, this message translates to:
  /// **'3 days'**
  String get calendarThreeDays;

  /// No description provided for @calendarWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get calendarWeek;

  /// No description provided for @calendarPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get calendarPrevious;

  /// No description provided for @calendarNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get calendarNext;

  /// No description provided for @calendarChooseView.
  ///
  /// In en, this message translates to:
  /// **'Calendar view'**
  String get calendarChooseView;

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarChildDays.
  ///
  /// In en, this message translates to:
  /// **'Today and the next three days'**
  String get calendarChildDays;

  /// No description provided for @calendarRange.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String calendarRange(String from, String to);

  /// No description provided for @calendarNewEvent.
  ///
  /// In en, this message translates to:
  /// **'New event'**
  String get calendarNewEvent;

  /// No description provided for @calendarEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned'**
  String get calendarEmpty;

  /// No description provided for @calendarEditorPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'The event editor is not available here.'**
  String get calendarEditorPlaceholder;

  /// No description provided for @eventEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit event'**
  String get eventEditTitle;

  /// No description provided for @eventTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get eventTitleLabel;

  /// No description provided for @eventTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title.'**
  String get eventTitleRequired;

  /// Screen-reader label of the small list under a text field that proposes what the family entered before.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestFieldOptions;

  /// No description provided for @eventKindAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get eventKindAppointment;

  /// No description provided for @eventKindPresence.
  ///
  /// In en, this message translates to:
  /// **'Presence'**
  String get eventKindPresence;

  /// No description provided for @eventPresenceState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get eventPresenceState;

  /// No description provided for @eventPresenceStateRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a state.'**
  String get eventPresenceStateRequired;

  /// No description provided for @eventAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get eventAllDay;

  /// No description provided for @eventStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get eventStarts;

  /// No description provided for @eventEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get eventEnds;

  /// No description provided for @eventEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end must be after the start.'**
  String get eventEndBeforeStart;

  /// No description provided for @eventReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder before'**
  String get eventReminder;

  /// No description provided for @eventReminderNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get eventReminderNone;

  /// No description provided for @eventReminderMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes'**
  String eventReminderMinutes(int count);

  /// No description provided for @eventReminderHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String eventReminderHours(int count);

  /// No description provided for @eventReminderDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String eventReminderDays(int count);

  /// No description provided for @eventReminderWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week} other{{count} weeks}}'**
  String eventReminderWeeks(int count);

  /// No description provided for @eventReminderHelp.
  ///
  /// In en, this message translates to:
  /// **'Everyone the event is for gets it on their own phone, if reminders are on there.'**
  String get eventReminderHelp;

  /// No description provided for @eventReminderAllDayHelp.
  ///
  /// In en, this message translates to:
  /// **'An all-day event reminds at {time}. Everyone it is for gets the reminder on their own phone, if reminders are on there.'**
  String eventReminderAllDayHelp(String time);

  /// No description provided for @eventAttendees.
  ///
  /// In en, this message translates to:
  /// **'Who'**
  String get eventAttendees;

  /// No description provided for @eventAttendeesWholeFamily.
  ///
  /// In en, this message translates to:
  /// **'Nobody picked: this is for the whole family.'**
  String get eventAttendeesWholeFamily;

  /// No description provided for @eventLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get eventLocation;

  /// No description provided for @eventNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get eventNotes;

  /// No description provided for @eventTentative.
  ///
  /// In en, this message translates to:
  /// **'Not sure yet'**
  String get eventTentative;

  /// No description provided for @eventKeyDisplay.
  ///
  /// In en, this message translates to:
  /// **'Show on the kitchen display'**
  String get eventKeyDisplay;

  /// No description provided for @eventKeyDisplayOn.
  ///
  /// In en, this message translates to:
  /// **'This event shows on the kitchen display.'**
  String get eventKeyDisplayOn;

  /// No description provided for @eventKeyDisplayOff.
  ///
  /// In en, this message translates to:
  /// **'This event won’t show on the kitchen display.'**
  String get eventKeyDisplayOff;

  /// No description provided for @eventKeyDisplayOffWholeFamily.
  ///
  /// In en, this message translates to:
  /// **'This event won’t show on the kitchen display. Events for the whole family show there on their own.'**
  String get eventKeyDisplayOffWholeFamily;

  /// No description provided for @eventRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get eventRepeat;

  /// No description provided for @eventRepeatNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get eventRepeatNever;

  /// No description provided for @eventRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get eventRepeatDaily;

  /// No description provided for @eventRepeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get eventRepeatWeekly;

  /// No description provided for @eventRepeatBiweekly.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get eventRepeatBiweekly;

  /// No description provided for @eventRepeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get eventRepeatMonthly;

  /// No description provided for @eventRepeatSpecificDays.
  ///
  /// In en, this message translates to:
  /// **'Specific days (shift plan)'**
  String get eventRepeatSpecificDays;

  /// No description provided for @eventRepeatMonthlyDay.
  ///
  /// In en, this message translates to:
  /// **'on the {day}.'**
  String eventRepeatMonthlyDay(int day);

  /// No description provided for @eventRepeatMonthlyNth.
  ///
  /// In en, this message translates to:
  /// **'the {n}. {weekday} of the month'**
  String eventRepeatMonthlyNth(int n, String weekday);

  /// No description provided for @eventRepeatMonthlyLast.
  ///
  /// In en, this message translates to:
  /// **'the last {weekday}'**
  String eventRepeatMonthlyLast(String weekday);

  /// No description provided for @eventRepeatDays.
  ///
  /// In en, this message translates to:
  /// **'On these days'**
  String get eventRepeatDays;

  /// No description provided for @eventRepeatEnds.
  ///
  /// In en, this message translates to:
  /// **'Repeat ends'**
  String get eventRepeatEnds;

  /// No description provided for @eventRepeatUntil.
  ///
  /// In en, this message translates to:
  /// **'on a date'**
  String get eventRepeatUntil;

  /// No description provided for @eventRepeatCount.
  ///
  /// In en, this message translates to:
  /// **'after {count} times'**
  String eventRepeatCount(int count);

  /// No description provided for @eventDaysPicked.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String eventDaysPicked(int count);

  /// No description provided for @eventDienstplanHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap the days that count. The start day is always included.'**
  String get eventDienstplanHelp;

  /// No description provided for @eventCustomRule.
  ///
  /// In en, this message translates to:
  /// **'Custom rule'**
  String get eventCustomRule;

  /// No description provided for @eventCustomRuleHelp.
  ///
  /// In en, this message translates to:
  /// **'This repeat pattern cannot be edited here. It stays as it is.'**
  String get eventCustomRuleHelp;

  /// No description provided for @eventWeekdaysRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one weekday.'**
  String get eventWeekdaysRequired;

  /// No description provided for @eventDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this event?'**
  String get eventDeleteConfirm;

  /// No description provided for @eventScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Which events?'**
  String get eventScopeTitle;

  /// No description provided for @eventScopeDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete which events?'**
  String get eventScopeDeleteTitle;

  /// No description provided for @eventScopeThis.
  ///
  /// In en, this message translates to:
  /// **'Only this event'**
  String get eventScopeThis;

  /// No description provided for @eventScopeSeries.
  ///
  /// In en, this message translates to:
  /// **'All events in the series'**
  String get eventScopeSeries;

  /// No description provided for @eventShare.
  ///
  /// In en, this message translates to:
  /// **'Share event'**
  String get eventShare;

  /// No description provided for @eventShareHelp.
  ///
  /// In en, this message translates to:
  /// **'Makes a calendar file and hands it to an app on this device, for example your messenger or mail. The others open it in their own calendar.'**
  String get eventShareHelp;

  /// No description provided for @eventShareSent.
  ///
  /// In en, this message translates to:
  /// **'This is sent'**
  String get eventShareSent;

  /// No description provided for @eventShareNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent: who takes part, your family’s name and everything else in your calendar.'**
  String get eventShareNotSent;

  /// No description provided for @eventShareIncludeNote.
  ///
  /// In en, this message translates to:
  /// **'Include the notes'**
  String get eventShareIncludeNote;

  /// No description provided for @eventShareReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder for the recipients'**
  String get eventShareReminder;

  /// No description provided for @eventShareReminderHelp.
  ///
  /// In en, this message translates to:
  /// **'Their calendar app shows it. Some apps ask first or leave it out.'**
  String get eventShareReminderHelp;

  /// No description provided for @eventShareReminderNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get eventShareReminderNone;

  /// No description provided for @eventShareReminderHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour before'**
  String get eventShareReminderHour;

  /// No description provided for @eventShareReminderDay.
  ///
  /// In en, this message translates to:
  /// **'The day before'**
  String get eventShareReminderDay;

  /// No description provided for @eventShareSeriesNote.
  ///
  /// In en, this message translates to:
  /// **'Dates of the series that you moved individually are sent at their usual time.'**
  String get eventShareSeriesNote;

  /// No description provided for @eventShareSend.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get eventShareSend;

  /// No description provided for @eventImportTile.
  ///
  /// In en, this message translates to:
  /// **'From a file'**
  String get eventImportTile;

  /// No description provided for @eventImportTileHelp.
  ///
  /// In en, this message translates to:
  /// **'A calendar file (.ics) somebody sent you'**
  String get eventImportTileHelp;

  /// No description provided for @eventImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Add appointment'**
  String get eventImportTitle;

  /// No description provided for @eventImportIntro.
  ///
  /// In en, this message translates to:
  /// **'Somebody sent you this appointment. Check it, then add it to your family calendar. It becomes your own copy.'**
  String get eventImportIntro;

  /// No description provided for @eventImportAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to the calendar'**
  String get eventImportAdd;

  /// No description provided for @eventImportUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update the appointment'**
  String get eventImportUpdate;

  /// No description provided for @eventImportExisting.
  ///
  /// In en, this message translates to:
  /// **'You already added this appointment. The file replaces its title, time, place and notes.'**
  String get eventImportExisting;

  /// No description provided for @eventImportOwn.
  ///
  /// In en, this message translates to:
  /// **'This appointment is already in your calendar: it is your own.'**
  String get eventImportOwn;

  /// No description provided for @eventImportOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the appointment'**
  String get eventImportOpen;

  /// No description provided for @eventImportRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get eventImportRepeats;

  /// No description provided for @eventImportRepeatDropped.
  ///
  /// In en, this message translates to:
  /// **'The file repeats in a way WuselWall cannot store. Only the first date is added.'**
  String get eventImportRepeatDropped;

  /// No description provided for @eventImportAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to the calendar.'**
  String get eventImportAdded;

  /// No description provided for @eventImportUpdated.
  ///
  /// In en, this message translates to:
  /// **'Appointment updated.'**
  String get eventImportUpdated;

  /// No description provided for @eventImportTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is too large for one appointment.'**
  String get eventImportTooLarge;

  /// No description provided for @eventImportNotAnEvent.
  ///
  /// In en, this message translates to:
  /// **'This file holds no appointment that can be read.'**
  String get eventImportNotAnEvent;

  /// No description provided for @eventImportSeveral.
  ///
  /// In en, this message translates to:
  /// **'This file holds several appointments. Only a file with one appointment can be added here.'**
  String get eventImportSeveral;

  /// No description provided for @eventImportCancelled.
  ///
  /// In en, this message translates to:
  /// **'The sender cancelled this appointment.'**
  String get eventImportCancelled;

  /// No description provided for @eventImportParentsOnly.
  ///
  /// In en, this message translates to:
  /// **'Only a parent can add an appointment from a file, on their own device.'**
  String get eventImportParentsOnly;

  /// No description provided for @eventImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened.'**
  String get eventImportUnreadable;

  /// No description provided for @errEventInvalid.
  ///
  /// In en, this message translates to:
  /// **'This event is not valid.'**
  String get errEventInvalid;

  /// No description provided for @errRruleInvalid.
  ///
  /// In en, this message translates to:
  /// **'This repeat pattern cannot be saved.'**
  String get errRruleInvalid;

  /// No description provided for @errAttendeeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Someone you chose does not belong to this household.'**
  String get errAttendeeInvalid;

  /// No description provided for @errEventNotFound.
  ///
  /// In en, this message translates to:
  /// **'This event no longer exists.'**
  String get errEventNotFound;

  /// No description provided for @scheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Timetable'**
  String get scheduleTitle;

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksTitle;

  /// No description provided for @mealsTitle.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get mealsTitle;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'This page is not available.'**
  String get comingSoon;

  /// No description provided for @mealsWeekRange.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String mealsWeekRange(String from, String to);

  /// No description provided for @mealsPrevWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get mealsPrevWeek;

  /// No description provided for @mealsNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get mealsNextWeek;

  /// No description provided for @mealsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get mealsThisWeek;

  /// No description provided for @mealsRecipes.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get mealsRecipes;

  /// No description provided for @mealsFillShopping.
  ///
  /// In en, this message translates to:
  /// **'Fill shopping list'**
  String get mealsFillShopping;

  /// No description provided for @mealsSlotBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get mealsSlotBreakfast;

  /// No description provided for @mealsSlotLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get mealsSlotLunch;

  /// No description provided for @mealsSlotDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get mealsSlotDinner;

  /// No description provided for @mealsSlotSnack.
  ///
  /// In en, this message translates to:
  /// **'Snack'**
  String get mealsSlotSnack;

  /// No description provided for @mealsNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned yet'**
  String get mealsNothingYet;

  /// No description provided for @mealsAddOther.
  ///
  /// In en, this message translates to:
  /// **'Add meal'**
  String get mealsAddOther;

  /// No description provided for @mealsDragHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press a meal and drop it on another day to move it.'**
  String get mealsDragHint;

  /// No description provided for @mealsEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal on {day}'**
  String mealsEditTitle(String day);

  /// No description provided for @mealsFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Dish or note'**
  String get mealsFieldLabel;

  /// No description provided for @mealsFieldHint.
  ///
  /// In en, this message translates to:
  /// **'Pizza, leftovers, a recipe name …'**
  String get mealsFieldHint;

  /// No description provided for @mealsSuggestionHelp.
  ///
  /// In en, this message translates to:
  /// **'Matching recipes. Tap one to use it; its ingredients then go on the shopping list.'**
  String get mealsSuggestionHelp;

  /// No description provided for @mealsServings.
  ///
  /// In en, this message translates to:
  /// **'Servings'**
  String get mealsServings;

  /// No description provided for @mealsCook.
  ///
  /// In en, this message translates to:
  /// **'Cooks'**
  String get mealsCook;

  /// No description provided for @mealsCookNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get mealsCookNobody;

  /// No description provided for @mealsTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get mealsTime;

  /// No description provided for @mealsTimeNone.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get mealsTimeNone;

  /// No description provided for @mealsGuests.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get mealsGuests;

  /// No description provided for @mealsEatingTitle.
  ///
  /// In en, this message translates to:
  /// **'Who is eating'**
  String get mealsEatingTitle;

  /// No description provided for @mealsEatingHelp.
  ///
  /// In en, this message translates to:
  /// **'Someone who is away or travelling over the meal, or who is at after-school care past the cut-off, is switched off automatically. Set it by hand only when that is not true.'**
  String get mealsEatingHelp;

  /// No description provided for @mealsEatingAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get mealsEatingAuto;

  /// No description provided for @mealsEatingYes.
  ///
  /// In en, this message translates to:
  /// **'Eating'**
  String get mealsEatingYes;

  /// No description provided for @mealsEatingNo.
  ///
  /// In en, this message translates to:
  /// **'Not eating'**
  String get mealsEatingNo;

  /// No description provided for @mealsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete meal'**
  String get mealsDelete;

  /// No description provided for @mealsPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Fill shopping list'**
  String get mealsPreviewTitle;

  /// No description provided for @mealsPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to add. Free-text meals have no ingredients; recipes put theirs on the list.'**
  String get mealsPreviewEmpty;

  /// No description provided for @mealsPreviewOnList.
  ///
  /// In en, this message translates to:
  /// **'Already on the list'**
  String get mealsPreviewOnList;

  /// No description provided for @mealsPreviewFor.
  ///
  /// In en, this message translates to:
  /// **'For {meals}'**
  String mealsPreviewFor(String meals);

  /// No description provided for @mealsPreviewAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {count, plural, =0{nothing} =1{1 item} other{{count} items}}'**
  String mealsPreviewAdd(int count);

  /// No description provided for @mealsPreviewAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item added to the shopping list} other{{count} items added to the shopping list}}'**
  String mealsPreviewAdded(int count);

  /// No description provided for @mealsRecipesTitle.
  ///
  /// In en, this message translates to:
  /// **'Recipes'**
  String get mealsRecipesTitle;

  /// No description provided for @mealsRecipeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search recipes'**
  String get mealsRecipeSearch;

  /// No description provided for @mealsRecipesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recipes yet. A dish name is enough for a meal; a recipe adds its ingredients to the shopping list.'**
  String get mealsRecipesEmpty;

  /// No description provided for @mealsRecipeNew.
  ///
  /// In en, this message translates to:
  /// **'New recipe'**
  String get mealsRecipeNew;

  /// No description provided for @mealsRecipeOpen.
  ///
  /// In en, this message translates to:
  /// **'View recipe'**
  String get mealsRecipeOpen;

  /// No description provided for @mealsRecipeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit recipe'**
  String get mealsRecipeEdit;

  /// No description provided for @mealsRecipeTitleField.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get mealsRecipeTitleField;

  /// No description provided for @mealsIngredients.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get mealsIngredients;

  /// No description provided for @mealsIngredientName.
  ///
  /// In en, this message translates to:
  /// **'Ingredient'**
  String get mealsIngredientName;

  /// No description provided for @mealsIngredientQuantity.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get mealsIngredientQuantity;

  /// No description provided for @mealsIngredientUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get mealsIngredientUnit;

  /// No description provided for @mealsIngredientNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get mealsIngredientNote;

  /// No description provided for @mealsIngredientAdd.
  ///
  /// In en, this message translates to:
  /// **'Add ingredient'**
  String get mealsIngredientAdd;

  /// No description provided for @mealsIngredientRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove ingredient'**
  String get mealsIngredientRemove;

  /// No description provided for @mealsIngredientMove.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get mealsIngredientMove;

  /// No description provided for @mealsNoIngredients.
  ///
  /// In en, this message translates to:
  /// **'No ingredients listed.'**
  String get mealsNoIngredients;

  /// No description provided for @mealsSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get mealsSteps;

  /// No description provided for @mealsStepsHint.
  ///
  /// In en, this message translates to:
  /// **'One step per line'**
  String get mealsStepsHint;

  /// No description provided for @mealsTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get mealsTags;

  /// No description provided for @mealsTagsHint.
  ///
  /// In en, this message translates to:
  /// **'Separated by commas, e.g. quick, vegetarian'**
  String get mealsTagsHint;

  /// No description provided for @mealsSourceUrl.
  ///
  /// In en, this message translates to:
  /// **'Source link'**
  String get mealsSourceUrl;

  /// No description provided for @mealsSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get mealsSource;

  /// No description provided for @mealsRecipeSave.
  ///
  /// In en, this message translates to:
  /// **'Save recipe'**
  String get mealsRecipeSave;

  /// No description provided for @mealsRecipeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete recipe'**
  String get mealsRecipeDelete;

  /// No description provided for @mealsRecipeDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”? Meals that use it keep their name.'**
  String mealsRecipeDeleteConfirm(String title);

  /// No description provided for @mealsRecipeTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'A recipe needs a title.'**
  String get mealsRecipeTitleRequired;

  /// No description provided for @mealsKioskHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a dot to change who is eating'**
  String get mealsKioskHint;

  /// No description provided for @errMealInvalid.
  ///
  /// In en, this message translates to:
  /// **'That meal could not be saved. Check the entry and try again.'**
  String get errMealInvalid;

  /// No description provided for @schoolSetupCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up the school'**
  String get schoolSetupCardTitle;

  /// No description provided for @schoolSetupCardBody.
  ///
  /// In en, this message translates to:
  /// **'Add the school. Bell times and subjects are proposed; then enter the timetable or read it in.'**
  String get schoolSetupCardBody;

  /// No description provided for @schoolSetupAction.
  ///
  /// In en, this message translates to:
  /// **'Set up school'**
  String get schoolSetupAction;

  /// No description provided for @schoolEnterTimetableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the timetable'**
  String get schoolEnterTimetableTitle;

  /// No description provided for @schoolEnterTimetableBody.
  ///
  /// In en, this message translates to:
  /// **'{name} has no timetable for the week shown yet.'**
  String schoolEnterTimetableBody(String name);

  /// No description provided for @schoolEnterTimetableAction.
  ///
  /// In en, this message translates to:
  /// **'Enter timetable'**
  String get schoolEnterTimetableAction;

  /// No description provided for @schoolNoChildren.
  ///
  /// In en, this message translates to:
  /// **'No child in the household yet.'**
  String get schoolNoChildren;

  /// No description provided for @schoolEditSchool.
  ///
  /// In en, this message translates to:
  /// **'Edit school'**
  String get schoolEditSchool;

  /// No description provided for @schoolEditTimetable.
  ///
  /// In en, this message translates to:
  /// **'Edit timetable'**
  String get schoolEditTimetable;

  /// No description provided for @schoolPrevWeek.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get schoolPrevWeek;

  /// No description provided for @schoolNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get schoolNextWeek;

  /// No description provided for @schoolThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get schoolThisWeek;

  /// No description provided for @schoolWeekLabel.
  ///
  /// In en, this message translates to:
  /// **'Week {week} · {from} – {to}'**
  String schoolWeekLabel(int week, String from, String to);

  /// No description provided for @schoolChooseChild.
  ///
  /// In en, this message translates to:
  /// **'Choose child'**
  String get schoolChooseChild;

  /// No description provided for @schoolHolidayBand.
  ///
  /// In en, this message translates to:
  /// **'{name} · {range}'**
  String schoolHolidayBand(String name, String range);

  /// No description provided for @schoolNoLessonsToday.
  ///
  /// In en, this message translates to:
  /// **'No lessons'**
  String get schoolNoLessonsToday;

  /// No description provided for @schoolPackTomorrowNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing to pack for tomorrow.'**
  String get schoolPackTomorrowNone;

  /// No description provided for @schoolLessonActions.
  ///
  /// In en, this message translates to:
  /// **'{subject}, {day}, {period}'**
  String schoolLessonActions(String subject, String day, String period);

  /// No description provided for @schoolCancelLesson.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get schoolCancelLesson;

  /// No description provided for @schoolSubstitute.
  ///
  /// In en, this message translates to:
  /// **'Substitute'**
  String get schoolSubstitute;

  /// No description provided for @schoolRoomChange.
  ///
  /// In en, this message translates to:
  /// **'Room changed'**
  String get schoolRoomChange;

  /// No description provided for @schoolResetException.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get schoolResetException;

  /// No description provided for @schoolPickSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get schoolPickSubject;

  /// No description provided for @schoolSearchSubject.
  ///
  /// In en, this message translates to:
  /// **'Find subject'**
  String get schoolSearchSubject;

  /// No description provided for @schoolTeacher.
  ///
  /// In en, this message translates to:
  /// **'Teacher'**
  String get schoolTeacher;

  /// No description provided for @schoolNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get schoolNote;

  /// No description provided for @schoolRoom.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get schoolRoom;

  /// No description provided for @schoolApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get schoolApply;

  /// No description provided for @schoolSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get schoolSaved;

  /// No description provided for @schoolNoSubjects.
  ///
  /// In en, this message translates to:
  /// **'No subjects yet. Add them in the school setup.'**
  String get schoolNoSubjects;

  /// No description provided for @schoolSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get schoolSetupTitle;

  /// No description provided for @schoolSectionSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get schoolSectionSchool;

  /// No description provided for @schoolName.
  ///
  /// In en, this message translates to:
  /// **'Name of the school'**
  String get schoolName;

  /// No description provided for @schoolBellTimes.
  ///
  /// In en, this message translates to:
  /// **'Bell times'**
  String get schoolBellTimes;

  /// No description provided for @schoolAddLesson.
  ///
  /// In en, this message translates to:
  /// **'Add lesson'**
  String get schoolAddLesson;

  /// No description provided for @schoolAddBreak.
  ///
  /// In en, this message translates to:
  /// **'Add break'**
  String get schoolAddBreak;

  /// No description provided for @schoolBellTimesHelp.
  ///
  /// In en, this message translates to:
  /// **'The times of a school day: lessons, breaks, and named slots such as “Arrival” that are not lessons. Every child at this school shares them.'**
  String get schoolBellTimesHelp;

  /// No description provided for @schoolAddNamedSlot.
  ///
  /// In en, this message translates to:
  /// **'Add named slot'**
  String get schoolAddNamedSlot;

  /// No description provided for @schoolSlotName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get schoolSlotName;

  /// No description provided for @schoolSlotNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Arrival'**
  String get schoolSlotNameHint;

  /// No description provided for @schoolSlotsTooMany.
  ///
  /// In en, this message translates to:
  /// **'A school has at most {count} lessons and named slots, and {count} breaks.'**
  String schoolSlotsTooMany(int count);

  /// No description provided for @schoolRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get schoolRemove;

  /// No description provided for @schoolStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get schoolStart;

  /// No description provided for @schoolEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get schoolEnd;

  /// No description provided for @schoolTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get schoolTerms;

  /// No description provided for @schoolAddTerm.
  ///
  /// In en, this message translates to:
  /// **'Add term'**
  String get schoolAddTerm;

  /// No description provided for @schoolTermEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit term'**
  String get schoolTermEdit;

  /// No description provided for @schoolTermNew.
  ///
  /// In en, this message translates to:
  /// **'New term'**
  String get schoolTermNew;

  /// No description provided for @schoolTermName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get schoolTermName;

  /// No description provided for @schoolTermNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. School year 2026/27 or 1st half-year'**
  String get schoolTermNameHint;

  /// No description provided for @schoolFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get schoolFrom;

  /// No description provided for @schoolTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get schoolTo;

  /// No description provided for @schoolTermPickDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get schoolTermPickDate;

  /// No description provided for @schoolTermEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'Ends before it starts'**
  String get schoolTermEndBeforeStart;

  /// No description provided for @schoolTermMustCoverWeek.
  ///
  /// In en, this message translates to:
  /// **'Must include the week shown ({week})'**
  String schoolTermMustCoverWeek(String week);

  /// No description provided for @schoolAbWeeks.
  ///
  /// In en, this message translates to:
  /// **'A and B weeks'**
  String get schoolAbWeeks;

  /// No description provided for @schoolAbWeeksHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on if the timetable alternates between two weeks.'**
  String get schoolAbWeeksHint;

  /// No description provided for @schoolAbWeek.
  ///
  /// In en, this message translates to:
  /// **'Calendar week of an A week'**
  String get schoolAbWeek;

  /// No description provided for @schoolAbWeekHint.
  ///
  /// In en, this message translates to:
  /// **'Week number, for example 43. From there the weeks alternate: B, A, B, …'**
  String get schoolAbWeekHint;

  /// No description provided for @schoolAbWeekShown.
  ///
  /// In en, this message translates to:
  /// **'The week shown is calendar week {week}.'**
  String schoolAbWeekShown(int week);

  /// No description provided for @schoolAbWeekInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a week number from 1 to 53'**
  String get schoolAbWeekInvalid;

  /// No description provided for @schoolCurrent.
  ///
  /// In en, this message translates to:
  /// **'current'**
  String get schoolCurrent;

  /// No description provided for @schoolCurrentTerm.
  ///
  /// In en, this message translates to:
  /// **'Current term'**
  String get schoolCurrentTerm;

  /// No description provided for @schoolCurrentTermHint.
  ///
  /// In en, this message translates to:
  /// **'Marks the term you are in now. Only one per school.'**
  String get schoolCurrentTermHint;

  /// No description provided for @schoolSubjects.
  ///
  /// In en, this message translates to:
  /// **'Subjects'**
  String get schoolSubjects;

  /// No description provided for @schoolAddSubject.
  ///
  /// In en, this message translates to:
  /// **'Add subject'**
  String get schoolAddSubject;

  /// No description provided for @schoolSubjectEdit.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get schoolSubjectEdit;

  /// No description provided for @schoolSubjectShort.
  ///
  /// In en, this message translates to:
  /// **'Short name'**
  String get schoolSubjectShort;

  /// No description provided for @schoolTint.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get schoolTint;

  /// No description provided for @schoolEquipment.
  ///
  /// In en, this message translates to:
  /// **'Things to bring'**
  String get schoolEquipment;

  /// No description provided for @schoolNotable.
  ///
  /// In en, this message translates to:
  /// **'Show on the wall'**
  String get schoolNotable;

  /// No description provided for @schoolSubjectInUse.
  ///
  /// In en, this message translates to:
  /// **'This subject is still in a timetable. Remove it there first.'**
  String get schoolSubjectInUse;

  /// No description provided for @schoolInvalid.
  ///
  /// In en, this message translates to:
  /// **'These details do not fit together.'**
  String get schoolInvalid;

  /// No description provided for @schoolHolidays.
  ///
  /// In en, this message translates to:
  /// **'Holidays and free days'**
  String get schoolHolidays;

  /// No description provided for @settingsHolidaysSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import them or enter them by hand'**
  String get settingsHolidaysSubtitle;

  /// No description provided for @schoolAddHoliday.
  ///
  /// In en, this message translates to:
  /// **'Add holiday'**
  String get schoolAddHoliday;

  /// No description provided for @schoolHolidayEdit.
  ///
  /// In en, this message translates to:
  /// **'Holiday'**
  String get schoolHolidayEdit;

  /// No description provided for @schoolHolidayName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get schoolHolidayName;

  /// No description provided for @schoolEditorClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get schoolEditorClass;

  /// No description provided for @schoolWeekCycle.
  ///
  /// In en, this message translates to:
  /// **'Week rhythm'**
  String get schoolWeekCycle;

  /// No description provided for @schoolCycleWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get schoolCycleWeekly;

  /// No description provided for @schoolCycleAb.
  ///
  /// In en, this message translates to:
  /// **'A/B weeks'**
  String get schoolCycleAb;

  /// No description provided for @schoolParityAll.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get schoolParityAll;

  /// No description provided for @schoolParityA.
  ///
  /// In en, this message translates to:
  /// **'A week'**
  String get schoolParityA;

  /// No description provided for @schoolParityB.
  ///
  /// In en, this message translates to:
  /// **'B week'**
  String get schoolParityB;

  /// No description provided for @schoolClearDay.
  ///
  /// In en, this message translates to:
  /// **'Clear day'**
  String get schoolClearDay;

  /// No description provided for @schoolClearCell.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get schoolClearCell;

  /// No description provided for @schoolCopyFrom.
  ///
  /// In en, this message translates to:
  /// **'Copy from…'**
  String get schoolCopyFrom;

  /// No description provided for @schoolCopyPick.
  ///
  /// In en, this message translates to:
  /// **'Copy timetable from'**
  String get schoolCopyPick;

  /// No description provided for @schoolCareRows.
  ///
  /// In en, this message translates to:
  /// **'After school care'**
  String get schoolCareRows;

  /// No description provided for @schoolAddCare.
  ///
  /// In en, this message translates to:
  /// **'Add care'**
  String get schoolAddCare;

  /// No description provided for @schoolCareTitle.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get schoolCareTitle;

  /// No description provided for @schoolCareDays.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get schoolCareDays;

  /// No description provided for @schoolSaveTimetable.
  ///
  /// In en, this message translates to:
  /// **'Save timetable'**
  String get schoolSaveTimetable;

  /// No description provided for @schoolWeekdayPick.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get schoolWeekdayPick;

  /// No description provided for @feedTitle.
  ///
  /// In en, this message translates to:
  /// **'Share the family calendar'**
  String get feedTitle;

  /// No description provided for @feedSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Read-only, in Outlook or on an iPhone'**
  String get feedSettingsSubtitle;

  /// No description provided for @feedNew.
  ///
  /// In en, this message translates to:
  /// **'New subscription'**
  String get feedNew;

  /// No description provided for @feedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No subscriptions yet. A subscription shows appointments in Outlook or on an iPhone, read-only.'**
  String get feedEmpty;

  /// No description provided for @feedRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get feedRevoked;

  /// No description provided for @feedNeverFetched.
  ///
  /// In en, this message translates to:
  /// **'Never fetched'**
  String get feedNeverFetched;

  /// No description provided for @feedLastFetched.
  ///
  /// In en, this message translates to:
  /// **'Last fetched: {when}'**
  String feedLastFetched(String when);

  /// No description provided for @feedAgoJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get feedAgoJustNow;

  /// No description provided for @feedAgoMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String feedAgoMinutes(int count);

  /// No description provided for @feedAgoHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String feedAgoHours(int count);

  /// No description provided for @feedAgoDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String feedAgoDays(int count);

  /// No description provided for @feedFetchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{fetched once} other{fetched {count} times}}'**
  String feedFetchCount(int count);

  /// No description provided for @feedSummaryAppointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get feedSummaryAppointments;

  /// No description provided for @feedSummaryPresence.
  ///
  /// In en, this message translates to:
  /// **'Presence'**
  String get feedSummaryPresence;

  /// No description provided for @feedSummaryEveryone.
  ///
  /// In en, this message translates to:
  /// **'All members'**
  String get feedSummaryEveryone;

  /// No description provided for @feedSummarySchoolDay.
  ///
  /// In en, this message translates to:
  /// **'School day'**
  String get feedSummarySchoolDay;

  /// No description provided for @feedSummarySchoolLessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get feedSummarySchoolLessons;

  /// No description provided for @feedWhoseTitle.
  ///
  /// In en, this message translates to:
  /// **'Whose events'**
  String get feedWhoseTitle;

  /// No description provided for @feedWhoseHelp.
  ///
  /// In en, this message translates to:
  /// **'Nothing selected: everyone'**
  String get feedWhoseHelp;

  /// No description provided for @feedLabelField.
  ///
  /// In en, this message translates to:
  /// **'Subscription name'**
  String get feedLabelField;

  /// No description provided for @feedLabelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. work laptop Outlook'**
  String get feedLabelHint;

  /// No description provided for @feedWhatTitle.
  ///
  /// In en, this message translates to:
  /// **'What'**
  String get feedWhatTitle;

  /// No description provided for @feedKindPresenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Presence'**
  String get feedKindPresenceTitle;

  /// No description provided for @feedPresenceHint.
  ///
  /// In en, this message translates to:
  /// **'Shows who is where and when (work, home office, off …). Better left off for work devices and children.'**
  String get feedPresenceHint;

  /// No description provided for @feedSchoolTitle.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get feedSchoolTitle;

  /// No description provided for @feedSchoolOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get feedSchoolOff;

  /// No description provided for @feedSchoolHint.
  ///
  /// In en, this message translates to:
  /// **'School days as one all-day entry, or every lesson.'**
  String get feedSchoolHint;

  /// No description provided for @feedCreate.
  ///
  /// In en, this message translates to:
  /// **'Create subscription'**
  String get feedCreate;

  /// No description provided for @feedUrlTitle.
  ///
  /// In en, this message translates to:
  /// **'Subscription address'**
  String get feedUrlTitle;

  /// No description provided for @feedUrlOnce.
  ///
  /// In en, this message translates to:
  /// **'This address is shown only once. Anyone who has it can see the events, so treat it like a password.'**
  String get feedUrlOnce;

  /// No description provided for @feedCopyUrl.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get feedCopyUrl;

  /// No description provided for @feedCopyWebcal.
  ///
  /// In en, this message translates to:
  /// **'Copy webcal link'**
  String get feedCopyWebcal;

  /// No description provided for @feedWebcalLabel.
  ///
  /// In en, this message translates to:
  /// **'webcal link (opens the iPhone dialog)'**
  String get feedWebcalLabel;

  /// No description provided for @feedCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied.'**
  String get feedCopied;

  /// No description provided for @feedQrLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code with the subscription address'**
  String get feedQrLabel;

  /// No description provided for @feedHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How to subscribe'**
  String get feedHowTitle;

  /// No description provided for @feedHowOutlook.
  ///
  /// In en, this message translates to:
  /// **'Outlook on the web: Calendar → Add calendar → Subscribe from web → paste the address → name it “Family”.'**
  String get feedHowOutlook;

  /// No description provided for @feedHowIphone.
  ///
  /// In en, this message translates to:
  /// **'iPhone: Settings → Apps → Calendar → Accounts → Add Account → Other → Add Subscribed Calendar → paste the address. Or tap the webcal link.'**
  String get feedHowIphone;

  /// No description provided for @feedRevokeAction.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get feedRevokeAction;

  /// No description provided for @feedRevokeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Revoke “{label}”? It stops receiving events at once.'**
  String feedRevokeConfirm(String label);

  /// No description provided for @baselineTitle.
  ///
  /// In en, this message translates to:
  /// **'Usual week'**
  String get baselineTitle;

  /// No description provided for @baselineSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Where everyone usually is, day by day'**
  String get baselineSettingsSubtitle;

  /// No description provided for @baselineHelp.
  ///
  /// In en, this message translates to:
  /// **'Where you usually are on each day of the week. Only deviations get entered, so a normal week stays empty.'**
  String get baselineHelp;

  /// No description provided for @baselineNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing set'**
  String get baselineNone;

  /// No description provided for @baselineLabelField.
  ///
  /// In en, this message translates to:
  /// **'Own label (optional)'**
  String get baselineLabelField;

  /// No description provided for @baselineLabelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. at home'**
  String get baselineLabelHint;

  /// No description provided for @baselineSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get baselineSaved;

  /// No description provided for @usualCopyMonday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday to Friday like Monday'**
  String get usualCopyMonday;

  /// No description provided for @usualDayTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} on {weekday}'**
  String usualDayTitle(String name, String weekday);

  /// No description provided for @usualDayApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get usualDayApply;

  /// No description provided for @usualWholeDay.
  ///
  /// In en, this message translates to:
  /// **'Whole day'**
  String get usualWholeDay;

  /// No description provided for @usualSlots.
  ///
  /// In en, this message translates to:
  /// **'Time slots'**
  String get usualSlots;

  /// No description provided for @usualSlotState.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get usualSlotState;

  /// No description provided for @usualSlotFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get usualSlotFrom;

  /// No description provided for @usualSlotUntil.
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get usualSlotUntil;

  /// No description provided for @usualAddSlot.
  ///
  /// In en, this message translates to:
  /// **'Add time slot'**
  String get usualAddSlot;

  /// No description provided for @usualRemoveSlot.
  ///
  /// In en, this message translates to:
  /// **'Remove time slot'**
  String get usualRemoveSlot;

  /// No description provided for @usualSlotsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Each time slot ends after it starts, and slots do not overlap.'**
  String get usualSlotsInvalid;

  /// No description provided for @usualAlternating.
  ///
  /// In en, this message translates to:
  /// **'Alternating weeks (A/B)'**
  String get usualAlternating;

  /// No description provided for @usualAlternatingHelp.
  ///
  /// In en, this message translates to:
  /// **'For a plan that repeats every two weeks.'**
  String get usualAlternatingHelp;

  /// No description provided for @usualWeekA.
  ///
  /// In en, this message translates to:
  /// **'Week A'**
  String get usualWeekA;

  /// No description provided for @usualWeekB.
  ///
  /// In en, this message translates to:
  /// **'Week B'**
  String get usualWeekB;

  /// No description provided for @usualThisWeekIs.
  ///
  /// In en, this message translates to:
  /// **'This week is {week}.'**
  String usualThisWeekIs(String week);

  /// No description provided for @usualWhichWeek.
  ///
  /// In en, this message translates to:
  /// **'Which week is this week?'**
  String get usualWhichWeek;

  /// No description provided for @errUsualWeekInvalid.
  ///
  /// In en, this message translates to:
  /// **'This usual week is not valid.'**
  String get errUsualWeekInvalid;

  /// No description provided for @busyTitle.
  ///
  /// In en, this message translates to:
  /// **'Meetings until'**
  String get busyTitle;

  /// No description provided for @busyPickTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get busyPickTime;

  /// No description provided for @busyThisDay.
  ///
  /// In en, this message translates to:
  /// **'This day only'**
  String get busyThisDay;

  /// No description provided for @busyWholeWeek.
  ///
  /// In en, this message translates to:
  /// **'Apply to the whole week (Mon–Fri)'**
  String get busyWholeWeek;

  /// No description provided for @busyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get busyRemove;

  /// No description provided for @busyHelp.
  ///
  /// In en, this message translates to:
  /// **'Until when you are not available. Just the time: no appointments, no details.'**
  String get busyHelp;

  /// No description provided for @busyFor.
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get busyFor;

  /// No description provided for @tasksTabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasksTabToday;

  /// No description provided for @tasksTabApprovals.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get tasksTabApprovals;

  /// No description provided for @tasksTabChores.
  ///
  /// In en, this message translates to:
  /// **'Chores'**
  String get tasksTabChores;

  /// No description provided for @tasksTabRewards.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get tasksTabRewards;

  /// No description provided for @tasksTabPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get tasksTabPoints;

  /// No description provided for @tasksNothingToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing due today.'**
  String get tasksNothingToday;

  /// No description provided for @tasksOpenForAnyone.
  ///
  /// In en, this message translates to:
  /// **'Open for anyone'**
  String get tasksOpenForAnyone;

  /// No description provided for @tasksWaitingApproval.
  ///
  /// In en, this message translates to:
  /// **'waiting for approval'**
  String get tasksWaitingApproval;

  /// No description provided for @tasksDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tasksDone;

  /// No description provided for @tasksUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get tasksUndo;

  /// No description provided for @tasksCompletedSnack.
  ///
  /// In en, this message translates to:
  /// **'{title} done'**
  String tasksCompletedSnack(String title);

  /// No description provided for @tasksPointsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point} other{{count} points}}'**
  String tasksPointsCount(int count);

  /// The word after the points coin on a child's chore card, e.g. [5] points.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{point} other{points}}'**
  String tasksPointsUnit(int count);

  /// No description provided for @tasksStreakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day in a row} other{{count} days in a row}}'**
  String tasksStreakDays(int count);

  /// No description provided for @tasksOpenCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{none open} =1{1 open} other{{count} open}}'**
  String tasksOpenCount(int count);

  /// No description provided for @tasksKindDuty.
  ///
  /// In en, this message translates to:
  /// **'Duty'**
  String get tasksKindDuty;

  /// No description provided for @tasksKindBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get tasksKindBonus;

  /// No description provided for @tasksApprovalsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to check.'**
  String get tasksApprovalsEmpty;

  /// No description provided for @tasksCheckChores.
  ///
  /// In en, this message translates to:
  /// **'Chores to check'**
  String get tasksCheckChores;

  /// No description provided for @tasksRewardRequests.
  ///
  /// In en, this message translates to:
  /// **'Reward requests'**
  String get tasksRewardRequests;

  /// No description provided for @tasksApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get tasksApprove;

  /// No description provided for @tasksDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get tasksDecline;

  /// No description provided for @tasksRequestedBy.
  ///
  /// In en, this message translates to:
  /// **'{name} wants {reward}'**
  String tasksRequestedBy(String name, String reward);

  /// No description provided for @tasksDoneBy.
  ///
  /// In en, this message translates to:
  /// **'Done by {name}'**
  String tasksDoneBy(String name);

  /// No description provided for @tasksNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get tasksNoteOptional;

  /// No description provided for @tasksNoChores.
  ///
  /// In en, this message translates to:
  /// **'No chores yet.'**
  String get tasksNoChores;

  /// No description provided for @tasksStarterHelp.
  ///
  /// In en, this message translates to:
  /// **'Five chores, three rewards and four badges to begin with. Everything can be changed afterwards.'**
  String get tasksStarterHelp;

  /// No description provided for @tasksStarterAdd.
  ///
  /// In en, this message translates to:
  /// **'Add starter pack'**
  String get tasksStarterAdd;

  /// No description provided for @tasksStarterDone.
  ///
  /// In en, this message translates to:
  /// **'Starter pack added.'**
  String get tasksStarterDone;

  /// No description provided for @tasksNewChore.
  ///
  /// In en, this message translates to:
  /// **'New chore'**
  String get tasksNewChore;

  /// No description provided for @tasksEditChore.
  ///
  /// In en, this message translates to:
  /// **'Edit chore'**
  String get tasksEditChore;

  /// No description provided for @tasksFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get tasksFieldTitle;

  /// No description provided for @tasksTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a title.'**
  String get tasksTitleRequired;

  /// No description provided for @tasksFieldIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get tasksFieldIcon;

  /// No description provided for @taskIcon_dishes.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get taskIcon_dishes;

  /// No description provided for @taskIcon_table.
  ///
  /// In en, this message translates to:
  /// **'Spoon'**
  String get taskIcon_table;

  /// No description provided for @taskIcon_trash.
  ///
  /// In en, this message translates to:
  /// **'Bin'**
  String get taskIcon_trash;

  /// No description provided for @taskIcon_bed.
  ///
  /// In en, this message translates to:
  /// **'Bed'**
  String get taskIcon_bed;

  /// No description provided for @taskIcon_dog.
  ///
  /// In en, this message translates to:
  /// **'Dog'**
  String get taskIcon_dog;

  /// No description provided for @taskIcon_plant.
  ///
  /// In en, this message translates to:
  /// **'Plant'**
  String get taskIcon_plant;

  /// No description provided for @taskIcon_bike.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get taskIcon_bike;

  /// No description provided for @taskIcon_book.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get taskIcon_book;

  /// No description provided for @taskIcon_laundry.
  ///
  /// In en, this message translates to:
  /// **'Laundry basket'**
  String get taskIcon_laundry;

  /// No description provided for @taskIcon_teeth.
  ///
  /// In en, this message translates to:
  /// **'Toothbrush'**
  String get taskIcon_teeth;

  /// No description provided for @taskIcon_shopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping trolley'**
  String get taskIcon_shopping;

  /// No description provided for @taskIcon_cooking.
  ///
  /// In en, this message translates to:
  /// **'Frying pan'**
  String get taskIcon_cooking;

  /// No description provided for @taskIcon_car.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get taskIcon_car;

  /// No description provided for @taskIcon_toys.
  ///
  /// In en, this message translates to:
  /// **'Teddy bear'**
  String get taskIcon_toys;

  /// No description provided for @taskIcon_star.
  ///
  /// In en, this message translates to:
  /// **'Star'**
  String get taskIcon_star;

  /// No description provided for @taskIcon_cinema.
  ///
  /// In en, this message translates to:
  /// **'Film'**
  String get taskIcon_cinema;

  /// No description provided for @taskIcon_moon.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get taskIcon_moon;

  /// No description provided for @taskIcon_trip.
  ///
  /// In en, this message translates to:
  /// **'Compass'**
  String get taskIcon_trip;

  /// No description provided for @tasksNoIcon.
  ///
  /// In en, this message translates to:
  /// **'No icon'**
  String get tasksNoIcon;

  /// No description provided for @tasksFieldKind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get tasksFieldKind;

  /// No description provided for @tasksKindDutyHelp.
  ///
  /// In en, this message translates to:
  /// **'Expected of everyone; earns little.'**
  String get tasksKindDutyHelp;

  /// No description provided for @tasksKindBonusHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional extra work; earns points.'**
  String get tasksKindBonusHelp;

  /// No description provided for @tasksFieldPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get tasksFieldPoints;

  /// No description provided for @tasksFieldRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get tasksFieldRepeat;

  /// No description provided for @tasksRepeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get tasksRepeatOnce;

  /// No description provided for @tasksRepeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get tasksRepeatDaily;

  /// No description provided for @tasksRepeatWeekdays.
  ///
  /// In en, this message translates to:
  /// **'On weekdays'**
  String get tasksRepeatWeekdays;

  /// No description provided for @tasksRepeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get tasksRepeatWeekly;

  /// No description provided for @tasksRepeatBiweekly.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get tasksRepeatBiweekly;

  /// No description provided for @tasksRepeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get tasksRepeatMonthly;

  /// No description provided for @tasksWeekdayOne.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get tasksWeekdayOne;

  /// No description provided for @tasksWeekdayMany.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get tasksWeekdayMany;

  /// No description provided for @tasksWeekdaysRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one weekday.'**
  String get tasksWeekdaysRequired;

  /// No description provided for @tasksFieldStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get tasksFieldStarts;

  /// No description provided for @tasksFieldWindow.
  ///
  /// In en, this message translates to:
  /// **'Can be done'**
  String get tasksFieldWindow;

  /// No description provided for @tasksWindowDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Only on the due day} other{{count} days from the due day}}'**
  String tasksWindowDays(int count);

  /// No description provided for @tasksFieldWho.
  ///
  /// In en, this message translates to:
  /// **'Who'**
  String get tasksFieldWho;

  /// No description provided for @tasksWhoFixed.
  ///
  /// In en, this message translates to:
  /// **'One person'**
  String get tasksWhoFixed;

  /// No description provided for @tasksWhoRotating.
  ///
  /// In en, this message translates to:
  /// **'Taking turns'**
  String get tasksWhoRotating;

  /// No description provided for @tasksWhoOpen.
  ///
  /// In en, this message translates to:
  /// **'Whoever wants'**
  String get tasksWhoOpen;

  /// No description provided for @tasksWhoEach.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get tasksWhoEach;

  /// No description provided for @tasksPickOne.
  ///
  /// In en, this message translates to:
  /// **'Who does it?'**
  String get tasksPickOne;

  /// No description provided for @tasksPickPool.
  ///
  /// In en, this message translates to:
  /// **'Who takes part?'**
  String get tasksPickPool;

  /// No description provided for @tasksPickOpenPool.
  ///
  /// In en, this message translates to:
  /// **'Who may take it? Empty means everyone.'**
  String get tasksPickOpenPool;

  /// No description provided for @tasksPoolRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one person.'**
  String get tasksPoolRequired;

  /// No description provided for @tasksFieldVerification.
  ///
  /// In en, this message translates to:
  /// **'Approval by a parent'**
  String get tasksFieldVerification;

  /// No description provided for @tasksVerificationHelp.
  ///
  /// In en, this message translates to:
  /// **'Points come after a check.'**
  String get tasksVerificationHelp;

  /// No description provided for @tasksArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get tasksArchive;

  /// No description provided for @tasksArchiveHelp.
  ///
  /// In en, this message translates to:
  /// **'The chore disappears. Its open entries in the future are removed.'**
  String get tasksArchiveHelp;

  /// No description provided for @tasksNoRewards.
  ///
  /// In en, this message translates to:
  /// **'No rewards yet.'**
  String get tasksNoRewards;

  /// No description provided for @tasksNewReward.
  ///
  /// In en, this message translates to:
  /// **'New reward'**
  String get tasksNewReward;

  /// No description provided for @tasksEditReward.
  ///
  /// In en, this message translates to:
  /// **'Edit reward'**
  String get tasksEditReward;

  /// No description provided for @tasksFieldCost.
  ///
  /// In en, this message translates to:
  /// **'Cost in points'**
  String get tasksFieldCost;

  /// No description provided for @tasksFieldStock.
  ///
  /// In en, this message translates to:
  /// **'Stock (empty means unlimited)'**
  String get tasksFieldStock;

  /// No description provided for @tasksFieldNeedsApproval.
  ///
  /// In en, this message translates to:
  /// **'Needs approval first'**
  String get tasksFieldNeedsApproval;

  /// No description provided for @tasksNeedsApprovalHelp.
  ///
  /// In en, this message translates to:
  /// **'Off only suits small things.'**
  String get tasksNeedsApprovalHelp;

  /// No description provided for @tasksAskForReward.
  ///
  /// In en, this message translates to:
  /// **'Ask for it'**
  String get tasksAskForReward;

  /// No description provided for @tasksRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent.'**
  String get tasksRequestSent;

  /// No description provided for @tasksRedeemed.
  ///
  /// In en, this message translates to:
  /// **'Redeemed.'**
  String get tasksRedeemed;

  /// No description provided for @tasksSoldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out'**
  String get tasksSoldOut;

  /// No description provided for @tasksMissingPoints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point short} other{{count} points short}}'**
  String tasksMissingPoints(int count);

  /// No description provided for @tasksHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get tasksHistory;

  /// No description provided for @tasksNoHistory.
  ///
  /// In en, this message translates to:
  /// **'Nothing redeemed yet.'**
  String get tasksNoHistory;

  /// No description provided for @tasksRedemptionRequested.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get tasksRedemptionRequested;

  /// No description provided for @tasksRedemptionApproved.
  ///
  /// In en, this message translates to:
  /// **'Redeemed, not handed over yet'**
  String get tasksRedemptionApproved;

  /// No description provided for @tasksRedemptionDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get tasksRedemptionDeclined;

  /// No description provided for @tasksRedemptionFulfilled.
  ///
  /// In en, this message translates to:
  /// **'Handed over'**
  String get tasksRedemptionFulfilled;

  /// No description provided for @tasksHandOver.
  ///
  /// In en, this message translates to:
  /// **'Mark as handed over'**
  String get tasksHandOver;

  /// No description provided for @tasksNoLedger.
  ///
  /// In en, this message translates to:
  /// **'No movements yet.'**
  String get tasksNoLedger;

  /// No description provided for @tasksLedgerTask.
  ///
  /// In en, this message translates to:
  /// **'Chore done'**
  String get tasksLedgerTask;

  /// No description provided for @tasksLedgerUndo.
  ///
  /// In en, this message translates to:
  /// **'Taken back'**
  String get tasksLedgerUndo;

  /// No description provided for @tasksLedgerRedemption.
  ///
  /// In en, this message translates to:
  /// **'Reward'**
  String get tasksLedgerRedemption;

  /// No description provided for @tasksLedgerAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get tasksLedgerAdjustment;

  /// No description provided for @tasksLedgerBadge.
  ///
  /// In en, this message translates to:
  /// **'Badge'**
  String get tasksLedgerBadge;

  /// No description provided for @tasksLedgerBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get tasksLedgerBonus;

  /// No description provided for @tasksAdjust.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get tasksAdjust;

  /// No description provided for @tasksAdjustTitle.
  ///
  /// In en, this message translates to:
  /// **'Correct points for {name}'**
  String tasksAdjustTitle(String name);

  /// No description provided for @tasksFieldAmount.
  ///
  /// In en, this message translates to:
  /// **'Points (+ or −)'**
  String get tasksFieldAmount;

  /// No description provided for @tasksAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number other than 0.'**
  String get tasksAmountInvalid;

  /// No description provided for @tasksFieldReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (required)'**
  String get tasksFieldReason;

  /// No description provided for @tasksReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please give a reason.'**
  String get tasksReasonRequired;

  /// No description provided for @tasksBalanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get tasksBalanceTitle;

  /// No description provided for @tasksBoardStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get tasksBoardStreakLabel;

  /// No description provided for @errTaskInvalid.
  ///
  /// In en, this message translates to:
  /// **'That chore is not valid.'**
  String get errTaskInvalid;

  /// No description provided for @errTaskNotYours.
  ///
  /// In en, this message translates to:
  /// **'Only the person it is for can do that.'**
  String get errTaskNotYours;

  /// No description provided for @errBalanceInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Not enough points for that.'**
  String get errBalanceInsufficient;

  /// No description provided for @errRewardOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'That reward is sold out.'**
  String get errRewardOutOfStock;

  /// No description provided for @errTaskNotOpen.
  ///
  /// In en, this message translates to:
  /// **'This chore is no longer open.'**
  String get errTaskNotOpen;

  /// No description provided for @tasksActionTick.
  ///
  /// In en, this message translates to:
  /// **'Tick off'**
  String get tasksActionTick;

  /// No description provided for @tasksPointsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number, 0 or more.'**
  String get tasksPointsInvalid;

  /// No description provided for @kidTabToday.
  ///
  /// In en, this message translates to:
  /// **'My day'**
  String get kidTabToday;

  /// No description provided for @kidTabSchool.
  ///
  /// In en, this message translates to:
  /// **'Timetable'**
  String get kidTabSchool;

  /// No description provided for @kidTabPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get kidTabPoints;

  /// No description provided for @kidTabShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get kidTabShopping;

  /// No description provided for @kidTabFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get kidTabFamily;

  /// No description provided for @kidWhoAreYou.
  ///
  /// In en, this message translates to:
  /// **'Hi! Tap your name.'**
  String get kidWhoAreYou;

  /// No description provided for @kidSimpleBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get kidSimpleBack;

  /// No description provided for @kidSimpleTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get kidSimpleTomorrow;

  /// No description provided for @kidSimpleAppointments.
  ///
  /// In en, this message translates to:
  /// **'My appointments'**
  String get kidSimpleAppointments;

  /// No description provided for @kidSimpleNoSchool.
  ///
  /// In en, this message translates to:
  /// **'No school.'**
  String get kidSimpleNoSchool;

  /// No description provided for @kidSimpleNeeds.
  ///
  /// In en, this message translates to:
  /// **'You need: {items}'**
  String kidSimpleNeeds(String items);

  /// No description provided for @kidSimpleNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned yet.'**
  String get kidSimpleNothing;

  /// No description provided for @kidGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}!'**
  String kidGreeting(String name);

  /// No description provided for @kidTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'My chores'**
  String get kidTasksTitle;

  /// No description provided for @kidTasksNone.
  ///
  /// In en, this message translates to:
  /// **'You have no chores today.'**
  String get kidTasksNone;

  /// No description provided for @kidTasksAllDone.
  ///
  /// In en, this message translates to:
  /// **'All done!'**
  String get kidTasksAllDone;

  /// No description provided for @kidAwaitsCheck.
  ///
  /// In en, this message translates to:
  /// **'being checked'**
  String get kidAwaitsCheck;

  /// No description provided for @kidDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get kidDone;

  /// No description provided for @kidTaskDoneSnack.
  ///
  /// In en, this message translates to:
  /// **'{title} done!'**
  String kidTaskDoneSnack(String title);

  /// No description provided for @kidUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get kidUndo;

  /// No description provided for @kidSchoolTitle.
  ///
  /// In en, this message translates to:
  /// **'School today'**
  String get kidSchoolTitle;

  /// No description provided for @kidNoSchoolToday.
  ///
  /// In en, this message translates to:
  /// **'No school today.'**
  String get kidNoSchoolToday;

  /// No description provided for @kidHoliday.
  ///
  /// In en, this message translates to:
  /// **'Holidays: {name}'**
  String kidHoliday(String name);

  /// No description provided for @kidNoTimetable.
  ///
  /// In en, this message translates to:
  /// **'No timetable has been entered for you yet.'**
  String get kidNoTimetable;

  /// No description provided for @kidRoom.
  ///
  /// In en, this message translates to:
  /// **'Room {room}'**
  String kidRoom(String room);

  /// No description provided for @kidNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get kidNow;

  /// No description provided for @kidLessonCancelled.
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get kidLessonCancelled;

  /// No description provided for @kidLessonSubstituted.
  ///
  /// In en, this message translates to:
  /// **'substitute teacher'**
  String get kidLessonSubstituted;

  /// No description provided for @kidLessonRoomChange.
  ///
  /// In en, this message translates to:
  /// **'different room'**
  String get kidLessonRoomChange;

  /// No description provided for @kidCareUntil.
  ///
  /// In en, this message translates to:
  /// **'Care until {time}'**
  String kidCareUntil(String time);

  /// No description provided for @kidSchoolNowSubject.
  ///
  /// In en, this message translates to:
  /// **'Now: {subject}'**
  String kidSchoolNowSubject(String subject);

  /// No description provided for @kidSchoolChanges.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change today} other{{count} changes today}}'**
  String kidSchoolChanges(int count);

  /// No description provided for @kidTomorrowNeeds.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow you need: {items}'**
  String kidTomorrowNeeds(String items);

  /// No description provided for @kidMealDinner.
  ///
  /// In en, this message translates to:
  /// **'Tonight we are having {dish}'**
  String kidMealDinner(String dish);

  /// No description provided for @kidMealLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch today is {dish}'**
  String kidMealLunch(String dish);

  /// No description provided for @kidMealNoneDinner.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned for tonight yet.'**
  String get kidMealNoneDinner;

  /// No description provided for @kidMealNoneLunch.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned for lunch yet.'**
  String get kidMealNoneLunch;

  /// After a meal slot's name and a colon on a day other than today: Dinner: nothing planned yet.
  ///
  /// In en, this message translates to:
  /// **'nothing planned yet'**
  String get kidMealNotPlanned;

  /// No description provided for @kidEventsTomorrowTitle.
  ///
  /// In en, this message translates to:
  /// **'My appointments tomorrow'**
  String get kidEventsTomorrowTitle;

  /// No description provided for @kidEventsTitle.
  ///
  /// In en, this message translates to:
  /// **'My appointments today'**
  String get kidEventsTitle;

  /// No description provided for @kidAllDay.
  ///
  /// In en, this message translates to:
  /// **'all day'**
  String get kidAllDay;

  /// No description provided for @kidTodayMarker.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get kidTodayMarker;

  /// No description provided for @kidYourPoints.
  ///
  /// In en, this message translates to:
  /// **'Your points'**
  String get kidYourPoints;

  /// No description provided for @kidRewardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get kidRewardsTitle;

  /// No description provided for @kidRedeem.
  ///
  /// In en, this message translates to:
  /// **'Redeem'**
  String get kidRedeem;

  /// No description provided for @kidNeedMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point to go} other{{count} points to go}}'**
  String kidNeedMore(int count);

  /// No description provided for @kidWaitsApproval.
  ///
  /// In en, this message translates to:
  /// **'waiting for approval'**
  String get kidWaitsApproval;

  /// No description provided for @kidRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Your reward is waiting for approval.'**
  String get kidRequestSent;

  /// No description provided for @kidRedeemed.
  ///
  /// In en, this message translates to:
  /// **'Redeemed!'**
  String get kidRedeemed;

  /// No description provided for @kidSoldOut.
  ///
  /// In en, this message translates to:
  /// **'Sold out for now'**
  String get kidSoldOut;

  /// No description provided for @kidBadgesTitle.
  ///
  /// In en, this message translates to:
  /// **'My badges'**
  String get kidBadgesTitle;

  /// No description provided for @kidBadgeEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get kidBadgeEarned;

  /// No description provided for @kidBadgeNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not earned yet'**
  String get kidBadgeNotYet;

  /// No description provided for @kidStreaksTitle.
  ///
  /// In en, this message translates to:
  /// **'My streaks'**
  String get kidStreaksTitle;

  /// No description provided for @kidStreak.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day {title}} other{{days} days {title}}}'**
  String kidStreak(int days, String title);

  /// No description provided for @kidOpenTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No chores open} =1{1 chore open} other{{count} chores open}}'**
  String kidOpenTasks(int count);

  /// No description provided for @schoolsUiAddSchool.
  ///
  /// In en, this message translates to:
  /// **'Another school'**
  String get schoolsUiAddSchool;

  /// No description provided for @schoolsUiNewSchool.
  ///
  /// In en, this message translates to:
  /// **'New school'**
  String get schoolsUiNewSchool;

  /// No description provided for @schoolsUiPickSchool.
  ///
  /// In en, this message translates to:
  /// **'Choose school'**
  String get schoolsUiPickSchool;

  /// No description provided for @schoolsUiAskSchool.
  ///
  /// In en, this message translates to:
  /// **'Which school?'**
  String get schoolsUiAskSchool;

  /// No description provided for @schoolsUiSchoolOf.
  ///
  /// In en, this message translates to:
  /// **'School: {name}'**
  String schoolsUiSchoolOf(String name);

  /// No description provided for @schoolsUiDayMenu.
  ///
  /// In en, this message translates to:
  /// **'Day actions'**
  String get schoolsUiDayMenu;

  /// No description provided for @schoolsUiCopyDay.
  ///
  /// In en, this message translates to:
  /// **'Copy day to…'**
  String get schoolsUiCopyDay;

  /// No description provided for @schoolsUiCopyDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy {day} to'**
  String schoolsUiCopyDayTitle(String day);

  /// No description provided for @schoolsUiCopyDayApply.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get schoolsUiCopyDayApply;

  /// No description provided for @schoolsUiSwapDay.
  ///
  /// In en, this message translates to:
  /// **'Swap with…'**
  String get schoolsUiSwapDay;

  /// No description provided for @schoolsUiSwapDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Swap {day} with'**
  String schoolsUiSwapDayTitle(String day);

  /// No description provided for @schoolsUiDayCleared.
  ///
  /// In en, this message translates to:
  /// **'Day cleared'**
  String get schoolsUiDayCleared;

  /// No description provided for @schoolsUiDayCopied.
  ///
  /// In en, this message translates to:
  /// **'Day copied'**
  String get schoolsUiDayCopied;

  /// No description provided for @schoolsUiDaySwapped.
  ///
  /// In en, this message translates to:
  /// **'Days swapped'**
  String get schoolsUiDaySwapped;

  /// No description provided for @schoolsUiUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get schoolsUiUndo;

  /// No description provided for @mealsIdeasLabel.
  ///
  /// In en, this message translates to:
  /// **'Ideas'**
  String get mealsIdeasLabel;

  /// No description provided for @mealsIdeasMore.
  ///
  /// In en, this message translates to:
  /// **'Other ideas'**
  String get mealsIdeasMore;

  /// No description provided for @mealsIdeasVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get mealsIdeasVegetarian;

  /// No description provided for @mealsIdeasMeat.
  ///
  /// In en, this message translates to:
  /// **'Meat'**
  String get mealsIdeasMeat;

  /// No description provided for @mealsIdeasPoultry.
  ///
  /// In en, this message translates to:
  /// **'Poultry'**
  String get mealsIdeasPoultry;

  /// No description provided for @mealsIdeasFish.
  ///
  /// In en, this message translates to:
  /// **'Fish'**
  String get mealsIdeasFish;

  /// No description provided for @mealsIdeasNone.
  ///
  /// In en, this message translates to:
  /// **'No more ideas of this kind.'**
  String get mealsIdeasNone;

  /// No description provided for @mealsIdeaIngredients.
  ///
  /// In en, this message translates to:
  /// **'To buy for {servings} servings'**
  String mealsIdeaIngredients(int servings);

  /// No description provided for @mealsIdeaAsRecipe.
  ///
  /// In en, this message translates to:
  /// **'Save as a recipe'**
  String get mealsIdeaAsRecipe;

  /// No description provided for @mealsIdeaAsRecipeHelp.
  ///
  /// In en, this message translates to:
  /// **'Then its ingredients can go on the shopping list. You can change the recipe at any time.'**
  String get mealsIdeaAsRecipeHelp;

  /// No description provided for @starterUnitTbsp.
  ///
  /// In en, this message translates to:
  /// **'tbsp'**
  String get starterUnitTbsp;

  /// No description provided for @starterUnitTsp.
  ///
  /// In en, this message translates to:
  /// **'tsp'**
  String get starterUnitTsp;

  /// No description provided for @starterUnitCan.
  ///
  /// In en, this message translates to:
  /// **'tin'**
  String get starterUnitCan;

  /// No description provided for @starterUnitClove.
  ///
  /// In en, this message translates to:
  /// **'clove'**
  String get starterUnitClove;

  /// No description provided for @starterUnitBunch.
  ///
  /// In en, this message translates to:
  /// **'bunch'**
  String get starterUnitBunch;

  /// No description provided for @starterUnitSlice.
  ///
  /// In en, this message translates to:
  /// **'slice'**
  String get starterUnitSlice;

  /// No description provided for @starterUnitPack.
  ///
  /// In en, this message translates to:
  /// **'pack'**
  String get starterUnitPack;

  /// No description provided for @mealsUxSuggestOften.
  ///
  /// In en, this message translates to:
  /// **'Family favourites'**
  String get mealsUxSuggestOften;

  /// No description provided for @mealsUxSuggestRare.
  ///
  /// In en, this message translates to:
  /// **'Not had in a while'**
  String get mealsUxSuggestRare;

  /// No description provided for @mealsUxClearedSnack.
  ///
  /// In en, this message translates to:
  /// **'{title} removed'**
  String mealsUxClearedSnack(String title);

  /// No description provided for @mealsUxUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get mealsUxUndo;

  /// No description provided for @mealsUxFromMealPlan.
  ///
  /// In en, this message translates to:
  /// **'From the meal plan'**
  String get mealsUxFromMealPlan;

  /// No description provided for @mealsUxForMeal.
  ///
  /// In en, this message translates to:
  /// **'For: {meal} · {day}'**
  String mealsUxForMeal(String meal, String day);

  /// No description provided for @todayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayTitle;

  /// No description provided for @todayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned for today yet. Enjoy the quiet.'**
  String get todayEmpty;

  /// No description provided for @todayAgendaTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get todayAgendaTitle;

  /// No description provided for @todayAllDay.
  ///
  /// In en, this message translates to:
  /// **'all day'**
  String get todayAllDay;

  /// No description provided for @todayTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Your chores today'**
  String get todayTasksTitle;

  /// No description provided for @todayMealTitle.
  ///
  /// In en, this message translates to:
  /// **'Warm meal'**
  String get todayMealTitle;

  /// No description provided for @todayMealLine.
  ///
  /// In en, this message translates to:
  /// **'{slot}: {dish}'**
  String todayMealLine(String slot, String dish);

  /// No description provided for @todayShoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get todayShoppingTitle;

  /// No description provided for @todayShoppingOpen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item still open} other{{count} items still open}}'**
  String todayShoppingOpen(int count);

  /// No description provided for @todayNoticeJoined.
  ///
  /// In en, this message translates to:
  /// **'{name} joined'**
  String todayNoticeJoined(String name);

  /// No description provided for @todayNoticeSignIn.
  ///
  /// In en, this message translates to:
  /// **'New sign-in: {device}'**
  String todayNoticeSignIn(String device);

  /// No description provided for @todayNoticeDismiss.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get todayNoticeDismiss;

  /// Notice on Today while another adult is on a shopping trip; name is the shopper, list the shopping list's name
  ///
  /// In en, this message translates to:
  /// **'{name} is shopping now ({list}). Need anything?'**
  String todayNoticeShopping(String name, String list);

  /// Button on the shopping notice that opens the shopping list the trip is for
  ///
  /// In en, this message translates to:
  /// **'Open the list'**
  String get todayNoticeShoppingList;

  /// Title of the phone notification when another adult starts a shopping trip
  ///
  /// In en, this message translates to:
  /// **'{name} is going shopping'**
  String shoppingStartNotifyTitle(String name);

  /// Body of the phone notification when another adult starts a shopping trip; list is the shopping list's name
  ///
  /// In en, this message translates to:
  /// **'Need anything? Put it on the list “{list}”.'**
  String shoppingStartNotifyBody(String list);

  /// Short message to the shopper after tapping Go shopping: the other adults of the family were told
  ///
  /// In en, this message translates to:
  /// **'The other adults can see that you are shopping.'**
  String get shoppingStartTold;

  /// No description provided for @todayNoticeMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get todayNoticeMembers;

  /// No description provided for @todayNoticeDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get todayNoticeDevices;

  /// No description provided for @todayApprovalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your approval'**
  String get todayApprovalsTitle;

  /// No description provided for @todayApprovalsChecks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 chore to check} other{{count} chores to check}}'**
  String todayApprovalsChecks(int count);

  /// No description provided for @todayApprovalsRequests.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 reward request} other{{count} reward requests}}'**
  String todayApprovalsRequests(int count);

  /// No description provided for @todayStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get todayStartTitle;

  /// No description provided for @todayStartProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String todayStartProgress(int done, int total);

  /// No description provided for @todayStartNotNeeded.
  ///
  /// In en, this message translates to:
  /// **'Not needed'**
  String get todayStartNotNeeded;

  /// No description provided for @todayStartInvitePartner.
  ///
  /// In en, this message translates to:
  /// **'Invite your partner'**
  String get todayStartInvitePartner;

  /// No description provided for @todayStartConnectTablet.
  ///
  /// In en, this message translates to:
  /// **'Connect the children’s tablet'**
  String get todayStartConnectTablet;

  /// No description provided for @todayStartWallDisplay.
  ///
  /// In en, this message translates to:
  /// **'Set up the family display'**
  String get todayStartWallDisplay;

  /// No description provided for @todayStartSetPin.
  ///
  /// In en, this message translates to:
  /// **'Set your PIN'**
  String get todayStartSetPin;

  /// No description provided for @todayStartSubscribeFeed.
  ///
  /// In en, this message translates to:
  /// **'Subscribe to the calendar'**
  String get todayStartSubscribeFeed;

  /// No description provided for @todayStartSchool.
  ///
  /// In en, this message translates to:
  /// **'Add the timetable'**
  String get todayStartSchool;

  /// No description provided for @settingsGettingStarted.
  ///
  /// In en, this message translates to:
  /// **'Getting started'**
  String get settingsGettingStarted;

  /// No description provided for @settingsGettingStartedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show the setup card on the Today tab again'**
  String get settingsGettingStartedSubtitle;

  /// No description provided for @settingsLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get settingsLicenses;

  /// No description provided for @settingsLicensesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The licenses of the software and fonts WuselWall is built from'**
  String get settingsLicensesSubtitle;

  /// No description provided for @exportFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get exportFamilyTitle;

  /// No description provided for @exportAction.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportAction;

  /// No description provided for @exportExplanation.
  ///
  /// In en, this message translates to:
  /// **'All your family\'s data as a file, for example for a move to another server.'**
  String get exportExplanation;

  /// No description provided for @exportInProgress.
  ///
  /// In en, this message translates to:
  /// **'Exporting data'**
  String get exportInProgress;

  /// No description provided for @exportPersonalDeviceRequired.
  ///
  /// In en, this message translates to:
  /// **'The export works from your own phone only.'**
  String get exportPersonalDeviceRequired;

  /// A public holiday on a day of the week board and its details; {name} is the holiday, e.g. Ascension Day.
  ///
  /// In en, this message translates to:
  /// **'Public holiday · {name}'**
  String boardHolidayLabel(String name);

  /// No description provided for @regionSettingTitle.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get regionSettingTitle;

  /// No description provided for @regionSettingHelp.
  ///
  /// In en, this message translates to:
  /// **'Decides which public holidays apply and which school holidays you can import. Choose the canton, state or municipality.'**
  String get regionSettingHelp;

  /// No description provided for @regionFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get regionFieldLabel;

  /// No description provided for @regionFieldEmpty.
  ///
  /// In en, this message translates to:
  /// **'No region chosen'**
  String get regionFieldEmpty;

  /// No description provided for @regionFieldClear.
  ///
  /// In en, this message translates to:
  /// **'Remove region'**
  String get regionFieldClear;

  /// No description provided for @regionCountryDE.
  ///
  /// In en, this message translates to:
  /// **'Germany'**
  String get regionCountryDE;

  /// No description provided for @regionCountryAT.
  ///
  /// In en, this message translates to:
  /// **'Austria'**
  String get regionCountryAT;

  /// No description provided for @regionCountryCH.
  ///
  /// In en, this message translates to:
  /// **'Switzerland'**
  String get regionCountryCH;

  /// No description provided for @regionCountryLI.
  ///
  /// In en, this message translates to:
  /// **'Liechtenstein'**
  String get regionCountryLI;

  /// No description provided for @regionCountryOther.
  ///
  /// In en, this message translates to:
  /// **'Other country (no region)'**
  String get regionCountryOther;

  /// No description provided for @regionPickCountryTitle.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get regionPickCountryTitle;

  /// No description provided for @regionPickRegionTitle.
  ///
  /// In en, this message translates to:
  /// **'Canton or state'**
  String get regionPickRegionTitle;

  /// No description provided for @regionPickSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get regionPickSearch;

  /// No description provided for @regionPickWholeRegion.
  ///
  /// In en, this message translates to:
  /// **'All of {name}'**
  String regionPickWholeRegion(String name);

  /// A district or municipality in the region picker: its kind first, then where it lies ("Gemeinde · Bezirk Uster").
  ///
  /// In en, this message translates to:
  /// **'{kind} · {parent}'**
  String regionPickKindOf(String kind, String parent);

  /// No description provided for @regionPickDeeperTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose more precisely (district or municipality)'**
  String get regionPickDeeperTitle;

  /// No description provided for @regionPickDeeperSearch.
  ///
  /// In en, this message translates to:
  /// **'Type a municipality or district'**
  String get regionPickDeeperSearch;

  /// No description provided for @regionPickNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get regionPickNoMatch;

  /// No description provided for @regionPickLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading regions…'**
  String get regionPickLoading;

  /// No description provided for @regionPickRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get regionPickRetry;

  /// No description provided for @regionPickSkip.
  ///
  /// In en, this message translates to:
  /// **'Continue without a region'**
  String get regionPickSkip;

  /// No description provided for @regionPickEmpty.
  ///
  /// In en, this message translates to:
  /// **'No regions for this country.'**
  String get regionPickEmpty;

  /// No description provided for @regionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The region list is not available right now. Check the connection and try again.'**
  String get regionUnavailable;

  /// No description provided for @regionCategoryCanton.
  ///
  /// In en, this message translates to:
  /// **'Canton'**
  String get regionCategoryCanton;

  /// No description provided for @regionNameWithAbbreviation.
  ///
  /// In en, this message translates to:
  /// **'{name} ({abbreviation})'**
  String regionNameWithAbbreviation(String name, String abbreviation);

  /// No description provided for @regionNameTop.
  ///
  /// In en, this message translates to:
  /// **'{category} {name}'**
  String regionNameTop(String category, String name);

  /// No description provided for @regionNameDeeper.
  ///
  /// In en, this message translates to:
  /// **'{name} ({category}), {parent}'**
  String regionNameDeeper(String name, String category, String parent);

  /// No description provided for @regionImportAction.
  ///
  /// In en, this message translates to:
  /// **'Import school holidays'**
  String get regionImportAction;

  /// No description provided for @regionImportNeedsRegion.
  ///
  /// In en, this message translates to:
  /// **'Choose a region for the school first.'**
  String get regionImportNeedsRegion;

  /// Under the family's Ferien (Einstellungen), the import by region needs the family's region first.
  ///
  /// In en, this message translates to:
  /// **'Choose the family\'s region first (Settings → Family).'**
  String get holidaysImportNeedsHouseholdRegion;

  /// No description provided for @regionImportTitle.
  ///
  /// In en, this message translates to:
  /// **'School holidays'**
  String get regionImportTitle;

  /// No description provided for @regionImportIntro.
  ///
  /// In en, this message translates to:
  /// **'Public holidays of the region apply automatically. Here you bring in the school holidays.'**
  String get regionImportIntro;

  /// No description provided for @regionImportSwissHint.
  ///
  /// In en, this message translates to:
  /// **'School holidays in Switzerland can differ by municipality. Check the dates.'**
  String get regionImportSwissHint;

  /// No description provided for @regionImportNone.
  ///
  /// In en, this message translates to:
  /// **'No school holidays found for the next 18 months.'**
  String get regionImportNone;

  /// No description provided for @regionImportAlready.
  ///
  /// In en, this message translates to:
  /// **'already imported'**
  String get regionImportAlready;

  /// No description provided for @regionImportOverlaps.
  ///
  /// In en, this message translates to:
  /// **'overlaps an entry of your own'**
  String get regionImportOverlaps;

  /// No description provided for @regionImportButton.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get regionImportButton;

  /// No description provided for @regionImportDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No holidays imported} =1{1 holiday imported} other{{count} holidays imported}}'**
  String regionImportDone(int count);

  /// No description provided for @regionImportAttribution.
  ///
  /// In en, this message translates to:
  /// **'Data: OpenHolidays API · ODbL'**
  String get regionImportAttribution;

  /// No description provided for @regionImported.
  ///
  /// In en, this message translates to:
  /// **'imported'**
  String get regionImported;

  /// No description provided for @extCalTitle.
  ///
  /// In en, this message translates to:
  /// **'External calendars'**
  String get extCalTitle;

  /// No description provided for @extCalSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Club fixtures, bin collection and more in the family calendar'**
  String get extCalSettingsSubtitle;

  /// No description provided for @extCalEmpty.
  ///
  /// In en, this message translates to:
  /// **'No calendar subscribed yet. A subscription brings outside appointments into the family calendar, such as a club’s fixture list.'**
  String get extCalEmpty;

  /// No description provided for @extCalNew.
  ///
  /// In en, this message translates to:
  /// **'Subscribe to a calendar'**
  String get extCalNew;

  /// No description provided for @extCalNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New calendar'**
  String get extCalNewTitle;

  /// No description provided for @extCalEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit calendar'**
  String get extCalEditTitle;

  /// No description provided for @extCalEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get extCalEdit;

  /// No description provided for @extCalNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get extCalNameLabel;

  /// No description provided for @extCalNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. FC fixtures'**
  String get extCalNameHint;

  /// No description provided for @extCalNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the calendar a name.'**
  String get extCalNameRequired;

  /// No description provided for @extCalUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Address (ICS)'**
  String get extCalUrlLabel;

  /// No description provided for @extCalUrlHelp.
  ///
  /// In en, this message translates to:
  /// **'The address the calendar is published at, usually ending in .ics. Examples: your town’s bin collection calendar, a club’s fixture list. webcal:// addresses work too.'**
  String get extCalUrlHelp;

  /// No description provided for @extCalUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'That does not look like a web address (https://…).'**
  String get extCalUrlInvalid;

  /// No description provided for @extCalColourLabel.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get extCalColourLabel;

  /// No description provided for @extCalColourOption.
  ///
  /// In en, this message translates to:
  /// **'Colour {number}'**
  String extCalColourOption(int number);

  /// No description provided for @extCalMembersLabel.
  ///
  /// In en, this message translates to:
  /// **'Who?'**
  String get extCalMembersLabel;

  /// No description provided for @extCalMembersHelp.
  ///
  /// In en, this message translates to:
  /// **'Without a choice, the calendar is for the whole family.'**
  String get extCalMembersHelp;

  /// No description provided for @extCalMembersWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole family'**
  String get extCalMembersWhole;

  /// No description provided for @extCalShowOnBoard.
  ///
  /// In en, this message translates to:
  /// **'Show on the kitchen display'**
  String get extCalShowOnBoard;

  /// No description provided for @extCalShowOnBoardHelp.
  ///
  /// In en, this message translates to:
  /// **'Its appointments appear as key appointments on the kitchen display’s week board.'**
  String get extCalShowOnBoardHelp;

  /// No description provided for @extCalDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and all its appointments will be removed.'**
  String extCalDeleteConfirm(String name);

  /// No description provided for @extCalDeleted.
  ///
  /// In en, this message translates to:
  /// **'Calendar removed.'**
  String get extCalDeleted;

  /// No description provided for @extCalRefreshNow.
  ///
  /// In en, this message translates to:
  /// **'Refresh now'**
  String get extCalRefreshNow;

  /// No description provided for @extCalRefreshed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No appointments found} =1{1 appointment loaded} other{{count} appointments loaded}}'**
  String extCalRefreshed(int count);

  /// No description provided for @extCalNotModified.
  ///
  /// In en, this message translates to:
  /// **'No changes since the last fetch.'**
  String get extCalNotModified;

  /// No description provided for @extCalRecent.
  ///
  /// In en, this message translates to:
  /// **'Fetched a moment ago. Try again in a few minutes.'**
  String get extCalRecent;

  /// No description provided for @extCalRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'The calendar could not be loaded: {reason}'**
  String extCalRefreshFailed(String reason);

  /// No description provided for @extCalStatusPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get extCalStatusPaused;

  /// No description provided for @extCalStatusNever.
  ///
  /// In en, this message translates to:
  /// **'Loading for the first time …'**
  String get extCalStatusNever;

  /// No description provided for @extCalStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {when}'**
  String extCalStatusUpdated(String when);

  /// No description provided for @extCalReadOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Only parents can subscribe to calendars or change them.'**
  String get extCalReadOnlyHint;

  /// No description provided for @extCalErrUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The address cannot be reached right now.'**
  String get extCalErrUnreachable;

  /// No description provided for @extCalErrTimeout.
  ///
  /// In en, this message translates to:
  /// **'The address answers too slowly.'**
  String get extCalErrTimeout;

  /// No description provided for @extCalErrForbiddenHost.
  ///
  /// In en, this message translates to:
  /// **'This address is not allowed.'**
  String get extCalErrForbiddenHost;

  /// No description provided for @extCalErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The calendar is too large (over 2 MB).'**
  String get extCalErrTooLarge;

  /// No description provided for @extCalErrNotIcs.
  ///
  /// In en, this message translates to:
  /// **'That is not a calendar (ICS).'**
  String get extCalErrNotIcs;

  /// No description provided for @extCalErrHttp404.
  ///
  /// In en, this message translates to:
  /// **'Address not found (404).'**
  String get extCalErrHttp404;

  /// No description provided for @extCalErrHttp.
  ///
  /// In en, this message translates to:
  /// **'The address answers with error {status}.'**
  String extCalErrHttp(int status);

  /// No description provided for @extCalErrInternal.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on the server. Try again later.'**
  String get extCalErrInternal;

  /// No description provided for @extCalErrDb.
  ///
  /// In en, this message translates to:
  /// **'The appointments could not be stored.'**
  String get extCalErrDb;

  /// No description provided for @extCalErrUnknown.
  ///
  /// In en, this message translates to:
  /// **'The fetch did not work.'**
  String get extCalErrUnknown;

  /// No description provided for @extCalErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'The calendar does not fit: check the name and colour.'**
  String get extCalErrInvalid;

  /// No description provided for @extCalErrUrlInvalid.
  ///
  /// In en, this message translates to:
  /// **'This address cannot be saved. It must start with https://.'**
  String get extCalErrUrlInvalid;

  /// No description provided for @extCalErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'This calendar no longer exists.'**
  String get extCalErrNotFound;

  /// No description provided for @extCalImportedNote.
  ///
  /// In en, this message translates to:
  /// **'Subscribed calendar — changes come from the source'**
  String get extCalImportedNote;

  /// No description provided for @extCalFromCalendar.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String extCalFromCalendar(String name);

  /// No description provided for @extCalAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get extCalAllDay;

  /// No description provided for @extCalSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointment from a subscription'**
  String get extCalSheetTitle;

  /// No description provided for @extCalSettingsRefreshHint.
  ///
  /// In en, this message translates to:
  /// **'The server fetches each calendar about once an hour.'**
  String get extCalSettingsRefreshHint;

  /// No description provided for @extCalActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get extCalActive;

  /// No description provided for @extCalUrlLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the address'**
  String get extCalUrlLoading;

  /// Short label of the shopping list in the bottom navigation bar; the page title stays shoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get shoppingNavLabel;

  /// Short label of the Stundenplan in a bottom navigation bar where the full title does not fit (a phone, large text); the page title stays scheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get scheduleNavLabel;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Hold the camera over the QR code on the other device.'**
  String get scanHint;

  /// No description provided for @scanCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'WuselWall has no access to the camera, so it cannot scan the code. Allow the camera in the system settings, or type the code instead.'**
  String get scanCameraDenied;

  /// No description provided for @scanCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device has no camera that WuselWall can use. Type the code instead.'**
  String get scanCameraUnavailable;

  /// No description provided for @scanWebUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This browser cannot scan QR codes. Type the code instead.'**
  String get scanWebUnsupported;

  /// No description provided for @scanTypeCode.
  ///
  /// In en, this message translates to:
  /// **'Type the code'**
  String get scanTypeCode;

  /// No description provided for @feedSubTitle.
  ///
  /// In en, this message translates to:
  /// **'Include outside calendars'**
  String get feedSubTitle;

  /// No description provided for @feedSubHelp.
  ///
  /// In en, this message translates to:
  /// **'Events from imported calendars (for example a club or the bin collection) also appear in this subscription.'**
  String get feedSubHelp;

  /// No description provided for @feedSubSummary.
  ///
  /// In en, this message translates to:
  /// **'Outside calendars'**
  String get feedSubSummary;

  /// No description provided for @boardNextWeek.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get boardNextWeek;

  /// No description provided for @boardThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get boardThisWeek;

  /// No description provided for @boardNextWeekUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Next week can’t be loaded right now'**
  String get boardNextWeekUnavailable;

  /// No description provided for @boardMemberDay.
  ///
  /// In en, this message translates to:
  /// **'{name}, {date}'**
  String boardMemberDay(String name, String date);

  /// No description provided for @reminderStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Turn on reminders'**
  String get reminderStartLabel;

  /// No description provided for @reminderMorningEventsAndTasks.
  ///
  /// In en, this message translates to:
  /// **'Today: {events, plural, one{1 appointment} other{{events} appointments}}, {tasks, plural, one{1 chore} other{{tasks} chores}}'**
  String reminderMorningEventsAndTasks(int events, int tasks);

  /// No description provided for @reminderMorningEventsOnly.
  ///
  /// In en, this message translates to:
  /// **'Today: {events, plural, one{1 appointment} other{{events} appointments}}'**
  String reminderMorningEventsOnly(int events);

  /// No description provided for @reminderMorningTasksOnly.
  ///
  /// In en, this message translates to:
  /// **'Today: {tasks, plural, one{1 chore} other{{tasks} chores}}'**
  String reminderMorningTasksOnly(int tasks);

  /// No description provided for @reminderMorningApprovals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 approval waiting} other{{count} approvals waiting}}'**
  String reminderMorningApprovals(int count);

  /// No description provided for @reminderMorningNoEvents.
  ///
  /// In en, this message translates to:
  /// **'Nothing is scheduled today.'**
  String get reminderMorningNoEvents;

  /// No description provided for @reminderMorningFirst.
  ///
  /// In en, this message translates to:
  /// **'First up at {time}: {title}'**
  String reminderMorningFirst(String time, String title);

  /// No description provided for @reminderMorningAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day: {title}'**
  String reminderMorningAllDay(String title);

  /// No description provided for @reminderEventBody.
  ///
  /// In en, this message translates to:
  /// **'Starts at {time}'**
  String reminderEventBody(String time);

  /// No description provided for @reminderEventBodyAhead.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Tomorrow at {time}} other{In {days} days at {time}}}'**
  String reminderEventBodyAhead(int days, String time);

  /// No description provided for @reminderEventBodyAheadAllDay.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Tomorrow, all day} other{In {days} days, all day}}'**
  String reminderEventBodyAheadAllDay(int days);

  /// No description provided for @reminderStatusOn.
  ///
  /// In en, this message translates to:
  /// **'This phone shows notifications from WuselWall.'**
  String get reminderStatusOn;

  /// No description provided for @reminderStatusOff.
  ///
  /// In en, this message translates to:
  /// **'This phone does not show notifications from WuselWall yet.'**
  String get reminderStatusOff;

  /// No description provided for @reminderStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device cannot show notifications.'**
  String get reminderStatusUnavailable;

  /// No description provided for @reminderEnableAction.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get reminderEnableAction;

  /// No description provided for @reminderDeniedNote.
  ///
  /// In en, this message translates to:
  /// **'Without permission this phone shows nothing. You can give it in the system settings.'**
  String get reminderDeniedNote;

  /// No description provided for @pairFrontDoorAction.
  ///
  /// In en, this message translates to:
  /// **'Connect a shared tablet'**
  String get pairFrontDoorAction;

  /// No description provided for @pairTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect this device'**
  String get pairTitle;

  /// No description provided for @pairScanHint.
  ///
  /// In en, this message translates to:
  /// **'Open WuselWall on your phone and scan this code.'**
  String get pairScanHint;

  /// No description provided for @pairCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Or on the phone: Settings → Devices → Connect a device, then type the code.'**
  String get pairCodeHint;

  /// No description provided for @pairQrLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code to connect this device'**
  String get pairQrLabel;

  /// No description provided for @pairWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval …'**
  String get pairWaiting;

  /// No description provided for @pairConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to {household}'**
  String pairConnected(String household);

  /// No description provided for @pairOldCodeLink.
  ///
  /// In en, this message translates to:
  /// **'I have a code from a phone (older version)'**
  String get pairOldCodeLink;

  /// No description provided for @pairConnectAction.
  ///
  /// In en, this message translates to:
  /// **'Connect a device'**
  String get pairConnectAction;

  /// No description provided for @pairOldCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Create a code for an older device'**
  String get pairOldCodeAction;

  /// No description provided for @pairEntryBody.
  ///
  /// In en, this message translates to:
  /// **'Scan the code the new device shows, or type it in.'**
  String get pairEntryBody;

  /// No description provided for @pairCodeField.
  ///
  /// In en, this message translates to:
  /// **'Code from the new device'**
  String get pairCodeField;

  /// No description provided for @pairNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get pairNext;

  /// No description provided for @pairReviewBody.
  ///
  /// In en, this message translates to:
  /// **'This is the code of the device to connect.'**
  String get pairReviewBody;

  /// No description provided for @pairConfirmHint.
  ///
  /// In en, this message translates to:
  /// **'Only confirm if you can see this device in front of you.'**
  String get pairConfirmHint;

  /// No description provided for @pairKindLabel.
  ///
  /// In en, this message translates to:
  /// **'What kind of device is this?'**
  String get pairKindLabel;

  /// No description provided for @pairKindWall.
  ///
  /// In en, this message translates to:
  /// **'Wall display'**
  String get pairKindWall;

  /// No description provided for @pairKindKid.
  ///
  /// In en, this message translates to:
  /// **'Children\'s tablet'**
  String get pairKindKid;

  /// No description provided for @pairKindFamily.
  ///
  /// In en, this message translates to:
  /// **'Family tablet (also for the wall)'**
  String get pairKindFamily;

  /// No description provided for @pairKindChild.
  ///
  /// In en, this message translates to:
  /// **'A child\'s phone'**
  String get pairKindChild;

  /// No description provided for @pairChildLabel.
  ///
  /// In en, this message translates to:
  /// **'Which child?'**
  String get pairChildLabel;

  /// No description provided for @pairNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get pairNameLabel;

  /// No description provided for @pairDefaultWall.
  ///
  /// In en, this message translates to:
  /// **'Wall display'**
  String get pairDefaultWall;

  /// No description provided for @pairDefaultKid.
  ///
  /// In en, this message translates to:
  /// **'Children\'s tablet'**
  String get pairDefaultKid;

  /// No description provided for @pairDefaultFamily.
  ///
  /// In en, this message translates to:
  /// **'Family tablet'**
  String get pairDefaultFamily;

  /// No description provided for @pairDefaultChild.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s phone'**
  String pairDefaultChild(String name);

  /// No description provided for @pairApproveAction.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get pairApproveAction;

  /// No description provided for @pairApproved.
  ///
  /// In en, this message translates to:
  /// **'Device connected'**
  String get pairApproved;

  /// No description provided for @pairOnlyOnPersonal.
  ///
  /// In en, this message translates to:
  /// **'This works only on your own phone.'**
  String get pairOnlyOnPersonal;

  /// No description provided for @pairPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Set the parent PIN'**
  String get pairPinTitle;

  /// No description provided for @pairPinBody.
  ///
  /// In en, this message translates to:
  /// **'The PIN confirms changes on shared devices. Set it once.'**
  String get pairPinBody;

  /// No description provided for @pairPinConfirm.
  ///
  /// In en, this message translates to:
  /// **'Enter the PIN again'**
  String get pairPinConfirm;

  /// No description provided for @pairPinMismatch.
  ///
  /// In en, this message translates to:
  /// **'The PINs do not match. Try again.'**
  String get pairPinMismatch;

  /// No description provided for @firstRunKioskTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up the wall display'**
  String get firstRunKioskTitle;

  /// No description provided for @firstRunKioskBody.
  ///
  /// In en, this message translates to:
  /// **'Three steps, once on this device. Then it shows the week.'**
  String get firstRunKioskBody;

  /// No description provided for @firstRunPinTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep the app open'**
  String get firstRunPinTitle;

  /// No description provided for @firstRunPinIos.
  ///
  /// In en, this message translates to:
  /// **'Settings → Accessibility → Guided Access: turn it on. Open WuselWall and press the top button three times quickly.'**
  String get firstRunPinIos;

  /// No description provided for @firstRunPinAndroid.
  ///
  /// In en, this message translates to:
  /// **'Settings → Security → App pinning (on some devices “Screen pinning”). Open WuselWall, open Recents and tap the pin.'**
  String get firstRunPinAndroid;

  /// No description provided for @firstRunAwakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on'**
  String get firstRunAwakeTitle;

  /// No description provided for @firstRunAwakeIos.
  ///
  /// In en, this message translates to:
  /// **'Settings → Display & Brightness → Auto-Lock → Never.'**
  String get firstRunAwakeIos;

  /// No description provided for @firstRunAwakeAndroid.
  ///
  /// In en, this message translates to:
  /// **'Settings → Display → Screen timeout: the longest setting.'**
  String get firstRunAwakeAndroid;

  /// No description provided for @firstRunPowerTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave it plugged in'**
  String get firstRunPowerTitle;

  /// No description provided for @firstRunPowerBody.
  ///
  /// In en, this message translates to:
  /// **'Keep it on the mains, so it is ready again after a power cut.'**
  String get firstRunPowerBody;

  /// No description provided for @firstRunDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get firstRunDone;

  /// No description provided for @firstRunKidTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get firstRunKidTitle;

  /// No description provided for @firstRunKidBody.
  ///
  /// In en, this message translates to:
  /// **'Tap your picture, and WuselWall knows who you are.'**
  String get firstRunKidBody;

  /// No description provided for @firstRunKidStart.
  ///
  /// In en, this message translates to:
  /// **'Let’s go'**
  String get firstRunKidStart;

  /// No description provided for @householdNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New family'**
  String get householdNewTitle;

  /// No description provided for @householdNewFamilyName.
  ///
  /// In en, this message translates to:
  /// **'Family name'**
  String get householdNewFamilyName;

  /// No description provided for @householdNewYourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get householdNewYourName;

  /// No description provided for @householdNewColour.
  ///
  /// In en, this message translates to:
  /// **'Your colour'**
  String get householdNewColour;

  /// No description provided for @householdNewColourOption.
  ///
  /// In en, this message translates to:
  /// **'Colour {number}'**
  String householdNewColourOption(String number);

  /// No description provided for @householdNewFamilyPrefill.
  ///
  /// In en, this message translates to:
  /// **'Family {name}'**
  String householdNewFamilyPrefill(String name);

  /// No description provided for @householdNewDefaults.
  ///
  /// In en, this message translates to:
  /// **'Time zone {timezone} · Language {language} — from your device'**
  String householdNewDefaults(String timezone, String language);

  /// No description provided for @householdLanguageDe.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get householdLanguageDe;

  /// No description provided for @householdLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get householdLanguageEn;

  /// No description provided for @householdLanguageFr.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get householdLanguageFr;

  /// No description provided for @householdLanguageEs.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get householdLanguageEs;

  /// No description provided for @householdNewFounderCode.
  ///
  /// In en, this message translates to:
  /// **'Setup key'**
  String get householdNewFounderCode;

  /// No description provided for @householdNewFounderHelp.
  ///
  /// In en, this message translates to:
  /// **'Use the setup key shown when your server was installed, or ask the person who runs it. This is not the code from your sign-in email.'**
  String get householdNewFounderHelp;

  /// No description provided for @householdNewCodeSaved.
  ///
  /// In en, this message translates to:
  /// **'Setup key saved from your setup link. You do not need to enter it again.'**
  String get householdNewCodeSaved;

  /// No description provided for @householdSeedExamples.
  ///
  /// In en, this message translates to:
  /// **'Start with examples — 5 tasks, 3 rewards'**
  String get householdSeedExamples;

  /// No description provided for @householdNewCreate.
  ///
  /// In en, this message translates to:
  /// **'Create family'**
  String get householdNewCreate;

  /// No description provided for @householdNewCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating your family …'**
  String get householdNewCreating;

  /// No description provided for @householdNewInvited.
  ///
  /// In en, this message translates to:
  /// **'I was invited'**
  String get householdNewInvited;

  /// No description provided for @householdInvitedNote.
  ///
  /// In en, this message translates to:
  /// **'Invitations are not available here.'**
  String get householdInvitedNote;

  /// No description provided for @householdNewSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get householdNewSignOut;

  /// No description provided for @householdNewErrNoCode.
  ///
  /// In en, this message translates to:
  /// **'This server needs a setup key to create a family. Use the key from the server installation, not your email code.'**
  String get householdNewErrNoCode;

  /// No description provided for @householdNewErrCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'This setup key is invalid or has already been used. Ask the person who runs your server for a new setup link or key.'**
  String get householdNewErrCodeWrong;

  /// No description provided for @householdNewErrRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a few minutes and try again.'**
  String get householdNewErrRateLimited;

  /// No description provided for @householdNewStalled.
  ///
  /// In en, this message translates to:
  /// **'This is taking longer than usual. Please wait, or sign out and sign in again. Do not create the family a second time.'**
  String get householdNewStalled;

  /// No description provided for @claimTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your server'**
  String get claimTitle;

  /// No description provided for @claimLead.
  ///
  /// In en, this message translates to:
  /// **'{host} has no family yet. The setup key from its installation lets you found it. Enter the email address that becomes the first parent account.'**
  String claimLead(String host);

  /// No description provided for @claimHeader.
  ///
  /// In en, this message translates to:
  /// **'Setting up {host}'**
  String claimHeader(String host);

  /// No description provided for @claimKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Setup key'**
  String get claimKeyLabel;

  /// No description provided for @claimKeyHelp.
  ///
  /// In en, this message translates to:
  /// **'From the server installation: the setup link or QR code carries it. Otherwise ask the person who runs your server.'**
  String get claimKeyHelp;

  /// No description provided for @claimChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the setup key…'**
  String get claimChecking;

  /// No description provided for @claimKeyReady.
  ///
  /// In en, this message translates to:
  /// **'Setup key accepted. The server is waiting for its family.'**
  String get claimKeyReady;

  /// No description provided for @claimKeyUsed.
  ///
  /// In en, this message translates to:
  /// **'This setup key has already been used. Ask the person who runs your server for a new one, or sign in if the family already exists.'**
  String get claimKeyUsed;

  /// No description provided for @claimKeyInvalid.
  ///
  /// In en, this message translates to:
  /// **'This setup key is not valid.'**
  String get claimKeyInvalid;

  /// No description provided for @claimNextCode.
  ///
  /// In en, this message translates to:
  /// **'Next: a code from your email, then your family.'**
  String get claimNextCode;

  /// No description provided for @claimNextPassword.
  ///
  /// In en, this message translates to:
  /// **'Next: a password for your account, then your family.'**
  String get claimNextPassword;

  /// No description provided for @claimHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get claimHaveAccount;

  /// No description provided for @doorUnclaimedTitle.
  ///
  /// In en, this message translates to:
  /// **'This server has no family yet'**
  String get doorUnclaimedTitle;

  /// No description provided for @doorUnclaimedBody.
  ///
  /// In en, this message translates to:
  /// **'Whoever installed it has the setup key. With it you found the family; afterwards, others join by invitation.'**
  String get doorUnclaimedBody;

  /// No description provided for @doorUnclaimedAction.
  ///
  /// In en, this message translates to:
  /// **'I have the setup key'**
  String get doorUnclaimedAction;

  /// No description provided for @errSetupKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'This server has no family yet. Only the setup key from its installation can create the first account.'**
  String get errSetupKeyRequired;

  /// No description provided for @setupPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get setupPrivacy;

  /// No description provided for @householdMembersTitle.
  ///
  /// In en, this message translates to:
  /// **'Who else is in your family?'**
  String get householdMembersTitle;

  /// No description provided for @householdMembersYou.
  ///
  /// In en, this message translates to:
  /// **'{name} (you)'**
  String householdMembersYou(String name);

  /// No description provided for @householdKindChild.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get householdKindChild;

  /// No description provided for @householdKindAdult.
  ///
  /// In en, this message translates to:
  /// **'Adult'**
  String get householdKindAdult;

  /// No description provided for @householdMembersName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get householdMembersName;

  /// No description provided for @householdMembersAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a person'**
  String get householdMembersAdd;

  /// No description provided for @householdMembersRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get householdMembersRemove;

  /// No description provided for @householdMembersDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get householdMembersDone;

  /// No description provided for @householdMembersSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get householdMembersSkip;

  /// No description provided for @householdMembersHelp.
  ///
  /// In en, this message translates to:
  /// **'You can invite adults later.'**
  String get householdMembersHelp;

  /// No description provided for @householdFunctionsTitle.
  ///
  /// In en, this message translates to:
  /// **'What should WuselWall do for you?'**
  String get householdFunctionsTitle;

  /// No description provided for @householdFunctionsIntro.
  ///
  /// In en, this message translates to:
  /// **'The calendar and Today are always there. Choose what else you need.'**
  String get householdFunctionsIntro;

  /// No description provided for @householdFunctionsLater.
  ///
  /// In en, this message translates to:
  /// **'You can change this any time under Settings → Family → Functions.'**
  String get householdFunctionsLater;

  /// No description provided for @householdFunctionsContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get householdFunctionsContinue;

  /// No description provided for @householdFunctionsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving …'**
  String get householdFunctionsSaving;

  /// No description provided for @householdFunctionsFailed.
  ///
  /// In en, this message translates to:
  /// **'That didn’t work. Try again, or go on and change it later under Settings → Family → Functions.'**
  String get householdFunctionsFailed;

  /// No description provided for @householdFunctionsContinueAnyway.
  ///
  /// In en, this message translates to:
  /// **'Continue anyway'**
  String get householdFunctionsContinueAnyway;

  /// No description provided for @householdFunctionsAlsoOff.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{modules} needs {required} and is now off too.} other{{modules} need {required} and are now off too.}}'**
  String householdFunctionsAlsoOff(int count, String modules, String required);

  /// No description provided for @householdFunctionsAlsoOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{module} needs {required}, so that is on now too.} other{{module} needs {required}, so those are on now too.}}'**
  String householdFunctionsAlsoOn(int count, String module, String required);

  /// No description provided for @householdDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'{owner} {device}'**
  String householdDeviceLabel(String owner, String device);

  /// No description provided for @householdDeviceIphone.
  ///
  /// In en, this message translates to:
  /// **'iPhone'**
  String get householdDeviceIphone;

  /// No description provided for @householdDeviceAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android phone'**
  String get householdDeviceAndroid;

  /// No description provided for @householdDeviceBrowser.
  ///
  /// In en, this message translates to:
  /// **'browser'**
  String get householdDeviceBrowser;

  /// No description provided for @householdDeviceComputer.
  ///
  /// In en, this message translates to:
  /// **'computer'**
  String get householdDeviceComputer;

  /// No description provided for @emailContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get emailContinue;

  /// No description provided for @emailSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get emailSendCode;

  /// No description provided for @signInAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Your account'**
  String get signInAccountTitle;

  /// No description provided for @signInCodeLead.
  ///
  /// In en, this message translates to:
  /// **'We’ll send a 6-digit code to your email address. New here? The code creates your account. Already have one? The code signs you in.'**
  String get signInCodeLead;

  /// No description provided for @signInCodeLeadUnclaimed.
  ///
  /// In en, this message translates to:
  /// **'We’ll send a 6-digit code to your email address to sign you in. A new account needs the setup key first.'**
  String get signInCodeLeadUnclaimed;

  /// No description provided for @signInPasswordLead.
  ///
  /// In en, this message translates to:
  /// **'For accounts that already have a password. No password yet, or forgot it? Use an email code instead.'**
  String get signInPasswordLead;

  /// No description provided for @passwordSignInLeadUnclaimed.
  ///
  /// In en, this message translates to:
  /// **'For accounts that already exist. A new account needs the setup key first.'**
  String get passwordSignInLeadUnclaimed;

  /// No description provided for @signInMethodReady.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready.'**
  String get signInMethodReady;

  /// No description provided for @emailHavePassword.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a password'**
  String get emailHavePassword;

  /// No description provided for @emailWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get emailWrongCredentials;

  /// No description provided for @emailUseCodeInstead.
  ///
  /// In en, this message translates to:
  /// **'Use an email code instead'**
  String get emailUseCodeInstead;

  /// No description provided for @emailOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection – signing in by email needs one.'**
  String get emailOffline;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address.'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get passwordRequired;

  /// No description provided for @emailSendingCode.
  ///
  /// In en, this message translates to:
  /// **'Sending code…'**
  String get emailSendingCode;

  /// No description provided for @signInProgress.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signInProgress;

  /// No description provided for @emailCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get emailCodeTitle;

  /// No description provided for @emailCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}. Enter it here within 10 minutes.'**
  String emailCodeSent(String email);

  /// No description provided for @emailCodeFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Six-digit code'**
  String get emailCodeFieldLabel;

  /// No description provided for @emailCodeWrong.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Try again, or ask for a new one.'**
  String get emailCodeWrong;

  /// No description provided for @emailCodeResendIn.
  ///
  /// In en, this message translates to:
  /// **'No code? Send again (in {seconds} s)'**
  String emailCodeResendIn(int seconds);

  /// No description provided for @emailCodeResend.
  ///
  /// In en, this message translates to:
  /// **'No code? Send again'**
  String get emailCodeResend;

  /// No description provided for @emailCodeSpam.
  ///
  /// In en, this message translates to:
  /// **'Check your spam folder.'**
  String get emailCodeSpam;

  /// No description provided for @emailCodeResent.
  ///
  /// In en, this message translates to:
  /// **'A new code is on its way.'**
  String get emailCodeResent;

  /// No description provided for @emailCodeOtherMethod.
  ///
  /// In en, this message translates to:
  /// **'Choose another way'**
  String get emailCodeOtherMethod;

  /// No description provided for @emailCodeOtherAddress.
  ///
  /// In en, this message translates to:
  /// **'Another email address'**
  String get emailCodeOtherAddress;

  /// No description provided for @signInMethodTitle.
  ///
  /// In en, this message translates to:
  /// **'How would you like to sign in next time?'**
  String get signInMethodTitle;

  /// No description provided for @signInMethodCode.
  ///
  /// In en, this message translates to:
  /// **'With a code by email — nothing to remember'**
  String get signInMethodCode;

  /// No description provided for @signInMethodPassword.
  ///
  /// In en, this message translates to:
  /// **'With a password'**
  String get signInMethodPassword;

  /// No description provided for @passwordStrengthShort.
  ///
  /// In en, this message translates to:
  /// **'Still too short'**
  String get passwordStrengthShort;

  /// No description provided for @passwordStrengthWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get passwordStrengthWeak;

  /// No description provided for @passwordStrengthFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get passwordStrengthFair;

  /// No description provided for @passwordStrengthStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get passwordStrengthStrong;

  /// No description provided for @settingsPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get settingsPasswordTitle;

  /// No description provided for @settingsPasswordSet.
  ///
  /// In en, this message translates to:
  /// **'Set. You can also sign in with email and password.'**
  String get settingsPasswordSet;

  /// No description provided for @settingsPasswordNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set. Signing in with an email code still works.'**
  String get settingsPasswordNotSet;

  /// No description provided for @passwordSetAction.
  ///
  /// In en, this message translates to:
  /// **'Set password'**
  String get passwordSetAction;

  /// No description provided for @passwordChangeAction.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordChangeAction;

  /// No description provided for @passwordSaved.
  ///
  /// In en, this message translates to:
  /// **'Your password is saved.'**
  String get passwordSaved;

  /// No description provided for @passwordDialogBody.
  ///
  /// In en, this message translates to:
  /// **'At least 10 characters. The email code always stays available.'**
  String get passwordDialogBody;

  /// No description provided for @signInMethodEmailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{email} — always available'**
  String signInMethodEmailSubtitle(String email);

  /// No description provided for @signInMethodAlwaysAvailable.
  ///
  /// In en, this message translates to:
  /// **'Always available'**
  String get signInMethodAlwaysAvailable;

  /// No description provided for @leaveLeaveTile.
  ///
  /// In en, this message translates to:
  /// **'Leave family'**
  String get leaveLeaveTile;

  /// No description provided for @leaveLeaveExplain.
  ///
  /// In en, this message translates to:
  /// **'Your account leaves the family. Your devices sign out. Entries stay with the family; afterwards you can start another family or join one.'**
  String get leaveLeaveExplain;

  /// No description provided for @leaveLeaveBlocked.
  ///
  /// In en, this message translates to:
  /// **'Invite a second adult first, or delete the family.'**
  String get leaveLeaveBlocked;

  /// No description provided for @leaveLeaveDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the family?'**
  String get leaveLeaveDialogTitle;

  /// No description provided for @leaveLeaveDialogBody.
  ///
  /// In en, this message translates to:
  /// **'You lose access to this family. It stays as it is, and the others stay in it.'**
  String get leaveLeaveDialogBody;

  /// No description provided for @leaveLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveLeaveConfirm;

  /// No description provided for @leaveCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get leaveCancel;

  /// No description provided for @leaveDeleteTile.
  ///
  /// In en, this message translates to:
  /// **'Delete family'**
  String get leaveDeleteTile;

  /// No description provided for @leaveDeleteExplain.
  ///
  /// In en, this message translates to:
  /// **'The family and all its data are deleted immediately and permanently. All devices sign out. This cannot be undone.'**
  String get leaveDeleteExplain;

  /// No description provided for @leaveDeleteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the family?'**
  String get leaveDeleteDialogTitle;

  /// No description provided for @leaveDeleteDialogBody.
  ///
  /// In en, this message translates to:
  /// **'All devices sign out, and the family is permanently deleted with all its data.'**
  String get leaveDeleteDialogBody;

  /// No description provided for @leaveDeleteNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Type ‘{name}’ to confirm'**
  String leaveDeleteNameLabel(String name);

  /// No description provided for @leaveDeleteNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get leaveDeleteNext;

  /// No description provided for @leaveDeleteWordTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete for good?'**
  String get leaveDeleteWordTitle;

  /// No description provided for @leaveDeleteWordBody.
  ///
  /// In en, this message translates to:
  /// **'The family and all its data are deleted immediately and permanently. Nobody can restore them, not even a parent. Export the data first if you want to keep it.'**
  String get leaveDeleteWordBody;

  /// The word the guardian types in capitals to delete the family for good.
  ///
  /// In en, this message translates to:
  /// **'DELETE'**
  String get leaveDeleteWord;

  /// No description provided for @leaveDeleteWordLabel.
  ///
  /// In en, this message translates to:
  /// **'Type {word} to delete the family for good'**
  String leaveDeleteWordLabel(String word);

  /// No description provided for @leaveDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete family'**
  String get leaveDeleteConfirm;

  /// No description provided for @leaveDeletedTitle.
  ///
  /// In en, this message translates to:
  /// **'{family} will be deleted for good on {date}'**
  String leaveDeletedTitle(String family, String date);

  /// No description provided for @leaveDeletedBodyGuardian.
  ///
  /// In en, this message translates to:
  /// **'You can restore the family. All data is still there. This phone becomes the family\'s phone again; the other devices sign in again.'**
  String get leaveDeletedBodyGuardian;

  /// No description provided for @leaveDeletedBodyMember.
  ///
  /// In en, this message translates to:
  /// **'Only a parent can restore the family. You can also start afresh; then your account leaves this family.'**
  String get leaveDeletedBodyMember;

  /// No description provided for @leaveRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get leaveRestore;

  /// No description provided for @leaveStartAfresh.
  ///
  /// In en, this message translates to:
  /// **'Start afresh'**
  String get leaveStartAfresh;

  /// No description provided for @leaveStartAfreshHint.
  ///
  /// In en, this message translates to:
  /// **'Your account leaves the deleted family, and you start a new one.'**
  String get leaveStartAfreshHint;

  /// No description provided for @leaveErrConfirmName.
  ///
  /// In en, this message translates to:
  /// **'The name does not match.'**
  String get leaveErrConfirmName;

  /// No description provided for @leaveErrHouseholdDeleted.
  ///
  /// In en, this message translates to:
  /// **'This family has been deleted.'**
  String get leaveErrHouseholdDeleted;

  /// No description provided for @leaveErrRestoreExpired.
  ///
  /// In en, this message translates to:
  /// **'This family can no longer be restored.'**
  String get leaveErrRestoreExpired;

  /// No description provided for @leaveErrNotDeleted.
  ///
  /// In en, this message translates to:
  /// **'This family is not deleted.'**
  String get leaveErrNotDeleted;

  /// No description provided for @leaveErrAdultRequired.
  ///
  /// In en, this message translates to:
  /// **'Only adults have their own account.'**
  String get leaveErrAdultRequired;

  /// No description provided for @leaveErrAlreadyInHousehold.
  ///
  /// In en, this message translates to:
  /// **'This account already belongs to a family.'**
  String get leaveErrAlreadyInHousehold;

  /// No description provided for @inviteDoorAction.
  ///
  /// In en, this message translates to:
  /// **'I have an invitation code'**
  String get inviteDoorAction;

  /// No description provided for @inviteCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Invitation'**
  String get inviteCodeTitle;

  /// No description provided for @inviteCodeBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the code, or paste the link you were sent.'**
  String get inviteCodeBody;

  /// No description provided for @inviteCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code or link'**
  String get inviteCodeLabel;

  /// No description provided for @inviteCheckAction.
  ///
  /// In en, this message translates to:
  /// **'Check invitation'**
  String get inviteCheckAction;

  /// No description provided for @inviteCodeInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'That is neither an invitation code nor a WuselWall link.'**
  String get inviteCodeInvalidFormat;

  /// No description provided for @inviteCodeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the code or link.'**
  String get inviteCodeEmpty;

  /// No description provided for @inviteNoLonger.
  ///
  /// In en, this message translates to:
  /// **'This invitation is no longer valid. Ask the person who invited you for a new one.'**
  String get inviteNoLonger;

  /// No description provided for @inviteRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a few minutes and try again.'**
  String get inviteRateLimited;

  /// No description provided for @inviteBanner.
  ///
  /// In en, this message translates to:
  /// **'{inviter} has invited you to {household}'**
  String inviteBanner(String inviter, String household);

  /// No description provided for @inviteBannerNoInviter.
  ///
  /// In en, this message translates to:
  /// **'You are invited to {household}'**
  String inviteBannerNoInviter(String household);

  /// No description provided for @inviteRoleLineGuardian.
  ///
  /// In en, this message translates to:
  /// **'As a parent you see everything and approve rewards.'**
  String get inviteRoleLineGuardian;

  /// No description provided for @inviteRoleLineMember.
  ///
  /// In en, this message translates to:
  /// **'As another adult you tick off tasks, without approving rewards.'**
  String get inviteRoleLineMember;

  /// No description provided for @inviteContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue to sign-in'**
  String get inviteContinue;

  /// No description provided for @inviteJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get inviteJoin;

  /// No description provided for @inviteNewFamilyInstead.
  ///
  /// In en, this message translates to:
  /// **'Start my own family'**
  String get inviteNewFamilyInstead;

  /// No description provided for @inviteJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'You are {name} in {household}'**
  String inviteJoinTitle(String name, String household);

  /// No description provided for @inviteJoinHint.
  ///
  /// In en, this message translates to:
  /// **'Your name and colour, as the family sees them. You can change them later in Settings.'**
  String get inviteJoinHint;

  /// No description provided for @inviteJoinDecline.
  ///
  /// In en, this message translates to:
  /// **'Don\'t join'**
  String get inviteJoinDecline;

  /// No description provided for @inviteAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'You are already in {household}.'**
  String inviteAlreadyIn(String household);

  /// No description provided for @inviteAlreadyInTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re already in {household}'**
  String inviteAlreadyInTitle(String household);

  /// No description provided for @inviteAlreadyInSame.
  ///
  /// In en, this message translates to:
  /// **'This invitation is for {household}, and you\'re already in it. There\'s nothing more to do.'**
  String inviteAlreadyInSame(String household);

  /// No description provided for @inviteAlreadyInLeaveHint.
  ///
  /// In en, this message translates to:
  /// **'An account belongs to one family only. To join, first leave the family you\'re in now; the invitation then carries on.'**
  String get inviteAlreadyInLeaveHint;

  /// No description provided for @inviteAlreadyInLeaveHintUnknown.
  ///
  /// In en, this message translates to:
  /// **'An account belongs to one family only. To join another, first leave the family you\'re in now, then open the invitation again.'**
  String get inviteAlreadyInLeaveHintUnknown;

  /// No description provided for @inviteAlreadyInDevice.
  ///
  /// In en, this message translates to:
  /// **'This device already belongs to a family. Open the invitation on the invited person\'s own phone.'**
  String get inviteAlreadyInDevice;

  /// No description provided for @invitePartnerPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Who would you like to invite?'**
  String get invitePartnerPickTitle;

  /// No description provided for @invitePartnerExisting.
  ///
  /// In en, this message translates to:
  /// **'Already in the family, no account yet'**
  String get invitePartnerExisting;

  /// No description provided for @invitePartnerSomeoneElse.
  ///
  /// In en, this message translates to:
  /// **'Someone else'**
  String get invitePartnerSomeoneElse;

  /// No description provided for @invitePartnerSomeoneElseHint.
  ///
  /// In en, this message translates to:
  /// **'Adds a new adult to the family'**
  String get invitePartnerSomeoneElseHint;

  /// No description provided for @inviteNothingKept.
  ///
  /// In en, this message translates to:
  /// **'There is no invitation to join any more.'**
  String get inviteNothingKept;

  /// No description provided for @inviteResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Invitation for {name}'**
  String inviteResultTitle(String name);

  /// No description provided for @inviteResultHint.
  ///
  /// In en, this message translates to:
  /// **'The person enters the code in WuselWall, or scans the QR code.'**
  String get inviteResultHint;

  /// No description provided for @inviteValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until {date}'**
  String inviteValidUntil(String date);

  /// No description provided for @inviteQrLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code of the invitation'**
  String get inviteQrLabel;

  /// No description provided for @inviteShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get inviteShare;

  /// No description provided for @inviteDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get inviteDone;

  /// No description provided for @inviteShareMessage.
  ///
  /// In en, this message translates to:
  /// **'Join {household} on WuselWall: {link} — or enter the code {code} in the app, on the server {server}.'**
  String inviteShareMessage(
    String household,
    String link,
    String code,
    String server,
  );

  /// No description provided for @inviteAdultTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite an adult'**
  String get inviteAdultTitle;

  /// No description provided for @inviteAdultName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get inviteAdultName;

  /// No description provided for @inviteAdultRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get inviteAdultRole;

  /// No description provided for @inviteRoleGuardian.
  ///
  /// In en, this message translates to:
  /// **'Parent'**
  String get inviteRoleGuardian;

  /// No description provided for @inviteRoleMember.
  ///
  /// In en, this message translates to:
  /// **'Other adult'**
  String get inviteRoleMember;

  /// No description provided for @inviteRoleGuardianHelp.
  ///
  /// In en, this message translates to:
  /// **'Sees everything and approves rewards.'**
  String get inviteRoleGuardianHelp;

  /// No description provided for @inviteRoleMemberHelp.
  ///
  /// In en, this message translates to:
  /// **'Ticks off tasks but does not approve rewards. For an au pair or grandparents.'**
  String get inviteRoleMemberHelp;

  /// No description provided for @inviteAdultEmail.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get inviteAdultEmail;

  /// No description provided for @inviteAdultEmailHelp.
  ///
  /// In en, this message translates to:
  /// **'With this address the person finds the invitation by itself when signing in.'**
  String get inviteAdultEmailHelp;

  /// No description provided for @inviteEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'That does not look like an email address.'**
  String get inviteEmailInvalid;

  /// No description provided for @inviteCreate.
  ///
  /// In en, this message translates to:
  /// **'Create invitation'**
  String get inviteCreate;

  /// No description provided for @inviteInviteAction.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get inviteInviteAction;

  /// No description provided for @inviteOpenUntil.
  ///
  /// In en, this message translates to:
  /// **'Invited · until {date}'**
  String inviteOpenUntil(String date);

  /// No description provided for @inviteShareAgain.
  ///
  /// In en, this message translates to:
  /// **'Share again'**
  String get inviteShareAgain;

  /// No description provided for @inviteWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get inviteWithdraw;

  /// No description provided for @inviteWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Invitation withdrawn.'**
  String get inviteWithdrawn;

  /// No description provided for @inviteScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan invitation'**
  String get inviteScanTitle;

  /// No description provided for @accountDeleteTile.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDeleteTile;

  /// No description provided for @accountDeleteExplain.
  ///
  /// In en, this message translates to:
  /// **'Your account and its sign-in methods are deleted, and you are signed out everywhere. Your profile stays in the family with its history.'**
  String get accountDeleteExplain;

  /// No description provided for @accountDeleteBlocked.
  ///
  /// In en, this message translates to:
  /// **'You are the last parent with an account in this family. Invite a second adult first, or delete the family.'**
  String get accountDeleteBlocked;

  /// No description provided for @accountDeleteDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get accountDeleteDialogTitle;

  /// No description provided for @accountDeleteDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone. Your sign-in is removed, and your profile stays in the family.'**
  String get accountDeleteDialogBody;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDeleteConfirm;

  /// No description provided for @accountDeleteRefused.
  ///
  /// In en, this message translates to:
  /// **'The account could not be deleted. Try again later.'**
  String get accountDeleteRefused;

  /// No description provided for @accountDeleteReauthTitle.
  ///
  /// In en, this message translates to:
  /// **'Please confirm it is you'**
  String get accountDeleteReauthTitle;

  /// No description provided for @accountDeleteReauthBody.
  ///
  /// In en, this message translates to:
  /// **'Deleting an account needs a fresh sign-in. We send a code to {email}.'**
  String accountDeleteReauthBody(String email);

  /// No description provided for @accountDeleteReauthSend.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get accountDeleteReauthSend;

  /// No description provided for @accountDeleteReauthCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get accountDeleteReauthCodeLabel;

  /// No description provided for @accountDeleteReauthConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get accountDeleteReauthConfirm;

  /// No description provided for @accountDeleteReauthSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again first, then you can delete the account.'**
  String get accountDeleteReauthSignInAgain;

  /// No description provided for @mfaResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset two-factor'**
  String get mfaResetAction;

  /// No description provided for @mfaResetHint.
  ///
  /// In en, this message translates to:
  /// **'When the authenticator app is lost'**
  String get mfaResetHint;

  /// No description provided for @mfaResetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset two-factor?'**
  String get mfaResetConfirmTitle;

  /// No description provided for @mfaResetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{name} can sign in without a second factor afterwards and set it up again.'**
  String mfaResetConfirmBody(String name);

  /// No description provided for @mfaResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get mfaResetConfirm;

  /// No description provided for @mfaResetDone.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s second factor is reset.'**
  String mfaResetDone(String name);

  /// No description provided for @serverTitle.
  ///
  /// In en, this message translates to:
  /// **'Which server?'**
  String get serverTitle;

  /// No description provided for @serverLead.
  ///
  /// In en, this message translates to:
  /// **'WuselWall keeps your family\'s data on your family\'s own server. Enter its address, or scan its QR code.'**
  String get serverLead;

  /// No description provided for @serverAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddressLabel;

  /// No description provided for @serverAddressHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. api.example.org'**
  String get serverAddressHint;

  /// No description provided for @serverAddressHelper.
  ///
  /// In en, this message translates to:
  /// **'With an invitation: the link, or code and server like K7QM3XRP@api.example.org'**
  String get serverAddressHelper;

  /// No description provided for @serverConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get serverConnect;

  /// No description provided for @serverScan.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get serverScan;

  /// No description provided for @serverDemo.
  ///
  /// In en, this message translates to:
  /// **'Try it without a server'**
  String get serverDemo;

  /// No description provided for @serverDemoHint.
  ///
  /// In en, this message translates to:
  /// **'With an example family. Nothing leaves this device.'**
  String get serverDemoHint;

  /// No description provided for @serverHelp.
  ///
  /// In en, this message translates to:
  /// **'No server yet? The guide at wuselwall.app/docs shows how to set one up.'**
  String get serverHelp;

  /// No description provided for @serverInvalid.
  ///
  /// In en, this message translates to:
  /// **'That is not a server address.'**
  String get serverInvalid;

  /// No description provided for @serverEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter the server\'s address.'**
  String get serverEmpty;

  /// No description provided for @serverUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The server does not answer. Is the address right, and are you online?'**
  String get serverUnreachable;

  /// No description provided for @serverNotWuselwall.
  ///
  /// In en, this message translates to:
  /// **'There is no WuselWall server at this address.'**
  String get serverNotWuselwall;

  /// No description provided for @serverTooOld.
  ///
  /// In en, this message translates to:
  /// **'This server needs an update. Ask whoever runs it to update WuselWall.'**
  String get serverTooOld;

  /// No description provided for @serverAppTooOld.
  ///
  /// In en, this message translates to:
  /// **'This server needs a newer version of the app. Please update WuselWall.'**
  String get serverAppTooOld;

  /// No description provided for @serverLinkWithoutServer.
  ///
  /// In en, this message translates to:
  /// **'This link does not say which server it belongs to. Enter the server\'s address above, then the code.'**
  String get serverLinkWithoutServer;

  /// No description provided for @inviteResultServer.
  ///
  /// In en, this message translates to:
  /// **'Server: {server}'**
  String inviteResultServer(String server);

  /// No description provided for @linkOtherServerTitle.
  ///
  /// In en, this message translates to:
  /// **'This link belongs to another server'**
  String get linkOtherServerTitle;

  /// No description provided for @linkSwitchBody.
  ///
  /// In en, this message translates to:
  /// **'The link points to {host}, but this app is connected to {current}. Switch to {host}?'**
  String linkSwitchBody(String host, String current);

  /// No description provided for @linkSwitchAction.
  ///
  /// In en, this message translates to:
  /// **'Switch server'**
  String get linkSwitchAction;

  /// No description provided for @linkOtherServerBody.
  ///
  /// In en, this message translates to:
  /// **'The link points to {host}, but you are signed in on {current}. Sign out first (Settings → Change server), then open the link again.'**
  String linkOtherServerBody(String host, String current);

  /// No description provided for @serverIncompatibleTitle.
  ///
  /// In en, this message translates to:
  /// **'Server and app don\'t fit together'**
  String get serverIncompatibleTitle;

  /// No description provided for @serverChooseOther.
  ///
  /// In en, this message translates to:
  /// **'Choose another server'**
  String get serverChooseOther;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'Example family: nothing is saved'**
  String get demoBanner;

  /// No description provided for @demoExit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get demoExit;

  /// No description provided for @settingsServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// No description provided for @settingsServerBody.
  ///
  /// In en, this message translates to:
  /// **'This app talks to {address}. Scan this code with the WuselWall app on another device to connect it to the same server.'**
  String settingsServerBody(String address);

  /// No description provided for @settingsServerSwitch.
  ///
  /// In en, this message translates to:
  /// **'Change server'**
  String get settingsServerSwitch;

  /// No description provided for @settingsServerSwitchConfirm.
  ///
  /// In en, this message translates to:
  /// **'This device will be signed out and forget everything stored on it. Then you can choose another server.'**
  String get settingsServerSwitchConfirm;

  /// No description provided for @setupPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue on your phone'**
  String get setupPhoneTitle;

  /// No description provided for @setupPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'Open the WuselWall app on your phone, choose this server by scanning the code, then sign in there.'**
  String get setupPhoneBody;

  /// No description provided for @shortcutTitle.
  ///
  /// In en, this message translates to:
  /// **'Apps and automations'**
  String get shortcutTitle;

  /// No description provided for @shortcutSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Siri and other automations, each with a key'**
  String get shortcutSettingsSubtitle;

  /// No description provided for @shortcutIntro.
  ///
  /// In en, this message translates to:
  /// **'A key lets another app use WuselWall as one person. An automation key, for example for a shortcut with Siri on the iPhone or any other app that can call a web address, reads and adds: it puts things on the shopping list and tells you what is on today, what there is to eat or who has PE tomorrow. It cannot delete or manage anything.'**
  String get shortcutIntro;

  /// No description provided for @shortcutEmpty.
  ///
  /// In en, this message translates to:
  /// **'No keys yet.'**
  String get shortcutEmpty;

  /// No description provided for @shortcutKioskNote.
  ///
  /// In en, this message translates to:
  /// **'Keys are created on a personal phone, not on the wall display.'**
  String get shortcutKioskNote;

  /// No description provided for @shortcutNew.
  ///
  /// In en, this message translates to:
  /// **'New key'**
  String get shortcutNew;

  /// No description provided for @shortcutLabelField.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get shortcutLabelField;

  /// No description provided for @shortcutLabelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. iPhone'**
  String get shortcutLabelHint;

  /// No description provided for @shortcutForWhom.
  ///
  /// In en, this message translates to:
  /// **'For whom?'**
  String get shortcutForWhom;

  /// No description provided for @shortcutForWhomHelp.
  ///
  /// In en, this message translates to:
  /// **'The shortcut acts as this person: it ticks their tasks and tells their points.'**
  String get shortcutForWhomHelp;

  /// No description provided for @shortcutCreate.
  ///
  /// In en, this message translates to:
  /// **'Create key'**
  String get shortcutCreate;

  /// No description provided for @shortcutKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Key for {name}'**
  String shortcutKeyTitle(String name);

  /// No description provided for @shortcutKeyOnce.
  ///
  /// In en, this message translates to:
  /// **'This key is shown only now. Whoever has it can read and add as {name}, so treat it like a password. In Apple’s Shortcuts app it syncs through iCloud.'**
  String shortcutKeyOnce(String name);

  /// No description provided for @shortcutCopyKey.
  ///
  /// In en, this message translates to:
  /// **'Copy key'**
  String get shortcutCopyKey;

  /// No description provided for @shortcutAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get shortcutAddressLabel;

  /// No description provided for @shortcutCopyAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get shortcutCopyAddress;

  /// No description provided for @shortcutCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied.'**
  String get shortcutCopied;

  /// No description provided for @shortcutHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get shortcutHowTitle;

  /// No description provided for @shortcutHowSteps.
  ///
  /// In en, this message translates to:
  /// **'Any app sends the same request. With Apple Shortcuts, create a shortcut with the action “Get Contents of URL”: the address with /today at the end, and a header “Authorization” with “Bearer ”, a space and the key. Then add “Show Result” or “Speak Text”. The guide at wuselwall.app/docs/en/settings/shortcuts shows every shortcut.'**
  String get shortcutHowSteps;

  /// No description provided for @shortcutLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used: {when}'**
  String shortcutLastUsed(String when);

  /// No description provided for @shortcutNeverUsed.
  ///
  /// In en, this message translates to:
  /// **'Never used'**
  String get shortcutNeverUsed;

  /// No description provided for @shortcutUseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 request} other{{count} requests}}'**
  String shortcutUseCount(int count);

  /// No description provided for @shortcutRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get shortcutRevoked;

  /// No description provided for @shortcutRevokeAction.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get shortcutRevokeAction;

  /// No description provided for @shortcutRevokeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Revoke “{label}”? The shortcut stops working at once.'**
  String shortcutRevokeConfirm(String label);

  /// No description provided for @shortcutErrLabel.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name of at most 60 characters.'**
  String get shortcutErrLabel;

  /// No description provided for @shortcutErrLimit.
  ///
  /// In en, this message translates to:
  /// **'This person already has ten keys. Please revoke one first.'**
  String get shortcutErrLimit;

  /// No description provided for @shortcutSectionAutomations.
  ///
  /// In en, this message translates to:
  /// **'Automations'**
  String get shortcutSectionAutomations;

  /// No description provided for @shortcutSectionAssistants.
  ///
  /// In en, this message translates to:
  /// **'AI assistants'**
  String get shortcutSectionAssistants;

  /// No description provided for @shortcutKindShortcut.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get shortcutKindShortcut;

  /// No description provided for @shortcutKindAssistant.
  ///
  /// In en, this message translates to:
  /// **'AI assistant'**
  String get shortcutKindAssistant;

  /// No description provided for @shortcutKindShortcutHelp.
  ///
  /// In en, this message translates to:
  /// **'For Siri and Apple Shortcuts, or any app that can call a web address: it reads and adds, for example to the shopping list.'**
  String get shortcutKindShortcutHelp;

  /// No description provided for @shortcutKindAssistantHelp.
  ///
  /// In en, this message translates to:
  /// **'For an AI assistant that speaks MCP, such as Claude: it only reads, and only adults get one.'**
  String get shortcutKindAssistantHelp;

  /// No description provided for @shortcutAssistantLabelHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Claude on the laptop'**
  String get shortcutAssistantLabelHint;

  /// No description provided for @shortcutAssistantKeyOnce.
  ///
  /// In en, this message translates to:
  /// **'This key is shown only now. With it, an assistant reads the whole family\'s week as {name}: appointments, who is away, the children\'s timetables, tasks, meals and the shopping list. What it reads goes to the assistant\'s provider. Treat the key like a password.'**
  String shortcutAssistantKeyOnce(String name);

  /// No description provided for @shortcutAssistantHowSteps.
  ///
  /// In en, this message translates to:
  /// **'Add the address as an MCP server in your assistant and send the key as the header “Authorization” with “Bearer ”, a space and the key. The guide at wuselwall.app/docs/en/settings/shortcuts shows how for some assistants.'**
  String get shortcutAssistantHowSteps;

  /// No description provided for @shortcutErrAdultOnly.
  ///
  /// In en, this message translates to:
  /// **'Only adults get a key for an assistant.'**
  String get shortcutErrAdultOnly;

  /// No description provided for @reminderPackTitle.
  ///
  /// In en, this message translates to:
  /// **'Pack for tomorrow'**
  String get reminderPackTitle;

  /// No description provided for @reminderPackChild.
  ///
  /// In en, this message translates to:
  /// **'{name}: {items}'**
  String reminderPackChild(String name, String items);

  /// No description provided for @settingNotifyPackingTitle.
  ///
  /// In en, this message translates to:
  /// **'Packing reminder the evening before'**
  String get settingNotifyPackingTitle;

  /// No description provided for @settingNotifyPackingHelp.
  ///
  /// In en, this message translates to:
  /// **'At this time your phone says what has to go in the school bag for tomorrow, from the timetables (for example PE kit). Only when there is something to pack.'**
  String get settingNotifyPackingHelp;

  /// Title of the per-person setting notify.shopping_start
  ///
  /// In en, this message translates to:
  /// **'When somebody goes shopping'**
  String get settingNotifyShoppingStartTitle;

  /// Help text of the per-person setting notify.shopping_start
  ///
  /// In en, this message translates to:
  /// **'When another adult taps Go shopping, you see it on Today, and as a notification while the app is running, so you can still put something on the list. A closed app cannot be reached.'**
  String get settingNotifyShoppingStartHelp;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get appearanceSystem;

  /// No description provided for @appearanceSystemHelp.
  ///
  /// In en, this message translates to:
  /// **'Light or dark, as set on this device'**
  String get appearanceSystemHelp;

  /// No description provided for @appearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceDark;

  /// No description provided for @appearanceNightNote.
  ///
  /// In en, this message translates to:
  /// **'At night the wall display always shows its night view.'**
  String get appearanceNightNote;

  /// No description provided for @appearanceLookLight.
  ///
  /// In en, this message translates to:
  /// **'Light theme'**
  String get appearanceLookLight;

  /// No description provided for @appearanceLookDark.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get appearanceLookDark;

  /// No description provided for @lookFrisch.
  ///
  /// In en, this message translates to:
  /// **'Fresh'**
  String get lookFrisch;

  /// No description provided for @lookSonnig.
  ///
  /// In en, this message translates to:
  /// **'Sunny'**
  String get lookSonnig;

  /// No description provided for @lookBlaueStunde.
  ///
  /// In en, this message translates to:
  /// **'Blue hour'**
  String get lookBlaueStunde;

  /// No description provided for @lookSchiefer.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get lookSchiefer;

  /// No description provided for @lookPflaume.
  ///
  /// In en, this message translates to:
  /// **'Plum'**
  String get lookPflaume;

  /// No description provided for @lookKakao.
  ///
  /// In en, this message translates to:
  /// **'Cocoa'**
  String get lookKakao;

  /// No description provided for @firstLookTitle.
  ///
  /// In en, this message translates to:
  /// **'How should WuselWall look?'**
  String get firstLookTitle;

  /// No description provided for @firstLookHelp.
  ///
  /// In en, this message translates to:
  /// **'Only on this device. You can change it at any time under Settings, Appearance.'**
  String get firstLookHelp;

  /// No description provided for @firstLookDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get firstLookDone;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get languageSystem;

  /// No description provided for @languageSystemCurrent.
  ///
  /// In en, this message translates to:
  /// **'Automatic: {name}'**
  String languageSystemCurrent(String name);

  /// No description provided for @languageSystemHelp.
  ///
  /// In en, this message translates to:
  /// **'The language of this device; German when the app does not have it. German as it is written in your family’s country.'**
  String get languageSystemHelp;

  /// No description provided for @languageNameDe.
  ///
  /// In en, this message translates to:
  /// **'Deutsch'**
  String get languageNameDe;

  /// A German variant in the language picker, in its own name (specs/09 "Regional German").
  ///
  /// In en, this message translates to:
  /// **'Deutsch (Deutschland)'**
  String get languageNameDeDe;

  /// A German variant in the language picker, in its own name (specs/09 "Regional German").
  ///
  /// In en, this message translates to:
  /// **'Deutsch (Schweiz)'**
  String get languageNameDeCh;

  /// A German variant in the language picker, in its own name (specs/09 "Regional German").
  ///
  /// In en, this message translates to:
  /// **'Deutsch (Österreich)'**
  String get languageNameDeAt;

  /// No description provided for @languageNameEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageNameEn;

  /// No description provided for @languageNameFr.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get languageNameFr;

  /// No description provided for @languageNameEs.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageNameEs;

  /// No description provided for @settingsViewLabel.
  ///
  /// In en, this message translates to:
  /// **'Which settings to show'**
  String get settingsViewLabel;

  /// No description provided for @settingsViewAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get settingsViewAdvanced;

  /// No description provided for @settingsViewMoreHint.
  ///
  /// In en, this message translates to:
  /// **'More under Advanced, above. Hidden settings still apply.'**
  String get settingsViewMoreHint;

  /// No description provided for @schoolTimetableNeedsTerm.
  ///
  /// In en, this message translates to:
  /// **'The week shown is not in any term yet. Add the term it belongs to, then enter the lessons.'**
  String get schoolTimetableNeedsTerm;

  /// No description provided for @schoolTermContinue.
  ///
  /// In en, this message translates to:
  /// **'Save term and continue'**
  String get schoolTermContinue;

  /// No description provided for @schoolSetupFirstHint.
  ///
  /// In en, this message translates to:
  /// **'Bell times (from 8:00, 45 minutes) and a subject list are proposed. Both can be adjusted afterwards.'**
  String get schoolSetupFirstHint;

  /// No description provided for @schoolSetupCreate.
  ///
  /// In en, this message translates to:
  /// **'Add school'**
  String get schoolSetupCreate;

  /// No description provided for @schoolNextSteps.
  ///
  /// In en, this message translates to:
  /// **'Next steps'**
  String get schoolNextSteps;

  /// No description provided for @schoolNextStepEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter {name}’s timetable'**
  String schoolNextStepEnter(String name);

  /// No description provided for @schoolTermProposedHint.
  ///
  /// In en, this message translates to:
  /// **'Proposed: the current school year. Adjust the name and dates if your school counts differently.'**
  String get schoolTermProposedHint;

  /// No description provided for @schoolYearName.
  ///
  /// In en, this message translates to:
  /// **'School year {from}/{to}'**
  String schoolYearName(String from, String to);

  /// No description provided for @schoolCreateSubject.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}” as a subject'**
  String schoolCreateSubject(String name);

  /// No description provided for @schoolImportAction.
  ///
  /// In en, this message translates to:
  /// **'Read in…'**
  String get schoolImportAction;

  /// No description provided for @schoolImportFromText.
  ///
  /// In en, this message translates to:
  /// **'Paste as text'**
  String get schoolImportFromText;

  /// No description provided for @schoolImportFromPhoto.
  ///
  /// In en, this message translates to:
  /// **'Scan a photo'**
  String get schoolImportFromPhoto;

  /// No description provided for @schoolImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Read in a timetable'**
  String get schoolImportTitle;

  /// No description provided for @schoolImportProposedBy.
  ///
  /// In en, this message translates to:
  /// **'Proposed by {assistant}'**
  String schoolImportProposedBy(String assistant);

  /// No description provided for @schoolImportLessons.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 lesson} other{{count} lessons}}'**
  String schoolImportLessons(int count);

  /// No description provided for @schoolImportTermNew.
  ///
  /// In en, this message translates to:
  /// **'Term: {name} (will be created)'**
  String schoolImportTermNew(String name);

  /// No description provided for @schoolImportTermExisting.
  ///
  /// In en, this message translates to:
  /// **'Term: {name}'**
  String schoolImportTermExisting(String name);

  /// No description provided for @schoolImportReplaces.
  ///
  /// In en, this message translates to:
  /// **'Replaces {name}’s existing timetable ({count} lessons).'**
  String schoolImportReplaces(String name, int count);

  /// No description provided for @schoolImportNewSubjects.
  ///
  /// In en, this message translates to:
  /// **'New subjects'**
  String get schoolImportNewSubjects;

  /// No description provided for @schoolImportWarnUnmatchedTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 lesson matches no bell time and is left out.} other{{count} lessons match no bell time and are left out.}}'**
  String schoolImportWarnUnmatchedTimes(int count);

  /// No description provided for @schoolImportWarnPeriodsExtended.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{The bell times get 1 more lesson.} other{The bell times get {count} more lessons.}}'**
  String schoolImportWarnPeriodsExtended(int count);

  /// No description provided for @schoolImportWarnPeriodsDiffer.
  ///
  /// In en, this message translates to:
  /// **'The bell times on the sheet differ from the school’s; the school’s stay.'**
  String get schoolImportWarnPeriodsDiffer;

  /// No description provided for @schoolImportWarnSchoolDiffers.
  ///
  /// In en, this message translates to:
  /// **'The sheet names another school: {name}.'**
  String schoolImportWarnSchoolDiffers(String name);

  /// No description provided for @schoolImportApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get schoolImportApply;

  /// No description provided for @schoolImportDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get schoolImportDiscard;

  /// No description provided for @schoolImportApplied.
  ///
  /// In en, this message translates to:
  /// **'Timetable applied.'**
  String get schoolImportApplied;

  /// No description provided for @schoolImportDiscarded.
  ///
  /// In en, this message translates to:
  /// **'Proposal discarded.'**
  String get schoolImportDiscarded;

  /// No description provided for @schoolImportNoChild.
  ///
  /// In en, this message translates to:
  /// **'Add a child under Members first.'**
  String get schoolImportNoChild;

  /// No description provided for @schoolImportPasteTitle.
  ///
  /// In en, this message translates to:
  /// **'Read in from text'**
  String get schoolImportPasteTitle;

  /// No description provided for @schoolImportPasteIntro.
  ///
  /// In en, this message translates to:
  /// **'Paste a timetable as JSON in the WuselWall format. You see a preview before anything is saved.'**
  String get schoolImportPasteIntro;

  /// No description provided for @schoolImportCopyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Copy the instructions for the assistant'**
  String get schoolImportCopyPrompt;

  /// No description provided for @schoolImportPromptCopied.
  ///
  /// In en, this message translates to:
  /// **'Instructions copied.'**
  String get schoolImportPromptCopied;

  /// No description provided for @schoolImportPrompt.
  ///
  /// In en, this message translates to:
  /// **'Please read the timetable in the photo and return it as JSON in the format below, with no other text. Days as Mo, Tu, We, Th, Fr; periods as a number (1 = first lesson) or with start and end times; subjects with the short code on the sheet and, if known, the full name. Leave empty cells out. For A and B weeks set week: a or b. After-school care goes under care.'**
  String get schoolImportPrompt;

  /// No description provided for @schoolImportPasteHint.
  ///
  /// In en, this message translates to:
  /// **'Paste timetable JSON here'**
  String get schoolImportPasteHint;

  /// No description provided for @schoolImportRead.
  ///
  /// In en, this message translates to:
  /// **'Read in'**
  String get schoolImportRead;

  /// No description provided for @schoolImportErrNotJson.
  ///
  /// In en, this message translates to:
  /// **'That is not a timetable in the WuselWall format. Paste the complete JSON text.'**
  String get schoolImportErrNotJson;

  /// No description provided for @schoolImportErrNoLessons.
  ///
  /// In en, this message translates to:
  /// **'The text contains no lessons.'**
  String get schoolImportErrNoLessons;

  /// No description provided for @schoolImportErrTooMany.
  ///
  /// In en, this message translates to:
  /// **'That is more entries than a timetable can have.'**
  String get schoolImportErrTooMany;

  /// No description provided for @schoolImportErrBadLesson.
  ///
  /// In en, this message translates to:
  /// **'A lesson has no day, no period or no subject.'**
  String get schoolImportErrBadLesson;

  /// No description provided for @schoolImportErrBadDay.
  ///
  /// In en, this message translates to:
  /// **'“{value}” is no weekday.'**
  String schoolImportErrBadDay(String value);

  /// No description provided for @schoolImportErrBadTime.
  ///
  /// In en, this message translates to:
  /// **'“{value}” is no time of day.'**
  String schoolImportErrBadTime(String value);

  /// No description provided for @schoolProposalTitle.
  ///
  /// In en, this message translates to:
  /// **'Proposal from {assistant}'**
  String schoolProposalTitle(String assistant);

  /// No description provided for @schoolProposalSummary.
  ///
  /// In en, this message translates to:
  /// **'Timetable for {name}, {count} lessons'**
  String schoolProposalSummary(String name, int count);

  /// No description provided for @schoolProposalReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get schoolProposalReview;

  /// No description provided for @schoolProposalUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This proposal has a format this app version cannot read.'**
  String get schoolProposalUnreadable;

  /// No description provided for @schoolProposalErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'The proposal has an invalid format.'**
  String get schoolProposalErrInvalid;

  /// No description provided for @schoolProposalErrLimit.
  ///
  /// In en, this message translates to:
  /// **'Five proposals are already waiting. Review or discard them first.'**
  String get schoolProposalErrLimit;

  /// No description provided for @schoolProposalErrGone.
  ///
  /// In en, this message translates to:
  /// **'This proposal is already settled or has expired.'**
  String get schoolProposalErrGone;

  /// No description provided for @schoolScanIntro.
  ///
  /// In en, this message translates to:
  /// **'Your server reads the photo or the PDF; nothing leaves your home. A straight, bright photo of the whole sheet works best; the school\'s PDF is the most exact.'**
  String get schoolScanIntro;

  /// No description provided for @schoolScanCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get schoolScanCamera;

  /// No description provided for @schoolScanPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get schoolScanPick;

  /// No description provided for @schoolScanBusy.
  ///
  /// In en, this message translates to:
  /// **'Reading the sheet…'**
  String get schoolScanBusy;

  /// No description provided for @schoolScanNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Your server has no text recognition set up. The guide’s “Extras for the server” says how to add it. Until then: read in from text.'**
  String get schoolScanNotConfigured;

  /// No description provided for @schoolScanNothingFound.
  ///
  /// In en, this message translates to:
  /// **'No timetable was found in the photo. Try a straighter, brighter photo, or read the plan in from text.'**
  String get schoolScanNothingFound;

  /// No description provided for @schoolScanTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The photo is too large (6 MB at most).'**
  String get schoolScanTooLarge;

  /// No description provided for @schoolScanFailed.
  ///
  /// In en, this message translates to:
  /// **'The server’s text recognition did not answer. Try again later.'**
  String get schoolScanFailed;

  /// No description provided for @schoolScanWarnUnplaced.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 piece of text fit no cell. Compare the preview with the sheet.} other{{count} pieces of text fit no cell. Compare the preview with the sheet.}}'**
  String schoolScanWarnUnplaced(int count);

  /// No description provided for @savedMessage.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get savedMessage;

  /// No description provided for @settingsSectionThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get settingsSectionThisDevice;

  /// No description provided for @settingsSectionConnect.
  ///
  /// In en, this message translates to:
  /// **'Sharing and connections'**
  String get settingsSectionConnect;

  /// No description provided for @settingsMembersHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a person to change their name, colour, picture or role. Drag the handle to change the order on the wall.'**
  String get settingsMembersHint;

  /// No description provided for @familySettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name, time zone, data export, delete'**
  String get familySettingsSubtitle;

  /// No description provided for @familySettingsSubtitleBasic.
  ///
  /// In en, this message translates to:
  /// **'Your family\'s name'**
  String get familySettingsSubtitleBasic;

  /// No description provided for @familyTimezone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get familyTimezone;

  /// No description provided for @familyTimezoneHelp.
  ///
  /// In en, this message translates to:
  /// **'The wall and reminders follow this zone.'**
  String get familyTimezoneHelp;

  /// No description provided for @familyTimezoneSearch.
  ///
  /// In en, this message translates to:
  /// **'Search time zone'**
  String get familyTimezoneSearch;

  /// No description provided for @familyLocale.
  ///
  /// In en, this message translates to:
  /// **'Language on the wall'**
  String get familyLocale;

  /// No description provided for @familyLocaleHelp.
  ///
  /// In en, this message translates to:
  /// **'Public holidays on the wall display are named in this language.'**
  String get familyLocaleHelp;

  /// No description provided for @familyErrTimezone.
  ///
  /// In en, this message translates to:
  /// **'Unknown time zone.'**
  String get familyErrTimezone;

  /// No description provided for @memberColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get memberColour;

  /// No description provided for @memberAvatar.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get memberAvatar;

  /// No description provided for @memberAvatarInitial.
  ///
  /// In en, this message translates to:
  /// **'Initial'**
  String get memberAvatarInitial;

  /// No description provided for @memberKind.
  ///
  /// In en, this message translates to:
  /// **'Child or adult'**
  String get memberKind;

  /// No description provided for @memberRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get memberRole;

  /// No description provided for @memberRoleHelp.
  ///
  /// In en, this message translates to:
  /// **'Parents see everything and approve rewards. Other adults tick off tasks.'**
  String get memberRoleHelp;

  /// No description provided for @memberReadOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Only parents change other people. You can change your own name, colour and picture.'**
  String get memberReadOnlyHint;

  /// On the member page of a wall display, which may not edit members (the server refuses a kiosk).
  ///
  /// In en, this message translates to:
  /// **'Nobody is changed on the wall display. Change names, colours, pictures and birthdays in the app on a phone or tablet.'**
  String get memberKioskReadOnly;

  /// No description provided for @memberInactive.
  ///
  /// In en, this message translates to:
  /// **'No longer with us'**
  String get memberInactive;

  /// No description provided for @memberInactiveBody.
  ///
  /// In en, this message translates to:
  /// **'Off the wall, the avatar rows and new chores. History and points stay.'**
  String get memberInactiveBody;

  /// No description provided for @memberDeactivate.
  ///
  /// In en, this message translates to:
  /// **'No longer with us'**
  String get memberDeactivate;

  /// No description provided for @memberDeactivateBody.
  ///
  /// In en, this message translates to:
  /// **'{name} disappears from the wall, the avatar rows and new chores. History and points stay, and you can bring the person back here.'**
  String memberDeactivateBody(String name);

  /// No description provided for @memberDeactivateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the family\'s screens? History and points stay.'**
  String memberDeactivateConfirm(String name);

  /// No description provided for @memberReactivate.
  ///
  /// In en, this message translates to:
  /// **'Back with us'**
  String get memberReactivate;

  /// No description provided for @memberHasAccountHint.
  ///
  /// In en, this message translates to:
  /// **'{name} has an account and leaves the family from their own phone (Settings → Leave family).'**
  String memberHasAccountHint(String name);

  /// No description provided for @memberReorderHandle.
  ///
  /// In en, this message translates to:
  /// **'Change order'**
  String get memberReorderHandle;

  /// No description provided for @memberErrKindAdult.
  ///
  /// In en, this message translates to:
  /// **'A parent, or someone with an account, is an adult.'**
  String get memberErrKindAdult;

  /// No description provided for @memberErrRoleChild.
  ///
  /// In en, this message translates to:
  /// **'A child cannot be a parent. Make the person an adult first.'**
  String get memberErrRoleChild;

  /// No description provided for @memberErrSelf.
  ///
  /// In en, this message translates to:
  /// **'You cannot remove yourself. Another parent can.'**
  String get memberErrSelf;

  /// No description provided for @memberErrHasAccount.
  ///
  /// In en, this message translates to:
  /// **'This person has an account and leaves from their own phone.'**
  String get memberErrHasAccount;

  /// No description provided for @deviceRename.
  ///
  /// In en, this message translates to:
  /// **'Rename device'**
  String get deviceRename;

  /// No description provided for @deviceLastSeen.
  ///
  /// In en, this message translates to:
  /// **'last active {ago}'**
  String deviceLastSeen(String ago);

  /// No description provided for @deviceNeverSeen.
  ///
  /// In en, this message translates to:
  /// **'not active yet'**
  String get deviceNeverSeen;

  /// No description provided for @shoppingEditList.
  ///
  /// In en, this message translates to:
  /// **'Edit list'**
  String get shoppingEditList;

  /// No description provided for @shoppingListDefault.
  ///
  /// In en, this message translates to:
  /// **'Default list'**
  String get shoppingListDefault;

  /// No description provided for @shoppingListDefaultHelp.
  ///
  /// In en, this message translates to:
  /// **'The wall display writes to the default list.'**
  String get shoppingListDefaultHelp;

  /// No description provided for @shoppingCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get shoppingCategories;

  /// No description provided for @shoppingCategoriesHelp.
  ///
  /// In en, this message translates to:
  /// **'In the order you walk through the shop. Drag the handle to reorder.'**
  String get shoppingCategoriesHelp;

  /// No description provided for @shoppingCategoryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get shoppingCategoryAdd;

  /// No description provided for @shoppingCategoryRename.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get shoppingCategoryRename;

  /// No description provided for @shoppingCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get shoppingCategoryName;

  /// No description provided for @shoppingCategoryDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}”? Its items stay on the list without a category.'**
  String shoppingCategoryDeleteConfirm(String name);

  /// No description provided for @shoppingListDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete list'**
  String get shoppingListDelete;

  /// No description provided for @shoppingListDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”? Open items move to the default list; its history and tiles are gone.'**
  String shoppingListDeleteConfirm(String name);

  /// No description provided for @shoppingErrListDefault.
  ///
  /// In en, this message translates to:
  /// **'The default list cannot be deleted. Make another list the default first.'**
  String get shoppingErrListDefault;

  /// No description provided for @shoppingErrTileExists.
  ///
  /// In en, this message translates to:
  /// **'A tile with this name already exists.'**
  String get shoppingErrTileExists;

  /// No description provided for @shoppingTileAddEdit.
  ///
  /// In en, this message translates to:
  /// **'Add and edit'**
  String get shoppingTileAddEdit;

  /// No description provided for @shoppingTileRename.
  ///
  /// In en, this message translates to:
  /// **'Rename tile'**
  String get shoppingTileRename;

  /// No description provided for @shoppingTileForget.
  ///
  /// In en, this message translates to:
  /// **'Don\'t suggest any more'**
  String get shoppingTileForget;

  /// No description provided for @shoppingTileForgetHelp.
  ///
  /// In en, this message translates to:
  /// **'The tile goes; the history keeps it.'**
  String get shoppingTileForgetHelp;

  /// No description provided for @shoppingTileForgetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove the tile “{name}”? Buying it again brings it back.'**
  String shoppingTileForgetConfirm(String name);

  /// No description provided for @schoolScanFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file (PDF or picture)'**
  String get schoolScanFile;

  /// No description provided for @schoolImportPhotoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your server can\'t read photos.'**
  String get schoolImportPhotoUnavailable;

  /// No description provided for @settingsVersions.
  ///
  /// In en, this message translates to:
  /// **'Versions'**
  String get settingsVersions;

  /// No description provided for @settingsVersionsLine.
  ///
  /// In en, this message translates to:
  /// **'App {app} · Server {server} · API {api}'**
  String settingsVersionsLine(String app, String server, String api);

  /// No description provided for @settingsVersionUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get settingsVersionUnknown;

  /// No description provided for @settingMemberWuselTitle.
  ///
  /// In en, this message translates to:
  /// **'Wusel'**
  String get settingMemberWuselTitle;

  /// No description provided for @settingMemberWuselHelp.
  ///
  /// In en, this message translates to:
  /// **'How much Wusel shows up for you. Automatic: lively for children, quiet for adults.'**
  String get settingMemberWuselHelp;

  /// No description provided for @settingMemberWuselOutfitTitle.
  ///
  /// In en, this message translates to:
  /// **'Wusel\'s outfit'**
  String get settingMemberWuselOutfitTitle;

  /// No description provided for @settingMemberWuselOutfitHelp.
  ///
  /// In en, this message translates to:
  /// **'What Wusel wears when talking to you. Every outfit is there from the start.'**
  String get settingMemberWuselOutfitHelp;

  /// No description provided for @settingDeviceWuselTitle.
  ///
  /// In en, this message translates to:
  /// **'Wusel on this device'**
  String get settingDeviceWuselTitle;

  /// No description provided for @settingDeviceWuselHelp.
  ///
  /// In en, this message translates to:
  /// **'How lively Wusel is here while nobody is chosen. A person\'s own setting wins while they are chosen.'**
  String get settingDeviceWuselHelp;

  /// No description provided for @settingDeviceSoundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sounds on this device'**
  String get settingDeviceSoundsTitle;

  /// No description provided for @settingDeviceSoundsHelp.
  ///
  /// In en, this message translates to:
  /// **'Automatic: off on the wall, on elsewhere. Never at night.'**
  String get settingDeviceSoundsHelp;

  /// No description provided for @settingDeviceSkyTitle.
  ///
  /// In en, this message translates to:
  /// **'Sky in the header'**
  String get settingDeviceSkyTitle;

  /// No description provided for @settingDeviceSkyHelp.
  ///
  /// In en, this message translates to:
  /// **'The header shows a sky that changes with the time of day.'**
  String get settingDeviceSkyHelp;

  /// No description provided for @settingDevicePixelShiftTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect the screen from burn-in'**
  String get settingDevicePixelShiftTitle;

  /// No description provided for @settingDevicePixelShiftHelp.
  ///
  /// In en, this message translates to:
  /// **'Moves everything by up to 2 pixels every 10 minutes, for OLED screens that stay on. Automatic: on for the wall.'**
  String get settingDevicePixelShiftHelp;

  /// No description provided for @settingAmbienceSeasonTitle.
  ///
  /// In en, this message translates to:
  /// **'Seasons'**
  String get settingAmbienceSeasonTitle;

  /// No description provided for @settingAmbienceSeasonHelp.
  ///
  /// In en, this message translates to:
  /// **'Blossom, sun, leaves or snowflakes in the sky.'**
  String get settingAmbienceSeasonHelp;

  /// No description provided for @settingAmbienceBirthdaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Birthdays'**
  String get settingAmbienceBirthdaysTitle;

  /// No description provided for @settingAmbienceBirthdaysHelp.
  ///
  /// In en, this message translates to:
  /// **'Bunting in the person\'s colour and a party hat for Wusel on their birthday.'**
  String get settingAmbienceBirthdaysHelp;

  /// No description provided for @settingAmbienceFerienTitle.
  ///
  /// In en, this message translates to:
  /// **'School holidays'**
  String get settingAmbienceFerienTitle;

  /// No description provided for @settingAmbienceFerienHelp.
  ///
  /// In en, this message translates to:
  /// **'A ribbon on the first and the last day of the holidays.'**
  String get settingAmbienceFerienHelp;

  /// No description provided for @settingAmbienceAdventTitle.
  ///
  /// In en, this message translates to:
  /// **'Advent'**
  String get settingAmbienceAdventTitle;

  /// No description provided for @settingAmbienceAdventHelp.
  ///
  /// In en, this message translates to:
  /// **'Candles in the header, one more on each of the four Sundays before Christmas.'**
  String get settingAmbienceAdventHelp;

  /// No description provided for @settingAmbienceEasterWesternTitle.
  ///
  /// In en, this message translates to:
  /// **'Easter'**
  String get settingAmbienceEasterWesternTitle;

  /// No description provided for @settingAmbienceEasterWesternHelp.
  ///
  /// In en, this message translates to:
  /// **'Eggs in the hills from two days before to two days after Easter Sunday.'**
  String get settingAmbienceEasterWesternHelp;

  /// No description provided for @settingAmbienceEasterOrthodoxTitle.
  ///
  /// In en, this message translates to:
  /// **'Orthodox Easter'**
  String get settingAmbienceEasterOrthodoxTitle;

  /// No description provided for @settingAmbienceEasterOrthodoxHelp.
  ///
  /// In en, this message translates to:
  /// **'The same eggs on the Orthodox date, which is calculated for every year.'**
  String get settingAmbienceEasterOrthodoxHelp;

  /// No description provided for @settingAmbienceNewYearTitle.
  ///
  /// In en, this message translates to:
  /// **'New Year\'s Eve'**
  String get settingAmbienceNewYearTitle;

  /// No description provided for @settingAmbienceNewYearHelp.
  ///
  /// In en, this message translates to:
  /// **'Small fireworks in the night sky on 31 December and 1 January.'**
  String get settingAmbienceNewYearHelp;

  /// No description provided for @settingAmbienceChristmasTitle.
  ///
  /// In en, this message translates to:
  /// **'Christmas'**
  String get settingAmbienceChristmasTitle;

  /// No description provided for @settingAmbienceChristmasHelp.
  ///
  /// In en, this message translates to:
  /// **'A decorated tree on the hill from 24 to 26 December (6 and 7 January where Christmas follows the Orthodox calendar).'**
  String get settingAmbienceChristmasHelp;

  /// No description provided for @settingAmbienceStNicholasTitle.
  ///
  /// In en, this message translates to:
  /// **'Saint Nicholas'**
  String get settingAmbienceStNicholasTitle;

  /// No description provided for @settingAmbienceStNicholasHelp.
  ///
  /// In en, this message translates to:
  /// **'A filled boot on 6 December (5 December in the Netherlands).'**
  String get settingAmbienceStNicholasHelp;

  /// No description provided for @settingAmbienceNationalDayTitle.
  ///
  /// In en, this message translates to:
  /// **'National day'**
  String get settingAmbienceNationalDayTitle;

  /// No description provided for @settingAmbienceNationalDayHelp.
  ///
  /// In en, this message translates to:
  /// **'Your country\'s flag on the hill on its national day, such as 1 August in Switzerland. The country comes from your region.'**
  String get settingAmbienceNationalDayHelp;

  /// No description provided for @settingHouseholdKidShoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping for children'**
  String get settingHouseholdKidShoppingTitle;

  /// No description provided for @settingHouseholdKidShoppingHelp.
  ///
  /// In en, this message translates to:
  /// **'Children add and tick items on the shopping list. Off: children have no shopping list, and on the tablet for everyone and the wall display it opens only once an adult has tapped their name.'**
  String get settingHouseholdKidShoppingHelp;

  /// No description provided for @settingHouseholdKidCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar for children'**
  String get settingHouseholdKidCalendarTitle;

  /// No description provided for @settingHouseholdKidCalendarHelp.
  ///
  /// In en, this message translates to:
  /// **'Children see their own appointments for today and the next three days. Off: only today. Until an adult taps their name, the tablet for everyone then has no Calendar tab.'**
  String get settingHouseholdKidCalendarHelp;

  /// No description provided for @settingRitualsCountdownDaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Start looking forward'**
  String get settingRitualsCountdownDaysTitle;

  /// No description provided for @settingRitualsCountdownDaysHelp.
  ///
  /// In en, this message translates to:
  /// **'How many days before a birthday, the holidays or a marked event the countdown appears.'**
  String get settingRitualsCountdownDaysHelp;

  /// No description provided for @settingRitualsCountdownReturnTitle.
  ///
  /// In en, this message translates to:
  /// **'Count down to a parent\'s return'**
  String get settingRitualsCountdownReturnTitle;

  /// No description provided for @settingRitualsCountdownReturnHelp.
  ///
  /// In en, this message translates to:
  /// **'\"Back in 2 sleeps\" when an adult travels for two nights or more.'**
  String get settingRitualsCountdownReturnHelp;

  /// No description provided for @settingMealsWishesTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal wishes'**
  String get settingMealsWishesTitle;

  /// No description provided for @settingMealsWishesHelp.
  ///
  /// In en, this message translates to:
  /// **'Who may wish for a meal. A wish is never turned down in the app; it waits until it is planned.'**
  String get settingMealsWishesHelp;

  /// No description provided for @settingMealsWishesPerWeekTitle.
  ///
  /// In en, this message translates to:
  /// **'Open wishes per person'**
  String get settingMealsWishesPerWeekTitle;

  /// No description provided for @settingMealsWishesPerWeekHelp.
  ///
  /// In en, this message translates to:
  /// **'How many wishes each person may have waiting at once.'**
  String get settingMealsWishesPerWeekHelp;

  /// No description provided for @settingTableQuestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Question at the table'**
  String get settingTableQuestionTitle;

  /// No description provided for @settingTableQuestionHelp.
  ///
  /// In en, this message translates to:
  /// **'A conversation question on the wall and in the app during the meal. It is answered aloud and nothing is recorded.'**
  String get settingTableQuestionHelp;

  /// No description provided for @settingTableQuestionLunchTitle.
  ///
  /// In en, this message translates to:
  /// **'Question at lunch'**
  String get settingTableQuestionLunchTitle;

  /// No description provided for @settingTableQuestionLunchHelp.
  ///
  /// In en, this message translates to:
  /// **'When the question shows at lunch.'**
  String get settingTableQuestionLunchHelp;

  /// No description provided for @settingTableQuestionDinnerTitle.
  ///
  /// In en, this message translates to:
  /// **'Question at dinner'**
  String get settingTableQuestionDinnerTitle;

  /// No description provided for @settingTableQuestionDinnerHelp.
  ///
  /// In en, this message translates to:
  /// **'When the question shows at dinner.'**
  String get settingTableQuestionDinnerHelp;

  /// No description provided for @settingTableQuestionAgeLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Age limit'**
  String get settingTableQuestionAgeLimitTitle;

  /// No description provided for @settingTableQuestionAgeLimitHelp.
  ///
  /// In en, this message translates to:
  /// **'Questions follow the children\'s ages, from their birthdays, with one question each when they are far apart. Turn this on to hide questions from an age upwards.'**
  String get settingTableQuestionAgeLimitHelp;

  /// No description provided for @settingWeekReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Our week'**
  String get settingWeekReviewTitle;

  /// No description provided for @settingWeekReviewHelp.
  ///
  /// In en, this message translates to:
  /// **'When the look back at the week appears. It stays until the next morning.'**
  String get settingWeekReviewHelp;

  /// No description provided for @settingValueAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get settingValueAuto;

  /// No description provided for @settingValueLively.
  ///
  /// In en, this message translates to:
  /// **'Lively'**
  String get settingValueLively;

  /// No description provided for @settingValueQuiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get settingValueQuiet;

  /// No description provided for @settingValueOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingValueOn;

  /// No description provided for @settingValueOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingValueOff;

  /// No description provided for @settingValueChildren.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get settingValueChildren;

  /// No description provided for @settingValueEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get settingValueEveryone;

  /// No description provided for @settingValueWarmMeal.
  ///
  /// In en, this message translates to:
  /// **'Warm meal'**
  String get settingValueWarmMeal;

  /// No description provided for @settingValueMainMeals.
  ///
  /// In en, this message translates to:
  /// **'Lunch and dinner'**
  String get settingValueMainMeals;

  /// No description provided for @settingUnitFromAge.
  ///
  /// In en, this message translates to:
  /// **'from age {age}'**
  String settingUnitFromAge(int age);

  /// No description provided for @settingUnitDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String settingUnitDays(int count);

  /// No description provided for @wuselOutfitNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get wuselOutfitNone;

  /// No description provided for @wuselOutfitParty.
  ///
  /// In en, this message translates to:
  /// **'Party hat'**
  String get wuselOutfitParty;

  /// No description provided for @wuselOutfitCrown.
  ///
  /// In en, this message translates to:
  /// **'Crown'**
  String get wuselOutfitCrown;

  /// No description provided for @wuselOutfitWizard.
  ///
  /// In en, this message translates to:
  /// **'Wizard hat'**
  String get wuselOutfitWizard;

  /// No description provided for @wuselOutfitWreath.
  ///
  /// In en, this message translates to:
  /// **'Flower wreath'**
  String get wuselOutfitWreath;

  /// No description provided for @wuselOutfitSunglasses.
  ///
  /// In en, this message translates to:
  /// **'Sunglasses'**
  String get wuselOutfitSunglasses;

  /// No description provided for @wuselOutfitScarf.
  ///
  /// In en, this message translates to:
  /// **'Scarf'**
  String get wuselOutfitScarf;

  /// No description provided for @wuselOutfitHeadphones.
  ///
  /// In en, this message translates to:
  /// **'Headphones'**
  String get wuselOutfitHeadphones;

  /// No description provided for @wuselOutfitBow.
  ///
  /// In en, this message translates to:
  /// **'Bow'**
  String get wuselOutfitBow;

  /// Wusel greets a child in the morning (specs/25 voice rules: short, no guilt).
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}!'**
  String wuselHelloMorning1(String name);

  /// No description provided for @wuselHelloMorning2.
  ///
  /// In en, this message translates to:
  /// **'Morning, {name}! A new day.'**
  String wuselHelloMorning2(String name);

  /// No description provided for @wuselHelloMorning3.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}, nice that you are up.'**
  String wuselHelloMorning3(String name);

  /// No description provided for @wuselHelloDay1.
  ///
  /// In en, this message translates to:
  /// **'Hi {name}!'**
  String wuselHelloDay1(String name);

  /// No description provided for @wuselHelloDay2.
  ///
  /// In en, this message translates to:
  /// **'There you are, {name}!'**
  String wuselHelloDay2(String name);

  /// No description provided for @wuselHelloDay3.
  ///
  /// In en, this message translates to:
  /// **'Nice to see you, {name}.'**
  String wuselHelloDay3(String name);

  /// No description provided for @wuselHelloEvening1.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}!'**
  String wuselHelloEvening1(String name);

  /// No description provided for @wuselHelloEvening2.
  ///
  /// In en, this message translates to:
  /// **'Evening, {name}! What a day.'**
  String wuselHelloEvening2(String name);

  /// No description provided for @wuselHelloEvening3.
  ///
  /// In en, this message translates to:
  /// **'Hi {name}! Time to rest soon.'**
  String wuselHelloEvening3(String name);

  /// No description provided for @wuselHelloNight.
  ///
  /// In en, this message translates to:
  /// **'Sleep well, {name}.'**
  String wuselHelloNight(String name);

  /// No description provided for @wuselFactBirthdayYou.
  ///
  /// In en, this message translates to:
  /// **'Happy birthday!'**
  String get wuselFactBirthdayYou;

  /// No description provided for @wuselFactBirthday.
  ///
  /// In en, this message translates to:
  /// **'It\'s {name}\'s birthday!'**
  String wuselFactBirthday(String name);

  /// No description provided for @wuselFactFirstLesson.
  ///
  /// In en, this message translates to:
  /// **'Today you start with {subject}.'**
  String wuselFactFirstLesson(String subject);

  /// No description provided for @wuselFactTradition.
  ///
  /// In en, this message translates to:
  /// **'Today is {tradition}!'**
  String wuselFactTradition(String tradition);

  /// No description provided for @wuselFactMealDinner.
  ///
  /// In en, this message translates to:
  /// **'Tonight there\'s {dish}.'**
  String wuselFactMealDinner(String dish);

  /// No description provided for @wuselFactMealLunch.
  ///
  /// In en, this message translates to:
  /// **'For lunch there\'s {dish}.'**
  String wuselFactMealLunch(String dish);

  /// No description provided for @wuselFactCountdown.
  ///
  /// In en, this message translates to:
  /// **'{what}: {when}'**
  String wuselFactCountdown(String what, String when);

  /// No description provided for @wuselBirthdayCheer.
  ///
  /// In en, this message translates to:
  /// **'Happy birthday, {name}!'**
  String wuselBirthdayCheer(String name);

  /// No description provided for @wuselAllDone1.
  ///
  /// In en, this message translates to:
  /// **'All done. That went well!'**
  String get wuselAllDone1;

  /// No description provided for @wuselAllDone2.
  ///
  /// In en, this message translates to:
  /// **'Everything\'s ticked off. Thank you!'**
  String get wuselAllDone2;

  /// No description provided for @wuselAllDone3.
  ///
  /// In en, this message translates to:
  /// **'Done for today. The house says thanks!'**
  String get wuselAllDone3;

  /// No description provided for @wuselAllDone4.
  ///
  /// In en, this message translates to:
  /// **'Your list is empty. Time to play!'**
  String get wuselAllDone4;

  /// No description provided for @wuselRewardSent1.
  ///
  /// In en, this message translates to:
  /// **'Sent! Your parents will decide.'**
  String get wuselRewardSent1;

  /// No description provided for @wuselRewardSent2.
  ///
  /// In en, this message translates to:
  /// **'Your wish is on its way.'**
  String get wuselRewardSent2;

  /// No description provided for @wuselRewardSent3.
  ///
  /// In en, this message translates to:
  /// **'Wish sent! Now your parents take a look.'**
  String get wuselRewardSent3;

  /// No description provided for @wuselBadge.
  ///
  /// In en, this message translates to:
  /// **'A new badge: {badge}!'**
  String wuselBadge(String badge);

  /// No description provided for @wuselWaiting.
  ///
  /// In en, this message translates to:
  /// **'Just a moment…'**
  String get wuselWaiting;

  /// No description provided for @wuselOffline.
  ///
  /// In en, this message translates to:
  /// **'Hang on, looking for the internet…'**
  String get wuselOffline;

  /// No description provided for @wuselWallMorning1.
  ///
  /// In en, this message translates to:
  /// **'Good morning, everyone!'**
  String get wuselWallMorning1;

  /// No description provided for @wuselWallMorning2.
  ///
  /// In en, this message translates to:
  /// **'Rise and shine, family!'**
  String get wuselWallMorning2;

  /// No description provided for @wuselWallMorning3.
  ///
  /// In en, this message translates to:
  /// **'A new day for all of us.'**
  String get wuselWallMorning3;

  /// No description provided for @wuselWallMemberDone1.
  ///
  /// In en, this message translates to:
  /// **'{name} has done everything for today!'**
  String wuselWallMemberDone1(String name);

  /// No description provided for @wuselWallMemberDone2.
  ///
  /// In en, this message translates to:
  /// **'All ticked off, {name}. Thanks!'**
  String wuselWallMemberDone2(String name);

  /// No description provided for @wuselWallMemberDone3.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s tasks are all done today!'**
  String wuselWallMemberDone3(String name);

  /// Wusel's morning line on the wall when today has a family tradition; name is the tradition (specs/27: Heute ist Spieleabend!).
  ///
  /// In en, this message translates to:
  /// **'It\'s {name} today!'**
  String wuselWallTradition1(String name);

  /// No description provided for @wuselWallTradition2.
  ///
  /// In en, this message translates to:
  /// **'Hooray, today is {name}!'**
  String wuselWallTradition2(String name);

  /// No description provided for @wuselWallTradition3.
  ///
  /// In en, this message translates to:
  /// **'Good morning! Today is {name}.'**
  String wuselWallTradition3(String name);

  /// No description provided for @wuselSetupDone.
  ///
  /// In en, this message translates to:
  /// **'That\'s everything set up. Welcome home!'**
  String get wuselSetupDone;

  /// No description provided for @wuselHideLine.
  ///
  /// In en, this message translates to:
  /// **'Hide what Wusel says'**
  String get wuselHideLine;

  /// No description provided for @wuselFerienFirst1.
  ///
  /// In en, this message translates to:
  /// **'The holidays start today. Enjoy the time off!'**
  String get wuselFerienFirst1;

  /// No description provided for @wuselFerienFirst2.
  ///
  /// In en, this message translates to:
  /// **'Holidays! The free days begin today.'**
  String get wuselFerienFirst2;

  /// No description provided for @wuselFerienFirst3.
  ///
  /// In en, this message translates to:
  /// **'First day of the holidays. Enjoy it together!'**
  String get wuselFerienFirst3;

  /// No description provided for @ambienceFerienFirst.
  ///
  /// In en, this message translates to:
  /// **'Holidays!'**
  String get ambienceFerienFirst;

  /// No description provided for @ambienceFerienLast.
  ///
  /// In en, this message translates to:
  /// **'School again tomorrow'**
  String get ambienceFerienLast;

  /// No description provided for @shoppingEmptyTapTile.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the list yet. Tap a tile.'**
  String get shoppingEmptyTapTile;

  /// No description provided for @memberBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get memberBirthday;

  /// No description provided for @memberBirthdayHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown on the wall on the day, and counted down to before it. For a child it also sets which questions come up at the table.'**
  String get memberBirthdayHelp;

  /// No description provided for @memberBirthdayOptional.
  ///
  /// In en, this message translates to:
  /// **'Birthday (optional)'**
  String get memberBirthdayOptional;

  /// No description provided for @memberBirthdayPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get memberBirthdayPick;

  /// No description provided for @memberBirthdayClear.
  ///
  /// In en, this message translates to:
  /// **'Remove the birthday'**
  String get memberBirthdayClear;

  /// No description provided for @countdownBirthdayOf.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s birthday'**
  String countdownBirthdayOf(String name);

  /// A birthday countdown's title with the age the member turns that day (specs/27: Olivia wird 10).
  ///
  /// In en, this message translates to:
  /// **'{age, plural, =1{{name} turns 1} other{{name} turns {age}}}'**
  String countdownBirthdayTurns(String name, int age);

  /// A birthday countdown's title as the birthday child reads it, when the age is unknown.
  ///
  /// In en, this message translates to:
  /// **'Your birthday'**
  String get countdownBirthdayYou;

  /// A birthday countdown's title as the birthday child reads it, before the day.
  ///
  /// In en, this message translates to:
  /// **'{age, plural, =1{You turn 1} other{You turn {age}}}'**
  String countdownBirthdayYouTurn(int age);

  /// A birthday countdown's title as the birthday child reads it on the day itself; the capitals stress whose day it is.
  ///
  /// In en, this message translates to:
  /// **'It\'s YOUR birthday!'**
  String get countdownBirthdayYouToday;

  /// No description provided for @countdownHomecoming.
  ///
  /// In en, this message translates to:
  /// **'{name} comes home'**
  String countdownHomecoming(String name);

  /// Countdown for children and the wall: nights until it happens (specs/27).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more sleep} other{{count} more sleeps}}'**
  String countdownSleeps(int count);

  /// No description provided for @countdownDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more day} other{{count} more days}}'**
  String countdownDaysLeft(int count);

  /// No description provided for @countdownInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 day} other{in {count} days}}'**
  String countdownInDays(int count);

  /// No description provided for @countdownTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow!'**
  String get countdownTomorrow;

  /// No description provided for @countdownToday.
  ///
  /// In en, this message translates to:
  /// **'Today!'**
  String get countdownToday;

  /// No description provided for @kidLookingForward.
  ///
  /// In en, this message translates to:
  /// **'Looking forward to'**
  String get kidLookingForward;

  /// No description provided for @todayLookingForward.
  ///
  /// In en, this message translates to:
  /// **'Looking forward'**
  String get todayLookingForward;

  /// No description provided for @tripTodayDayOf.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {count}'**
  String tripTodayDayOf(int day, int count);

  /// No description provided for @tripTodayMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String tripTodayMore(int count);

  /// No description provided for @tripTodayPacked.
  ///
  /// In en, this message translates to:
  /// **'{packed} of {total} packed'**
  String tripTodayPacked(int packed, int total);

  /// No description provided for @tripTodayTodos.
  ///
  /// In en, this message translates to:
  /// **'Still to do'**
  String get tripTodayTodos;

  /// No description provided for @tripTodayTonight.
  ///
  /// In en, this message translates to:
  /// **'Tonight'**
  String get tripTodayTonight;

  /// No description provided for @tripTodayTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tripTodayTomorrow;

  /// No description provided for @tripTodayNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned today.'**
  String get tripTodayNothing;

  /// No description provided for @tripTodayCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check-in'**
  String get tripTodayCheckIn;

  /// No description provided for @tripTodayCheckOut.
  ///
  /// In en, this message translates to:
  /// **'Check-out'**
  String get tripTodayCheckOut;

  /// No description provided for @tripTodayPickUp.
  ///
  /// In en, this message translates to:
  /// **'Pick-up'**
  String get tripTodayPickUp;

  /// No description provided for @tripTodayReturn.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get tripTodayReturn;

  /// No description provided for @tripTodayDeparture.
  ///
  /// In en, this message translates to:
  /// **'Departure'**
  String get tripTodayDeparture;

  /// No description provided for @tripTodayArrival.
  ///
  /// In en, this message translates to:
  /// **'Arrival'**
  String get tripTodayArrival;

  /// No description provided for @tripTodayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the trip {title}'**
  String tripTodayOpen(String title);

  /// No description provided for @tripTodayCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get tripTodayCall;

  /// No description provided for @tripTodayMap.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get tripTodayMap;

  /// No description provided for @tripTodayCannotOpen.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be opened here.'**
  String get tripTodayCannotOpen;

  /// No description provided for @tripTodayAllTrips.
  ///
  /// In en, this message translates to:
  /// **'All trips'**
  String get tripTodayAllTrips;

  /// No description provided for @tripImportAction.
  ///
  /// In en, this message translates to:
  /// **'Add to trip'**
  String get tripImportAction;

  /// No description provided for @tripImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Which trip?'**
  String get tripImportTitle;

  /// No description provided for @tripImportIntro.
  ///
  /// In en, this message translates to:
  /// **'Every event in the file becomes an entry of the trip, as booked.'**
  String get tripImportIntro;

  /// No description provided for @tripImportEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This entry will be added} other{These {count} entries will be added}}'**
  String tripImportEntries(int count);

  /// No description provided for @tripImportSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 event in the file is skipped (cancelled or without a start).} other{{count} events in the file are skipped (cancelled or without a start).}}'**
  String tripImportSkipped(int count);

  /// No description provided for @tripImportNothing.
  ///
  /// In en, this message translates to:
  /// **'No event in this file could be read.'**
  String get tripImportNothing;

  /// No description provided for @tripImportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get tripImportConfirm;

  /// No description provided for @tripImportDone.
  ///
  /// In en, this message translates to:
  /// **'{added} added, {updated} updated'**
  String tripImportDone(int added, int updated);

  /// No description provided for @tripImportFallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get tripImportFallbackTitle;

  /// No description provided for @tripImportSeveral.
  ///
  /// In en, this message translates to:
  /// **'This file holds several events. They can go into a trip.'**
  String get tripImportSeveral;

  /// No description provided for @tripCalendarNotice.
  ///
  /// In en, this message translates to:
  /// **'This entry belongs to a trip and is changed there.'**
  String get tripCalendarNotice;

  /// No description provided for @tripCalendarOpen.
  ///
  /// In en, this message translates to:
  /// **'Open trip'**
  String get tripCalendarOpen;

  /// No description provided for @tripCalendarPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip'**
  String get tripCalendarPlanTitle;

  /// No description provided for @tripCalendarPlanLine.
  ///
  /// In en, this message translates to:
  /// **'Compare, book, pack'**
  String get tripCalendarPlanLine;

  /// No description provided for @settingsServicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather and maps'**
  String get settingsServicesTitle;

  /// No description provided for @settingsServicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Forecast, places and routes for trips'**
  String get settingsServicesSubtitle;

  /// No description provided for @eventIconNone.
  ///
  /// In en, this message translates to:
  /// **'No picture'**
  String get eventIconNone;

  /// No description provided for @eventIconLabel.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get eventIconLabel;

  /// No description provided for @eventCountdownTitle.
  ///
  /// In en, this message translates to:
  /// **'We are looking forward to it'**
  String get eventCountdownTitle;

  /// No description provided for @eventCountdownHelp.
  ///
  /// In en, this message translates to:
  /// **'Counts down on the wall and on the children\'s tablet.'**
  String get eventCountdownHelp;

  /// No description provided for @eventTraditionTitle.
  ///
  /// In en, this message translates to:
  /// **'Family tradition'**
  String get eventTraditionTitle;

  /// No description provided for @eventTraditionHelp.
  ///
  /// In en, this message translates to:
  /// **'Something the family does again and again. Always on the wall, with a ribbon.'**
  String get eventTraditionHelp;

  /// No description provided for @eventTraditionMeal.
  ///
  /// In en, this message translates to:
  /// **'With a meal'**
  String get eventTraditionMeal;

  /// No description provided for @eventTraditionMealHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. pizza'**
  String get eventTraditionMealHint;

  /// Calendar: the button and sheet that start a family tradition from a starter (specs/27).
  ///
  /// In en, this message translates to:
  /// **'New tradition'**
  String get calendarNewTradition;

  /// No description provided for @traditionStartersHelp.
  ///
  /// In en, this message translates to:
  /// **'Pick one to start with. You can change the day and time next.'**
  String get traditionStartersHelp;

  /// A starter tradition's name, written per language (specs/27: Spieleabend).
  ///
  /// In en, this message translates to:
  /// **'Game night'**
  String get traditionStarterGameNight;

  /// No description provided for @traditionStarterPizzaFriday.
  ///
  /// In en, this message translates to:
  /// **'Pizza Friday'**
  String get traditionStarterPizzaFriday;

  /// No description provided for @traditionStarterFilmNight.
  ///
  /// In en, this message translates to:
  /// **'Film night'**
  String get traditionStarterFilmNight;

  /// No description provided for @traditionStarterSundayBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Sunday breakfast'**
  String get traditionStarterSundayBreakfast;

  /// No description provided for @traditionStarterStoryTime.
  ///
  /// In en, this message translates to:
  /// **'Story time'**
  String get traditionStarterStoryTime;

  /// No description provided for @traditionStarterDayOut.
  ///
  /// In en, this message translates to:
  /// **'Day out'**
  String get traditionStarterDayOut;

  /// The meal Pizza Friday carries, in a few words; the planner offers it on the day.
  ///
  /// In en, this message translates to:
  /// **'Pizza'**
  String get traditionStarterPizzaMeal;

  /// No description provided for @traditionStarterOwn.
  ///
  /// In en, this message translates to:
  /// **'Your own tradition'**
  String get traditionStarterOwn;

  /// No description provided for @traditionStarterOwnHelp.
  ///
  /// In en, this message translates to:
  /// **'You choose the name, picture and day.'**
  String get traditionStarterOwnHelp;

  /// When a starter tradition happens: the weekday's full name and the start time.
  ///
  /// In en, this message translates to:
  /// **'Every {weekday}, {time}'**
  String traditionStarterWhen(String weekday, String time);

  /// No description provided for @traditionStarterWhenAllDay.
  ///
  /// In en, this message translates to:
  /// **'Every {weekday}, all day'**
  String traditionStarterWhenAllDay(String weekday);

  /// No description provided for @eventIcon_cake.
  ///
  /// In en, this message translates to:
  /// **'Birthday cake'**
  String get eventIcon_cake;

  /// No description provided for @eventIcon_game_die.
  ///
  /// In en, this message translates to:
  /// **'Game'**
  String get eventIcon_game_die;

  /// No description provided for @eventIcon_pizza.
  ///
  /// In en, this message translates to:
  /// **'Pizza'**
  String get eventIcon_pizza;

  /// No description provided for @eventIcon_cinema.
  ///
  /// In en, this message translates to:
  /// **'Film'**
  String get eventIcon_cinema;

  /// No description provided for @eventIcon_croissant.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get eventIcon_croissant;

  /// No description provided for @eventIcon_book.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get eventIcon_book;

  /// No description provided for @eventIcon_hiking.
  ///
  /// In en, this message translates to:
  /// **'Walk'**
  String get eventIcon_hiking;

  /// No description provided for @eventIcon_beach.
  ///
  /// In en, this message translates to:
  /// **'Holidays'**
  String get eventIcon_beach;

  /// No description provided for @eventIcon_plane.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get eventIcon_plane;

  /// No description provided for @eventIcon_zoo.
  ///
  /// In en, this message translates to:
  /// **'Zoo'**
  String get eventIcon_zoo;

  /// No description provided for @eventIcon_tent.
  ///
  /// In en, this message translates to:
  /// **'Camping'**
  String get eventIcon_tent;

  /// No description provided for @eventIcon_football.
  ///
  /// In en, this message translates to:
  /// **'Football'**
  String get eventIcon_football;

  /// No description provided for @eventIcon_music.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get eventIcon_music;

  /// No description provided for @eventIcon_gift.
  ///
  /// In en, this message translates to:
  /// **'Present'**
  String get eventIcon_gift;

  /// No description provided for @eventIcon_balloon.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get eventIcon_balloon;

  /// No description provided for @eventIcon_backpack.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get eventIcon_backpack;

  /// No description provided for @eventIcon_swim.
  ///
  /// In en, this message translates to:
  /// **'Swimming'**
  String get eventIcon_swim;

  /// No description provided for @eventIcon_ferris.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get eventIcon_ferris;

  /// No description provided for @eventIcon_house.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get eventIcon_house;

  /// No description provided for @eventIcon_broom.
  ///
  /// In en, this message translates to:
  /// **'Cleaning'**
  String get eventIcon_broom;

  /// No description provided for @eventIcon_cleaner.
  ///
  /// In en, this message translates to:
  /// **'Cleaner comes'**
  String get eventIcon_cleaner;

  /// No description provided for @eventIcon_doctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get eventIcon_doctor;

  /// No description provided for @eventIcon_dentist.
  ///
  /// In en, this message translates to:
  /// **'Dentist'**
  String get eventIcon_dentist;

  /// No description provided for @eventIcon_haircut.
  ///
  /// In en, this message translates to:
  /// **'Hairdresser'**
  String get eventIcon_haircut;

  /// No description provided for @eventIcon_vet.
  ///
  /// In en, this message translates to:
  /// **'Vet'**
  String get eventIcon_vet;

  /// No description provided for @eventIcon_bicycle.
  ///
  /// In en, this message translates to:
  /// **'Cycling'**
  String get eventIcon_bicycle;

  /// No description provided for @eventIcon_ski.
  ///
  /// In en, this message translates to:
  /// **'Skiing'**
  String get eventIcon_ski;

  /// No description provided for @eventIcon_dance.
  ///
  /// In en, this message translates to:
  /// **'Dance'**
  String get eventIcon_dance;

  /// No description provided for @eventIcon_riding.
  ///
  /// In en, this message translates to:
  /// **'Riding'**
  String get eventIcon_riding;

  /// No description provided for @eventIcon_tennis.
  ///
  /// In en, this message translates to:
  /// **'Tennis'**
  String get eventIcon_tennis;

  /// No description provided for @eventIcon_guitar.
  ///
  /// In en, this message translates to:
  /// **'Guitar'**
  String get eventIcon_guitar;

  /// No description provided for @eventIcon_laundry.
  ///
  /// In en, this message translates to:
  /// **'Laundry'**
  String get eventIcon_laundry;

  /// No description provided for @eventIcon_garden.
  ///
  /// In en, this message translates to:
  /// **'Garden'**
  String get eventIcon_garden;

  /// No description provided for @eventIcon_car.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get eventIcon_car;

  /// No description provided for @eventIcon_work.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get eventIcon_work;

  /// No description provided for @eventIcon_shopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get eventIcon_shopping;

  /// No description provided for @eventIcon_star.
  ///
  /// In en, this message translates to:
  /// **'Special'**
  String get eventIcon_star;

  /// No description provided for @eventIcon_christmas.
  ///
  /// In en, this message translates to:
  /// **'Christmas'**
  String get eventIcon_christmas;

  /// No description provided for @eventIcon_nikolaus.
  ///
  /// In en, this message translates to:
  /// **'St Nicholas'**
  String get eventIcon_nikolaus;

  /// No description provided for @eventIcon_advent.
  ///
  /// In en, this message translates to:
  /// **'Advent'**
  String get eventIcon_advent;

  /// No description provided for @eventIcon_easter.
  ///
  /// In en, this message translates to:
  /// **'Easter'**
  String get eventIcon_easter;

  /// No description provided for @eventIcon_new_year.
  ///
  /// In en, this message translates to:
  /// **'New Year'**
  String get eventIcon_new_year;

  /// No description provided for @eventIcon_carnival.
  ///
  /// In en, this message translates to:
  /// **'Carnival'**
  String get eventIcon_carnival;

  /// No description provided for @eventIcon_halloween.
  ///
  /// In en, this message translates to:
  /// **'Halloween'**
  String get eventIcon_halloween;

  /// No description provided for @eventIcon_lantern.
  ///
  /// In en, this message translates to:
  /// **'Lantern walk'**
  String get eventIcon_lantern;

  /// No description provided for @eventIcon_valentine.
  ///
  /// In en, this message translates to:
  /// **'Valentine’s Day'**
  String get eventIcon_valentine;

  /// No description provided for @eventIcon_wedding.
  ///
  /// In en, this message translates to:
  /// **'Wedding'**
  String get eventIcon_wedding;

  /// No description provided for @eventIcon_church.
  ///
  /// In en, this message translates to:
  /// **'Church'**
  String get eventIcon_church;

  /// No description provided for @eventIcon_menorah.
  ///
  /// In en, this message translates to:
  /// **'Hanukkah'**
  String get eventIcon_menorah;

  /// No description provided for @eventIcon_diwali.
  ///
  /// In en, this message translates to:
  /// **'Diwali'**
  String get eventIcon_diwali;

  /// No description provided for @eventIcon_eid.
  ///
  /// In en, this message translates to:
  /// **'Ramadan and Eid'**
  String get eventIcon_eid;

  /// No description provided for @eventIcon_eye.
  ///
  /// In en, this message translates to:
  /// **'Optician'**
  String get eventIcon_eye;

  /// No description provided for @eventIcon_vaccine.
  ///
  /// In en, this message translates to:
  /// **'Vaccination'**
  String get eventIcon_vaccine;

  /// No description provided for @eventIcon_hospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital'**
  String get eventIcon_hospital;

  /// No description provided for @eventIcon_physio.
  ///
  /// In en, this message translates to:
  /// **'Physio'**
  String get eventIcon_physio;

  /// No description provided for @eventIcon_talk.
  ///
  /// In en, this message translates to:
  /// **'Talk'**
  String get eventIcon_talk;

  /// No description provided for @eventIcon_beauty.
  ///
  /// In en, this message translates to:
  /// **'Beauty'**
  String get eventIcon_beauty;

  /// No description provided for @eventIcon_repair.
  ///
  /// In en, this message translates to:
  /// **'Repairs'**
  String get eventIcon_repair;

  /// No description provided for @eventIcon_office.
  ///
  /// In en, this message translates to:
  /// **'Town hall'**
  String get eventIcon_office;

  /// No description provided for @eventIcon_bank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get eventIcon_bank;

  /// No description provided for @eventIcon_law.
  ///
  /// In en, this message translates to:
  /// **'Lawyer'**
  String get eventIcon_law;

  /// No description provided for @eventIcon_meeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting'**
  String get eventIcon_meeting;

  /// No description provided for @eventIcon_call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get eventIcon_call;

  /// No description provided for @eventIcon_basketball.
  ///
  /// In en, this message translates to:
  /// **'Basketball'**
  String get eventIcon_basketball;

  /// No description provided for @eventIcon_skating.
  ///
  /// In en, this message translates to:
  /// **'Skating'**
  String get eventIcon_skating;

  /// No description provided for @eventIcon_sled.
  ///
  /// In en, this message translates to:
  /// **'Sledging'**
  String get eventIcon_sled;

  /// No description provided for @eventIcon_gymnastics.
  ///
  /// In en, this message translates to:
  /// **'Gymnastics'**
  String get eventIcon_gymnastics;

  /// No description provided for @eventIcon_martial_arts.
  ///
  /// In en, this message translates to:
  /// **'Martial arts'**
  String get eventIcon_martial_arts;

  /// No description provided for @eventIcon_climbing.
  ///
  /// In en, this message translates to:
  /// **'Climbing'**
  String get eventIcon_climbing;

  /// No description provided for @eventIcon_running.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get eventIcon_running;

  /// No description provided for @eventIcon_yoga.
  ///
  /// In en, this message translates to:
  /// **'Yoga'**
  String get eventIcon_yoga;

  /// No description provided for @eventIcon_singing.
  ///
  /// In en, this message translates to:
  /// **'Singing'**
  String get eventIcon_singing;

  /// No description provided for @eventIcon_piano.
  ///
  /// In en, this message translates to:
  /// **'Piano'**
  String get eventIcon_piano;

  /// No description provided for @eventIcon_violin.
  ///
  /// In en, this message translates to:
  /// **'Violin'**
  String get eventIcon_violin;

  /// No description provided for @eventIcon_trumpet.
  ///
  /// In en, this message translates to:
  /// **'Trumpet, trombone'**
  String get eventIcon_trumpet;

  /// No description provided for @eventIcon_flute.
  ///
  /// In en, this message translates to:
  /// **'Flute'**
  String get eventIcon_flute;

  /// No description provided for @eventIcon_saxophone.
  ///
  /// In en, this message translates to:
  /// **'Saxophone'**
  String get eventIcon_saxophone;

  /// No description provided for @eventIcon_drums.
  ///
  /// In en, this message translates to:
  /// **'Drums'**
  String get eventIcon_drums;

  /// No description provided for @eventIcon_accordion.
  ///
  /// In en, this message translates to:
  /// **'Accordion'**
  String get eventIcon_accordion;

  /// No description provided for @eventIcon_maracas.
  ///
  /// In en, this message translates to:
  /// **'Rhythm'**
  String get eventIcon_maracas;

  /// No description provided for @eventIcon_party.
  ///
  /// In en, this message translates to:
  /// **'Party'**
  String get eventIcon_party;

  /// No description provided for @eventIcon_toast.
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get eventIcon_toast;

  /// No description provided for @eventIcon_graduation.
  ///
  /// In en, this message translates to:
  /// **'Graduation'**
  String get eventIcon_graduation;

  /// No description provided for @eventIcon_baby.
  ///
  /// In en, this message translates to:
  /// **'Baby'**
  String get eventIcon_baby;

  /// No description provided for @eventIcon_ring.
  ///
  /// In en, this message translates to:
  /// **'Engagement'**
  String get eventIcon_ring;

  /// No description provided for @eventIcon_flowers.
  ///
  /// In en, this message translates to:
  /// **'Flowers'**
  String get eventIcon_flowers;

  /// No description provided for @eventIcon_national_day.
  ///
  /// In en, this message translates to:
  /// **'National day'**
  String get eventIcon_national_day;

  /// No description provided for @eventIcon_lunar_new_year.
  ///
  /// In en, this message translates to:
  /// **'Lunar New Year'**
  String get eventIcon_lunar_new_year;

  /// No description provided for @eventIcon_memorial.
  ///
  /// In en, this message translates to:
  /// **'Funeral'**
  String get eventIcon_memorial;

  /// No description provided for @eventIcon_harvest.
  ///
  /// In en, this message translates to:
  /// **'Harvest festival'**
  String get eventIcon_harvest;

  /// No description provided for @eventIcon_pharmacy.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy'**
  String get eventIcon_pharmacy;

  /// No description provided for @eventIcon_blood.
  ///
  /// In en, this message translates to:
  /// **'Blood test'**
  String get eventIcon_blood;

  /// No description provided for @eventIcon_ear.
  ///
  /// In en, this message translates to:
  /// **'Ear doctor'**
  String get eventIcon_ear;

  /// No description provided for @eventIcon_xray.
  ///
  /// In en, this message translates to:
  /// **'X-ray'**
  String get eventIcon_xray;

  /// No description provided for @eventIcon_pregnancy.
  ///
  /// In en, this message translates to:
  /// **'Midwife'**
  String get eventIcon_pregnancy;

  /// No description provided for @eventIcon_emergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get eventIcon_emergency;

  /// No description provided for @eventIcon_ortho.
  ///
  /// In en, this message translates to:
  /// **'Orthopaedist'**
  String get eventIcon_ortho;

  /// No description provided for @eventIcon_post.
  ///
  /// In en, this message translates to:
  /// **'Post office'**
  String get eventIcon_post;

  /// No description provided for @eventIcon_photo.
  ///
  /// In en, this message translates to:
  /// **'Photographer'**
  String get eventIcon_photo;

  /// No description provided for @eventIcon_tailor.
  ///
  /// In en, this message translates to:
  /// **'Tailor'**
  String get eventIcon_tailor;

  /// No description provided for @eventIcon_exam.
  ///
  /// In en, this message translates to:
  /// **'Exam'**
  String get eventIcon_exam;

  /// No description provided for @eventIcon_school_trip.
  ///
  /// In en, this message translates to:
  /// **'School trip'**
  String get eventIcon_school_trip;

  /// No description provided for @eventIcon_kindergarten.
  ///
  /// In en, this message translates to:
  /// **'Nursery'**
  String get eventIcon_kindergarten;

  /// No description provided for @eventIcon_school.
  ///
  /// In en, this message translates to:
  /// **'Parents’ evening'**
  String get eventIcon_school;

  /// No description provided for @eventIcon_report.
  ///
  /// In en, this message translates to:
  /// **'Report card'**
  String get eventIcon_report;

  /// No description provided for @eventIcon_computer.
  ///
  /// In en, this message translates to:
  /// **'Computer'**
  String get eventIcon_computer;

  /// No description provided for @eventIcon_science.
  ///
  /// In en, this message translates to:
  /// **'Science'**
  String get eventIcon_science;

  /// No description provided for @eventIcon_language.
  ///
  /// In en, this message translates to:
  /// **'Language class'**
  String get eventIcon_language;

  /// No description provided for @eventIcon_presentation.
  ///
  /// In en, this message translates to:
  /// **'Presentation'**
  String get eventIcon_presentation;

  /// No description provided for @eventIcon_deadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get eventIcon_deadline;

  /// No description provided for @eventIcon_volleyball.
  ///
  /// In en, this message translates to:
  /// **'Volleyball'**
  String get eventIcon_volleyball;

  /// No description provided for @eventIcon_handball.
  ///
  /// In en, this message translates to:
  /// **'Handball'**
  String get eventIcon_handball;

  /// No description provided for @eventIcon_table_tennis.
  ///
  /// In en, this message translates to:
  /// **'Table tennis'**
  String get eventIcon_table_tennis;

  /// No description provided for @eventIcon_badminton.
  ///
  /// In en, this message translates to:
  /// **'Badminton'**
  String get eventIcon_badminton;

  /// No description provided for @eventIcon_golf.
  ///
  /// In en, this message translates to:
  /// **'Golf'**
  String get eventIcon_golf;

  /// No description provided for @eventIcon_bowling.
  ///
  /// In en, this message translates to:
  /// **'Bowling'**
  String get eventIcon_bowling;

  /// No description provided for @eventIcon_ice_hockey.
  ///
  /// In en, this message translates to:
  /// **'Ice hockey'**
  String get eventIcon_ice_hockey;

  /// No description provided for @eventIcon_skateboard.
  ///
  /// In en, this message translates to:
  /// **'Skateboarding'**
  String get eventIcon_skateboard;

  /// No description provided for @eventIcon_sailing.
  ///
  /// In en, this message translates to:
  /// **'Sailing'**
  String get eventIcon_sailing;

  /// No description provided for @eventIcon_canoe.
  ///
  /// In en, this message translates to:
  /// **'Canoeing'**
  String get eventIcon_canoe;

  /// No description provided for @eventIcon_boxing.
  ///
  /// In en, this message translates to:
  /// **'Boxing'**
  String get eventIcon_boxing;

  /// No description provided for @eventIcon_snowboard.
  ///
  /// In en, this message translates to:
  /// **'Snowboarding'**
  String get eventIcon_snowboard;

  /// No description provided for @eventIcon_fishing.
  ///
  /// In en, this message translates to:
  /// **'Fishing'**
  String get eventIcon_fishing;

  /// No description provided for @eventIcon_horn.
  ///
  /// In en, this message translates to:
  /// **'Horn'**
  String get eventIcon_horn;

  /// No description provided for @eventIcon_banjo.
  ///
  /// In en, this message translates to:
  /// **'Banjo'**
  String get eventIcon_banjo;

  /// No description provided for @eventIcon_djembe.
  ///
  /// In en, this message translates to:
  /// **'Hand drum'**
  String get eventIcon_djembe;

  /// No description provided for @eventIcon_concert.
  ///
  /// In en, this message translates to:
  /// **'Concert'**
  String get eventIcon_concert;

  /// No description provided for @eventIcon_music_theory.
  ///
  /// In en, this message translates to:
  /// **'Sheet music'**
  String get eventIcon_music_theory;

  /// No description provided for @eventIcon_headphones.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get eventIcon_headphones;

  /// No description provided for @eventIcon_recording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get eventIcon_recording;

  /// No description provided for @eventIcon_bell.
  ///
  /// In en, this message translates to:
  /// **'Bells'**
  String get eventIcon_bell;

  /// No description provided for @eventIcon_disco.
  ///
  /// In en, this message translates to:
  /// **'Disco'**
  String get eventIcon_disco;

  /// No description provided for @eventIcon_orchestra.
  ///
  /// In en, this message translates to:
  /// **'Orchestra'**
  String get eventIcon_orchestra;

  /// No description provided for @eventIcon_museum.
  ///
  /// In en, this message translates to:
  /// **'Museum'**
  String get eventIcon_museum;

  /// No description provided for @eventIcon_playground.
  ///
  /// In en, this message translates to:
  /// **'Playground'**
  String get eventIcon_playground;

  /// No description provided for @eventIcon_park.
  ///
  /// In en, this message translates to:
  /// **'Park'**
  String get eventIcon_park;

  /// No description provided for @eventIcon_mountain.
  ///
  /// In en, this message translates to:
  /// **'Mountains'**
  String get eventIcon_mountain;

  /// No description provided for @eventIcon_boat.
  ///
  /// In en, this message translates to:
  /// **'Boat'**
  String get eventIcon_boat;

  /// No description provided for @eventIcon_train.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get eventIcon_train;

  /// No description provided for @eventIcon_aquarium.
  ///
  /// In en, this message translates to:
  /// **'Aquarium'**
  String get eventIcon_aquarium;

  /// No description provided for @eventIcon_theme_park.
  ///
  /// In en, this message translates to:
  /// **'Theme park'**
  String get eventIcon_theme_park;

  /// No description provided for @eventIcon_circus.
  ///
  /// In en, this message translates to:
  /// **'Circus'**
  String get eventIcon_circus;

  /// No description provided for @eventIcon_farm.
  ///
  /// In en, this message translates to:
  /// **'Farm'**
  String get eventIcon_farm;

  /// No description provided for @eventIcon_ice_cream.
  ///
  /// In en, this message translates to:
  /// **'Ice cream'**
  String get eventIcon_ice_cream;

  /// No description provided for @eventIcon_art.
  ///
  /// In en, this message translates to:
  /// **'Arts and crafts'**
  String get eventIcon_art;

  /// No description provided for @eventIcon_gaming.
  ///
  /// In en, this message translates to:
  /// **'Video games'**
  String get eventIcon_gaming;

  /// No description provided for @eventIcon_bonfire.
  ///
  /// In en, this message translates to:
  /// **'Campfire'**
  String get eventIcon_bonfire;

  /// No description provided for @eventIcon_cooking.
  ///
  /// In en, this message translates to:
  /// **'Cooking'**
  String get eventIcon_cooking;

  /// No description provided for @eventIcon_baking.
  ///
  /// In en, this message translates to:
  /// **'Baking'**
  String get eventIcon_baking;

  /// No description provided for @eventIcon_groceries.
  ///
  /// In en, this message translates to:
  /// **'Food shop'**
  String get eventIcon_groceries;

  /// No description provided for @eventIcon_moving.
  ///
  /// In en, this message translates to:
  /// **'Moving house'**
  String get eventIcon_moving;

  /// No description provided for @eventIcon_delivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get eventIcon_delivery;

  /// No description provided for @eventIcon_recycling.
  ///
  /// In en, this message translates to:
  /// **'Recycling'**
  String get eventIcon_recycling;

  /// No description provided for @eventIcon_dog.
  ///
  /// In en, this message translates to:
  /// **'Dog'**
  String get eventIcon_dog;

  /// No description provided for @eventIcon_babysitter.
  ///
  /// In en, this message translates to:
  /// **'Babysitter'**
  String get eventIcon_babysitter;

  /// No description provided for @eventIcon_diy.
  ///
  /// In en, this message translates to:
  /// **'DIY'**
  String get eventIcon_diy;

  /// No description provided for @eventIcon_keys.
  ///
  /// In en, this message translates to:
  /// **'Keys'**
  String get eventIcon_keys;

  /// No description provided for @eventIcon_bath.
  ///
  /// In en, this message translates to:
  /// **'Bath time'**
  String get eventIcon_bath;

  /// Heading in the picture chooser over the pictures the family used most recently and most often.
  ///
  /// In en, this message translates to:
  /// **'Your recent and frequent'**
  String get eventIconGroup_family;

  /// No description provided for @eventIconGroup_celebrations.
  ///
  /// In en, this message translates to:
  /// **'Celebrations and holidays'**
  String get eventIconGroup_celebrations;

  /// No description provided for @eventIconGroup_appointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get eventIconGroup_appointments;

  /// No description provided for @eventIconGroup_schoolWork.
  ///
  /// In en, this message translates to:
  /// **'School and work'**
  String get eventIconGroup_schoolWork;

  /// No description provided for @eventIconGroup_sport.
  ///
  /// In en, this message translates to:
  /// **'Sport'**
  String get eventIconGroup_sport;

  /// No description provided for @eventIconGroup_music.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get eventIconGroup_music;

  /// No description provided for @eventIconGroup_outings.
  ///
  /// In en, this message translates to:
  /// **'Outings and free time'**
  String get eventIconGroup_outings;

  /// No description provided for @eventIconGroup_home.
  ///
  /// In en, this message translates to:
  /// **'Home and errands'**
  String get eventIconGroup_home;

  /// Last tile of the short picture row; opens the full-screen chooser with every picture.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get eventIconMore;

  /// No description provided for @eventIconMoreTooltip.
  ///
  /// In en, this message translates to:
  /// **'All pictures'**
  String get eventIconMoreTooltip;

  /// No description provided for @eventIconChooserTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture'**
  String get eventIconChooserTitle;

  /// No description provided for @eventIconSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search, e.g. trombone'**
  String get eventIconSearchHint;

  /// The full-screen picture chooser when the search finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No picture matches “{query}”.'**
  String eventIconSearchEmpty(String query);

  /// Under the picture row of the event and task editors, while the picture shown was proposed from the typed title (specs/29) and not chosen by hand.
  ///
  /// In en, this message translates to:
  /// **'Suggested from the title. Tap a picture to choose another.'**
  String get iconProposedFromTitle;

  /// No description provided for @kidWishTitle.
  ///
  /// In en, this message translates to:
  /// **'Your meal wish'**
  String get kidWishTitle;

  /// No description provided for @kidWishInvite.
  ///
  /// In en, this message translates to:
  /// **'What would you like to eat this week?'**
  String get kidWishInvite;

  /// No description provided for @kidWishWaiting.
  ///
  /// In en, this message translates to:
  /// **'You wished for {title}. Your parents will find a day.'**
  String kidWishWaiting(String title);

  /// No description provided for @kidWishPlanned.
  ///
  /// In en, this message translates to:
  /// **'Your wish {title} is on {day}!'**
  String kidWishPlanned(String title, String day);

  /// No description provided for @kidWishMake.
  ///
  /// In en, this message translates to:
  /// **'Wish'**
  String get kidWishMake;

  /// No description provided for @kidWishChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get kidWishChange;

  /// No description provided for @kidWishSent.
  ///
  /// In en, this message translates to:
  /// **'Your wish is on its way.'**
  String get kidWishSent;

  /// No description provided for @wishPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'What would you like to eat?'**
  String get wishPickerTitle;

  /// No description provided for @wishPickerOwn.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get wishPickerOwn;

  /// No description provided for @wishPickerOwnHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. pancakes'**
  String get wishPickerOwnHint;

  /// No description provided for @wishPickerSend.
  ///
  /// In en, this message translates to:
  /// **'Wish for this'**
  String get wishPickerSend;

  /// No description provided for @wishPickerRecipes.
  ///
  /// In en, this message translates to:
  /// **'Our recipes'**
  String get wishPickerRecipes;

  /// No description provided for @wishPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Find a recipe'**
  String get wishPickerSearch;

  /// No description provided for @wishPickerNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No recipe by that name. Wish for it below.'**
  String get wishPickerNoMatch;

  /// No description provided for @wishPickerIcon.
  ///
  /// In en, this message translates to:
  /// **'Pick a picture'**
  String get wishPickerIcon;

  /// Marks a wish in the planner tray made in an earlier week (specs/27).
  ///
  /// In en, this message translates to:
  /// **'from last week'**
  String get mealsWishEarlier;

  /// No description provided for @mealsWishOlder.
  ///
  /// In en, this message translates to:
  /// **'from a few weeks ago'**
  String get mealsWishOlder;

  /// No description provided for @mealsWishMine.
  ///
  /// In en, this message translates to:
  /// **'Make a wish'**
  String get mealsWishMine;

  /// No description provided for @mealsWishMineChange.
  ///
  /// In en, this message translates to:
  /// **'Change my wish'**
  String get mealsWishMineChange;

  /// No description provided for @mealIcon_pizza.
  ///
  /// In en, this message translates to:
  /// **'Pizza'**
  String get mealIcon_pizza;

  /// No description provided for @mealIcon_pasta.
  ///
  /// In en, this message translates to:
  /// **'Pasta'**
  String get mealIcon_pasta;

  /// No description provided for @mealIcon_pancakes.
  ///
  /// In en, this message translates to:
  /// **'Pancakes'**
  String get mealIcon_pancakes;

  /// No description provided for @mealIcon_waffle.
  ///
  /// In en, this message translates to:
  /// **'Waffles'**
  String get mealIcon_waffle;

  /// No description provided for @mealIcon_burger.
  ///
  /// In en, this message translates to:
  /// **'Burger'**
  String get mealIcon_burger;

  /// No description provided for @mealIcon_fries.
  ///
  /// In en, this message translates to:
  /// **'Chips'**
  String get mealIcon_fries;

  /// No description provided for @mealIcon_hotdog.
  ///
  /// In en, this message translates to:
  /// **'Hot dog'**
  String get mealIcon_hotdog;

  /// No description provided for @mealIcon_sandwich.
  ///
  /// In en, this message translates to:
  /// **'Sandwich'**
  String get mealIcon_sandwich;

  /// No description provided for @mealIcon_taco.
  ///
  /// In en, this message translates to:
  /// **'Tacos'**
  String get mealIcon_taco;

  /// No description provided for @mealIcon_burrito.
  ///
  /// In en, this message translates to:
  /// **'Wrap'**
  String get mealIcon_burrito;

  /// No description provided for @mealIcon_kebab.
  ///
  /// In en, this message translates to:
  /// **'Kebab'**
  String get mealIcon_kebab;

  /// No description provided for @mealIcon_curry.
  ///
  /// In en, this message translates to:
  /// **'Curry'**
  String get mealIcon_curry;

  /// No description provided for @mealIcon_rice.
  ///
  /// In en, this message translates to:
  /// **'Rice'**
  String get mealIcon_rice;

  /// No description provided for @mealIcon_noodles.
  ///
  /// In en, this message translates to:
  /// **'Noodle soup'**
  String get mealIcon_noodles;

  /// No description provided for @mealIcon_soup.
  ///
  /// In en, this message translates to:
  /// **'Soup or stew'**
  String get mealIcon_soup;

  /// No description provided for @mealIcon_paella.
  ///
  /// In en, this message translates to:
  /// **'Paella'**
  String get mealIcon_paella;

  /// No description provided for @mealIcon_salad.
  ///
  /// In en, this message translates to:
  /// **'Salad'**
  String get mealIcon_salad;

  /// No description provided for @mealIcon_sushi.
  ///
  /// In en, this message translates to:
  /// **'Sushi'**
  String get mealIcon_sushi;

  /// No description provided for @mealIcon_dumpling.
  ///
  /// In en, this message translates to:
  /// **'Dumplings'**
  String get mealIcon_dumpling;

  /// No description provided for @mealIcon_chicken.
  ///
  /// In en, this message translates to:
  /// **'Chicken'**
  String get mealIcon_chicken;

  /// No description provided for @mealIcon_fish.
  ///
  /// In en, this message translates to:
  /// **'Fish'**
  String get mealIcon_fish;

  /// No description provided for @mealIcon_meat.
  ///
  /// In en, this message translates to:
  /// **'Meat'**
  String get mealIcon_meat;

  /// No description provided for @mealIcon_egg.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get mealIcon_egg;

  /// No description provided for @mealIcon_falafel.
  ///
  /// In en, this message translates to:
  /// **'Falafel'**
  String get mealIcon_falafel;

  /// No description provided for @mealIcon_fondue.
  ///
  /// In en, this message translates to:
  /// **'Fondue'**
  String get mealIcon_fondue;

  /// No description provided for @mealIcon_pie.
  ///
  /// In en, this message translates to:
  /// **'Pie or quiche'**
  String get mealIcon_pie;

  /// No description provided for @mealIcon_cake.
  ///
  /// In en, this message translates to:
  /// **'Cake'**
  String get mealIcon_cake;

  /// No description provided for @mealIcon_ice_cream.
  ///
  /// In en, this message translates to:
  /// **'Ice cream'**
  String get mealIcon_ice_cream;

  /// No description provided for @mealIcon_bread.
  ///
  /// In en, this message translates to:
  /// **'Bread'**
  String get mealIcon_bread;

  /// No description provided for @mealIcon_pretzel.
  ///
  /// In en, this message translates to:
  /// **'Pretzel'**
  String get mealIcon_pretzel;

  /// No description provided for @mealIcon_croissant.
  ///
  /// In en, this message translates to:
  /// **'Croissant'**
  String get mealIcon_croissant;

  /// No description provided for @mealIcon_potato.
  ///
  /// In en, this message translates to:
  /// **'Potatoes'**
  String get mealIcon_potato;

  /// No description provided for @mealIcon_cheese.
  ///
  /// In en, this message translates to:
  /// **'Cheese'**
  String get mealIcon_cheese;

  /// No description provided for @mealIcon_porridge.
  ///
  /// In en, this message translates to:
  /// **'Porridge'**
  String get mealIcon_porridge;

  /// No description provided for @mealIcon_vegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get mealIcon_vegetables;

  /// No description provided for @mealsWishesTray.
  ///
  /// In en, this message translates to:
  /// **'Wishes'**
  String get mealsWishesTray;

  /// No description provided for @mealsWishChip.
  ///
  /// In en, this message translates to:
  /// **'{name}: {title}'**
  String mealsWishChip(String name, String title);

  /// No description provided for @mealsWishPlan.
  ///
  /// In en, this message translates to:
  /// **'Put on the plan'**
  String get mealsWishPlan;

  /// No description provided for @mealsWishPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan {dish}'**
  String mealsWishPlanTitle(String dish);

  /// No description provided for @mealsWishRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the wish'**
  String get mealsWishRemove;

  /// No description provided for @mealsWishedBy.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s wish'**
  String mealsWishedBy(String name);

  /// The meal planner's one-tap suggestion on a tradition's day (specs/27): the tooltip of the chip that plans the tradition's meal.
  ///
  /// In en, this message translates to:
  /// **'Plan {meal} ({tradition})'**
  String mealsTraditionSuggestion(String meal, String tradition);

  /// No description provided for @tableQuestionTitle.
  ///
  /// In en, this message translates to:
  /// **'Question at the table'**
  String get tableQuestionTitle;

  /// No description provided for @tableQuestionNext.
  ///
  /// In en, this message translates to:
  /// **'Another question'**
  String get tableQuestionNext;

  /// No description provided for @tableQuestionAnswer.
  ///
  /// In en, this message translates to:
  /// **'Show the answer'**
  String get tableQuestionAnswer;

  /// No description provided for @tableQuestionFrom.
  ///
  /// In en, this message translates to:
  /// **'Question from {name}'**
  String tableQuestionFrom(String name);

  /// No description provided for @tableQuestionsManage.
  ///
  /// In en, this message translates to:
  /// **'Our questions'**
  String get tableQuestionsManage;

  /// No description provided for @tableQuestionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a question'**
  String get tableQuestionAdd;

  /// No description provided for @tableQuestionOwnLabel.
  ///
  /// In en, this message translates to:
  /// **'Your question'**
  String get tableQuestionOwnLabel;

  /// No description provided for @tableQuestionAddHint.
  ///
  /// In en, this message translates to:
  /// **'What would you like to ask at the table?'**
  String get tableQuestionAddHint;

  /// No description provided for @tableQuestionHide.
  ///
  /// In en, this message translates to:
  /// **'Don\'t ask this one again'**
  String get tableQuestionHide;

  /// No description provided for @tableQuestionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the question'**
  String get tableQuestionRemove;

  /// No description provided for @tableQuestionsHidden.
  ///
  /// In en, this message translates to:
  /// **'Questions we left out'**
  String get tableQuestionsHidden;

  /// No description provided for @tableQuestionShowAgain.
  ///
  /// In en, this message translates to:
  /// **'Ask again'**
  String get tableQuestionShowAgain;

  /// A child takes back their own open meal wish
  ///
  /// In en, this message translates to:
  /// **'Take back'**
  String get kidWishWithdraw;

  /// Button on the child's wish card while more open wishes are allowed
  ///
  /// In en, this message translates to:
  /// **'Wish for another'**
  String get kidWishAnother;

  /// Under a meal in the wish planning dialog when that meal has no dish yet
  ///
  /// In en, this message translates to:
  /// **'Nothing planned yet'**
  String get mealsWishSlotFree;

  /// Asks before a wish replaces a planned meal
  ///
  /// In en, this message translates to:
  /// **'Replace the meal?'**
  String get mealsWishReplaceTitle;

  /// Before a wish replaces a planned meal: slot is Lunch/Dinner, day a full date, dish the planned meal, wish the wished meal
  ///
  /// In en, this message translates to:
  /// **'Already planned: {dish} ({slot}, {day}). Plan the wish {wish} instead? The cook, the time and the servings stay.'**
  String mealsWishReplaceBody(
    String dish,
    String slot,
    String day,
    String wish,
  );

  /// Confirms that a wish replaces a planned meal
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get mealsWishReplace;

  /// Server error slot_taken: a wish was planned onto a meal that already has a dish
  ///
  /// In en, this message translates to:
  /// **'Something is already planned for that meal.'**
  String get errSlotTaken;

  /// Tooltip: puts Today's table question card away until the next meal
  ///
  /// In en, this message translates to:
  /// **'Hide for this meal'**
  String get tableQuestionDismiss;

  /// No description provided for @weekReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Our week'**
  String get weekReviewTitle;

  /// No description provided for @weekReviewOpen.
  ///
  /// In en, this message translates to:
  /// **'Look back at our week'**
  String get weekReviewOpen;

  /// No description provided for @weekReviewTogether.
  ///
  /// In en, this message translates to:
  /// **'What we did together'**
  String get weekReviewTogether;

  /// The family's chores of the week as one number, the family's (specs/27).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{A week to catch our breath} =1{1 chore done} other{{count} chores done}}'**
  String weekReviewChores(int count);

  /// No description provided for @weekReviewMoments.
  ///
  /// In en, this message translates to:
  /// **'Everyone had a moment'**
  String get weekReviewMoments;

  /// No description provided for @weekReviewMeals.
  ///
  /// In en, this message translates to:
  /// **'Yum'**
  String get weekReviewMeals;

  /// No description provided for @weekReviewNewRecipe.
  ///
  /// In en, this message translates to:
  /// **'new'**
  String get weekReviewNewRecipe;

  /// No description provided for @weekReviewTraditions.
  ///
  /// In en, this message translates to:
  /// **'Our traditions'**
  String get weekReviewTraditions;

  /// No description provided for @weekReviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next week we look forward to'**
  String get weekReviewNext;

  /// No description provided for @weekReviewCalmAhead.
  ///
  /// In en, this message translates to:
  /// **'A calm week ahead.'**
  String get weekReviewCalmAhead;

  /// Screen readers: which card of the week-review story is shown (specs/27).
  ///
  /// In en, this message translates to:
  /// **'Card {index} of {count}'**
  String weekReviewCardOf(int index, int count);

  /// No description provided for @weekReviewNextCard.
  ///
  /// In en, this message translates to:
  /// **'Next card'**
  String get weekReviewNextCard;

  /// No description provided for @weekReviewPreviousCard.
  ///
  /// In en, this message translates to:
  /// **'Previous card'**
  String get weekReviewPreviousCard;

  /// No description provided for @weekHighlightBadge.
  ///
  /// In en, this message translates to:
  /// **'New badge: {title}'**
  String weekHighlightBadge(String title);

  /// No description provided for @weekHighlightStreak.
  ///
  /// In en, this message translates to:
  /// **'{title}, every day'**
  String weekHighlightStreak(String title);

  /// No description provided for @weekHighlightAllDone.
  ///
  /// In en, this message translates to:
  /// **'had a day with everything ticked off'**
  String get weekHighlightAllDone;

  /// No description provided for @weekHighlightReward.
  ///
  /// In en, this message translates to:
  /// **'Reward: {title}'**
  String weekHighlightReward(String title);

  /// No description provided for @weekHighlightWish.
  ///
  /// In en, this message translates to:
  /// **'Wish on the table: {title}'**
  String weekHighlightWish(String title);

  /// No description provided for @weekHighlightCooked.
  ///
  /// In en, this message translates to:
  /// **'cooked {title}'**
  String weekHighlightCooked(String title);

  /// A member line of the look-back: a tradition or key event they were at. Never a number (P10).
  ///
  /// In en, this message translates to:
  /// **'was there for {title}'**
  String weekHighlightAttended(String title);

  /// No description provided for @weekHighlightHelped.
  ///
  /// In en, this message translates to:
  /// **'helped with the chores'**
  String get weekHighlightHelped;

  /// No description provided for @weekHighlightHere.
  ///
  /// In en, this message translates to:
  /// **'was part of our week'**
  String get weekHighlightHere;

  /// No description provided for @settingsGroupPersonalTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get settingsGroupPersonalTitle;

  /// No description provided for @settingsGroupSharedPersonalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wusel and sounds for you'**
  String get settingsGroupSharedPersonalSubtitle;

  /// No description provided for @settingsGroupWallFamilySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Family name, region and features'**
  String get settingsGroupWallFamilySubtitle;

  /// No description provided for @settingsGroupPersonalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wusel and sounds for you'**
  String get settingsGroupPersonalSubtitle;

  /// No description provided for @settingsGroupFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get settingsGroupFamilyTitle;

  /// No description provided for @settingsGroupFamilySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name, region, members and the usual week'**
  String get settingsGroupFamilySubtitle;

  /// No description provided for @settingsGroupTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks & rewards'**
  String get settingsGroupTasksTitle;

  /// No description provided for @settingsGroupTasksShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get settingsGroupTasksShortTitle;

  /// No description provided for @settingsGroupTasksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Points, streak jokers and approvals'**
  String get settingsGroupTasksSubtitle;

  /// No description provided for @settingsGroupTasksSubtitleBasic.
  ///
  /// In en, this message translates to:
  /// **'Streak jokers and approvals'**
  String get settingsGroupTasksSubtitleBasic;

  /// No description provided for @settingsGroupCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar & school'**
  String get settingsGroupCalendarTitle;

  /// No description provided for @settingsGroupCalendarShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get settingsGroupCalendarShortTitle;

  /// No description provided for @settingsGroupCalendarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Events, timetable changes and sharing'**
  String get settingsGroupCalendarSubtitle;

  /// No description provided for @settingsGroupCalendarSubtitleBasic.
  ///
  /// In en, this message translates to:
  /// **'Who may change their own events'**
  String get settingsGroupCalendarSubtitleBasic;

  /// No description provided for @settingsGroupMealsTitle.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get settingsGroupMealsTitle;

  /// No description provided for @settingsGroupMealsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Warm meals, meal wishes and care lunch'**
  String get settingsGroupMealsSubtitle;

  /// No description provided for @settingsGroupMealsSubtitleBasic.
  ///
  /// In en, this message translates to:
  /// **'Warm meals and meal wishes'**
  String get settingsGroupMealsSubtitleBasic;

  /// No description provided for @settingsGroupRitualsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rituals'**
  String get settingsGroupRitualsTitle;

  /// No description provided for @settingsGroupRitualsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Question at the table, our week, countdowns'**
  String get settingsGroupRitualsSubtitle;

  /// No description provided for @settingsGroupRitualsSubtitleBasic.
  ///
  /// In en, this message translates to:
  /// **'Question at the table and our week'**
  String get settingsGroupRitualsSubtitleBasic;

  /// No description provided for @settingsGroupCelebrationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Celebrations & seasons'**
  String get settingsGroupCelebrationsTitle;

  /// No description provided for @settingsGroupCelebrationsShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Celebrations'**
  String get settingsGroupCelebrationsShortTitle;

  /// No description provided for @settingsGroupCelebrationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Advent, Easter, New Year, birthdays and the seasons'**
  String get settingsGroupCelebrationsSubtitle;

  /// No description provided for @settingsGroupCelebrationsSubtitleBasic.
  ///
  /// In en, this message translates to:
  /// **'Advent, Easter and New Year'**
  String get settingsGroupCelebrationsSubtitleBasic;

  /// No description provided for @settingsGroupKitchenTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen wall'**
  String get settingsGroupKitchenTitle;

  /// No description provided for @settingsGroupKitchenShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Kitchen wall'**
  String get settingsGroupKitchenShortTitle;

  /// No description provided for @settingsGroupKitchenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Names, the change of week and the parts of the day'**
  String get settingsGroupKitchenSubtitle;

  /// No description provided for @settingsGroupDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get settingsGroupDevicesTitle;

  /// No description provided for @settingsGroupDevicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This device and every device of the family'**
  String get settingsGroupDevicesSubtitle;

  /// No description provided for @settingsGroupAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account & security'**
  String get settingsGroupAccountTitle;

  /// No description provided for @settingsGroupAccountShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsGroupAccountShortTitle;

  /// No description provided for @settingsGroupAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign-in, password, two-factor, leaving the family'**
  String get settingsGroupAccountSubtitle;

  /// No description provided for @settingsGroupServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsGroupServerTitle;

  /// No description provided for @settingsGroupServerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Address, QR code and changing the server'**
  String get settingsGroupServerSubtitle;

  /// No description provided for @settingsGroupHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & about'**
  String get settingsGroupHelpTitle;

  /// No description provided for @settingsGroupHelpShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsGroupHelpShortTitle;

  /// No description provided for @settingsGroupHelpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Getting started, versions, licenses'**
  String get settingsGroupHelpSubtitle;

  /// No description provided for @settingsSectionWusel.
  ///
  /// In en, this message translates to:
  /// **'Wusel'**
  String get settingsSectionWusel;

  /// No description provided for @settingsSectionSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get settingsSectionSound;

  /// No description provided for @settingsSectionNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsSectionNotifications;

  /// No description provided for @settingsGroupNotificationsShortTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsGroupNotificationsShortTitle;

  /// No description provided for @settingsSectionTableQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question at the table'**
  String get settingsSectionTableQuestion;

  /// No description provided for @settingsSectionWeekReview.
  ///
  /// In en, this message translates to:
  /// **'Week review'**
  String get settingsSectionWeekReview;

  /// No description provided for @settingsSectionCountdowns.
  ///
  /// In en, this message translates to:
  /// **'Countdowns'**
  String get settingsSectionCountdowns;

  /// No description provided for @settingsSectionHolidays.
  ///
  /// In en, this message translates to:
  /// **'Holiday celebrations'**
  String get settingsSectionHolidays;

  /// No description provided for @settingsSectionThroughYear.
  ///
  /// In en, this message translates to:
  /// **'Through the year'**
  String get settingsSectionThroughYear;

  /// No description provided for @settingsSectionAllDevices.
  ///
  /// In en, this message translates to:
  /// **'All devices'**
  String get settingsSectionAllDevices;

  /// No description provided for @settingsSectionLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave or delete'**
  String get settingsSectionLeave;

  /// No description provided for @settingsSectionOther.
  ///
  /// In en, this message translates to:
  /// **'Other settings'**
  String get settingsSectionOther;

  /// No description provided for @familyProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Family profile'**
  String get familyProfileTitle;

  /// No description provided for @settingsMembersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Names, colours, roles and the order on the wall'**
  String get settingsMembersSubtitle;

  /// The calendar view that shows a whole month (read-only overview).
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get calendarMonth;

  /// Header of the month view's ISO week number column; as short as possible.
  ///
  /// In en, this message translates to:
  /// **'Wk'**
  String get calendarWeekNumberShort;

  /// Screen-reader label of an ISO week number in the month view.
  ///
  /// In en, this message translates to:
  /// **'Week {week}'**
  String calendarWeekNumberLabel(int week);

  /// In a month view day cell: how many more entries are not shown, e.g. +2.
  ///
  /// In en, this message translates to:
  /// **'+{count}'**
  String calendarMonthMore(int count);

  /// Screen-reader text in a month view day: the appointments that the cell only counts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more appointment} other{{count} more appointments}}'**
  String calendarMonthOthers(int count);

  /// Screen-reader text in a month view day that lies in the school holidays; {name} is their name, e.g. Herbstferien.
  ///
  /// In en, this message translates to:
  /// **'School holidays: {name}'**
  String calendarMonthFerien(String name);

  /// Screen-reader hint: tapping a day of the month view opens it in the day view.
  ///
  /// In en, this message translates to:
  /// **'Open the day'**
  String get calendarMonthOpenDay;

  /// No description provided for @eventRepeatYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get eventRepeatYearly;

  /// The line under the title of the new-event page with its template tiles (specs/28).
  ///
  /// In en, this message translates to:
  /// **'Pick a starting point. You can change everything next.'**
  String get eventTemplatesIntro;

  /// Section of the new-event page: suggestions counted from the family's own past events.
  ///
  /// In en, this message translates to:
  /// **'Often in your family'**
  String get eventTemplatesSuggested;

  /// Section of the new-event page: templates the family saved.
  ///
  /// In en, this message translates to:
  /// **'Your templates'**
  String get eventTemplatesSaved;

  /// Section of the new-event page: the built-in templates.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get eventTemplatesBuiltIn;

  /// No description provided for @eventTemplatesBuiltInMore.
  ///
  /// In en, this message translates to:
  /// **'More templates'**
  String get eventTemplatesBuiltInMore;

  /// Section of the new-event page: school templates, shown only to a family with a child.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get eventTemplatesSchool;

  /// The tile that opens the empty event editor.
  ///
  /// In en, this message translates to:
  /// **'Start blank'**
  String get eventTemplateBlank;

  /// No description provided for @eventTemplateBlankHelp.
  ///
  /// In en, this message translates to:
  /// **'Fill in everything yourself'**
  String get eventTemplateBlankHelp;

  /// Built-in event template (specs/28); also the title it fills in.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get eventStarterBirthday;

  /// No description provided for @eventStarterGuestDinner.
  ///
  /// In en, this message translates to:
  /// **'Guests for dinner'**
  String get eventStarterGuestDinner;

  /// Children meeting friends to play, not a birthday celebration.
  ///
  /// In en, this message translates to:
  /// **'Playdate'**
  String get eventStarterPlaydate;

  /// A regular sports training session, distinct from a school sports day.
  ///
  /// In en, this message translates to:
  /// **'Sports practice'**
  String get eventStarterSportsPractice;

  /// No description provided for @eventStarterDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor’s appointment'**
  String get eventStarterDoctor;

  /// A family outing to a cinema, distinct from a film night at home.
  ///
  /// In en, this message translates to:
  /// **'Cinema trip'**
  String get eventStarterCinema;

  /// A one-day family outing, distinct from a school trip and a multi-day holiday.
  ///
  /// In en, this message translates to:
  /// **'Family day out'**
  String get eventStarterDayOut;

  /// A multi-day family holiday, distinct from a day out.
  ///
  /// In en, this message translates to:
  /// **'Family holiday'**
  String get eventStarterHoliday;

  /// A visit from someone who helps with cleaning; not a family chore.
  ///
  /// In en, this message translates to:
  /// **'Cleaner visit'**
  String get eventStarterCleaning;

  /// A group meeting for the parents of a class, not an individual teacher appointment.
  ///
  /// In en, this message translates to:
  /// **'Class meeting for parents'**
  String get eventStarterParentsEvening;

  /// An individual appointment with a teacher, not a group meeting for parents.
  ///
  /// In en, this message translates to:
  /// **'Parent–teacher meeting'**
  String get eventStarterParentTeacherTalk;

  /// Built-in school event template (specs/28): a class outing for the children; also the title it fills in.
  ///
  /// In en, this message translates to:
  /// **'School trip'**
  String get eventStarterSchoolTrip;

  /// Built-in school event template (specs/28): a test or exam at school; also the title it fills in.
  ///
  /// In en, this message translates to:
  /// **'School test'**
  String get eventStarterSchoolTest;

  /// Built-in school event template (specs/28): a school fair or party; also the title it fills in.
  ///
  /// In en, this message translates to:
  /// **'School fair'**
  String get eventStarterSchoolParty;

  /// The school sports day for children, distinct from regular sports practice.
  ///
  /// In en, this message translates to:
  /// **'School sports day'**
  String get eventStarterSportsDay;

  /// Part of a template tile's line: an all-day event.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get eventTemplateAllDay;

  /// Part of a template tile's line: how many days an all-day template lasts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String eventTemplateDays(int count);

  /// Part of a template tile's line: a length in whole hours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String eventTemplateHours(int count);

  /// Part of a template tile's line: a length in hours and minutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String eventTemplateHoursMinutes(int hours, int minutes);

  /// Part of a template tile's line: a length under an hour.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String eventTemplateMinutes(int count);

  /// Part of a suggestion tile's line: how many such events the family entered.
  ///
  /// In en, this message translates to:
  /// **'Used {count}×'**
  String eventTemplateCount(int count);

  /// No description provided for @eventTemplateCountShort.
  ///
  /// In en, this message translates to:
  /// **'{count}×'**
  String eventTemplateCountShort(int count);

  /// Tooltip of a template tile's menu button.
  ///
  /// In en, this message translates to:
  /// **'More for {name}'**
  String eventTemplateMenu(String name);

  /// Menu of a suggestion tile: save it as one of the family's templates.
  ///
  /// In en, this message translates to:
  /// **'Keep as template'**
  String get eventTemplateKeep;

  /// No description provided for @eventTemplateHide.
  ///
  /// In en, this message translates to:
  /// **'Don’t suggest again'**
  String get eventTemplateHide;

  /// No description provided for @eventTemplateHidden.
  ///
  /// In en, this message translates to:
  /// **'Won’t be suggested again.'**
  String get eventTemplateHidden;

  /// No description provided for @eventTemplateDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get eventTemplateDelete;

  /// No description provided for @eventTemplateDeleted.
  ///
  /// In en, this message translates to:
  /// **'Template deleted.'**
  String get eventTemplateDeleted;

  /// Event editor action: save what the editor shows as a household template (specs/28).
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get eventSaveAsTemplate;

  /// No description provided for @eventTemplateSavedNote.
  ///
  /// In en, this message translates to:
  /// **'Saved as a template.'**
  String get eventTemplateSavedNote;

  /// No description provided for @eventTemplateErrLimit.
  ///
  /// In en, this message translates to:
  /// **'Your family already has 50 templates. Delete one first.'**
  String get eventTemplateErrLimit;

  /// No description provided for @tripListWindows.
  ///
  /// In en, this message translates to:
  /// **'Time windows'**
  String get tripListWindows;

  /// No description provided for @tripListWindowsHelp.
  ///
  /// In en, this message translates to:
  /// **'When can all of us get away?'**
  String get tripListWindowsHelp;

  /// No description provided for @tripListDiscover.
  ///
  /// In en, this message translates to:
  /// **'Where to?'**
  String get tripListDiscover;

  /// No description provided for @tripListDiscoverHelp.
  ///
  /// In en, this message translates to:
  /// **'Where is it warm and dry then?'**
  String get tripListDiscoverHelp;

  /// No description provided for @tripListNewIdea.
  ///
  /// In en, this message translates to:
  /// **'New idea'**
  String get tripListNewIdea;

  /// No description provided for @tripListUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Under way and coming up'**
  String get tripListUpcoming;

  /// No description provided for @tripListIdeas.
  ///
  /// In en, this message translates to:
  /// **'Ideas'**
  String get tripListIdeas;

  /// No description provided for @tripListPast.
  ///
  /// In en, this message translates to:
  /// **'Past trips ({count})'**
  String tripListPast(int count);

  /// No description provided for @tripListEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No trips yet'**
  String get tripListEmptyTitle;

  /// No description provided for @tripListEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start with an idea: a place you would like to go, with no dates yet.'**
  String get tripListEmpty;

  /// No description provided for @tripListInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Today} =1{Tomorrow} other{In {count} days}}'**
  String tripListInDays(int count);

  /// No description provided for @tripListDayOf.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {total}'**
  String tripListDayOf(int day, int total);

  /// No description provided for @tripListNoDates.
  ///
  /// In en, this message translates to:
  /// **'No dates yet'**
  String get tripListNoDates;

  /// No description provided for @tripPageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trips are not available here.'**
  String get tripPageUnavailable;

  /// No description provided for @tripPageNotFound.
  ///
  /// In en, this message translates to:
  /// **'This trip no longer exists.'**
  String get tripPageNotFound;

  /// No description provided for @tripPageToList.
  ///
  /// In en, this message translates to:
  /// **'To all trips'**
  String get tripPageToList;

  /// No description provided for @tripPageMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tripPageMore;

  /// No description provided for @tripPageEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get tripPageEdit;

  /// No description provided for @tripPageBackToIdea.
  ///
  /// In en, this message translates to:
  /// **'Back to idea'**
  String get tripPageBackToIdea;

  /// No description provided for @tripPageDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete trip'**
  String get tripPageDelete;

  /// No description provided for @tripPageDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}” with its options, plan and lists?'**
  String tripPageDeleteConfirm(String title);

  /// No description provided for @tripPageWholeFamily.
  ///
  /// In en, this message translates to:
  /// **'The whole family'**
  String get tripPageWholeFamily;

  /// No description provided for @tripPageDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String tripPageDays(int count);

  /// No description provided for @tripPageChooseDates.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get tripPageChooseDates;

  /// No description provided for @tripPageFindWindow.
  ///
  /// In en, this message translates to:
  /// **'Find a time window'**
  String get tripPageFindWindow;

  /// No description provided for @tripPageEnterDates.
  ///
  /// In en, this message translates to:
  /// **'Enter dates'**
  String get tripPageEnterDates;

  /// No description provided for @tripPageChangeDates.
  ///
  /// In en, this message translates to:
  /// **'Change dates'**
  String get tripPageChangeDates;

  /// No description provided for @tripPageDatesTooLong.
  ///
  /// In en, this message translates to:
  /// **'A trip can last 366 days at most.'**
  String get tripPageDatesTooLong;

  /// No description provided for @tripPageFix.
  ///
  /// In en, this message translates to:
  /// **'We’re doing this'**
  String get tripPageFix;

  /// No description provided for @tripPagePencil.
  ///
  /// In en, this message translates to:
  /// **'Pencil in these dates'**
  String get tripPagePencil;

  /// No description provided for @tripPageDecided.
  ///
  /// In en, this message translates to:
  /// **'Decided. The family can look forward to it.'**
  String get tripPageDecided;

  /// No description provided for @tripPageUnfix.
  ///
  /// In en, this message translates to:
  /// **'Back to planned'**
  String get tripPageUnfix;

  /// No description provided for @tripPageCalPlanned.
  ///
  /// In en, this message translates to:
  /// **'In the calendar as a dashed entry.'**
  String get tripPageCalPlanned;

  /// No description provided for @tripPageCalFixed.
  ///
  /// In en, this message translates to:
  /// **'In the calendar with a countdown, also on the wall.'**
  String get tripPageCalFixed;

  /// No description provided for @tripPageTabPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get tripPageTabPlan;

  /// No description provided for @tripPageTabPack.
  ///
  /// In en, this message translates to:
  /// **'Pack'**
  String get tripPageTabPack;

  /// No description provided for @tripPageTabPrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare'**
  String get tripPageTabPrepare;

  /// No description provided for @tripEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get tripEditTitle;

  /// No description provided for @tripEditName.
  ///
  /// In en, this message translates to:
  /// **'Name of the trip'**
  String get tripEditName;

  /// No description provided for @tripEditNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sardinia in summer'**
  String get tripEditNameHint;

  /// No description provided for @tripEditNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please give the trip a name.'**
  String get tripEditNameRequired;

  /// No description provided for @tripEditDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination (optional)'**
  String get tripEditDestination;

  /// No description provided for @tripEditFindPlace.
  ///
  /// In en, this message translates to:
  /// **'Find place'**
  String get tripEditFindPlace;

  /// No description provided for @tripEditNoPlaces.
  ///
  /// In en, this message translates to:
  /// **'No place found.'**
  String get tripEditNoPlaces;

  /// No description provided for @tripEditPlaceFound.
  ///
  /// In en, this message translates to:
  /// **'Place found'**
  String get tripEditPlaceFound;

  /// No description provided for @tripEditWho.
  ///
  /// In en, this message translates to:
  /// **'Who is travelling?'**
  String get tripEditWho;

  /// No description provided for @tripEditWholeFamily.
  ///
  /// In en, this message translates to:
  /// **'Nobody selected: the whole family travels.'**
  String get tripEditWholeFamily;

  /// No description provided for @tripEditCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get tripEditCurrency;

  /// No description provided for @tripEditCurrencyHelp.
  ///
  /// In en, this message translates to:
  /// **'Three letters, e.g. CHF or EUR'**
  String get tripEditCurrencyHelp;

  /// No description provided for @tripEditCurrencyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Three letters, please.'**
  String get tripEditCurrencyInvalid;

  /// No description provided for @tripEditNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get tripEditNote;

  /// No description provided for @tripPlanDay.
  ///
  /// In en, this message translates to:
  /// **'Day {number} · {date}'**
  String tripPlanDay(int number, String date);

  /// No description provided for @tripPlanToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tripPlanToday;

  /// No description provided for @tripPlanDayEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned yet'**
  String get tripPlanDayEmpty;

  /// No description provided for @tripPlanStayTonight.
  ///
  /// In en, this message translates to:
  /// **'Night: {title}'**
  String tripPlanStayTonight(String title);

  /// No description provided for @tripPlanRoleCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check-in'**
  String get tripPlanRoleCheckIn;

  /// No description provided for @tripPlanRoleCheckOut.
  ///
  /// In en, this message translates to:
  /// **'Check-out'**
  String get tripPlanRoleCheckOut;

  /// No description provided for @tripPlanRolePickUp.
  ///
  /// In en, this message translates to:
  /// **'Pick-up'**
  String get tripPlanRolePickUp;

  /// No description provided for @tripPlanRoleReturn.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get tripPlanRoleReturn;

  /// No description provided for @tripPlanRoleDeparture.
  ///
  /// In en, this message translates to:
  /// **'Departure'**
  String get tripPlanRoleDeparture;

  /// No description provided for @tripPlanRoleArrival.
  ///
  /// In en, this message translates to:
  /// **'Arrival'**
  String get tripPlanRoleArrival;

  /// No description provided for @tripPlanRoleStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get tripPlanRoleStart;

  /// No description provided for @tripPlanRoleEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get tripPlanRoleEnd;

  /// No description provided for @tripPlanUndated.
  ///
  /// In en, this message translates to:
  /// **'Without a date'**
  String get tripPlanUndated;

  /// No description provided for @tripPlanOutside.
  ///
  /// In en, this message translates to:
  /// **'Outside the trip’s dates'**
  String get tripPlanOutside;

  /// No description provided for @tripPlanNoDatesHint.
  ///
  /// In en, this message translates to:
  /// **'Choose dates and the days of the trip appear here, with everything you have chosen.'**
  String get tripPlanNoDatesHint;

  /// No description provided for @tripPlanChosen.
  ///
  /// In en, this message translates to:
  /// **'Chosen and booked'**
  String get tripPlanChosen;

  /// No description provided for @tripPlanOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get tripPlanOptions;

  /// No description provided for @tripPlanOptionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 option} other{{count} options}}'**
  String tripPlanOptionCount(int count);

  /// No description provided for @tripPlanPriceRange.
  ///
  /// In en, this message translates to:
  /// **'{low} to {high}'**
  String tripPlanPriceRange(String low, String high);

  /// No description provided for @tripPlanPriceChecked.
  ///
  /// In en, this message translates to:
  /// **'Price from {date}'**
  String tripPlanPriceChecked(String date);

  /// No description provided for @tripPlanBookingRef.
  ///
  /// In en, this message translates to:
  /// **'Booking {ref}'**
  String tripPlanBookingRef(String ref);

  /// No description provided for @tripPlanCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get tripPlanCompare;

  /// No description provided for @tripPlanAddOption.
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get tripPlanAddOption;

  /// No description provided for @tripPlanOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Open link'**
  String get tripPlanOpenLink;

  /// No description provided for @tripPlanCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get tripPlanCall;

  /// No description provided for @tripPlanOpenMap.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get tripPlanOpenMap;

  /// No description provided for @tripPlanOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'That could not be opened.'**
  String get tripPlanOpenFailed;

  /// No description provided for @tripInfoSum.
  ///
  /// In en, this message translates to:
  /// **'Chosen and booked: {amount}'**
  String tripInfoSum(String amount);

  /// No description provided for @tripInfoSumAtLeast.
  ///
  /// In en, this message translates to:
  /// **'Chosen and booked: at least {amount}'**
  String tripInfoSumAtLeast(String amount);

  /// No description provided for @tripInfoForecast.
  ///
  /// In en, this message translates to:
  /// **'Forecast'**
  String get tripInfoForecast;

  /// No description provided for @tripInfoClimate.
  ///
  /// In en, this message translates to:
  /// **'Typical at this time of year'**
  String get tripInfoClimate;

  /// No description provided for @tripInfoClimateMonth.
  ///
  /// In en, this message translates to:
  /// **'{month}: {tmax}° / {tmin}°'**
  String tripInfoClimateMonth(String month, String tmax, String tmin);

  /// No description provided for @tripInfoRainDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 rain day} other{{count} rain days}}'**
  String tripInfoRainDays(int count);

  /// No description provided for @tripInfoSea.
  ///
  /// In en, this message translates to:
  /// **'Sea {temp}°'**
  String tripInfoSea(String temp);

  /// No description provided for @tripInfoRoute.
  ///
  /// In en, this message translates to:
  /// **'By car from home: {time}, {km} km'**
  String tripInfoRoute(String time, String km);

  /// No description provided for @tripInfoDurationHM.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String tripInfoDurationHM(int hours, int minutes);

  /// No description provided for @tripInfoDurationM.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String tripInfoDurationM(int minutes);

  /// No description provided for @tripInfoMap.
  ///
  /// In en, this message translates to:
  /// **'Map of the destination'**
  String get tripInfoMap;

  /// No description provided for @tripInfoForecastDay.
  ///
  /// In en, this message translates to:
  /// **'{date}: {weather}, {tmax}° / {tmin}°'**
  String tripInfoForecastDay(
    String date,
    String weather,
    String tmax,
    String tmin,
  );

  /// No description provided for @tripInfoWeatherClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get tripInfoWeatherClear;

  /// No description provided for @tripInfoWeatherPartly.
  ///
  /// In en, this message translates to:
  /// **'Partly cloudy'**
  String get tripInfoWeatherPartly;

  /// No description provided for @tripInfoWeatherCloudy.
  ///
  /// In en, this message translates to:
  /// **'Cloudy'**
  String get tripInfoWeatherCloudy;

  /// No description provided for @tripInfoWeatherFog.
  ///
  /// In en, this message translates to:
  /// **'Fog'**
  String get tripInfoWeatherFog;

  /// No description provided for @tripInfoWeatherRain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get tripInfoWeatherRain;

  /// No description provided for @tripInfoWeatherSnow.
  ///
  /// In en, this message translates to:
  /// **'Snow'**
  String get tripInfoWeatherSnow;

  /// No description provided for @tripInfoWeatherStorm.
  ///
  /// In en, this message translates to:
  /// **'Thunderstorm'**
  String get tripInfoWeatherStorm;

  /// No description provided for @tripPackProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String tripPackProgress(int done, int total);

  /// No description provided for @tripPackForAll.
  ///
  /// In en, this message translates to:
  /// **'For everyone'**
  String get tripPackForAll;

  /// No description provided for @tripPackAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add an item'**
  String get tripPackAddHint;

  /// No description provided for @tripPackAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get tripPackAdd;

  /// No description provided for @tripPackItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get tripPackItem;

  /// No description provided for @tripPackEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing on the list yet.'**
  String get tripPackEmpty;

  /// No description provided for @tripPackRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get tripPackRename;

  /// No description provided for @tripPackRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get tripPackRemove;

  /// No description provided for @tripPackSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get tripPackSuggestions;

  /// No description provided for @tripPackSuggestionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose what to add. What each person needs is added for everyone who travels.'**
  String get tripPackSuggestionsHelp;

  /// No description provided for @tripPackSuggestionsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to list'**
  String get tripPackSuggestionsAdd;

  /// No description provided for @tripPackLastTime.
  ///
  /// In en, this message translates to:
  /// **'Like last time'**
  String get tripPackLastTime;

  /// No description provided for @tripPackLastTimeChoose.
  ///
  /// In en, this message translates to:
  /// **'Copy the list of which trip?'**
  String get tripPackLastTimeChoose;

  /// No description provided for @tripPackLastTimeNone.
  ///
  /// In en, this message translates to:
  /// **'No other trip has a packing list yet.'**
  String get tripPackLastTimeNone;

  /// No description provided for @tripPackAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Everything was already on the list.} =1{1 item added.} other{{count} items added.}}'**
  String tripPackAdded(int count);

  /// No description provided for @tripPackGroupDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get tripPackGroupDocuments;

  /// No description provided for @tripPackGroupHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get tripPackGroupHealth;

  /// No description provided for @tripPackGroupElectronics.
  ///
  /// In en, this message translates to:
  /// **'Electronics'**
  String get tripPackGroupElectronics;

  /// No description provided for @tripPackGroupClothes.
  ///
  /// In en, this message translates to:
  /// **'Clothes'**
  String get tripPackGroupClothes;

  /// No description provided for @tripPackGroupBeach.
  ///
  /// In en, this message translates to:
  /// **'Beach and sun'**
  String get tripPackGroupBeach;

  /// No description provided for @tripPackGroupKids.
  ///
  /// In en, this message translates to:
  /// **'For the children'**
  String get tripPackGroupKids;

  /// No description provided for @tripPackStarterPassports.
  ///
  /// In en, this message translates to:
  /// **'Passport or ID'**
  String get tripPackStarterPassports;

  /// No description provided for @tripPackStarterHealthInsuranceCard.
  ///
  /// In en, this message translates to:
  /// **'Health insurance card'**
  String get tripPackStarterHealthInsuranceCard;

  /// No description provided for @tripPackStarterBookingConfirmations.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmations'**
  String get tripPackStarterBookingConfirmations;

  /// No description provided for @tripPackStarterCashAndCards.
  ///
  /// In en, this message translates to:
  /// **'Cash and bank cards'**
  String get tripPackStarterCashAndCards;

  /// No description provided for @tripPackStarterPharmacyBag.
  ///
  /// In en, this message translates to:
  /// **'First-aid kit'**
  String get tripPackStarterPharmacyBag;

  /// No description provided for @tripPackStarterRegularMedication.
  ///
  /// In en, this message translates to:
  /// **'Medication'**
  String get tripPackStarterRegularMedication;

  /// No description provided for @tripPackStarterSunscreen.
  ///
  /// In en, this message translates to:
  /// **'Sunscreen'**
  String get tripPackStarterSunscreen;

  /// No description provided for @tripPackStarterInsectRepellent.
  ///
  /// In en, this message translates to:
  /// **'Insect repellent'**
  String get tripPackStarterInsectRepellent;

  /// No description provided for @tripPackStarterChargers.
  ///
  /// In en, this message translates to:
  /// **'Phone chargers'**
  String get tripPackStarterChargers;

  /// No description provided for @tripPackStarterPowerAdapter.
  ///
  /// In en, this message translates to:
  /// **'Travel plug adapter'**
  String get tripPackStarterPowerAdapter;

  /// No description provided for @tripPackStarterPowerBank.
  ///
  /// In en, this message translates to:
  /// **'Power bank'**
  String get tripPackStarterPowerBank;

  /// No description provided for @tripPackStarterHeadphones.
  ///
  /// In en, this message translates to:
  /// **'Headphones'**
  String get tripPackStarterHeadphones;

  /// No description provided for @tripPackStarterUnderwearSocks.
  ///
  /// In en, this message translates to:
  /// **'Underwear and socks'**
  String get tripPackStarterUnderwearSocks;

  /// No description provided for @tripPackStarterTshirts.
  ///
  /// In en, this message translates to:
  /// **'T-shirts'**
  String get tripPackStarterTshirts;

  /// No description provided for @tripPackStarterTrousersShorts.
  ///
  /// In en, this message translates to:
  /// **'Trousers and shorts'**
  String get tripPackStarterTrousersShorts;

  /// No description provided for @tripPackStarterWarmJumper.
  ///
  /// In en, this message translates to:
  /// **'Warm jumper'**
  String get tripPackStarterWarmJumper;

  /// No description provided for @tripPackStarterRainJacket.
  ///
  /// In en, this message translates to:
  /// **'Rain jacket'**
  String get tripPackStarterRainJacket;

  /// No description provided for @tripPackStarterWalkingShoes.
  ///
  /// In en, this message translates to:
  /// **'Comfortable shoes'**
  String get tripPackStarterWalkingShoes;

  /// No description provided for @tripPackStarterSleepwear.
  ///
  /// In en, this message translates to:
  /// **'Sleepwear'**
  String get tripPackStarterSleepwear;

  /// No description provided for @tripPackStarterSwimwear.
  ///
  /// In en, this message translates to:
  /// **'Swimwear'**
  String get tripPackStarterSwimwear;

  /// No description provided for @tripPackStarterBeachTowels.
  ///
  /// In en, this message translates to:
  /// **'Beach towel'**
  String get tripPackStarterBeachTowels;

  /// No description provided for @tripPackStarterSunHat.
  ///
  /// In en, this message translates to:
  /// **'Sun hat'**
  String get tripPackStarterSunHat;

  /// No description provided for @tripPackStarterSunglasses.
  ///
  /// In en, this message translates to:
  /// **'Sunglasses'**
  String get tripPackStarterSunglasses;

  /// No description provided for @tripPackStarterCuddlyToy.
  ///
  /// In en, this message translates to:
  /// **'Cuddly toy'**
  String get tripPackStarterCuddlyToy;

  /// No description provided for @tripPackStarterKidsGames.
  ///
  /// In en, this message translates to:
  /// **'Games and books for the journey'**
  String get tripPackStarterKidsGames;

  /// No description provided for @tripPackStarterNappiesWipes.
  ///
  /// In en, this message translates to:
  /// **'Nappies and wipes'**
  String get tripPackStarterNappiesWipes;

  /// No description provided for @tripPackStarterJourneySnacks.
  ///
  /// In en, this message translates to:
  /// **'Snacks for the journey'**
  String get tripPackStarterJourneySnacks;

  /// No description provided for @tripTodoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to-do'**
  String get tripTodoAdd;

  /// No description provided for @tripTodoEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit to-do'**
  String get tripTodoEdit;

  /// No description provided for @tripTodoTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'What needs to happen?'**
  String get tripTodoTitleLabel;

  /// No description provided for @tripTodoDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Days before the trip (optional)'**
  String get tripTodoDaysLabel;

  /// No description provided for @tripTodoDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{On the first day} =1{1 day before} other{{count} days before}}'**
  String tripTodoDaysBefore(int count);

  /// No description provided for @tripTodoDue.
  ///
  /// In en, this message translates to:
  /// **'By {date}'**
  String tripTodoDue(String date);

  /// No description provided for @tripTodoWasDue.
  ///
  /// In en, this message translates to:
  /// **'Was due {date}'**
  String tripTodoWasDue(String date);

  /// No description provided for @tripTodoEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to prepare yet. Passports, neighbours, the cat: note what has to happen before you leave.'**
  String get tripTodoEmpty;

  /// No description provided for @tripTodoDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tripTodoDone;

  /// No description provided for @passwordSignUpTab.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get passwordSignUpTab;

  /// No description provided for @passwordSignInTab.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get passwordSignInTab;

  /// No description provided for @passwordSignUpAction.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get passwordSignUpAction;

  /// No description provided for @passwordNoMailHint.
  ///
  /// In en, this message translates to:
  /// **'This server sends no email. Choose a password you will remember: if you forget it, a parent in your family can give you a code for a new one.'**
  String get passwordNoMailHint;

  /// No description provided for @passwordAccountExists.
  ///
  /// In en, this message translates to:
  /// **'There is already an account with this address. Sign in with its password.'**
  String get passwordAccountExists;

  /// No description provided for @passwordForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get passwordForgot;

  /// No description provided for @passwordResetTitle.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get passwordResetTitle;

  /// No description provided for @passwordResetIntro.
  ///
  /// In en, this message translates to:
  /// **'Ask a parent in your family for a code: in the app under Members, at your name, “Reset password”. It works once, for 10 minutes.'**
  String get passwordResetIntro;

  /// No description provided for @passwordResetCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Reset code'**
  String get passwordResetCodeLabel;

  /// No description provided for @passwordResetSave.
  ///
  /// In en, this message translates to:
  /// **'Save and sign in'**
  String get passwordResetSave;

  /// No description provided for @errResetCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Ask for a new one.'**
  String get errResetCodeExpired;

  /// No description provided for @passwordResetMemberAction.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get passwordResetMemberAction;

  /// No description provided for @passwordResetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'New password for {name}?'**
  String passwordResetConfirmTitle(String name);

  /// No description provided for @passwordResetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You get a code that {name} enters on their own device to choose a new password. It works once, for 10 minutes. Hand it over in person.'**
  String passwordResetConfirmBody(String name);

  /// No description provided for @passwordResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Create code'**
  String get passwordResetConfirm;

  /// No description provided for @passwordResetCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Code for {name}'**
  String passwordResetCodeTitle(String name);

  /// No description provided for @passwordResetCodeHint.
  ///
  /// In en, this message translates to:
  /// **'On the device of {name}: Sign in or create an account → Sign in → Forgot your password? Then the email address, this code and a new password. Valid until {time}.'**
  String passwordResetCodeHint(String name, String time);

  /// No description provided for @settingsPasswordNoMail.
  ///
  /// In en, this message translates to:
  /// **'Your family’s server sends no email: you sign in with your address and this password.'**
  String get settingsPasswordNoMail;

  /// No description provided for @passwordDialogBodyNoMail.
  ///
  /// In en, this message translates to:
  /// **'At least 10 characters. If you forget it, a parent in your family can give you a code for a new one.'**
  String get passwordDialogBodyNoMail;

  /// No description provided for @errEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'This server wants to confirm the address by email but sends none. Ask whoever runs it.'**
  String get errEmailNotConfirmed;

  /// No description provided for @accountDeleteReauthPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Deleting an account needs a fresh sign-in. Enter the password of {email}.'**
  String accountDeleteReauthPasswordBody(String email);

  /// Shopping list, mode control: the segment for planning at home (search, tiles, items without ticks)
  ///
  /// In en, this message translates to:
  /// **'Plan mode'**
  String get shoppingModePlan;

  /// Shopping list, planning mode: the button that switches to the shopping mode
  ///
  /// In en, this message translates to:
  /// **'Go shopping'**
  String get shoppingStartShopping;

  /// Shopping list, shopping mode: tooltip of the plus button that opens the picker for a forgotten item
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get shoppingAddInStore;

  /// Shopping list in shopping mode with nothing on it
  ///
  /// In en, this message translates to:
  /// **'Nothing on the list. Tap “Add” or go back to “Plan”.'**
  String get shoppingShopEmpty;

  /// Tooltip of the button in the shopping search field that clears the text and closes the keyboard
  ///
  /// In en, this message translates to:
  /// **'Clear and close'**
  String get shoppingSearchClear;

  /// Shopping trip page: the slim top row, the list name and how many items are still open
  ///
  /// In en, this message translates to:
  /// **'{name} · {open}'**
  String shoppingTripTitle(String name, int open);

  /// Item sheet of the shopping list: the button that saves the note and closes the sheet
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get shoppingItemDone;

  /// Item sheet of the shopping list: tooltip of the plus button of the count stepper
  ///
  /// In en, this message translates to:
  /// **'One more'**
  String get shoppingAddOne;

  /// Item sheet of the shopping list: a small line shown while the category was set by the server from the item name
  ///
  /// In en, this message translates to:
  /// **'Category set automatically from the name'**
  String get shoppingCategoryAuto;

  /// Shopping list row: the count of an item for a screen reader and next to the name
  ///
  /// In en, this message translates to:
  /// **'{count} ×'**
  String shoppingCountTimes(int count);

  /// Tile sheet of the shopping list: pins the tile so it always comes first
  ///
  /// In en, this message translates to:
  /// **'Pin tile'**
  String get shoppingTilePin;

  /// Tile sheet of the shopping list: removes the pin from a tile
  ///
  /// In en, this message translates to:
  /// **'Unpin tile'**
  String get shoppingTileUnpin;

  /// Tile sheet of the shopping list: explains pinning
  ///
  /// In en, this message translates to:
  /// **'Pinned tiles always come first.'**
  String get shoppingTilePinHelp;

  /// Shopping list tile: tooltip and hint of the small pin on a pinned tile
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get shoppingTilePinned;

  /// Shopping list tile: tooltip and hint of a tile the starter catalogue suggests, not yet one of the family's own
  ///
  /// In en, this message translates to:
  /// **'Suggested'**
  String get shoppingTileStarter;

  /// No description provided for @tripEntryNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get tripEntryNewTitle;

  /// No description provided for @tripEntryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get tripEntryEditTitle;

  /// No description provided for @tripEntryName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get tripEntryName;

  /// No description provided for @tripEntryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please give it a name.'**
  String get tripEntryNameRequired;

  /// No description provided for @tripEntryMode.
  ///
  /// In en, this message translates to:
  /// **'Type of transport'**
  String get tripEntryMode;

  /// No description provided for @tripEntryPrice.
  ///
  /// In en, this message translates to:
  /// **'Price ({currency})'**
  String tripEntryPrice(String currency);

  /// No description provided for @tripEntryPriceFrom.
  ///
  /// In en, this message translates to:
  /// **'Price from {date}'**
  String tripEntryPriceFrom(String date);

  /// No description provided for @tripEntryPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount such as 840 or 1249.50.'**
  String get tripEntryPriceInvalid;

  /// No description provided for @tripEntryLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get tripEntryLink;

  /// No description provided for @tripEntryLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use a web address that starts with http:// or https://.'**
  String get tripEntryLinkInvalid;

  /// No description provided for @tripEntryPasteLink.
  ///
  /// In en, this message translates to:
  /// **'Paste link'**
  String get tripEntryPasteLink;

  /// No description provided for @tripEntryPasteNone.
  ///
  /// In en, this message translates to:
  /// **'There is no web address on the clipboard.'**
  String get tripEntryPasteNone;

  /// No description provided for @tripEntryOpenLink.
  ///
  /// In en, this message translates to:
  /// **'Open link'**
  String get tripEntryOpenLink;

  /// No description provided for @tripEntryOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'That could not be opened.'**
  String get tripEntryOpenFailed;

  /// No description provided for @tripEntryMore.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get tripEntryMore;

  /// No description provided for @tripEntryLess.
  ///
  /// In en, this message translates to:
  /// **'Fewer details'**
  String get tripEntryLess;

  /// No description provided for @tripEntryDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get tripEntryDetails;

  /// No description provided for @tripEntryDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'1 stop, baggage included'**
  String get tripEntryDetailsHint;

  /// No description provided for @tripEntryFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get tripEntryFrom;

  /// No description provided for @tripEntryTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get tripEntryTo;

  /// No description provided for @tripEntryPickUpPlace.
  ///
  /// In en, this message translates to:
  /// **'Pick-up place'**
  String get tripEntryPickUpPlace;

  /// No description provided for @tripEntryReturnPlace.
  ///
  /// In en, this message translates to:
  /// **'Return place'**
  String get tripEntryReturnPlace;

  /// No description provided for @tripEntryStartTransport.
  ///
  /// In en, this message translates to:
  /// **'Departure'**
  String get tripEntryStartTransport;

  /// No description provided for @tripEntryEndTransport.
  ///
  /// In en, this message translates to:
  /// **'Arrival'**
  String get tripEntryEndTransport;

  /// No description provided for @tripEntryStartStay.
  ///
  /// In en, this message translates to:
  /// **'Check-in'**
  String get tripEntryStartStay;

  /// No description provided for @tripEntryEndStay.
  ///
  /// In en, this message translates to:
  /// **'Check-out'**
  String get tripEntryEndStay;

  /// No description provided for @tripEntryStartRental.
  ///
  /// In en, this message translates to:
  /// **'Pick-up'**
  String get tripEntryStartRental;

  /// No description provided for @tripEntryEndRental.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get tripEntryEndRental;

  /// No description provided for @tripEntryStartPlain.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get tripEntryStartPlain;

  /// No description provided for @tripEntryEndPlain.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get tripEntryEndPlain;

  /// No description provided for @tripEntryAddDate.
  ///
  /// In en, this message translates to:
  /// **'Add date'**
  String get tripEntryAddDate;

  /// No description provided for @tripEntryAddTime.
  ///
  /// In en, this message translates to:
  /// **'Add time'**
  String get tripEntryAddTime;

  /// No description provided for @tripEntryClearDate.
  ///
  /// In en, this message translates to:
  /// **'Remove date'**
  String get tripEntryClearDate;

  /// No description provided for @tripEntryClearTime.
  ///
  /// In en, this message translates to:
  /// **'Remove time'**
  String get tripEntryClearTime;

  /// No description provided for @tripEntryEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end is before the start.'**
  String get tripEntryEndBeforeStart;

  /// No description provided for @tripEntryCancelUntil.
  ///
  /// In en, this message translates to:
  /// **'Free cancellation until'**
  String get tripEntryCancelUntil;

  /// No description provided for @tripEntryAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get tripEntryAddress;

  /// No description provided for @tripEntryOpenAddress.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get tripEntryOpenAddress;

  /// No description provided for @tripEntryPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get tripEntryPhone;

  /// No description provided for @tripEntryCallPhone.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get tripEntryCallPhone;

  /// No description provided for @tripEntryBookingRef.
  ///
  /// In en, this message translates to:
  /// **'Booking reference'**
  String get tripEntryBookingRef;

  /// No description provided for @tripEntryNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get tripEntryNote;

  /// No description provided for @tripEntryState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get tripEntryState;

  /// No description provided for @tripEntryCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy as another option'**
  String get tripEntryCopy;

  /// No description provided for @tripEntryCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied. This is the copy.'**
  String get tripEntryCopied;

  /// No description provided for @tripEntryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete entry'**
  String get tripEntryDelete;

  /// No description provided for @tripEntryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get tripEntryDeleteTitle;

  /// No description provided for @tripEntryDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is removed from the trip and from kept combinations.'**
  String tripEntryDeleteBody(String title);

  /// No description provided for @tripEntryGone.
  ///
  /// In en, this message translates to:
  /// **'This trip no longer exists.'**
  String get tripEntryGone;

  /// No description provided for @tripEntryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trips are not available on this device.'**
  String get tripEntryUnavailable;

  /// No description provided for @tripCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get tripCompareTitle;

  /// No description provided for @tripCompareUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Comparing is not available on this device.'**
  String get tripCompareUnavailable;

  /// No description provided for @tripCompareGone.
  ///
  /// In en, this message translates to:
  /// **'This trip no longer exists.'**
  String get tripCompareGone;

  /// No description provided for @tripCompareSection.
  ///
  /// In en, this message translates to:
  /// **'{kind} · {count}'**
  String tripCompareSection(String kind, int count);

  /// No description provided for @tripCompareStripLabel.
  ///
  /// In en, this message translates to:
  /// **'{kind}, options side by side'**
  String tripCompareStripLabel(String kind);

  /// No description provided for @tripCompareCheapest.
  ///
  /// In en, this message translates to:
  /// **'Cheapest'**
  String get tripCompareCheapest;

  /// No description provided for @tripComparePerNight.
  ///
  /// In en, this message translates to:
  /// **'{price} per night'**
  String tripComparePerNight(String price);

  /// No description provided for @tripComparePerDay.
  ///
  /// In en, this message translates to:
  /// **'{price} per day'**
  String tripComparePerDay(String price);

  /// No description provided for @tripCompareNoPrice.
  ///
  /// In en, this message translates to:
  /// **'No price yet'**
  String get tripCompareNoPrice;

  /// No description provided for @tripCompareFromTo.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String tripCompareFromTo(String from, String to);

  /// No description provided for @tripCompareRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String tripCompareRange(String start, String end);

  /// No description provided for @tripCompareFreeCancel.
  ///
  /// In en, this message translates to:
  /// **'Free cancellation until {date}'**
  String tripCompareFreeCancel(String date);

  /// No description provided for @tripCompareCancelPassed.
  ///
  /// In en, this message translates to:
  /// **'Free cancellation has passed'**
  String get tripCompareCancelPassed;

  /// No description provided for @tripCompareTick.
  ///
  /// In en, this message translates to:
  /// **'Try “{title}” in the combination'**
  String tripCompareTick(String title);

  /// No description provided for @tripCompareEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get tripCompareEdit;

  /// No description provided for @tripCompareAdd.
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get tripCompareAdd;

  /// No description provided for @tripCompareAddTransport.
  ///
  /// In en, this message translates to:
  /// **'Add transport'**
  String get tripCompareAddTransport;

  /// No description provided for @tripCompareAddStay.
  ///
  /// In en, this message translates to:
  /// **'Add accommodation'**
  String get tripCompareAddStay;

  /// No description provided for @tripCompareAddRental.
  ///
  /// In en, this message translates to:
  /// **'Add rental car'**
  String get tripCompareAddRental;

  /// No description provided for @tripCompareEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No options yet'**
  String get tripCompareEmptyTitle;

  /// No description provided for @tripCompareEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Collect flights, accommodation and rental cars here, compare them and try out combinations.'**
  String get tripCompareEmptyMessage;

  /// No description provided for @tripCompareHint.
  ///
  /// In en, this message translates to:
  /// **'Tick one option of each kind, then keep the combination.'**
  String get tripCompareHint;

  /// No description provided for @tripComboSection.
  ///
  /// In en, this message translates to:
  /// **'Kept combinations'**
  String get tripComboSection;

  /// No description provided for @tripComboTotal.
  ///
  /// In en, this message translates to:
  /// **'Total {amount}'**
  String tripComboTotal(String amount);

  /// No description provided for @tripComboTotalAtLeast.
  ///
  /// In en, this message translates to:
  /// **'At least {amount}'**
  String tripComboTotalAtLeast(String amount);

  /// No description provided for @tripComboNights.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 night} other{{count} nights}}'**
  String tripComboNights(int count);

  /// No description provided for @tripComboDates.
  ///
  /// In en, this message translates to:
  /// **'{dates} · {nights}'**
  String tripComboDates(String dates, String nights);

  /// No description provided for @tripComboNoDates.
  ///
  /// In en, this message translates to:
  /// **'No dates yet'**
  String get tripComboNoDates;

  /// No description provided for @tripComboFits.
  ///
  /// In en, this message translates to:
  /// **'Fits together'**
  String get tripComboFits;

  /// No description provided for @tripComboWarningsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing does not fit} other{{count} things do not fit}}'**
  String tripComboWarningsCount(int count);

  /// No description provided for @tripComboShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get tripComboShowAll;

  /// No description provided for @tripComboShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get tripComboShowLess;

  /// No description provided for @tripComboKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep as combination'**
  String get tripComboKeep;

  /// No description provided for @tripComboWarnNights.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 night without accommodation: {dates}} other{{count} nights without accommodation: {dates}}}'**
  String tripComboWarnNights(int count, String dates);

  /// No description provided for @tripComboWarnRentalNoTransport.
  ///
  /// In en, this message translates to:
  /// **'{name}: rental car without any transport'**
  String tripComboWarnRentalNoTransport(String name);

  /// No description provided for @tripComboWarnRentalBefore.
  ///
  /// In en, this message translates to:
  /// **'{name} starts before the arrival'**
  String tripComboWarnRentalBefore(String name);

  /// No description provided for @tripComboWarnRentalAfter.
  ///
  /// In en, this message translates to:
  /// **'{name} ends after the departure'**
  String tripComboWarnRentalAfter(String name);

  /// No description provided for @tripComboWarnOverlap.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} overlap: {dates}'**
  String tripComboWarnOverlap(String first, String second, String dates);

  /// No description provided for @tripComboWarnPrice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 option has no price, the total is a minimum} other{{count} options have no price, the total is a minimum}}'**
  String tripComboWarnPrice(int count);

  /// No description provided for @tripComboKeepTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep this combination'**
  String get tripComboKeepTitle;

  /// No description provided for @tripComboName.
  ///
  /// In en, this message translates to:
  /// **'Name of the combination'**
  String get tripComboName;

  /// No description provided for @tripComboKept.
  ///
  /// In en, this message translates to:
  /// **'Combination kept.'**
  String get tripComboKept;

  /// No description provided for @tripComboRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get tripComboRename;

  /// No description provided for @tripComboLoad.
  ///
  /// In en, this message translates to:
  /// **'Load into the ticks'**
  String get tripComboLoad;

  /// No description provided for @tripComboLoaded.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is loaded. Change the ticks and keep it again.'**
  String tripComboLoaded(String name);

  /// No description provided for @tripComboDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete combination'**
  String get tripComboDelete;

  /// No description provided for @tripComboDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String tripComboDeleteTitle(String name);

  /// No description provided for @tripComboDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The options themselves stay.'**
  String get tripComboDeleteBody;

  /// No description provided for @tripComboTake.
  ///
  /// In en, this message translates to:
  /// **'Take this one'**
  String get tripComboTake;

  /// No description provided for @tripComboTakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Take “{name}”?'**
  String tripComboTakeTitle(String name);

  /// No description provided for @tripComboTakeBody.
  ///
  /// In en, this message translates to:
  /// **'These become the chosen ones. Other chosen transport, accommodation and rental cars go back to options. Booked ones stay as they are.'**
  String get tripComboTakeBody;

  /// No description provided for @tripComboSetDates.
  ///
  /// In en, this message translates to:
  /// **'Also set the trip\'s dates to {dates}'**
  String tripComboSetDates(String dates);

  /// No description provided for @tripComboTaken.
  ///
  /// In en, this message translates to:
  /// **'Chosen: {chosen}. Back to options: {released}.'**
  String tripComboTaken(int chosen, int released);

  /// No description provided for @tripComboTakenDates.
  ///
  /// In en, this message translates to:
  /// **'Chosen: {chosen}. Back to options: {released}. The trip\'s dates are set.'**
  String tripComboTakenDates(int chosen, int released);

  /// No description provided for @settingsGroupShoppingTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get settingsGroupShoppingTitle;

  /// No description provided for @settingsGroupShoppingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Learned words'**
  String get settingsGroupShoppingSubtitle;

  /// No description provided for @settingsSectionLearnedWords.
  ///
  /// In en, this message translates to:
  /// **'Learned words'**
  String get settingsSectionLearnedWords;

  /// No description provided for @tripWindowsTitle.
  ///
  /// In en, this message translates to:
  /// **'Time windows'**
  String get tripWindowsTitle;

  /// No description provided for @tripWindowsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trips are not available here.'**
  String get tripWindowsUnavailable;

  /// No description provided for @tripWindowsIntro.
  ///
  /// In en, this message translates to:
  /// **'When could we travel? These are the stretches when everyone who comes along is free.'**
  String get tripWindowsIntro;

  /// No description provided for @tripWindowsLengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Shortest stay'**
  String get tripWindowsLengthLabel;

  /// No description provided for @tripWindowsWhoLabel.
  ///
  /// In en, this message translates to:
  /// **'Who travels?'**
  String get tripWindowsWhoLabel;

  /// No description provided for @tripWindowsWhoHint.
  ///
  /// In en, this message translates to:
  /// **'Nobody selected means everyone.'**
  String get tripWindowsWhoHint;

  /// No description provided for @tripWindowDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String tripWindowDays(int count);

  /// No description provided for @tripWindowKindLongWeekend.
  ///
  /// In en, this message translates to:
  /// **'Long weekend'**
  String get tripWindowKindLongWeekend;

  /// No description provided for @tripWindowHolidaysFallback.
  ///
  /// In en, this message translates to:
  /// **'Holidays'**
  String get tripWindowHolidaysFallback;

  /// No description provided for @tripWindowLeave.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No leave days needed} =1{1 leave day for the adults} other{{count} leave days for the adults}}'**
  String tripWindowLeave(int count);

  /// No description provided for @tripWindowPartialBefore.
  ///
  /// In en, this message translates to:
  /// **'{name} is free from {date} already'**
  String tripWindowPartialBefore(String name, String date);

  /// No description provided for @tripWindowPartialAfter.
  ///
  /// In en, this message translates to:
  /// **'{name} is still free until {date}'**
  String tripWindowPartialAfter(String name, String date);

  /// No description provided for @tripWindowFree.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the way'**
  String get tripWindowFree;

  /// No description provided for @tripWindowConflicts.
  ///
  /// In en, this message translates to:
  /// **'In the way'**
  String get tripWindowConflicts;

  /// No description provided for @tripWindowTake.
  ///
  /// In en, this message translates to:
  /// **'Take these dates'**
  String get tripWindowTake;

  /// No description provided for @tripWindowTakeHelp.
  ///
  /// In en, this message translates to:
  /// **'Dates of the trip'**
  String get tripWindowTakeHelp;

  /// No description provided for @tripWindowTaken.
  ///
  /// In en, this message translates to:
  /// **'The dates are in the trip now.'**
  String get tripWindowTaken;

  /// No description provided for @tripWindowWhere.
  ///
  /// In en, this message translates to:
  /// **'Where is it nice then?'**
  String get tripWindowWhere;

  /// No description provided for @tripWindowNewTrip.
  ///
  /// In en, this message translates to:
  /// **'New trip in this window'**
  String get tripWindowNewTrip;

  /// No description provided for @tripWindowNewTripTitle.
  ///
  /// In en, this message translates to:
  /// **'New trip'**
  String get tripWindowNewTripTitle;

  /// No description provided for @tripWindowNewTripLabel.
  ///
  /// In en, this message translates to:
  /// **'Name of the trip'**
  String get tripWindowNewTripLabel;

  /// No description provided for @tripWindowEmpty.
  ///
  /// In en, this message translates to:
  /// **'No free stretch found yet. School holidays come from the region and school settings, and dates can always be entered by hand on a trip.'**
  String get tripWindowEmpty;

  /// No description provided for @tripWindowEmptyAction.
  ///
  /// In en, this message translates to:
  /// **'Region and school settings'**
  String get tripWindowEmptyAction;

  /// No description provided for @tripDiscoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to?'**
  String get tripDiscoverTitle;

  /// No description provided for @tripDiscoverUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trips are not available here.'**
  String get tripDiscoverUnavailable;

  /// No description provided for @tripDiscoverWhen.
  ///
  /// In en, this message translates to:
  /// **'Time away'**
  String get tripDiscoverWhen;

  /// No description provided for @tripDiscoverChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get tripDiscoverChange;

  /// No description provided for @tripDiscoverPickHelp.
  ///
  /// In en, this message translates to:
  /// **'When do you want to go?'**
  String get tripDiscoverPickHelp;

  /// No description provided for @tripDiscoverWishes.
  ///
  /// In en, this message translates to:
  /// **'Wishes'**
  String get tripDiscoverWishes;

  /// No description provided for @tripDiscoverWishesNone.
  ///
  /// In en, this message translates to:
  /// **'No wishes yet'**
  String get tripDiscoverWishesNone;

  /// No description provided for @tripDiscoverWishesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 wish} other{{count} wishes}}'**
  String tripDiscoverWishesCount(int count);

  /// No description provided for @tripDiscoverAny.
  ///
  /// In en, this message translates to:
  /// **'any'**
  String get tripDiscoverAny;

  /// No description provided for @tripDiscoverDegrees.
  ///
  /// In en, this message translates to:
  /// **'{degrees} °C'**
  String tripDiscoverDegrees(int degrees);

  /// No description provided for @tripDiscoverTempMinLabel.
  ///
  /// In en, this message translates to:
  /// **'Days at least'**
  String get tripDiscoverTempMinLabel;

  /// No description provided for @tripDiscoverTempMaxLabel.
  ///
  /// In en, this message translates to:
  /// **'Days at most'**
  String get tripDiscoverTempMaxLabel;

  /// No description provided for @tripDiscoverDry.
  ///
  /// In en, this message translates to:
  /// **'Little rain'**
  String get tripDiscoverDry;

  /// No description provided for @tripDiscoverSeaLabel.
  ///
  /// In en, this message translates to:
  /// **'Sea at least'**
  String get tripDiscoverSeaLabel;

  /// No description provided for @tripDiscoverTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Kind of place'**
  String get tripDiscoverTagsLabel;

  /// No description provided for @tripDiscoverTagSea.
  ///
  /// In en, this message translates to:
  /// **'Sea'**
  String get tripDiscoverTagSea;

  /// No description provided for @tripDiscoverTagIsland.
  ///
  /// In en, this message translates to:
  /// **'Island'**
  String get tripDiscoverTagIsland;

  /// No description provided for @tripDiscoverTagMountains.
  ///
  /// In en, this message translates to:
  /// **'Mountains'**
  String get tripDiscoverTagMountains;

  /// No description provided for @tripDiscoverTagLake.
  ///
  /// In en, this message translates to:
  /// **'Lake'**
  String get tripDiscoverTagLake;

  /// No description provided for @tripDiscoverTagCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get tripDiscoverTagCity;

  /// No description provided for @tripDiscoverTagCountryside.
  ///
  /// In en, this message translates to:
  /// **'Countryside'**
  String get tripDiscoverTagCountryside;

  /// No description provided for @tripDiscoverTagNorth.
  ///
  /// In en, this message translates to:
  /// **'The North'**
  String get tripDiscoverTagNorth;

  /// No description provided for @tripDiscoverTagLongHaul.
  ///
  /// In en, this message translates to:
  /// **'Far away'**
  String get tripDiscoverTagLongHaul;

  /// No description provided for @tripDiscoverEffortLabel.
  ///
  /// In en, this message translates to:
  /// **'Getting there, at most'**
  String get tripDiscoverEffortLabel;

  /// No description provided for @tripDiscoverEffortNear.
  ///
  /// In en, this message translates to:
  /// **'close by'**
  String get tripDiscoverEffortNear;

  /// No description provided for @tripDiscoverEffortCar.
  ///
  /// In en, this message translates to:
  /// **'a long drive'**
  String get tripDiscoverEffortCar;

  /// No description provided for @tripDiscoverEffortShort.
  ///
  /// In en, this message translates to:
  /// **'a short flight'**
  String get tripDiscoverEffortShort;

  /// No description provided for @tripDiscoverEffortMedium.
  ///
  /// In en, this message translates to:
  /// **'a medium flight'**
  String get tripDiscoverEffortMedium;

  /// No description provided for @tripDiscoverEffortLong.
  ///
  /// In en, this message translates to:
  /// **'far away'**
  String get tripDiscoverEffortLong;

  /// No description provided for @tripDiscoverNeedsClimate.
  ///
  /// In en, this message translates to:
  /// **'With a weather service, WuselWall shows how warm it is. A parent can switch one on.'**
  String get tripDiscoverNeedsClimate;

  /// No description provided for @tripDiscoverNeedsHome.
  ///
  /// In en, this message translates to:
  /// **'Distances need a home place. A parent can set one.'**
  String get tripDiscoverNeedsHome;

  /// No description provided for @tripDiscoverNeedsHomeInFamily.
  ///
  /// In en, this message translates to:
  /// **'Distances need a home place. A parent can set one under Settings → Family.'**
  String get tripDiscoverNeedsHomeInFamily;

  /// No description provided for @tripDiscoverOpenServices.
  ///
  /// In en, this message translates to:
  /// **'Weather and maps settings'**
  String get tripDiscoverOpenServices;

  /// No description provided for @tripDiscoverIdea.
  ///
  /// In en, this message translates to:
  /// **'Your idea'**
  String get tripDiscoverIdea;

  /// No description provided for @tripDiscoverKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep as idea'**
  String get tripDiscoverKeep;

  /// No description provided for @tripDiscoverKept.
  ///
  /// In en, this message translates to:
  /// **'Kept as an idea: {name}'**
  String tripDiscoverKept(String name);

  /// No description provided for @tripDiscoverOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get tripDiscoverOpen;

  /// No description provided for @tripDiscoverDistance.
  ///
  /// In en, this message translates to:
  /// **'about {km} km · {effort}'**
  String tripDiscoverDistance(String km, String effort);

  /// No description provided for @tripDiscoverTemps.
  ///
  /// In en, this message translates to:
  /// **'{max}° by day, {min}° at night'**
  String tripDiscoverTemps(int max, int min);

  /// No description provided for @tripDiscoverRain.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 rain day} other{{count} rain days}}'**
  String tripDiscoverRain(int count);

  /// No description provided for @tripDiscoverSun.
  ///
  /// In en, this message translates to:
  /// **'{hours} h of sun a day'**
  String tripDiscoverSun(int hours);

  /// No description provided for @tripDiscoverSea.
  ///
  /// In en, this message translates to:
  /// **'Sea {temp}°'**
  String tripDiscoverSea(int temp);

  /// No description provided for @tripDiscoverNoClimate.
  ///
  /// In en, this message translates to:
  /// **'No climate values yet'**
  String get tripDiscoverNoClimate;

  /// No description provided for @tripDiscoverMisses.
  ///
  /// In en, this message translates to:
  /// **'Misses a wish'**
  String get tripDiscoverMisses;

  /// No description provided for @tripDiscoverPending.
  ///
  /// In en, this message translates to:
  /// **'Climate values are being loaded: {count, plural, =1{1 place to go} other{{count} places to go}}'**
  String tripDiscoverPending(int count);

  /// No description provided for @tripDiscoverPendingLater.
  ///
  /// In en, this message translates to:
  /// **'More values will follow later; the provider only allows a few places a minute.'**
  String get tripDiscoverPendingLater;

  /// No description provided for @tripDiscoverEmpty.
  ///
  /// In en, this message translates to:
  /// **'No place fits these wishes. Loosen one or two.'**
  String get tripDiscoverEmpty;

  /// No description provided for @tripDiscoverNote.
  ///
  /// In en, this message translates to:
  /// **'These are typical values for the time of year, not a forecast. WuselWall names no hotel, price or connection, and distances are estimates.'**
  String get tripDiscoverNote;

  /// No description provided for @tripHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tripHomeTitle;

  /// No description provided for @tripHomeSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Home for trips'**
  String get tripHomeSettingsTitle;

  /// No description provided for @tripHomeSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Where distances are counted from'**
  String get tripHomeSettingsSubtitle;

  /// No description provided for @tripHomeNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get tripHomeNotSet;

  /// No description provided for @tripHomeExplain.
  ///
  /// In en, this message translates to:
  /// **'Stored rounded to about a kilometre. It is used for distances and, with a route service, sent to that service.'**
  String get tripHomeExplain;

  /// No description provided for @tripHomeSet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get tripHomeSet;

  /// No description provided for @tripHomeChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get tripHomeChange;

  /// No description provided for @tripHomeForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get tripHomeForget;

  /// No description provided for @tripHomeForgetAsk.
  ///
  /// In en, this message translates to:
  /// **'Forget the home place? Distances disappear until a new one is set.'**
  String get tripHomeForgetAsk;

  /// No description provided for @tripHomeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Home place'**
  String get tripHomeDialogTitle;

  /// No description provided for @tripHomeName.
  ///
  /// In en, this message translates to:
  /// **'Name of the place'**
  String get tripHomeName;

  /// No description provided for @tripHomeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get tripHomeSearch;

  /// No description provided for @tripHomeNoResults.
  ///
  /// In en, this message translates to:
  /// **'No place found.'**
  String get tripHomeNoResults;

  /// No description provided for @tripHomeCoordsHint.
  ///
  /// In en, this message translates to:
  /// **'Or type the coordinates yourself, with two decimals.'**
  String get tripHomeCoordsHint;

  /// No description provided for @tripHomeNoGeocode.
  ///
  /// In en, this message translates to:
  /// **'No place search is switched on, so type the coordinates yourself.'**
  String get tripHomeNoGeocode;

  /// No description provided for @tripHomeLat.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get tripHomeLat;

  /// No description provided for @tripHomeLon.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get tripHomeLon;

  /// No description provided for @tripHomeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Between -90 and 90 for latitude, -180 and 180 for longitude.'**
  String get tripHomeInvalid;

  /// No description provided for @serviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather and maps'**
  String get serviceTitle;

  /// No description provided for @serviceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Weather and maps are not available here.'**
  String get serviceUnavailable;

  /// No description provided for @serviceNoProviders.
  ///
  /// In en, this message translates to:
  /// **'This server offers no providers.'**
  String get serviceNoProviders;

  /// No description provided for @serviceIntro.
  ///
  /// In en, this message translates to:
  /// **'Everything here is off until you switch it on. Only your server asks a provider, never a phone or the wall. A provider gets the place you look at or search for and your server’s address, nothing about your family.'**
  String get serviceIntro;

  /// No description provided for @serviceReadOnly.
  ///
  /// In en, this message translates to:
  /// **'A parent can change this.'**
  String get serviceReadOnly;

  /// No description provided for @serviceProvidersHeading.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get serviceProvidersHeading;

  /// No description provided for @serviceCostFree.
  ///
  /// In en, this message translates to:
  /// **'Free, no key'**
  String get serviceCostFree;

  /// No description provided for @serviceCostFreeKey.
  ///
  /// In en, this message translates to:
  /// **'Free with your own key'**
  String get serviceCostFreeKey;

  /// No description provided for @serviceCostPaidKey.
  ///
  /// In en, this message translates to:
  /// **'Your own key, may cost'**
  String get serviceCostPaidKey;

  /// No description provided for @serviceCapClimate.
  ///
  /// In en, this message translates to:
  /// **'Typical climate'**
  String get serviceCapClimate;

  /// No description provided for @serviceCapForecast.
  ///
  /// In en, this message translates to:
  /// **'Forecast'**
  String get serviceCapForecast;

  /// No description provided for @serviceCapGeocode.
  ///
  /// In en, this message translates to:
  /// **'Place search'**
  String get serviceCapGeocode;

  /// No description provided for @serviceCapRoute.
  ///
  /// In en, this message translates to:
  /// **'Driving time'**
  String get serviceCapRoute;

  /// No description provided for @serviceCapMap.
  ///
  /// In en, this message translates to:
  /// **'Map picture'**
  String get serviceCapMap;

  /// No description provided for @serviceReceivesCoordinates.
  ///
  /// In en, this message translates to:
  /// **'the coordinates of a place'**
  String get serviceReceivesCoordinates;

  /// No description provided for @serviceReceivesSearchText.
  ///
  /// In en, this message translates to:
  /// **'the text you search'**
  String get serviceReceivesSearchText;

  /// No description provided for @serviceReceivesHome.
  ///
  /// In en, this message translates to:
  /// **'your home place, rounded'**
  String get serviceReceivesHome;

  /// No description provided for @serviceReceivesLine.
  ///
  /// In en, this message translates to:
  /// **'It receives: {what}'**
  String serviceReceivesLine(String what);

  /// No description provided for @serviceWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get serviceWebsite;

  /// No description provided for @serviceGetKey.
  ///
  /// In en, this message translates to:
  /// **'Get a key'**
  String get serviceGetKey;

  /// No description provided for @serviceSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switched on'**
  String get serviceSwitch;

  /// No description provided for @serviceNeedsKeyFirst.
  ///
  /// In en, this message translates to:
  /// **'Needs a key first'**
  String get serviceNeedsKeyFirst;

  /// No description provided for @serviceKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get serviceKeyLabel;

  /// No description provided for @serviceKeyHelp.
  ///
  /// In en, this message translates to:
  /// **'Typed once, stored on your server and never shown again.'**
  String get serviceKeyHelp;

  /// No description provided for @serviceKeySaveOn.
  ///
  /// In en, this message translates to:
  /// **'Save key and switch on'**
  String get serviceKeySaveOn;

  /// No description provided for @serviceKeySave.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get serviceKeySave;

  /// No description provided for @serviceKeyStored.
  ///
  /// In en, this message translates to:
  /// **'Key stored {hint}'**
  String serviceKeyStored(String hint);

  /// No description provided for @serviceKeyReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get serviceKeyReplace;

  /// No description provided for @serviceKeyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get serviceKeyRemove;

  /// No description provided for @serviceKeyRemoveAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove the key of {name}? The provider is switched off then.'**
  String serviceKeyRemoveAsk(String name);

  /// No description provided for @serviceTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get serviceTest;

  /// No description provided for @serviceTestOk.
  ///
  /// In en, this message translates to:
  /// **'Works'**
  String get serviceTestOk;

  /// No description provided for @serviceErrorKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'This provider needs a key.'**
  String get serviceErrorKeyMissing;

  /// No description provided for @serviceErrorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'The provider refused the key.'**
  String get serviceErrorUnauthorized;

  /// No description provided for @serviceErrorQuota.
  ///
  /// In en, this message translates to:
  /// **'The provider’s allowance is used up for now.'**
  String get serviceErrorQuota;

  /// No description provided for @serviceErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The provider did not answer in time.'**
  String get serviceErrorTimeout;

  /// No description provided for @serviceErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'The provider did not work this time.'**
  String get serviceErrorGeneric;

  /// No description provided for @serviceLastError.
  ///
  /// In en, this message translates to:
  /// **'Last call: {reason}'**
  String serviceLastError(String reason);

  /// No description provided for @serviceUsedFor.
  ///
  /// In en, this message translates to:
  /// **'Used for'**
  String get serviceUsedFor;

  /// No description provided for @serviceMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Ask earlier'**
  String get serviceMoveUp;

  /// No description provided for @serviceMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Ask later'**
  String get serviceMoveDown;

  /// No description provided for @serviceOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Where several providers offer the same thing, the first one in this order that answers wins.'**
  String get serviceOrderHint;

  /// No description provided for @serviceCallsToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 call today} other{{count} calls today}}'**
  String serviceCallsToday(int count);

  /// No description provided for @serviceClosing.
  ///
  /// In en, this message translates to:
  /// **'A provider’s terms are yours to accept; some free offers are for private use only. Switching a provider off stops every call to it at once.'**
  String get serviceClosing;

  /// No description provided for @learnedWordsHelp.
  ///
  /// In en, this message translates to:
  /// **'The family learned these words: from now on the item goes into this category. Forget takes a word away again.'**
  String get learnedWordsHelp;

  /// No description provided for @learnedWordsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing learned yet. When someone changes the category of an item, the family remembers the word here.'**
  String get learnedWordsEmpty;

  /// No description provided for @learnedWordsMeta.
  ///
  /// In en, this message translates to:
  /// **'{category} · {date}'**
  String learnedWordsMeta(String category, String date);

  /// No description provided for @learnedWordsMetaBy.
  ///
  /// In en, this message translates to:
  /// **'{category} · by {name}, {date}'**
  String learnedWordsMetaBy(String category, String name, String date);

  /// No description provided for @learnedWordsForget.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get learnedWordsForget;

  /// No description provided for @learnedWordsForgetWord.
  ///
  /// In en, this message translates to:
  /// **'Forget “{word}”'**
  String learnedWordsForgetWord(String word);

  /// No description provided for @serverCaption.
  ///
  /// In en, this message translates to:
  /// **'Server: {host}'**
  String serverCaption(String host);

  /// No description provided for @serverConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to this server?'**
  String get serverConfirmTitle;

  /// No description provided for @serverConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This is where your family\'s data lives and where you sign in. Only connect if you know this address, for example from your family. If in doubt, cancel and type the address yourself.'**
  String get serverConfirmBody;

  /// No description provided for @serverConfirmVia.
  ///
  /// In en, this message translates to:
  /// **'{address} points to this server.'**
  String serverConfirmVia(String address);

  /// No description provided for @serverMovedBody.
  ///
  /// In en, this message translates to:
  /// **'The server names a new address: {host}. The app stays on the old one until you reconnect.'**
  String serverMovedBody(String host);

  /// No description provided for @serverMovedConfirm.
  ///
  /// In en, this message translates to:
  /// **'Connect to {host}? This device signs out, then you sign in there again. Only if you know the server has moved.'**
  String serverMovedConfirm(String host);

  /// No description provided for @serverKeyChangedBody.
  ///
  /// In en, this message translates to:
  /// **'The server has new connection details for the app. Reconnect so the app uses them.'**
  String get serverKeyChangedBody;

  /// No description provided for @serverMovedAction.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get serverMovedAction;

  /// No description provided for @accountMfaRequired.
  ///
  /// In en, this message translates to:
  /// **'Confirm the code from your authenticator app first, then try again.'**
  String get accountMfaRequired;

  /// No description provided for @accountPasswordReauthBody.
  ///
  /// In en, this message translates to:
  /// **'Changing the password needs a fresh sign-in. We send a code to {email}.'**
  String accountPasswordReauthBody(String email);

  /// No description provided for @accountPasswordReauthPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Changing the password needs a fresh sign-in. Enter the current password of {email}.'**
  String accountPasswordReauthPasswordBody(String email);

  /// No description provided for @accountResetReauthBody.
  ///
  /// In en, this message translates to:
  /// **'Resetting someone\'s sign-in needs a fresh sign-in of your own. We send a code to {email}.'**
  String accountResetReauthBody(String email);

  /// No description provided for @accountResetReauthPasswordBody.
  ///
  /// In en, this message translates to:
  /// **'Resetting someone\'s sign-in needs a fresh sign-in of your own. Enter the password of {email}.'**
  String accountResetReauthPasswordBody(String email);

  /// No description provided for @accountMfaResetRecent.
  ///
  /// In en, this message translates to:
  /// **'You reset the two-factor sign-in of {name} less than a day ago. Another parent can create the code, or wait a day.'**
  String accountMfaResetRecent(String name);

  /// No description provided for @accountPasswordResetRecent.
  ///
  /// In en, this message translates to:
  /// **'You created a password code for {name} less than a day ago. Another parent can reset the two-factor sign-in, or wait a day.'**
  String accountPasswordResetRecent(String name);

  /// No description provided for @accountPasswordSavedOthersOut.
  ///
  /// In en, this message translates to:
  /// **'Password saved. Your other devices have been signed out.'**
  String get accountPasswordSavedOthersOut;

  /// No description provided for @trustFeedCreatedBy.
  ///
  /// In en, this message translates to:
  /// **'Created by {name}'**
  String trustFeedCreatedBy(String name);

  /// No description provided for @errInvitationRequired.
  ///
  /// In en, this message translates to:
  /// **'This server takes only invited people. Ask a parent in the family for an invitation.'**
  String get errInvitationRequired;

  /// No description provided for @errTripInvalid.
  ///
  /// In en, this message translates to:
  /// **'This trip is not valid. Check the name and the dates.'**
  String get errTripInvalid;

  /// No description provided for @errTripNotFound.
  ///
  /// In en, this message translates to:
  /// **'This trip no longer exists.'**
  String get errTripNotFound;

  /// No description provided for @errTripEntryInvalid.
  ///
  /// In en, this message translates to:
  /// **'This entry is not valid. Check the name, the dates and the price.'**
  String get errTripEntryInvalid;

  /// No description provided for @errTripEntryNotFound.
  ///
  /// In en, this message translates to:
  /// **'This entry no longer exists.'**
  String get errTripEntryNotFound;

  /// No description provided for @errTripComboInvalid.
  ///
  /// In en, this message translates to:
  /// **'This combination is not valid. Check its name and its entries.'**
  String get errTripComboInvalid;

  /// No description provided for @errTripComboNotFound.
  ///
  /// In en, this message translates to:
  /// **'This combination no longer exists.'**
  String get errTripComboNotFound;

  /// No description provided for @errTripCheckInvalid.
  ///
  /// In en, this message translates to:
  /// **'This list item is not valid.'**
  String get errTripCheckInvalid;

  /// No description provided for @errTripCheckNotFound.
  ///
  /// In en, this message translates to:
  /// **'This list item no longer exists.'**
  String get errTripCheckNotFound;

  /// No description provided for @errTripEvent.
  ///
  /// In en, this message translates to:
  /// **'The calendar entry of a trip is changed in the trip, not in the calendar.'**
  String get errTripEvent;

  /// No description provided for @errTripHomeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That home place is not valid.'**
  String get errTripHomeInvalid;

  /// No description provided for @errAdultsOnly.
  ///
  /// In en, this message translates to:
  /// **'Only adults can do that.'**
  String get errAdultsOnly;

  /// No description provided for @errServiceInvalid.
  ///
  /// In en, this message translates to:
  /// **'That service setting is not valid.'**
  String get errServiceInvalid;

  /// No description provided for @errServiceOff.
  ///
  /// In en, this message translates to:
  /// **'This needs a weather or map service. A parent can switch one on in the settings.'**
  String get errServiceOff;

  /// No description provided for @errServiceKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'This service needs a key. A parent can add it in the settings.'**
  String get errServiceKeyMissing;

  /// No description provided for @errServiceLimit.
  ///
  /// In en, this message translates to:
  /// **'This service has been asked too often for now. Try again later.'**
  String get errServiceLimit;

  /// No description provided for @errServiceFailed.
  ///
  /// In en, this message translates to:
  /// **'The service did not answer. Try again later.'**
  String get errServiceFailed;

  /// No description provided for @tripsTitle.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get tripsTitle;

  /// No description provided for @tripStageIdea.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get tripStageIdea;

  /// No description provided for @tripStagePlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get tripStagePlanned;

  /// No description provided for @tripStageFixed.
  ///
  /// In en, this message translates to:
  /// **'Decided'**
  String get tripStageFixed;

  /// No description provided for @tripKindTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get tripKindTransport;

  /// No description provided for @tripKindStay.
  ///
  /// In en, this message translates to:
  /// **'Accommodation'**
  String get tripKindStay;

  /// No description provided for @tripKindRental.
  ///
  /// In en, this message translates to:
  /// **'Rental car'**
  String get tripKindRental;

  /// No description provided for @tripKindActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get tripKindActivity;

  /// No description provided for @tripKindNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get tripKindNote;

  /// No description provided for @tripKindTransportPlural.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get tripKindTransportPlural;

  /// No description provided for @tripKindStayPlural.
  ///
  /// In en, this message translates to:
  /// **'Accommodation'**
  String get tripKindStayPlural;

  /// No description provided for @tripKindRentalPlural.
  ///
  /// In en, this message translates to:
  /// **'Rental cars'**
  String get tripKindRentalPlural;

  /// No description provided for @tripKindActivityPlural.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get tripKindActivityPlural;

  /// No description provided for @tripKindNotePlural.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get tripKindNotePlural;

  /// No description provided for @tripModeFlight.
  ///
  /// In en, this message translates to:
  /// **'Flight'**
  String get tripModeFlight;

  /// No description provided for @tripModeTrain.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get tripModeTrain;

  /// No description provided for @tripModeCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get tripModeCar;

  /// No description provided for @tripModeFerry.
  ///
  /// In en, this message translates to:
  /// **'Ferry'**
  String get tripModeFerry;

  /// No description provided for @tripModeBus.
  ///
  /// In en, this message translates to:
  /// **'Bus'**
  String get tripModeBus;

  /// No description provided for @tripModeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get tripModeOther;

  /// No description provided for @tripStateOption.
  ///
  /// In en, this message translates to:
  /// **'Option'**
  String get tripStateOption;

  /// No description provided for @tripStateChosen.
  ///
  /// In en, this message translates to:
  /// **'Chosen'**
  String get tripStateChosen;

  /// No description provided for @tripStateBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get tripStateBooked;

  /// No description provided for @accountNoticeMfaResetYou.
  ///
  /// In en, this message translates to:
  /// **'{name} reset your two-factor sign-in'**
  String accountNoticeMfaResetYou(String name);

  /// No description provided for @accountNoticeMfaReset.
  ///
  /// In en, this message translates to:
  /// **'{name} reset the two-factor sign-in of {target}'**
  String accountNoticeMfaReset(String name, String target);

  /// No description provided for @accountNoticePasswordResetYou.
  ///
  /// In en, this message translates to:
  /// **'{name} created a password code for you'**
  String accountNoticePasswordResetYou(String name);

  /// No description provided for @accountNoticePasswordReset.
  ///
  /// In en, this message translates to:
  /// **'{name} created a password code for {target}'**
  String accountNoticePasswordReset(String name, String target);

  /// No description provided for @totpSingleGuardianWarning.
  ///
  /// In en, this message translates to:
  /// **'You are the only parent with a signed-in account. If you lose access to your authenticator, another parent cannot reset your second factor. Invite a second parent and have them sign in first, or keep a separate backup of your authenticator. Otherwise you will need help from whoever runs your server. Turn on anyway?'**
  String get totpSingleGuardianWarning;

  /// No description provided for @packItemTile.
  ///
  /// In en, this message translates to:
  /// **'Something to bring'**
  String get packItemTile;

  /// No description provided for @packItemTileHelp.
  ///
  /// In en, this message translates to:
  /// **'For one child, on one day'**
  String get packItemTileHelp;

  /// No description provided for @packItemAdd.
  ///
  /// In en, this message translates to:
  /// **'Something to bring'**
  String get packItemAdd;

  /// No description provided for @packItemWho.
  ///
  /// In en, this message translates to:
  /// **'Who brings it'**
  String get packItemWho;

  /// No description provided for @packItemWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get packItemWhen;

  /// No description provided for @packItemToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get packItemToday;

  /// No description provided for @packItemTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get packItemTomorrow;

  /// No description provided for @packItemDayAfter.
  ///
  /// In en, this message translates to:
  /// **'Day after tomorrow'**
  String get packItemDayAfter;

  /// No description provided for @packItemOtherDay.
  ///
  /// In en, this message translates to:
  /// **'Another day …'**
  String get packItemOtherDay;

  /// No description provided for @packItemWhat.
  ///
  /// In en, this message translates to:
  /// **'What'**
  String get packItemWhat;

  /// No description provided for @packItemWhatHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. gym bag, signed form'**
  String get packItemWhatHint;

  /// No description provided for @packItemSave.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get packItemSave;

  /// No description provided for @packItemSaved.
  ///
  /// In en, this message translates to:
  /// **'Noted for {name}: {title}'**
  String packItemSaved(String name, String title);

  /// No description provided for @packItemRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {title}'**
  String packItemRemove(String title);

  /// No description provided for @packItemRemoved.
  ///
  /// In en, this message translates to:
  /// **'{title} removed'**
  String packItemRemoved(String title);

  /// No description provided for @errPackItemInvalid.
  ///
  /// In en, this message translates to:
  /// **'That can’t be noted: up to 80 characters, for a child of the family, at most 20 things a day.'**
  String get errPackItemInvalid;

  /// No description provided for @errPackItemNotFound.
  ///
  /// In en, this message translates to:
  /// **'This thing to bring is no longer on the list.'**
  String get errPackItemNotFound;

  /// No description provided for @errPackItemNotYours.
  ///
  /// In en, this message translates to:
  /// **'You can note things only for yourself.'**
  String get errPackItemNotYours;

  /// Search for anything the family keeps: title of the search page and tooltip of the search button on the home bar
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// Hint in the empty field of the search over everything
  ///
  /// In en, this message translates to:
  /// **'What are you looking for?'**
  String get searchHint;

  /// Search page before anything is typed: what the search finds
  ///
  /// In en, this message translates to:
  /// **'Finds events, chores and rewards, recipes, items on your shopping lists and settings.'**
  String get searchIntro;

  /// Search page before anything is typed, on a server that cannot search events yet
  ///
  /// In en, this message translates to:
  /// **'Finds chores and rewards, recipes, items on your shopping lists and settings.'**
  String get searchIntroLocal;

  /// Title of the search page opened from the calendar, and the calendar's menu entry and button that open it
  ///
  /// In en, this message translates to:
  /// **'Search events'**
  String get searchEventsTitle;

  /// Hint in the empty field of the event search: what of an event is searched
  ///
  /// In en, this message translates to:
  /// **'Title, place or note'**
  String get searchEventsHint;

  /// Event search before anything is typed: what it finds
  ///
  /// In en, this message translates to:
  /// **'Finds events by title, place and note: coming and past ones, and those from external calendars.'**
  String get searchEventsIntro;

  /// Tooltip of the button that empties a search or filter field
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// Shown when a search or a list filter has no result
  ///
  /// In en, this message translates to:
  /// **'Nothing found.'**
  String get searchNothingFound;

  /// Search results: heading of the events that are running or to come
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get searchSectionEvents;

  /// Search results: heading of the events that are over
  ///
  /// In en, this message translates to:
  /// **'Past events'**
  String get searchSectionPast;

  /// Search results: heading of the chores and rewards
  ///
  /// In en, this message translates to:
  /// **'Chores and rewards'**
  String get searchSectionTasks;

  /// Search results: says that a result is a chore
  ///
  /// In en, this message translates to:
  /// **'Chore'**
  String get searchKindChore;

  /// Search results: says that a result is a reward
  ///
  /// In en, this message translates to:
  /// **'Reward'**
  String get searchKindReward;

  /// Search results: spoken label of the icon of an event that repeats; the row shows its next date
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get searchEventRepeats;

  /// Search results: under the events when the server found more than it lists
  ///
  /// In en, this message translates to:
  /// **'There are more. Another word narrows it down.'**
  String get searchMore;

  /// Hint in the search field on top of the settings page
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settingsSearchHint;

  /// Hint in the filter field above a long list of chores
  ///
  /// In en, this message translates to:
  /// **'Filter chores'**
  String get tasksFilterChores;

  /// Hint in the filter field above a long list of rewards
  ///
  /// In en, this message translates to:
  /// **'Filter rewards'**
  String get tasksFilterRewards;

  /// Search results: button under a section that shows only its first rows, with the number of results
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1} other{Show all {count}}}'**
  String searchShowAll(int count);

  /// No description provided for @birthdayListTitle.
  ///
  /// In en, this message translates to:
  /// **'Birthday list'**
  String get birthdayListTitle;

  /// No description provided for @birthdayListSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Birthdays of grandparents, godparents and friends, with their age'**
  String get birthdayListSubtitle;

  /// No description provided for @birthdayListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No birthdays yet. This list holds the birthdays of people outside the family, such as Grandma or a best friend. With the year of birth, the calendar shows the age every year.'**
  String get birthdayListEmpty;

  /// No description provided for @birthdayListAdd.
  ///
  /// In en, this message translates to:
  /// **'Add birthday'**
  String get birthdayListAdd;

  /// No description provided for @birthdayEntryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit birthday'**
  String get birthdayEntryEditTitle;

  /// No description provided for @birthdayEntryName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get birthdayEntryName;

  /// No description provided for @birthdayEntryDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get birthdayEntryDay;

  /// No description provided for @birthdayEntryMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get birthdayEntryMonth;

  /// No description provided for @birthdayEntryYear.
  ///
  /// In en, this message translates to:
  /// **'Year of birth (if known)'**
  String get birthdayEntryYear;

  /// No description provided for @birthdayEntryYearHelp.
  ///
  /// In en, this message translates to:
  /// **'With the year of birth, the age is shown every year.'**
  String get birthdayEntryYearHelp;

  /// No description provided for @birthdayEntryYearInvalid.
  ///
  /// In en, this message translates to:
  /// **'A year between 1900 and today'**
  String get birthdayEntryYearInvalid;

  /// No description provided for @birthdayEntryDayInvalid.
  ///
  /// In en, this message translates to:
  /// **'That month has no such day.'**
  String get birthdayEntryDayInvalid;

  /// No description provided for @birthdayEntryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name.'**
  String get birthdayEntryNameRequired;

  /// No description provided for @birthdayEntryCountdown.
  ///
  /// In en, this message translates to:
  /// **'Countdown to look forward to'**
  String get birthdayEntryCountdown;

  /// No description provided for @birthdayEntryCountdownDefault.
  ///
  /// In en, this message translates to:
  /// **'As set for the family'**
  String get birthdayEntryCountdownDefault;

  /// No description provided for @birthdayEntryCountdownOn.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get birthdayEntryCountdownOn;

  /// No description provided for @birthdayEntryCountdownOff.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get birthdayEntryCountdownOff;

  /// No description provided for @birthdayEntrySaved.
  ///
  /// In en, this message translates to:
  /// **'{name} is on the birthday list'**
  String birthdayEntrySaved(String name);

  /// No description provided for @birthdayEntryRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed from the birthday list'**
  String birthdayEntryRemoved(String name);

  /// No description provided for @birthdayEntryTurns.
  ///
  /// In en, this message translates to:
  /// **'turns {age}'**
  String birthdayEntryTurns(int age);

  /// No description provided for @eventMakeBirthday.
  ///
  /// In en, this message translates to:
  /// **'Make it a birthday'**
  String get eventMakeBirthday;

  /// No description provided for @eventMakeBirthdayHelp.
  ///
  /// In en, this message translates to:
  /// **'Goes on the birthday list instead of the calendar, and then shows every year with the age.'**
  String get eventMakeBirthdayHelp;

  /// No description provided for @settingRitualsCountdownBirthdayListTitle.
  ///
  /// In en, this message translates to:
  /// **'Countdown for the birthday list'**
  String get settingRitualsCountdownBirthdayListTitle;

  /// No description provided for @settingRitualsCountdownBirthdayListHelp.
  ///
  /// In en, this message translates to:
  /// **'Also counts down to the birthdays of the birthday list. Each entry can be set differently.'**
  String get settingRitualsCountdownBirthdayListHelp;

  /// No description provided for @errBirthdayEntryInvalid.
  ///
  /// In en, this message translates to:
  /// **'That can’t be saved: a name of up to 80 characters, a day that exists, and a year of birth from 1900.'**
  String get errBirthdayEntryInvalid;

  /// No description provided for @settingsSectionFunctions.
  ///
  /// In en, this message translates to:
  /// **'Functions'**
  String get settingsSectionFunctions;

  /// No description provided for @moduleRitualsName.
  ///
  /// In en, this message translates to:
  /// **'Rituals'**
  String get moduleRitualsName;

  /// No description provided for @moduleServicesName.
  ///
  /// In en, this message translates to:
  /// **'Weather and maps'**
  String get moduleServicesName;

  /// No description provided for @moduleAssistantsName.
  ///
  /// In en, this message translates to:
  /// **'Siri and assistants'**
  String get moduleAssistantsName;

  /// No description provided for @moduleTasksHelp.
  ///
  /// In en, this message translates to:
  /// **'Chores, points and rewards.'**
  String get moduleTasksHelp;

  /// No description provided for @moduleShoppingHelp.
  ///
  /// In en, this message translates to:
  /// **'Shopping lists and the shopping mode.'**
  String get moduleShoppingHelp;

  /// No description provided for @moduleMealsHelp.
  ///
  /// In en, this message translates to:
  /// **'The meal plan with recipes and ideas.'**
  String get moduleMealsHelp;

  /// No description provided for @moduleSchoolHelp.
  ///
  /// In en, this message translates to:
  /// **'Timetable, schools and what to bring.'**
  String get moduleSchoolHelp;

  /// No description provided for @moduleTripsHelp.
  ///
  /// In en, this message translates to:
  /// **'Planning, comparing and packing for trips.'**
  String get moduleTripsHelp;

  /// No description provided for @moduleRitualsHelp.
  ///
  /// In en, this message translates to:
  /// **'Table question, weekly review, countdowns and meal wishes.'**
  String get moduleRitualsHelp;

  /// No description provided for @moduleServicesHelp.
  ///
  /// In en, this message translates to:
  /// **'Weather, place search, routes and map pictures from providers you switch on.'**
  String get moduleServicesHelp;

  /// No description provided for @moduleAssistantsHelp.
  ///
  /// In en, this message translates to:
  /// **'Siri through Apple Shortcuts and the keys for it.'**
  String get moduleAssistantsHelp;

  /// No description provided for @modulePocketMoneyName.
  ///
  /// In en, this message translates to:
  /// **'Pocket money'**
  String get modulePocketMoneyName;

  /// No description provided for @modulePocketMoneyHelp.
  ///
  /// In en, this message translates to:
  /// **'An account for each child, with a regular allowance, payouts and a savings goal.'**
  String get modulePocketMoneyHelp;

  /// The group title on a narrow bar beside the Advanced chip
  ///
  /// In en, this message translates to:
  /// **'Pocket money'**
  String get settingsGroupPocketMoneyShortTitle;

  /// Title of the child's own account and its tile
  ///
  /// In en, this message translates to:
  /// **'My pocket money'**
  String get pocketMoneyMine;

  /// Above the balance on the child's own account
  ///
  /// In en, this message translates to:
  /// **'You have'**
  String get pocketMoneyYouHave;

  /// No description provided for @pocketMoneyBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get pocketMoneyBalance;

  /// No description provided for @pocketMoneyIntro.
  ///
  /// In en, this message translates to:
  /// **'You hold the money; the app keeps each child’s account.'**
  String get pocketMoneyIntro;

  /// No description provided for @pocketMoneyNoChildren.
  ///
  /// In en, this message translates to:
  /// **'Pocket money is for the children of the family. Add a child to the family first.'**
  String get pocketMoneyNoChildren;

  /// No description provided for @pocketMoneyNoAccount.
  ///
  /// In en, this message translates to:
  /// **'This account is not here.'**
  String get pocketMoneyNoAccount;

  /// The next allowance on the overview: amount and day
  ///
  /// In en, this message translates to:
  /// **'{amount} on {date}'**
  String pocketMoneyNext(String amount, String date);

  /// No description provided for @pocketMoneyHas.
  ///
  /// In en, this message translates to:
  /// **'{name} has {amount}.'**
  String pocketMoneyHas(String name, String amount);

  /// No description provided for @pocketMoneyToAccount.
  ///
  /// In en, this message translates to:
  /// **'Open account'**
  String get pocketMoneyToAccount;

  /// No description provided for @pocketMoneyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get pocketMoneyAmount;

  /// No description provided for @pocketMoneyAmountMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount.'**
  String get pocketMoneyAmountMissing;

  /// Heading of the allowance rule on a child account
  ///
  /// In en, this message translates to:
  /// **'Regular amount'**
  String get pocketMoneyAllowance;

  /// No description provided for @pocketMoneyRuleNone.
  ///
  /// In en, this message translates to:
  /// **'No regular amount yet.'**
  String get pocketMoneyRuleNone;

  /// No description provided for @pocketMoneyRuleSet.
  ///
  /// In en, this message translates to:
  /// **'Set a regular amount'**
  String get pocketMoneyRuleSet;

  /// No description provided for @pocketMoneyRuleChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get pocketMoneyRuleChange;

  /// No description provided for @pocketMoneyRulePause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pocketMoneyRulePause;

  /// No description provided for @pocketMoneyRuleResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get pocketMoneyRuleResume;

  /// No description provided for @pocketMoneyRulePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pocketMoneyRulePaused;

  /// No description provided for @pocketMoneyRulePausedLine.
  ///
  /// In en, this message translates to:
  /// **'{rule} · paused'**
  String pocketMoneyRulePausedLine(String rule);

  /// No description provided for @pocketMoneyRuleNextLine.
  ///
  /// In en, this message translates to:
  /// **'{rule} · next on {date}'**
  String pocketMoneyRuleNextLine(String rule, String date);

  /// A weekly allowance; weekday is the full weekday name
  ///
  /// In en, this message translates to:
  /// **'{amount} every {weekday}'**
  String pocketMoneyRuleWeekly(String amount, String weekday);

  /// No description provided for @pocketMoneyRuleMonthly.
  ///
  /// In en, this message translates to:
  /// **'{amount} on day {day} of every month'**
  String pocketMoneyRuleMonthly(String amount, int day);

  /// No description provided for @pocketMoneyRuleMonthlyLast.
  ///
  /// In en, this message translates to:
  /// **'{amount} on the last day of every month'**
  String pocketMoneyRuleMonthlyLast(String amount);

  /// No description provided for @pocketMoneyRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Regular amount for {name}'**
  String pocketMoneyRuleTitle(String name);

  /// No description provided for @pocketMoneyRuleWeeklyLabel.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get pocketMoneyRuleWeeklyLabel;

  /// No description provided for @pocketMoneyRuleMonthlyLabel.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get pocketMoneyRuleMonthlyLabel;

  /// No description provided for @pocketMoneyRuleMonthDay.
  ///
  /// In en, this message translates to:
  /// **'Day of the month'**
  String get pocketMoneyRuleMonthDay;

  /// No description provided for @pocketMoneyRuleDayOfMonth.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String pocketMoneyRuleDayOfMonth(int day);

  /// No description provided for @pocketMoneyRuleLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day of the month'**
  String get pocketMoneyRuleLastDay;

  /// No description provided for @pocketMoneyRuleStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts on'**
  String get pocketMoneyRuleStarts;

  /// No description provided for @pocketMoneyRuleStartsHelp.
  ///
  /// In en, this message translates to:
  /// **'Not before today. What {name} has until then is the starting balance.'**
  String pocketMoneyRuleStartsHelp(String name);

  /// No description provided for @pocketMoneyRuleStartedHelp.
  ///
  /// In en, this message translates to:
  /// **'The start stays as it is unless you choose a new one.'**
  String get pocketMoneyRuleStartedHelp;

  /// No description provided for @pocketMoneyRuleSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get pocketMoneyRuleSaved;

  /// No description provided for @pocketMoneyRuleSavedNext.
  ///
  /// In en, this message translates to:
  /// **'Saved. Next on {date}.'**
  String pocketMoneyRuleSavedNext(String date);

  /// No description provided for @pocketMoneyRulePausedDone.
  ///
  /// In en, this message translates to:
  /// **'Paused for {name}. Paused days are not made up later.'**
  String pocketMoneyRulePausedDone(String name);

  /// No description provided for @pocketMoneyRuleResumedDone.
  ///
  /// In en, this message translates to:
  /// **'Running again for {name}.'**
  String pocketMoneyRuleResumedDone(String name);

  /// No description provided for @pocketMoneyBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get pocketMoneyBook;

  /// No description provided for @pocketMoneyBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Book for {name}'**
  String pocketMoneyBookTitle(String name);

  /// No description provided for @pocketMoneyBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked. New balance: {amount}.'**
  String pocketMoneyBooked(String amount);

  /// No description provided for @pocketMoneyReasonGift.
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get pocketMoneyReasonGift;

  /// No description provided for @pocketMoneyReasonPayout.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get pocketMoneyReasonPayout;

  /// No description provided for @pocketMoneyReasonPurchase.
  ///
  /// In en, this message translates to:
  /// **'Bought for the child'**
  String get pocketMoneyReasonPurchase;

  /// No description provided for @pocketMoneyReasonAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get pocketMoneyReasonAdjustment;

  /// No description provided for @pocketMoneyReasonOpening.
  ///
  /// In en, this message translates to:
  /// **'Starting balance'**
  String get pocketMoneyReasonOpening;

  /// No description provided for @pocketMoneyAdjustAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get pocketMoneyAdjustAdd;

  /// No description provided for @pocketMoneyAdjustSubtract.
  ///
  /// In en, this message translates to:
  /// **'Take away'**
  String get pocketMoneyAdjustSubtract;

  /// No description provided for @pocketMoneyOpeningHelp.
  ///
  /// In en, this message translates to:
  /// **'What {name} has today, booked once when the account starts.'**
  String pocketMoneyOpeningHelp(String name);

  /// No description provided for @pocketMoneyGiftFrom.
  ///
  /// In en, this message translates to:
  /// **'From whom?'**
  String get pocketMoneyGiftFrom;

  /// No description provided for @pocketMoneyGiftFromHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Grandma'**
  String get pocketMoneyGiftFromHint;

  /// No description provided for @pocketMoneyNoteWhat.
  ///
  /// In en, this message translates to:
  /// **'What for?'**
  String get pocketMoneyNoteWhat;

  /// No description provided for @pocketMoneyNoteWhatHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. sweets'**
  String get pocketMoneyNoteWhatHint;

  /// No description provided for @pocketMoneyNoteWhy.
  ///
  /// In en, this message translates to:
  /// **'Why the correction?'**
  String get pocketMoneyNoteWhy;

  /// No description provided for @pocketMoneyNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get pocketMoneyNoteOptional;

  /// No description provided for @pocketMoneyNoteRequired.
  ///
  /// In en, this message translates to:
  /// **'A correction needs a note.'**
  String get pocketMoneyNoteRequired;

  /// No description provided for @pocketMoneyBelowZero.
  ///
  /// In en, this message translates to:
  /// **'That is more than {name} has ({amount}).'**
  String pocketMoneyBelowZero(String name, String amount);

  /// No description provided for @pocketMoneyHistory.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get pocketMoneyHistory;

  /// No description provided for @pocketMoneyHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet.'**
  String get pocketMoneyHistoryEmpty;

  /// No description provided for @pocketMoneyHistoryMore.
  ///
  /// In en, this message translates to:
  /// **'Show older'**
  String get pocketMoneyHistoryMore;

  /// A booked allowance in the history
  ///
  /// In en, this message translates to:
  /// **'Pocket money'**
  String get pocketMoneyWordAllowance;

  /// No description provided for @pocketMoneyWordOpening.
  ///
  /// In en, this message translates to:
  /// **'Starting balance'**
  String get pocketMoneyWordOpening;

  /// No description provided for @pocketMoneyWordGift.
  ///
  /// In en, this message translates to:
  /// **'Gift'**
  String get pocketMoneyWordGift;

  /// A gift in the history; name is who gave it, as the parent wrote it
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String pocketMoneyWordGiftFrom(String name);

  /// No description provided for @pocketMoneyWordPayout.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get pocketMoneyWordPayout;

  /// No description provided for @pocketMoneyWordPayoutFor.
  ///
  /// In en, this message translates to:
  /// **'Paid out: {note}'**
  String pocketMoneyWordPayoutFor(String note);

  /// No description provided for @pocketMoneyWordPurchase.
  ///
  /// In en, this message translates to:
  /// **'Bought'**
  String get pocketMoneyWordPurchase;

  /// No description provided for @pocketMoneyWordPurchaseFor.
  ///
  /// In en, this message translates to:
  /// **'Bought: {note}'**
  String pocketMoneyWordPurchaseFor(String note);

  /// No description provided for @pocketMoneyWordAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get pocketMoneyWordAdjustment;

  /// No description provided for @pocketMoneyWordAdjustmentFor.
  ///
  /// In en, this message translates to:
  /// **'Correction: {note}'**
  String pocketMoneyWordAdjustmentFor(String note);

  /// No description provided for @pocketMoneyAskPayout.
  ///
  /// In en, this message translates to:
  /// **'Ask for a payout'**
  String get pocketMoneyAskPayout;

  /// No description provided for @pocketMoneyAskTitle.
  ///
  /// In en, this message translates to:
  /// **'How much would you like?'**
  String get pocketMoneyAskTitle;

  /// No description provided for @pocketMoneyAskTooMuch.
  ///
  /// In en, this message translates to:
  /// **'You have {amount}. Ask for that much or less.'**
  String pocketMoneyAskTooMuch(String amount);

  /// No description provided for @pocketMoneyAskConfirm.
  ///
  /// In en, this message translates to:
  /// **'Ask for {amount}?'**
  String pocketMoneyAskConfirm(String amount);

  /// No description provided for @pocketMoneyAskNote.
  ///
  /// In en, this message translates to:
  /// **'What is it for? (optional)'**
  String get pocketMoneyAskNote;

  /// No description provided for @pocketMoneyAskSend.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get pocketMoneyAskSend;

  /// No description provided for @pocketMoneyAskSent.
  ///
  /// In en, this message translates to:
  /// **'Asked. A parent decides.'**
  String get pocketMoneyAskSent;

  /// No description provided for @pocketMoneyAskWaiting.
  ///
  /// In en, this message translates to:
  /// **'You asked for {amount}. A parent decides.'**
  String pocketMoneyAskWaiting(String amount);

  /// No description provided for @pocketMoneyAskWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Take it back'**
  String get pocketMoneyAskWithdraw;

  /// No description provided for @pocketMoneyAskWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Taken back.'**
  String get pocketMoneyAskWithdrawn;

  /// No description provided for @pocketMoneyRequestLine.
  ///
  /// In en, this message translates to:
  /// **'{name} would like {amount}'**
  String pocketMoneyRequestLine(String name, String amount);

  /// No description provided for @pocketMoneyRequestNote.
  ///
  /// In en, this message translates to:
  /// **'For: {note}'**
  String pocketMoneyRequestNote(String note);

  /// No description provided for @pocketMoneyNoticeDecide.
  ///
  /// In en, this message translates to:
  /// **'Decide'**
  String get pocketMoneyNoticeDecide;

  /// No description provided for @pocketMoneyApprove.
  ///
  /// In en, this message translates to:
  /// **'Pay out'**
  String get pocketMoneyApprove;

  /// No description provided for @pocketMoneyApproved.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid out to {name}.'**
  String pocketMoneyApproved(String amount, String name);

  /// No description provided for @pocketMoneyDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get pocketMoneyDecline;

  /// No description provided for @pocketMoneyDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline the request'**
  String get pocketMoneyDeclineTitle;

  /// No description provided for @pocketMoneyDeclineLabel.
  ///
  /// In en, this message translates to:
  /// **'Why not? {name} reads it.'**
  String pocketMoneyDeclineLabel(String name);

  /// No description provided for @pocketMoneyDeclineHint.
  ///
  /// In en, this message translates to:
  /// **'A short sentence'**
  String get pocketMoneyDeclineHint;

  /// No description provided for @pocketMoneyDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined. {name} reads why.'**
  String pocketMoneyDeclined(String name);

  /// The child's notice; name is the parent who decided
  ///
  /// In en, this message translates to:
  /// **'{name} paid you {amount}.'**
  String pocketMoneyDecidedYes(String name, String amount);

  /// No description provided for @pocketMoneyDecidedNo.
  ///
  /// In en, this message translates to:
  /// **'{name} said no to {amount}: {reason}'**
  String pocketMoneyDecidedNo(String name, String amount, String reason);

  /// Notice on Today for parents; name is the child
  ///
  /// In en, this message translates to:
  /// **'{name} would like {amount} from their pocket money.'**
  String todayNoticeMoneyRequest(String name, String amount);

  /// No description provided for @todayNoticeMoneyRequestNote.
  ///
  /// In en, this message translates to:
  /// **'{name} would like {amount} from their pocket money, for: {note}'**
  String todayNoticeMoneyRequestNote(String name, String amount, String note);

  /// No description provided for @pocketMoneyGoal.
  ///
  /// In en, this message translates to:
  /// **'Savings goal'**
  String get pocketMoneyGoal;

  /// No description provided for @pocketMoneyGoalNone.
  ///
  /// In en, this message translates to:
  /// **'No savings goal yet.'**
  String get pocketMoneyGoalNone;

  /// No description provided for @pocketMoneyGoalSet.
  ///
  /// In en, this message translates to:
  /// **'Set a goal'**
  String get pocketMoneyGoalSet;

  /// No description provided for @pocketMoneyGoalChange.
  ///
  /// In en, this message translates to:
  /// **'Change goal'**
  String get pocketMoneyGoalChange;

  /// No description provided for @pocketMoneyGoalClose.
  ///
  /// In en, this message translates to:
  /// **'Close goal'**
  String get pocketMoneyGoalClose;

  /// No description provided for @pocketMoneyGoalCloseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Close the goal “{title}”? Nothing is booked.'**
  String pocketMoneyGoalCloseConfirm(String title);

  /// No description provided for @pocketMoneyGoalClosed.
  ///
  /// In en, this message translates to:
  /// **'Goal closed.'**
  String get pocketMoneyGoalClosed;

  /// No description provided for @pocketMoneyGoalSaved.
  ///
  /// In en, this message translates to:
  /// **'Goal saved.'**
  String get pocketMoneyGoalSaved;

  /// No description provided for @pocketMoneyGoalTitleOwn.
  ///
  /// In en, this message translates to:
  /// **'What are you saving for?'**
  String get pocketMoneyGoalTitleOwn;

  /// No description provided for @pocketMoneyGoalTitleFor.
  ///
  /// In en, this message translates to:
  /// **'What is {name} saving for?'**
  String pocketMoneyGoalTitleFor(String name);

  /// No description provided for @pocketMoneyGoalTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. a Lego set'**
  String get pocketMoneyGoalTitleHint;

  /// No description provided for @pocketMoneyGoalTitleMissing.
  ///
  /// In en, this message translates to:
  /// **'Say what the goal is.'**
  String get pocketMoneyGoalTitleMissing;

  /// No description provided for @pocketMoneyGoalPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get pocketMoneyGoalPrice;

  /// No description provided for @pocketMoneyGoalPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get pocketMoneyGoalPicture;

  /// Under the goal bar: what is still missing
  ///
  /// In en, this message translates to:
  /// **'{amount} to go'**
  String pocketMoneyGoalLeft(String amount);

  /// No description provided for @pocketMoneyGoalEnough.
  ///
  /// In en, this message translates to:
  /// **'Enough saved!'**
  String get pocketMoneyGoalEnough;

  /// No description provided for @pocketMoneyGoalOf.
  ///
  /// In en, this message translates to:
  /// **'{saved} of {price}'**
  String pocketMoneyGoalOf(String saved, String price);

  /// Spoken by screen readers for the goal bar
  ///
  /// In en, this message translates to:
  /// **'{percent} percent saved'**
  String pocketMoneyGoalPercent(int percent);

  /// No description provided for @pocketMoneyGoalCheer.
  ///
  /// In en, this message translates to:
  /// **'You did it! You have enough for: {title}'**
  String pocketMoneyGoalCheer(String title);

  /// No description provided for @pocketMoneyLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get pocketMoneyLater;

  /// No description provided for @pocketMoneyNotifyRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} would like {amount}'**
  String pocketMoneyNotifyRequestTitle(String name, String amount);

  /// No description provided for @pocketMoneyNotifyRequestBody.
  ///
  /// In en, this message translates to:
  /// **'Open WuselWall to decide.'**
  String get pocketMoneyNotifyRequestBody;

  /// No description provided for @pocketMoneyNotifyDecidedBody.
  ///
  /// In en, this message translates to:
  /// **'Open WuselWall to see your account.'**
  String get pocketMoneyNotifyDecidedBody;

  /// No description provided for @pocketMoneyNotifyAllowanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Pocket money day'**
  String get pocketMoneyNotifyAllowanceTitle;

  /// No description provided for @pocketMoneyNotifyAllowanceBody.
  ///
  /// In en, this message translates to:
  /// **'{amount} comes to your account today.'**
  String pocketMoneyNotifyAllowanceBody(String amount);

  /// No description provided for @settingsGroupPocketMoneySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Children’s accounts, currency, advances'**
  String get settingsGroupPocketMoneySubtitle;

  /// No description provided for @pocketMoneySettingsTile.
  ///
  /// In en, this message translates to:
  /// **'Children’s accounts'**
  String get pocketMoneySettingsTile;

  /// No description provided for @pocketMoneySettingsTileHelp.
  ///
  /// In en, this message translates to:
  /// **'Balance, regular amount, bookings and savings goal of each child'**
  String get pocketMoneySettingsTileHelp;

  /// No description provided for @settingPocketMoneyCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingPocketMoneyCurrencyTitle;

  /// No description provided for @settingPocketMoneyCurrencyHelp.
  ///
  /// In en, this message translates to:
  /// **'The currency of every account. The first booking fixes it; after that it cannot change.'**
  String get settingPocketMoneyCurrencyHelp;

  /// No description provided for @settingPocketMoneyAdvanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow advances'**
  String get settingPocketMoneyAdvanceTitle;

  /// No description provided for @settingPocketMoneyAdvanceHelp.
  ///
  /// In en, this message translates to:
  /// **'A payout or a purchase may take a balance below zero. Off: never more than the child has.'**
  String get settingPocketMoneyAdvanceHelp;

  /// No description provided for @settingPocketMoneyOnWallTitle.
  ///
  /// In en, this message translates to:
  /// **'Savings goals on the kitchen wall'**
  String get settingPocketMoneyOnWallTitle;

  /// No description provided for @settingPocketMoneyOnWallHelp.
  ///
  /// In en, this message translates to:
  /// **'Each child’s goal as a bar when the child taps its name on the wall, without any amount. Every visitor reads what a kitchen wall shows.'**
  String get settingPocketMoneyOnWallHelp;

  /// No description provided for @settingNotifyPocketMoneyRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'When a child asks for a payout'**
  String get settingNotifyPocketMoneyRequestTitle;

  /// No description provided for @settingNotifyPocketMoneyRequestHelp.
  ///
  /// In en, this message translates to:
  /// **'For parents: a card on Today and, while the app runs, a message on your phone.'**
  String get settingNotifyPocketMoneyRequestHelp;

  /// No description provided for @settingNotifyPocketMoneyBookedTitle.
  ///
  /// In en, this message translates to:
  /// **'When my pocket money comes'**
  String get settingNotifyPocketMoneyBookedTitle;

  /// No description provided for @settingNotifyPocketMoneyBookedHelp.
  ///
  /// In en, this message translates to:
  /// **'For children: a message on your phone on the morning your pocket money comes, and when a parent answers your request.'**
  String get settingNotifyPocketMoneyBookedHelp;

  /// No description provided for @moneyCurrencyChf.
  ///
  /// In en, this message translates to:
  /// **'Swiss franc (CHF)'**
  String get moneyCurrencyChf;

  /// No description provided for @moneyCurrencyEur.
  ///
  /// In en, this message translates to:
  /// **'Euro (EUR)'**
  String get moneyCurrencyEur;

  /// No description provided for @moneyCurrencyGbp.
  ///
  /// In en, this message translates to:
  /// **'Pound sterling (GBP)'**
  String get moneyCurrencyGbp;

  /// No description provided for @moneyCurrencyUsd.
  ///
  /// In en, this message translates to:
  /// **'US dollar (USD)'**
  String get moneyCurrencyUsd;

  /// An amount as a screen reader says it, whole units; the cents follow as a number
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 franc} other{{count} francs}}'**
  String moneySpokenChf(int count);

  /// No description provided for @moneySpokenEur.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 euro} other{{count} euros}}'**
  String moneySpokenEur(int count);

  /// No description provided for @moneySpokenGbp.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pound} other{{count} pounds}}'**
  String moneySpokenGbp(int count);

  /// No description provided for @moneySpokenUsd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dollar} other{{count} dollars}}'**
  String moneySpokenUsd(int count);

  /// No description provided for @moneySpokenMinus.
  ///
  /// In en, this message translates to:
  /// **'minus {amount}'**
  String moneySpokenMinus(String amount);

  /// No description provided for @amountPadDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get amountPadDone;

  /// No description provided for @amountPadBack.
  ///
  /// In en, this message translates to:
  /// **'Delete the last digit'**
  String get amountPadBack;

  /// No description provided for @amountPadDecimal.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get amountPadDecimal;

  /// No description provided for @amountPadEmpty.
  ///
  /// In en, this message translates to:
  /// **'No amount yet'**
  String get amountPadEmpty;

  /// No description provided for @amountPadMax.
  ///
  /// In en, this message translates to:
  /// **'At most {amount}'**
  String amountPadMax(String amount);

  /// No description provided for @errMoneyInvalid.
  ///
  /// In en, this message translates to:
  /// **'This amount or entry is not valid.'**
  String get errMoneyInvalid;

  /// No description provided for @errMoneyNotChild.
  ///
  /// In en, this message translates to:
  /// **'Pocket money is only for the children of the family.'**
  String get errMoneyNotChild;

  /// No description provided for @errMoneyBalanceInsufficient.
  ///
  /// In en, this message translates to:
  /// **'That is more than there is on the account.'**
  String get errMoneyBalanceInsufficient;

  /// No description provided for @errMoneyOpeningExists.
  ///
  /// In en, this message translates to:
  /// **'There is already a different starting balance.'**
  String get errMoneyOpeningExists;

  /// No description provided for @errMoneyKeyReused.
  ///
  /// In en, this message translates to:
  /// **'This booking was already made with other values. Look at the bookings.'**
  String get errMoneyKeyReused;

  /// No description provided for @errMoneyRequestOpen.
  ///
  /// In en, this message translates to:
  /// **'There is already an open request.'**
  String get errMoneyRequestOpen;

  /// No description provided for @errMoneyRequestNotFound.
  ///
  /// In en, this message translates to:
  /// **'This request is no longer there.'**
  String get errMoneyRequestNotFound;

  /// No description provided for @errMoneyRequestNotOpen.
  ///
  /// In en, this message translates to:
  /// **'This request has already been decided.'**
  String get errMoneyRequestNotOpen;

  /// No description provided for @errMoneyReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Say why in a short sentence.'**
  String get errMoneyReasonRequired;

  /// No description provided for @errMoneyGoalNotFound.
  ///
  /// In en, this message translates to:
  /// **'There is no open goal.'**
  String get errMoneyGoalNotFound;

  /// No description provided for @errMoneyCurrencyLocked.
  ///
  /// In en, this message translates to:
  /// **'The currency is fixed since the first booking and cannot change any more.'**
  String get errMoneyCurrencyLocked;

  /// No description provided for @errMoneyNotYours.
  ///
  /// In en, this message translates to:
  /// **'This is someone else’s account.'**
  String get errMoneyNotYours;

  /// No description provided for @errMoneyRuleNotFound.
  ///
  /// In en, this message translates to:
  /// **'There is no regular amount to pause.'**
  String get errMoneyRuleNotFound;

  /// No description provided for @moduleOffNote.
  ///
  /// In en, this message translates to:
  /// **'Off: gone from every screen. Nothing is deleted.'**
  String get moduleOffNote;

  /// No description provided for @errModuleOff.
  ///
  /// In en, this message translates to:
  /// **'This function is switched off for your family.'**
  String get errModuleOff;

  /// No description provided for @settingsGroupNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What this phone reminds you of'**
  String get settingsGroupNotificationsSubtitle;

  /// No description provided for @notifySectionMorning.
  ///
  /// In en, this message translates to:
  /// **'In the morning'**
  String get notifySectionMorning;

  /// No description provided for @notifyKindEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get notifyKindEvents;

  /// No description provided for @notifyKindBirthdays.
  ///
  /// In en, this message translates to:
  /// **'Birthdays'**
  String get notifyKindBirthdays;

  /// No description provided for @notifyKindSchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get notifyKindSchool;

  /// No description provided for @settingNotifyBirthdayTitle.
  ///
  /// In en, this message translates to:
  /// **'Birthday reminder'**
  String get settingNotifyBirthdayTitle;

  /// No description provided for @settingNotifyBirthdayHelp.
  ///
  /// In en, this message translates to:
  /// **'At this time your phone tells you whose birthday it is today: the others in the family and everyone on the birthday list.'**
  String get settingNotifyBirthdayHelp;

  /// No description provided for @reminderBirthdayTitle.
  ///
  /// In en, this message translates to:
  /// **'It’s {name}’s birthday today'**
  String reminderBirthdayTitle(String name);

  /// No description provided for @reminderBirthdayBody.
  ///
  /// In en, this message translates to:
  /// **'Time to say happy birthday.'**
  String get reminderBirthdayBody;

  /// No description provided for @notifyAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications on this phone'**
  String get notifyAccessTitle;

  /// No description provided for @notifyAccessHelp.
  ///
  /// In en, this message translates to:
  /// **'Whether this phone may show them, how to change that, and a test'**
  String get notifyAccessHelp;

  /// No description provided for @notifyStatusRefused.
  ///
  /// In en, this message translates to:
  /// **'Notifications from WuselWall are switched off on this phone.'**
  String get notifyStatusRefused;

  /// No description provided for @notifyStepsAndroid.
  ///
  /// In en, this message translates to:
  /// **'To turn them on: the phone’s Settings › Apps › WuselWall › Notifications.'**
  String get notifyStepsAndroid;

  /// No description provided for @notifyStepsIos.
  ///
  /// In en, this message translates to:
  /// **'To turn them on: the iPhone’s Settings › Notifications › WuselWall › Allow Notifications.'**
  String get notifyStepsIos;

  /// No description provided for @notifySystemSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'Open system settings'**
  String get notifySystemSettingsAction;

  /// No description provided for @notifySystemSettingsShort.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get notifySystemSettingsShort;

  /// No description provided for @notifyExactOff.
  ///
  /// In en, this message translates to:
  /// **'Android may hold a reminder back for up to an hour. For reminders on time, allow WuselWall “Alarms & reminders”.'**
  String get notifyExactOff;

  /// No description provided for @notifyExactAction.
  ///
  /// In en, this message translates to:
  /// **'Remind on time'**
  String get notifyExactAction;

  /// No description provided for @notifyTestAction.
  ///
  /// In en, this message translates to:
  /// **'Send a test'**
  String get notifyTestAction;

  /// No description provided for @notifyTestTitle.
  ///
  /// In en, this message translates to:
  /// **'This is how WuselWall gets in touch'**
  String get notifyTestTitle;

  /// No description provided for @notifyTestBody.
  ///
  /// In en, this message translates to:
  /// **'All good: this phone shows notifications.'**
  String get notifyTestBody;

  /// No description provided for @notifyTestSent.
  ///
  /// In en, this message translates to:
  /// **'The test is on its way. If you do not see it, check Do Not Disturb and the system settings.'**
  String get notifyTestSent;

  /// No description provided for @notifyTestFailed.
  ///
  /// In en, this message translates to:
  /// **'The test could not be shown.'**
  String get notifyTestFailed;

  /// No description provided for @notifyPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'May WuselWall remind you?'**
  String get notifyPromptTitle;

  /// No description provided for @notifyPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Of events, of birthdays and of what today holds. Your phone will ask next whether it may show that.'**
  String get notifyPromptBody;

  /// No description provided for @notifyPromptWhere.
  ///
  /// In en, this message translates to:
  /// **'The reminders are made on this phone; nothing goes to anyone else. You choose what you get under Settings › Notifications.'**
  String get notifyPromptWhere;

  /// No description provided for @notifyPromptLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notifyPromptLater;

  /// No description provided for @notifyOffHint.
  ///
  /// In en, this message translates to:
  /// **'This phone shows no notifications, so it will not show this reminder either.'**
  String get notifyOffHint;

  /// No description provided for @schoolSetupWizardTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up a timetable'**
  String get schoolSetupWizardTitle;

  /// No description provided for @schoolSetupWizardCardBody.
  ///
  /// In en, this message translates to:
  /// **'Add the school or kindergarten with its times and the first timetable in one go, by hand or from a photo.'**
  String get schoolSetupWizardCardBody;

  /// No description provided for @schoolSetupStep.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String schoolSetupStep(int current, int total);

  /// No description provided for @schoolSetupBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get schoolSetupBack;

  /// No description provided for @schoolSetupNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get schoolSetupNext;

  /// No description provided for @schoolSetupLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave the setup'**
  String get schoolSetupLeave;

  /// No description provided for @schoolSetupLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard the setup?'**
  String get schoolSetupLeaveTitle;

  /// No description provided for @schoolSetupLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is saved yet. What you entered here will be lost.'**
  String get schoolSetupLeaveBody;

  /// No description provided for @schoolSetupLeaveStay.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get schoolSetupLeaveStay;

  /// No description provided for @schoolSetupWhoTitle.
  ///
  /// In en, this message translates to:
  /// **'Who and where'**
  String get schoolSetupWhoTitle;

  /// No description provided for @schoolSetupWhichSchool.
  ///
  /// In en, this message translates to:
  /// **'School or kindergarten'**
  String get schoolSetupWhichSchool;

  /// No description provided for @schoolSetupOwnTimes.
  ///
  /// In en, this message translates to:
  /// **'Each school and each kindergarten has its own times.'**
  String get schoolSetupOwnTimes;

  /// No description provided for @schoolSetupOtherSchool.
  ///
  /// In en, this message translates to:
  /// **'Another school or kindergarten'**
  String get schoolSetupOtherSchool;

  /// No description provided for @schoolSetupNewSchoolName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get schoolSetupNewSchoolName;

  /// No description provided for @schoolSetupNewSchoolHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sunflower Kindergarten'**
  String get schoolSetupNewSchoolHint;

  /// No description provided for @schoolSetupNewSchoolNote.
  ///
  /// In en, this message translates to:
  /// **'It is created when you apply the timetable.'**
  String get schoolSetupNewSchoolNote;

  /// No description provided for @schoolSetupHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How do you enter the timetable?'**
  String get schoolSetupHowTitle;

  /// No description provided for @schoolSetupHowHand.
  ///
  /// In en, this message translates to:
  /// **'By hand'**
  String get schoolSetupHowHand;

  /// No description provided for @schoolSetupHowHandHelp.
  ///
  /// In en, this message translates to:
  /// **'You set the times now and fill in the lessons afterwards.'**
  String get schoolSetupHowHandHelp;

  /// No description provided for @schoolSetupHowPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo or PDF'**
  String get schoolSetupHowPhoto;

  /// No description provided for @schoolSetupHowPhotoHelp.
  ///
  /// In en, this message translates to:
  /// **'Your server reads the sheet. You check every time and subject before anything is saved.'**
  String get schoolSetupHowPhotoHelp;

  /// No description provided for @schoolSetupHowTextHelp.
  ///
  /// In en, this message translates to:
  /// **'A timetable as text in the WuselWall format, for example from an assistant.'**
  String get schoolSetupHowTextHelp;

  /// No description provided for @schoolSetupSlotsTitle.
  ///
  /// In en, this message translates to:
  /// **'The times of the day'**
  String get schoolSetupSlotsTitle;

  /// No description provided for @schoolSetupSlotsIntro.
  ///
  /// In en, this message translates to:
  /// **'Times are the parts of the school day: lessons, breaks and named times such as arrival, which are not lessons.'**
  String get schoolSetupSlotsIntro;

  /// No description provided for @schoolSetupSlotsFromSheet.
  ///
  /// In en, this message translates to:
  /// **'These times come from the sheet.'**
  String get schoolSetupSlotsFromSheet;

  /// No description provided for @schoolSetupSlotsFromSchool.
  ///
  /// In en, this message translates to:
  /// **'These are the times of {school}.'**
  String schoolSetupSlotsFromSchool(String school);

  /// No description provided for @schoolSetupSlotsFromTemplate.
  ///
  /// In en, this message translates to:
  /// **'These are usual times to start from.'**
  String get schoolSetupSlotsFromTemplate;

  /// No description provided for @schoolSetupSlotsShared.
  ///
  /// In en, this message translates to:
  /// **'Changes apply to every child at {school}.'**
  String schoolSetupSlotsShared(String school);

  /// No description provided for @schoolSetupSlotsFine.
  ///
  /// In en, this message translates to:
  /// **'Looks right'**
  String get schoolSetupSlotsFine;

  /// No description provided for @schoolSetupSlotsWalk.
  ///
  /// In en, this message translates to:
  /// **'Go through them one by one'**
  String get schoolSetupSlotsWalk;

  /// No description provided for @schoolSetupSlotPosition.
  ///
  /// In en, this message translates to:
  /// **'Time {current} of {total}'**
  String schoolSetupSlotPosition(int current, int total);

  /// No description provided for @schoolSetupKindLesson.
  ///
  /// In en, this message translates to:
  /// **'Lesson'**
  String get schoolSetupKindLesson;

  /// No description provided for @schoolSetupKindLessonHelp.
  ///
  /// In en, this message translates to:
  /// **'Counted, with a subject'**
  String get schoolSetupKindLessonHelp;

  /// No description provided for @schoolSetupKindBreakHelp.
  ///
  /// In en, this message translates to:
  /// **'Between lessons'**
  String get schoolSetupKindBreakHelp;

  /// No description provided for @schoolSetupKindNamed.
  ///
  /// In en, this message translates to:
  /// **'Named time'**
  String get schoolSetupKindNamed;

  /// No description provided for @schoolSetupKindNamedHelp.
  ///
  /// In en, this message translates to:
  /// **'Such as arrival: no lesson, no subject'**
  String get schoolSetupKindNamedHelp;

  /// No description provided for @schoolSetupKind.
  ///
  /// In en, this message translates to:
  /// **'What is this time?'**
  String get schoolSetupKind;

  /// No description provided for @schoolSlotArrival.
  ///
  /// In en, this message translates to:
  /// **'Arrival'**
  String get schoolSlotArrival;

  /// No description provided for @schoolSlotPickup.
  ///
  /// In en, this message translates to:
  /// **'Pick-up'**
  String get schoolSlotPickup;

  /// No description provided for @schoolSlotDropOff.
  ///
  /// In en, this message translates to:
  /// **'Drop-off window'**
  String get schoolSlotDropOff;

  /// No description provided for @schoolSlotLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch club'**
  String get schoolSlotLunch;

  /// No description provided for @schoolSetupSlotDays.
  ///
  /// In en, this message translates to:
  /// **'Applies on'**
  String get schoolSetupSlotDays;

  /// No description provided for @schoolSetupSlotRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this time'**
  String get schoolSetupSlotRemove;

  /// No description provided for @schoolSetupSlotAdd.
  ///
  /// In en, this message translates to:
  /// **'Add another time'**
  String get schoolSetupSlotAdd;

  /// No description provided for @schoolSetupSlotOverlap.
  ///
  /// In en, this message translates to:
  /// **'Overlaps with {slot}.'**
  String schoolSetupSlotOverlap(String slot);

  /// No description provided for @schoolSetupSlotNoName.
  ///
  /// In en, this message translates to:
  /// **'Give this time a name.'**
  String get schoolSetupSlotNoName;

  /// No description provided for @schoolSetupSlotUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Named time without a name'**
  String get schoolSetupSlotUnnamed;

  /// No description provided for @schoolSetupSlotOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'The whole day'**
  String get schoolSetupSlotOverviewTitle;

  /// No description provided for @schoolSetupSlotOverviewHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a time to change it.'**
  String get schoolSetupSlotOverviewHelp;

  /// No description provided for @schoolSetupFixSlots.
  ///
  /// In en, this message translates to:
  /// **'Put the marked times right first.'**
  String get schoolSetupFixSlots;

  /// No description provided for @schoolSetupImpactMoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 lesson of {name} moves with its time.} other{{count} lessons of {name} move with their time.}}'**
  String schoolSetupImpactMoved(int count, String name);

  /// No description provided for @schoolSetupImpactLost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 lesson of {name} loses its time.} other{{count} lessons of {name} lose their time.}}'**
  String schoolSetupImpactLost(int count, String name);

  /// No description provided for @schoolSetupSubjectPosition.
  ///
  /// In en, this message translates to:
  /// **'Subject {current} of {total}'**
  String schoolSetupSubjectPosition(int current, int total);

  /// No description provided for @schoolSetupSubjectsTitle.
  ///
  /// In en, this message translates to:
  /// **'New subjects'**
  String get schoolSetupSubjectsTitle;

  /// No description provided for @schoolSetupSubjectWord.
  ///
  /// In en, this message translates to:
  /// **'On the sheet: “{word}”'**
  String schoolSetupSubjectWord(String word);

  /// No description provided for @schoolSetupSubjectPlace.
  ///
  /// In en, this message translates to:
  /// **'{day} {period}'**
  String schoolSetupSubjectPlace(String day, int period);

  /// No description provided for @schoolSetupSubjectCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Once on the sheet} other{{count} times on the sheet}}'**
  String schoolSetupSubjectCount(int count);

  /// No description provided for @schoolSetupSubjectGenericHelp.
  ///
  /// In en, this message translates to:
  /// **'The sheet marks lessons with “{word}” without naming a subject. Give them a name.'**
  String schoolSetupSubjectGenericHelp(String word);

  /// No description provided for @schoolSetupGenericSubject.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get schoolSetupGenericSubject;

  /// No description provided for @schoolSetupSubjectCreate.
  ///
  /// In en, this message translates to:
  /// **'Create as a new subject'**
  String get schoolSetupSubjectCreate;

  /// No description provided for @schoolSetupSubjectSame.
  ///
  /// In en, this message translates to:
  /// **'Same as an existing subject'**
  String get schoolSetupSubjectSame;

  /// No description provided for @schoolSetupSubjectSameHelp.
  ///
  /// In en, this message translates to:
  /// **'WuselWall remembers the sheet’s word for it.'**
  String get schoolSetupSubjectSameHelp;

  /// No description provided for @schoolSetupSubjectSkip.
  ///
  /// In en, this message translates to:
  /// **'Leave out'**
  String get schoolSetupSubjectSkip;

  /// No description provided for @schoolSetupSubjectSkipHelp.
  ///
  /// In en, this message translates to:
  /// **'Its lessons are not taken.'**
  String get schoolSetupSubjectSkipHelp;

  /// No description provided for @schoolSetupSubjectsAll.
  ///
  /// In en, this message translates to:
  /// **'Take all as they are'**
  String get schoolSetupSubjectsAll;

  /// No description provided for @schoolSetupOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Check and apply'**
  String get schoolSetupOverviewTitle;

  /// No description provided for @schoolSetupChild.
  ///
  /// In en, this message translates to:
  /// **'Child: {name}'**
  String schoolSetupChild(String name);

  /// No description provided for @schoolSetupSchoolNew.
  ///
  /// In en, this message translates to:
  /// **'School: {name} (will be created)'**
  String schoolSetupSchoolNew(String name);

  /// No description provided for @schoolSetupEdit.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get schoolSetupEdit;

  /// No description provided for @schoolSetupEditSection.
  ///
  /// In en, this message translates to:
  /// **'Change: {section}'**
  String schoolSetupEditSection(String section);

  /// No description provided for @schoolSetupSubjectMapped.
  ///
  /// In en, this message translates to:
  /// **'“{word}” is {subject}'**
  String schoolSetupSubjectMapped(String word, String subject);

  /// No description provided for @schoolSetupSubjectsLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Left out: {names}'**
  String schoolSetupSubjectsLeftOut(String names);

  /// No description provided for @schoolSetupNothingToApply.
  ///
  /// In en, this message translates to:
  /// **'Every subject is left out, so there is nothing to apply.'**
  String get schoolSetupNothingToApply;

  /// No description provided for @schoolSetupByHandNext.
  ///
  /// In en, this message translates to:
  /// **'After applying, you fill in the lessons in the timetable.'**
  String get schoolSetupByHandNext;

  /// No description provided for @schoolSetupWriting.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get schoolSetupWriting;

  /// No description provided for @schoolSetupFailedSchool.
  ///
  /// In en, this message translates to:
  /// **'The school could not be created.'**
  String get schoolSetupFailedSchool;

  /// No description provided for @schoolSetupFailedTerm.
  ///
  /// In en, this message translates to:
  /// **'The school year could not be created.'**
  String get schoolSetupFailedTerm;

  /// No description provided for @schoolSetupFailedSlots.
  ///
  /// In en, this message translates to:
  /// **'The times could not be saved.'**
  String get schoolSetupFailedSlots;

  /// No description provided for @schoolSetupFailedOthers.
  ///
  /// In en, this message translates to:
  /// **'The other timetables at this school could not be updated.'**
  String get schoolSetupFailedOthers;

  /// No description provided for @schoolSetupFailedSubjects.
  ///
  /// In en, this message translates to:
  /// **'The subjects could not be saved.'**
  String get schoolSetupFailedSubjects;

  /// No description provided for @schoolSetupFailedTimetable.
  ///
  /// In en, this message translates to:
  /// **'The timetable could not be created.'**
  String get schoolSetupFailedTimetable;

  /// No description provided for @schoolSetupFailedLessons.
  ///
  /// In en, this message translates to:
  /// **'The lessons could not be saved.'**
  String get schoolSetupFailedLessons;

  /// No description provided for @schoolSetupFailedKept.
  ///
  /// In en, this message translates to:
  /// **'What was saved stays. Try again to finish.'**
  String get schoolSetupFailedKept;

  /// No description provided for @schoolSetupStepOpen.
  ///
  /// In en, this message translates to:
  /// **'Step {current}'**
  String schoolSetupStepOpen(int current);

  /// No description provided for @schoolSetupSheetChild.
  ///
  /// In en, this message translates to:
  /// **'The sheet names {sheet}, but you are setting up the timetable for {chosen}.'**
  String schoolSetupSheetChild(String sheet, String chosen);

  /// No description provided for @schoolSetupSheetSchool.
  ///
  /// In en, this message translates to:
  /// **'The sheet names the school {sheet}, but you are setting up the timetable for {chosen}.'**
  String schoolSetupSheetSchool(String sheet, String chosen);

  /// No description provided for @schoolSetupBreakName.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get schoolSetupBreakName;

  /// No description provided for @schoolSetupSubjectPick.
  ///
  /// In en, this message translates to:
  /// **'Choose a subject for “{word}” or decide otherwise.'**
  String schoolSetupSubjectPick(String word);

  /// No description provided for @schoolSetupSubjectsKnown.
  ///
  /// In en, this message translates to:
  /// **'Already known: {names}'**
  String schoolSetupSubjectsKnown(String names);

  /// No description provided for @modulePhotosName.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get modulePhotosName;

  /// No description provided for @modulePhotosHelp.
  ///
  /// In en, this message translates to:
  /// **'Your own pictures from your photo library: as a slideshow on the wall, as memories and after a trip.'**
  String get modulePhotosHelp;

  /// No description provided for @settingsGroupPhotosSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Photo library, slideshow, memories'**
  String get settingsGroupPhotosSubtitle;

  /// No description provided for @photosSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo library'**
  String get photosSourceTitle;

  /// No description provided for @photosEveryoneSees.
  ///
  /// In en, this message translates to:
  /// **'Everyone in the family sees these photos, on the wall too.'**
  String get photosEveryoneSees;

  /// No description provided for @photosAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get photosAddress;

  /// No description provided for @photosApiKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get photosApiKey;

  /// No description provided for @photosConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get photosConnect;

  /// No description provided for @photosTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get photosTest;

  /// No description provided for @photosDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get photosDisconnect;

  /// No description provided for @photosDisconnectAsk.
  ///
  /// In en, this message translates to:
  /// **'Disconnect {name}?'**
  String photosDisconnectAsk(String name);

  /// No description provided for @photosConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get photosConnected;

  /// No description provided for @photosNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get photosNotConnected;

  /// No description provided for @photosKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Key …{hint}'**
  String photosKeyHint(String hint);

  /// No description provided for @photosTestOk.
  ///
  /// In en, this message translates to:
  /// **'Works'**
  String get photosTestOk;

  /// No description provided for @photosErrAddress.
  ///
  /// In en, this message translates to:
  /// **'Address refused'**
  String get photosErrAddress;

  /// No description provided for @photosErrKey.
  ///
  /// In en, this message translates to:
  /// **'Key refused'**
  String get photosErrKey;

  /// No description provided for @photosErrUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Not reachable'**
  String get photosErrUnreachable;

  /// No description provided for @photosErrUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Unexpected answer'**
  String get photosErrUnexpected;

  /// No description provided for @photosAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get photosAlbum;

  /// No description provided for @photosAllPhotos.
  ///
  /// In en, this message translates to:
  /// **'All photos'**
  String get photosAllPhotos;

  /// No description provided for @photosMemories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get photosMemories;

  /// No description provided for @photosYearsAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year ago} other{{count} years ago}}'**
  String photosYearsAgo(int count);

  /// No description provided for @photosNone.
  ///
  /// In en, this message translates to:
  /// **'No photos'**
  String get photosNone;

  /// No description provided for @photosPictureLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo from {date}'**
  String photosPictureLabel(String date);

  /// No description provided for @photosPictureUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photo not available'**
  String get photosPictureUnavailable;

  /// No description provided for @photosSlideshowEnd.
  ///
  /// In en, this message translates to:
  /// **'End the slideshow'**
  String get photosSlideshowEnd;

  /// No description provided for @settingPhotosScreensaverTitle.
  ///
  /// In en, this message translates to:
  /// **'Slideshow on the wall'**
  String get settingPhotosScreensaverTitle;

  /// No description provided for @settingPhotosScreensaverMinutesTitle.
  ///
  /// In en, this message translates to:
  /// **'Starts after'**
  String get settingPhotosScreensaverMinutesTitle;

  /// No description provided for @settingPhotosTripWeeksTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos after a trip'**
  String get settingPhotosTripWeeksTitle;

  /// No description provided for @settingUnitWeeksOrOff.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Off} =1{1 week} other{{count} weeks}}'**
  String settingUnitWeeksOrOff(int count);

  /// No description provided for @errPhotoInvalid.
  ///
  /// In en, this message translates to:
  /// **'This address or album is not valid. The address starts with https://.'**
  String get errPhotoInvalid;

  /// No description provided for @errPhotosOff.
  ///
  /// In en, this message translates to:
  /// **'No photo library is connected.'**
  String get errPhotosOff;

  /// No description provided for @errPhotosKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'The API key of the photo library is missing.'**
  String get errPhotosKeyMissing;

  /// No description provided for @errPhotosLimit.
  ///
  /// In en, this message translates to:
  /// **'Too many requests to the photo library today. Tomorrow it works again.'**
  String get errPhotosLimit;

  /// No description provided for @errPhotosFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo library did not answer. Try again later.'**
  String get errPhotosFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'de':
      {
        switch (locale.countryCode) {
          case 'AT':
            return AppLocalizationsDeAt();
          case 'CH':
            return AppLocalizationsDeCh();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
