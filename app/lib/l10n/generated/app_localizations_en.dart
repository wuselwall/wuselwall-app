// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'WuselWall';

  @override
  String get unexpectedError => 'An unexpected error occurred';

  @override
  String get retry => 'Try again';

  @override
  String get errorNetwork =>
      'No connection to the server. Check your network and try again.';

  @override
  String get errorAuth => 'You are not signed in, or your session has expired.';

  @override
  String get errorPermission => 'You are not allowed to do that.';

  @override
  String get errorNotFound => 'That could not be found.';

  @override
  String get errorConflict =>
      'That clashes with something that already exists.';

  @override
  String get errorValidation => 'That input is not valid.';

  @override
  String get errorUnknown => 'Something went wrong.';

  @override
  String configMissing(String missing) {
    return 'This build is missing its configuration: $missing';
  }

  @override
  String get registerAdult => 'Adult';

  @override
  String get registerKid => 'Child';

  @override
  String get registerKiosk => 'Wall display';

  @override
  String get systemTitle => 'System';

  @override
  String get systemBuild => 'Build';

  @override
  String get systemEnvironment => 'Environment';

  @override
  String get systemBackendUrl => 'Backend URL';

  @override
  String get systemConnectivity => 'Connectivity';

  @override
  String get systemNetwork => 'Network';

  @override
  String get systemOnline => 'Online';

  @override
  String get systemOffline => 'Offline';

  @override
  String get systemUnknown => 'Unknown';

  @override
  String get systemBackend => 'Backend';

  @override
  String get systemStatus => 'Status';

  @override
  String get systemStatusOk => 'OK';

  @override
  String get systemDbVersion => 'Database version';

  @override
  String get systemServerTime => 'Server time';

  @override
  String get setupHeadline => 'Welcome to WuselWall';

  @override
  String get setupOfflineWelcome =>
      'You’re offline. Connect to the internet to sign in, accept an invitation, or connect a shared device. These options will be available when you reconnect.';

  @override
  String get doorTagline => 'The family plan for the kitchen wall';

  @override
  String get setupHouseholdAction => 'Start a new family';

  @override
  String get wizardTitle => 'New household';

  @override
  String get wizardCreate => 'Create household';

  @override
  String get fieldSetupToken => 'Setup token';

  @override
  String get fieldHouseholdName => 'Household name';

  @override
  String get fieldYourName => 'Your name';

  @override
  String get fieldEmail => 'Email';

  @override
  String get fieldPassword => 'Password (at least 10 characters)';

  @override
  String get fieldPasswordSimple => 'Password';

  @override
  String get fieldPin => '6-digit PIN';

  @override
  String get fieldRequired => 'Required';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInAction => 'Sign in';

  @override
  String get enrolTitle => 'Connect this device';

  @override
  String get enrolBody =>
      'Enter the code shown on a device that is already connected.';

  @override
  String get enrolCodeLabel => 'Enrolment code';

  @override
  String get enrolAction => 'Connect';

  @override
  String get errSetupTokenInvalid => 'The setup key is not valid.';

  @override
  String get errSetupClosed => 'This system is already connected.';

  @override
  String get errPasswordTooShort =>
      'The password needs at least 10 characters.';

  @override
  String get errPinFormat => 'The PIN must be exactly 6 digits.';

  @override
  String get errCodeInvalid => 'That code is wrong or has expired.';

  @override
  String get errGuardianRequired => 'Only a parent can do that.';

  @override
  String get errDeviceRevoked => 'This device has been blocked.';

  @override
  String get errActorRequired => 'Tap your name first.';

  @override
  String get errNameRequired => 'Please enter a name.';

  @override
  String get errInvalidLogin => 'Email or password is wrong.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String get delete => 'Delete';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get timeWheelTitle => 'Time';

  @override
  String get timeWheelHour => 'Hour';

  @override
  String get timeWheelMinute => 'Minute';

  @override
  String get timeWheelPeriod => 'AM or PM';

  @override
  String get timeWheelExact => 'Every minute';

  @override
  String get timeWheelDone => 'Done';

  @override
  String get shoppingTitle => 'Shopping list';

  @override
  String get shoppingAddHint => 'Add item';

  @override
  String get shoppingQuantityHint => 'Quantity';

  @override
  String get shoppingEmpty => 'Nothing to buy';

  @override
  String get shoppingFinish => 'Finish shopping';

  @override
  String get shoppingFinishConfirm =>
      'Finish this trip? Ticked items are removed, the rest stays on the list.';

  @override
  String shoppingFinished(int bought, int left) {
    return '$bought bought, $left carried over';
  }

  @override
  String get actingWho => 'Who are you?';

  @override
  String actingDone(String name) {
    return '$name is done';
  }

  @override
  String get pinTitle => 'Parent PIN';

  @override
  String pinPrompt(String name) {
    return 'Enter the PIN for $name';
  }

  @override
  String get settingsPinTitle => 'Settings PIN';

  @override
  String get settingsPinMissing =>
      'Set a six-digit PIN in Account & security on your own phone first.';

  @override
  String get settingsPinLocked =>
      'PIN locked. Sign in on your own phone to reset it.';

  @override
  String get settingsPinServerUpdate =>
      'Update your family server to use your Settings PIN here.';

  @override
  String pinWrong(int left) {
    return 'Wrong PIN. $left attempts left.';
  }

  @override
  String get pinBackoff => 'Too many attempts. Please wait a moment.';

  @override
  String get pinLocked => 'PIN locked. A parent must sign in to unlock it.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsMembers => 'Members';

  @override
  String get settingsDevices => 'Devices';

  @override
  String get addMember => 'Add member';

  @override
  String get addMemberSubtitle =>
      'A child, or someone without an account of their own';

  @override
  String get memberName => 'Name';

  @override
  String get roleGuardian => 'Parent';

  @override
  String get roleMember => 'Other adult';

  @override
  String get addDevice => 'Add device';

  @override
  String get deviceLabel => 'Device name';

  @override
  String get createCode => 'Create code';

  @override
  String get enrolmentCodeTitle => 'Enrolment code';

  @override
  String get enrolmentCodeHint =>
      'Enter this code on the new device within 10 minutes. It works once.';

  @override
  String get thisDevice => 'this device';

  @override
  String get deviceRevoked => 'blocked';

  @override
  String get revoke => 'Block';

  @override
  String revokeConfirm(String device) {
    return 'Block \"$device\"? It loses access immediately.';
  }

  @override
  String get signOutDevice => 'Sign out this device';

  @override
  String get classPersonal => 'Personal';

  @override
  String get classShared => 'Shared';

  @override
  String get classSharedHint => 'Several people use it: tap a name to switch.';

  @override
  String get classKiosk => 'Wall display';

  @override
  String get systemDevice => 'This device';

  @override
  String get systemRegister => 'Register';

  @override
  String get systemEnrolled => 'Enrolled';

  @override
  String get errRateLimited =>
      'Too many attempts. Please wait a few minutes and try again.';

  @override
  String get errMfaRequired =>
      'Enter the code from your authenticator app first.';

  @override
  String get scanQr => 'Scan QR code';

  @override
  String get scanTitle => 'Scan the setup code';

  @override
  String get enrolmentQrLabel => 'QR code for the enrolment code';

  @override
  String get mfaTitle => 'Second factor';

  @override
  String get mfaBody => 'Enter the 6-digit code from your authenticator app.';

  @override
  String get mfaCodeLabel => '6-digit code';

  @override
  String get mfaVerify => 'Confirm';

  @override
  String get registerTitle => 'Name this device';

  @override
  String registerBody(String name) {
    return '$name, this phone is new to the household. Give it a name so you can recognise (and block) it later.';
  }

  @override
  String registerDefaultLabel(String name) {
    return '$name\'s phone';
  }

  @override
  String get registerAction => 'Use this device';

  @override
  String get signInPasskey => 'Sign in with passkey';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get totpTitle => 'Two-factor sign-in';

  @override
  String get totpOn => 'On: a code is needed at every sign-in.';

  @override
  String get totpOff => 'Off';

  @override
  String get totpEnable => 'Turn on';

  @override
  String get totpDisable => 'Turn off';

  @override
  String get totpScanBody =>
      'Scan this code with an authenticator app, then enter the 6-digit code it shows.';

  @override
  String get totpQrLabel => 'QR code for setting up the authenticator app';

  @override
  String get passkeyTitle => 'Passkey';

  @override
  String get passkeyBody =>
      'Sign in with fingerprint or face instead of a password.';

  @override
  String get passkeyAdd => 'Add';

  @override
  String get passkeyAdded => 'Passkey added.';

  @override
  String get shoppingHistory => 'History';

  @override
  String get shoppingHistoryEmpty => 'No finished trips yet';

  @override
  String get shoppingSearchHint => 'Search or add';

  @override
  String get shoppingTilesEmpty =>
      'Tiles appear here once you have bought something. Type a name to add an item.';

  @override
  String shoppingInTrolley(int count) {
    return 'In the trolley ($count)';
  }

  @override
  String get shoppingUncategorised => 'Uncategorised';

  @override
  String get shoppingNewList => 'New list';

  @override
  String get shoppingListName => 'Name';

  @override
  String get shoppingListKind => 'Layout';

  @override
  String get shoppingKindSupermarket => 'Supermarket';

  @override
  String get shoppingKindDrugstore => 'Drugstore';

  @override
  String get shoppingKindHardware => 'Hardware store';

  @override
  String get shoppingKindOther => 'Other';

  @override
  String get shoppingMakeDefault => 'Make default list';

  @override
  String get shoppingEditItem => 'Edit item';

  @override
  String get shoppingSpecHint => 'Note, e.g. organic or 500 g';

  @override
  String get shoppingCategory => 'Category';

  @override
  String get shoppingRemoveOne => 'One less';

  @override
  String get shoppingRemoveItem => 'Remove';

  @override
  String shoppingItemRemoved(String name) {
    return '$name removed';
  }

  @override
  String get shoppingUndo => 'Undo';

  @override
  String get errListExists => 'A list with that name already exists.';

  @override
  String get errSpecTooLong => 'That note is too long (40 characters at most).';

  @override
  String get errKioskForbidden => 'This can\'t be done on the wall display.';

  @override
  String get shoppingCat_produce => 'Fruit & vegetables';

  @override
  String get shoppingCat_bakery => 'Bread & bakery';

  @override
  String get shoppingCat_dairy => 'Dairy & cheese';

  @override
  String get shoppingCat_meat_fish => 'Meat & fish';

  @override
  String get shoppingCat_pantry => 'Pantry';

  @override
  String get shoppingCat_snacks => 'Snacks';

  @override
  String get shoppingCat_frozen => 'Frozen';

  @override
  String get shoppingCat_drinks => 'Drinks';

  @override
  String get shoppingCat_household => 'Household';

  @override
  String get shoppingCat_other => 'Other';

  @override
  String get shoppingCat_care => 'Body care';

  @override
  String get shoppingCat_baby => 'Baby & children';

  @override
  String get shoppingCat_cleaning => 'Cleaning';

  @override
  String get shoppingCat_health => 'Health';

  @override
  String get shoppingCat_tools => 'Tools';

  @override
  String get shoppingCat_screws => 'Screws & fixings';

  @override
  String get shoppingCat_electrical => 'Electrical';

  @override
  String get shoppingCat_garden => 'Garden';

  @override
  String shoppingCreateTile(String name) {
    return 'Add “$name”';
  }

  @override
  String get shoppingTileOnList => 'Already on the list';

  @override
  String shoppingAddedBy(String name) {
    return 'Added by $name';
  }

  @override
  String get pinChangeTitle => 'Parent PIN';

  @override
  String get pinChangeBody =>
      'Set a new 6-digit PIN. This also unlocks a PIN that was locked by too many wrong tries.';

  @override
  String get pinChangeAction => 'Change';

  @override
  String get pinChangeField => 'New PIN (6 digits)';

  @override
  String get pinChanged => 'PIN changed.';

  @override
  String shoppingTripItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String shoppingPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to be sent',
      one: '1 change waiting to be sent',
    );
    return '$_temp0';
  }

  @override
  String get shoppingItemPending => 'Waiting to be sent';

  @override
  String get errCategoryNotFound =>
      'That category no longer exists. The change was not saved.';

  @override
  String get errNameTooLong => 'That name is too long.';

  @override
  String get errActorInvalid =>
      'That person is no longer part of the household. The change was not saved.';

  @override
  String get doorEmail => 'Sign in or create an account';

  @override
  String get doorOr => 'or';

  @override
  String get errSignupDisabled =>
      'There is no WuselWall account for this address yet. Ask your family for an invitation, or start a new family.';

  @override
  String get errEmailExists =>
      'This email address already belongs to another account.';

  @override
  String get signInMethodsTitle => 'Sign-in';

  @override
  String get signInMethodEmail => 'Email code';

  @override
  String boardWeekNumber(int week) {
    return 'Week $week';
  }

  @override
  String get boardToday => 'Today';

  @override
  String get boardNow => 'Now';

  @override
  String get boardNextUp => 'Next';

  @override
  String get boardThen => 'then';

  @override
  String boardInMinutes(int minutes) {
    return 'in $minutes min';
  }

  @override
  String boardInHours(int hours, int minutes) {
    return 'in $hours h $minutes min';
  }

  @override
  String get boardNothingMoreToday => 'Nothing else planned today';

  @override
  String boardLastUpdatedAt(String time) {
    return 'last updated $time';
  }

  @override
  String get boardOffline => 'No connection – this is the last known plan.';

  @override
  String get boardLoading => 'Loading the week …';

  @override
  String get boardZoneWhere => 'Who is where';

  @override
  String get boardZoneMeal => 'Hot meal';

  @override
  String get boardMorning => 'Morning';

  @override
  String get boardAfternoon => 'Afternoon';

  @override
  String get boardEvening => 'Evening';

  @override
  String boardUntil(String time) {
    return 'until $time';
  }

  @override
  String boardFrom(String time) {
    return 'from $time';
  }

  @override
  String get boardAllDay => 'all day';

  @override
  String boardMoreEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count more',
      one: '+1 more',
    );
    return '$_temp0';
  }

  @override
  String boardMoreCount(int count) {
    return '+$count';
  }

  @override
  String get boardNoSchool => 'free';

  @override
  String get boardSchoolOff => 'no school';

  @override
  String boardCareUntil(String label, String time) {
    return '$label until $time';
  }

  @override
  String get boardCareDefault => 'Care';

  @override
  String boardBusyUntil(String time) {
    return 'Meetings until $time';
  }

  @override
  String get boardMealLunch => 'Lunch';

  @override
  String get boardMealDinner => 'Dinner';

  @override
  String get boardMealNothingPlanned => 'nothing planned';

  @override
  String boardMealCook(String name) {
    return '$name cooks';
  }

  @override
  String boardMealGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count guests',
      one: '+1 guest',
    );
    return '$_temp0';
  }

  @override
  String boardEating(String name) {
    return '$name is eating';
  }

  @override
  String boardNotEating(String name) {
    return '$name is not eating';
  }

  @override
  String get boardOpenToday => 'Open today';

  @override
  String get boardAllDone => 'All done today';

  @override
  String get boardShoppingList => 'Shopping list';

  @override
  String get boardNightMode => 'Night view';

  @override
  String get boardBackToWeek => 'Back to the week';

  @override
  String get boardShoppingAskAdult =>
      'The shopping list is for the grown-ups. Tap your name.';

  @override
  String get boardTentative => 'not certain yet';

  @override
  String get boardNoAppointments => 'No appointments';

  @override
  String get boardSchool => 'School';

  @override
  String boardSchoolSpan(String span) {
    return 'School $span';
  }

  @override
  String get boardNoSchoolToday => 'No school';

  @override
  String get boardWeekend => 'Weekend';

  @override
  String boardWeekOf(String name) {
    return '$name\'s week';
  }

  @override
  String boardTimetableTitle(String name) {
    return '$name\'s timetable';
  }

  @override
  String boardClass(String label) {
    return 'Class $label';
  }

  @override
  String boardPeriod(int index) {
    return 'Period $index';
  }

  @override
  String get boardBreak => 'Break';

  @override
  String get boardLessonOver => 'over';

  @override
  String get boardLessonNow => 'now';

  @override
  String get boardLessonCancelled => 'Cancelled';

  @override
  String get boardLessonSubstituted => 'Substitute';

  @override
  String get boardLessonRoomChange => 'Room change';

  @override
  String get boardLessonExtra => 'Extra';

  @override
  String boardPackTomorrow(String items) {
    return 'Pack for tomorrow: $items';
  }

  @override
  String boardPackToday(String items) {
    return 'Pack for today: $items';
  }

  @override
  String get boardWholeWeek => 'The whole week';

  @override
  String get boardMealWeek => 'This week\'s meals';

  @override
  String boardBaseline(String label) {
    return 'Usually: $label';
  }

  @override
  String get boardNoDeviation => 'as usual';

  @override
  String get boardCooking => 'Cooking';

  @override
  String get boardAppointmentsOf => 'Appointments';

  @override
  String boardTasksOf(String name) {
    return '$name\'s tasks';
  }

  @override
  String get boardTasksComingSoon => 'Tasks are not shown here.';

  @override
  String get presenceWorking => 'At work';

  @override
  String get presenceHomeOffice => 'Home office';

  @override
  String get presenceTravel => 'Travelling';

  @override
  String get presenceAway => 'Away';

  @override
  String get presenceOff => 'Off';

  @override
  String get presenceChildcare => 'Childcare';

  @override
  String get errSettingInvalid => 'That value is outside the allowed range.';

  @override
  String get errSettingUnknown => 'That setting does not exist.';

  @override
  String get errSettingTarget =>
      'That setting cannot be changed for this person or device.';

  @override
  String get settingPickPersonFirst =>
      'Choose who you are first. Your own settings appear here then.';

  @override
  String get settingIsDefault => 'Default';

  @override
  String get settingIsCustom => 'Customised';

  @override
  String get settingReset => 'Reset to default';

  @override
  String get settingOn => 'On';

  @override
  String get settingOff => 'Off';

  @override
  String get settingFrom => 'from';

  @override
  String get settingTo => 'to';

  @override
  String get settingIncrease => 'Increase';

  @override
  String get settingDecrease => 'Decrease';

  @override
  String get settingDayPartsMorningEnds => 'Morning until';

  @override
  String get settingDayPartsEveningStarts => 'Evening from';

  @override
  String settingUnitPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String settingUnitMinutes(int count) {
    return '$count min';
  }

  @override
  String settingUnitSeconds(int count) {
    return '$count s';
  }

  @override
  String get settingValueName => 'Full name';

  @override
  String get settingValueInitial => 'Initial';

  @override
  String get settingValueDuty => 'Duty';

  @override
  String get settingValueBonus => 'Bonus';

  @override
  String get settingValueRequired => 'Approval';

  @override
  String get settingValueSelfServe => 'Self-serve';

  @override
  String get settingValueWholeFamily => 'Whole family';

  @override
  String get settingValueAll => 'All';

  @override
  String get settingValueNone => 'None';

  @override
  String get settingValueLunch => 'Lunch';

  @override
  String get settingValueDinner => 'Dinner';

  @override
  String get settingBoardMemberLabelTitle => 'Names on the board';

  @override
  String get settingBoardMemberLabelHelp =>
      'A name reads better than an initial from two metres. Pick initials if visitors are often in the kitchen.';

  @override
  String get settingTasksDutyPointsTitle => 'Points for a duty';

  @override
  String get settingTasksDutyPointsHelp =>
      'Duties are expected of everyone, so they earn little or nothing. The streak is their reward.';

  @override
  String get settingTasksBonusPointsTitle => 'Points for a bonus task';

  @override
  String get settingTasksBonusPointsHelp =>
      'One bonus task buys the cheapest starter reward, so a younger child gets there within days.';

  @override
  String get settingTasksKindTitle => 'New tasks are';

  @override
  String get settingTasksKindHelp =>
      'A new chore is a duty unless someone deliberately makes it a bonus.';

  @override
  String get settingTasksVerificationTitle => 'Parents check chores';

  @override
  String get settingTasksVerificationHelp =>
      'Checking turns every chore into an inspection, so use it only for valuable bonus tasks.';

  @override
  String get settingTasksJokersTitle => 'Streak jokers per month';

  @override
  String get settingTasksJokersHelp =>
      'A joker keeps a streak alive on a missed day, so one sick day does not wipe out a three-week streak.';

  @override
  String get settingTasksRewardApprovalTitle => 'Rewards need approval';

  @override
  String get settingTasksRewardApprovalHelp =>
      'A parent approves each redemption with the PIN. Self-serve suits only trivial rewards.';

  @override
  String get settingCalendarMembersEditTitle =>
      'Children edit their own events';

  @override
  String get settingCalendarMembersEditHelp =>
      'Children create and edit events they attend themselves. Deleting someone else\'s event stays with the parents.';

  @override
  String get settingCalendarKeyDefaultTitle => 'New events on the kitchen wall';

  @override
  String get settingCalendarKeyDefaultHelp =>
      'Decides which new events appear on the kitchen wall without anyone ticking the box.';

  @override
  String get settingSchoolReportTitle => 'Children report timetable changes';

  @override
  String get settingSchoolReportHelp =>
      'Only parents maintain the timetable. With this on, a child can report a cancelled lesson for a parent to confirm.';

  @override
  String get settingSchoolEquipmentTitle => 'Equipment hint for tomorrow';

  @override
  String get settingSchoolEquipmentHelp =>
      'Shows what to bring tomorrow, such as sports kit, from tomorrow\'s subjects.';

  @override
  String get settingMealsSchoolDayTitle => 'Warm meal on school days';

  @override
  String get settingMealsSchoolDayHelp =>
      'The warm meal on the kitchen wall. Both on means two warm meals, both off means none. On school days children often eat lunch at school or at after-school care.';

  @override
  String get settingMealsFreeDayTitle => 'Warm meal on free days';

  @override
  String get settingMealsFreeDayHelp => 'For weekends and holidays.';

  @override
  String get settingMealsAwayTitle => 'Away means not eating';

  @override
  String get settingMealsAwayHelp =>
      'Travelling or away over a meal\'s time marks that person as not eating, so most days need no input.';

  @override
  String get settingMealsCareCutoffTitle => 'Lunch cut-off for care';

  @override
  String get settingMealsCareCutoffHelp =>
      'A child whose care runs past this time is out for lunch.';

  @override
  String get settingBoardRolloverTitle => 'Kitchen wall moves on';

  @override
  String get settingBoardRolloverHelp =>
      'When the wall moves on to the coming week.';

  @override
  String get settingBoardDayPartsTitle => 'Morning, afternoon, evening';

  @override
  String get settingBoardDayPartsHelp =>
      'Where the day splits into morning, afternoon and evening on the board.';

  @override
  String get settingDeviceNightHoursTitle => 'Night theme hours';

  @override
  String get settingDeviceNightHoursHelp =>
      'When the wall display switches to its night colours.';

  @override
  String get settingDeviceIdleRevertTitle => 'Back to the wall after';

  @override
  String get settingDeviceIdleRevertHelp =>
      'How long an opened profile or detail view stays open before the display goes back to the wall.';

  @override
  String get settingMemberCompletionSoundTitle =>
      'Sound when a chore is ticked';

  @override
  String get settingMemberCompletionSoundHelp =>
      'Ticking a chore off makes a short sound. Switch it off if you do not want it.';

  @override
  String get settingCalendarTentativeTitle => 'Check uncertain events at';

  @override
  String get settingCalendarTentativeHelp =>
      'Asks whether a tentative entry is happening, so it does not stay uncertain until it starts.';

  @override
  String get settingNotifyMorningTitle => 'Morning summary';

  @override
  String get settingNotifyMorningHelp =>
      'Today\'s tasks and events for you. Pending redemptions appear here for parents.';

  @override
  String get settingNotifyEventReminderTitle => 'Reminder before events';

  @override
  String get settingNotifyEventReminderHelp =>
      'A notification before an event starts. An event with a reminder of its own uses that one.';

  @override
  String get settingNotifyTaskVerifiedTitle => 'When a chore is verified';

  @override
  String get settingNotifyTaskVerifiedHelp =>
      'A notification when a parent checks a chore and its points are credited.';

  @override
  String get settingNotifyRedemptionTitle => 'When a reward is requested';

  @override
  String get settingNotifyRedemptionHelp =>
      'An immediate notification when a child asks for a reward.';

  @override
  String boardCareShort(String label, String time) {
    return '$label $time';
  }

  @override
  String get calendarTitle => 'Calendar';

  @override
  String get calendarDay => 'Day';

  @override
  String get calendarThreeDays => '3 days';

  @override
  String get calendarWeek => 'Week';

  @override
  String get calendarPrevious => 'Previous';

  @override
  String get calendarNext => 'Next';

  @override
  String get calendarChooseView => 'Calendar view';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarChildDays => 'Today and the next three days';

  @override
  String calendarRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get calendarNewEvent => 'New event';

  @override
  String get calendarEmpty => 'Nothing planned';

  @override
  String get calendarEditorPlaceholder =>
      'The event editor is not available here.';

  @override
  String get eventEditTitle => 'Edit event';

  @override
  String get eventTitleLabel => 'Title';

  @override
  String get eventTitleRequired => 'Enter a title.';

  @override
  String get suggestFieldOptions => 'Suggestions';

  @override
  String get eventKindAppointment => 'Appointment';

  @override
  String get eventKindPresence => 'Presence';

  @override
  String get eventPresenceState => 'State';

  @override
  String get eventPresenceStateRequired => 'Choose a state.';

  @override
  String get eventAllDay => 'All day';

  @override
  String get eventStarts => 'Starts';

  @override
  String get eventEnds => 'Ends';

  @override
  String get eventEndBeforeStart => 'The end must be after the start.';

  @override
  String get eventReminder => 'Reminder before';

  @override
  String get eventReminderNone => 'None';

  @override
  String eventReminderMinutes(int count) {
    return '$count minutes';
  }

  @override
  String eventReminderHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String eventReminderDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String eventReminderWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String get eventReminderHelp =>
      'Everyone the event is for gets it on their own phone, if reminders are on there.';

  @override
  String eventReminderAllDayHelp(String time) {
    return 'An all-day event reminds at $time. Everyone it is for gets the reminder on their own phone, if reminders are on there.';
  }

  @override
  String get eventAttendees => 'Who';

  @override
  String get eventAttendeesWholeFamily =>
      'Nobody picked: this is for the whole family.';

  @override
  String get eventLocation => 'Location';

  @override
  String get eventNotes => 'Notes';

  @override
  String get eventTentative => 'Not sure yet';

  @override
  String get eventKeyDisplay => 'Show on the kitchen display';

  @override
  String get eventKeyDisplayOn => 'This event shows on the kitchen display.';

  @override
  String get eventKeyDisplayOff =>
      'This event won’t show on the kitchen display.';

  @override
  String get eventKeyDisplayOffWholeFamily =>
      'This event won’t show on the kitchen display. Events for the whole family show there on their own.';

  @override
  String get eventRepeat => 'Repeat';

  @override
  String get eventRepeatNever => 'Never';

  @override
  String get eventRepeatDaily => 'Daily';

  @override
  String get eventRepeatWeekly => 'Weekly';

  @override
  String get eventRepeatBiweekly => 'Every 2 weeks';

  @override
  String get eventRepeatMonthly => 'Monthly';

  @override
  String get eventRepeatSpecificDays => 'Specific days (shift plan)';

  @override
  String eventRepeatMonthlyDay(int day) {
    return 'on the $day.';
  }

  @override
  String eventRepeatMonthlyNth(int n, String weekday) {
    return 'the $n. $weekday of the month';
  }

  @override
  String eventRepeatMonthlyLast(String weekday) {
    return 'the last $weekday';
  }

  @override
  String get eventRepeatDays => 'On these days';

  @override
  String get eventRepeatEnds => 'Repeat ends';

  @override
  String get eventRepeatUntil => 'on a date';

  @override
  String eventRepeatCount(int count) {
    return 'after $count times';
  }

  @override
  String eventDaysPicked(int count) {
    return '$count days';
  }

  @override
  String get eventDienstplanHelp =>
      'Tap the days that count. The start day is always included.';

  @override
  String get eventCustomRule => 'Custom rule';

  @override
  String get eventCustomRuleHelp =>
      'This repeat pattern cannot be edited here. It stays as it is.';

  @override
  String get eventWeekdaysRequired => 'Choose at least one weekday.';

  @override
  String get eventDeleteConfirm => 'Delete this event?';

  @override
  String get eventScopeTitle => 'Which events?';

  @override
  String get eventScopeDeleteTitle => 'Delete which events?';

  @override
  String get eventScopeThis => 'Only this event';

  @override
  String get eventScopeSeries => 'All events in the series';

  @override
  String get eventShare => 'Share event';

  @override
  String get eventShareHelp =>
      'Makes a calendar file and hands it to an app on this device, for example your messenger or mail. The others open it in their own calendar.';

  @override
  String get eventShareSent => 'This is sent';

  @override
  String get eventShareNotSent =>
      'Not sent: who takes part, your family’s name and everything else in your calendar.';

  @override
  String get eventShareIncludeNote => 'Include the notes';

  @override
  String get eventShareReminder => 'Reminder for the recipients';

  @override
  String get eventShareReminderHelp =>
      'Their calendar app shows it. Some apps ask first or leave it out.';

  @override
  String get eventShareReminderNone => 'None';

  @override
  String get eventShareReminderHour => '1 hour before';

  @override
  String get eventShareReminderDay => 'The day before';

  @override
  String get eventShareSeriesNote =>
      'Dates of the series that you moved individually are sent at their usual time.';

  @override
  String get eventShareSend => 'Share';

  @override
  String get eventImportTile => 'From a file';

  @override
  String get eventImportTileHelp => 'A calendar file (.ics) somebody sent you';

  @override
  String get eventImportTitle => 'Add appointment';

  @override
  String get eventImportIntro =>
      'Somebody sent you this appointment. Check it, then add it to your family calendar. It becomes your own copy.';

  @override
  String get eventImportAdd => 'Add to the calendar';

  @override
  String get eventImportUpdate => 'Update the appointment';

  @override
  String get eventImportExisting =>
      'You already added this appointment. The file replaces its title, time, place and notes.';

  @override
  String get eventImportOwn =>
      'This appointment is already in your calendar: it is your own.';

  @override
  String get eventImportOpen => 'Open the appointment';

  @override
  String get eventImportRepeats => 'Repeats';

  @override
  String get eventImportRepeatDropped =>
      'The file repeats in a way WuselWall cannot store. Only the first date is added.';

  @override
  String get eventImportAdded => 'Added to the calendar.';

  @override
  String get eventImportUpdated => 'Appointment updated.';

  @override
  String get eventImportTooLarge =>
      'This file is too large for one appointment.';

  @override
  String get eventImportNotAnEvent =>
      'This file holds no appointment that can be read.';

  @override
  String get eventImportSeveral =>
      'This file holds several appointments. Only a file with one appointment can be added here.';

  @override
  String get eventImportCancelled => 'The sender cancelled this appointment.';

  @override
  String get eventImportParentsOnly =>
      'Only a parent can add an appointment from a file, on their own device.';

  @override
  String get eventImportUnreadable => 'The file could not be opened.';

  @override
  String get errEventInvalid => 'This event is not valid.';

  @override
  String get errRruleInvalid => 'This repeat pattern cannot be saved.';

  @override
  String get errAttendeeInvalid =>
      'Someone you chose does not belong to this household.';

  @override
  String get errEventNotFound => 'This event no longer exists.';

  @override
  String get scheduleTitle => 'Timetable';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get mealsTitle => 'Meals';

  @override
  String get comingSoon => 'This page is not available.';

  @override
  String mealsWeekRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get mealsPrevWeek => 'Previous week';

  @override
  String get mealsNextWeek => 'Next week';

  @override
  String get mealsThisWeek => 'This week';

  @override
  String get mealsRecipes => 'Recipes';

  @override
  String get mealsFillShopping => 'Fill shopping list';

  @override
  String get mealsSlotBreakfast => 'Breakfast';

  @override
  String get mealsSlotLunch => 'Lunch';

  @override
  String get mealsSlotDinner => 'Dinner';

  @override
  String get mealsSlotSnack => 'Snack';

  @override
  String get mealsNothingYet => 'Nothing planned yet';

  @override
  String get mealsAddOther => 'Add meal';

  @override
  String get mealsDragHint =>
      'Long-press a meal and drop it on another day to move it.';

  @override
  String mealsEditTitle(String day) {
    return 'Meal on $day';
  }

  @override
  String get mealsFieldLabel => 'Dish or note';

  @override
  String get mealsFieldHint => 'Pizza, leftovers, a recipe name …';

  @override
  String get mealsSuggestionHelp =>
      'Matching recipes. Tap one to use it; its ingredients then go on the shopping list.';

  @override
  String get mealsServings => 'Servings';

  @override
  String get mealsCook => 'Cooks';

  @override
  String get mealsCookNobody => 'Nobody';

  @override
  String get mealsTime => 'Time';

  @override
  String get mealsTimeNone => 'No time';

  @override
  String get mealsGuests => 'Guests';

  @override
  String get mealsEatingTitle => 'Who is eating';

  @override
  String get mealsEatingHelp =>
      'Someone who is away or travelling over the meal, or who is at after-school care past the cut-off, is switched off automatically. Set it by hand only when that is not true.';

  @override
  String get mealsEatingAuto => 'Automatic';

  @override
  String get mealsEatingYes => 'Eating';

  @override
  String get mealsEatingNo => 'Not eating';

  @override
  String get mealsDelete => 'Delete meal';

  @override
  String get mealsPreviewTitle => 'Fill shopping list';

  @override
  String get mealsPreviewEmpty =>
      'Nothing to add. Free-text meals have no ingredients; recipes put theirs on the list.';

  @override
  String get mealsPreviewOnList => 'Already on the list';

  @override
  String mealsPreviewFor(String meals) {
    return 'For $meals';
  }

  @override
  String mealsPreviewAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'nothing',
    );
    return 'Add $_temp0';
  }

  @override
  String mealsPreviewAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items added to the shopping list',
      one: '1 item added to the shopping list',
    );
    return '$_temp0';
  }

  @override
  String get mealsRecipesTitle => 'Recipes';

  @override
  String get mealsRecipeSearch => 'Search recipes';

  @override
  String get mealsRecipesEmpty =>
      'No recipes yet. A dish name is enough for a meal; a recipe adds its ingredients to the shopping list.';

  @override
  String get mealsRecipeNew => 'New recipe';

  @override
  String get mealsRecipeOpen => 'View recipe';

  @override
  String get mealsRecipeEdit => 'Edit recipe';

  @override
  String get mealsRecipeTitleField => 'Title';

  @override
  String get mealsIngredients => 'Ingredients';

  @override
  String get mealsIngredientName => 'Ingredient';

  @override
  String get mealsIngredientQuantity => 'Amount';

  @override
  String get mealsIngredientUnit => 'Unit';

  @override
  String get mealsIngredientNote => 'Note';

  @override
  String get mealsIngredientAdd => 'Add ingredient';

  @override
  String get mealsIngredientRemove => 'Remove ingredient';

  @override
  String get mealsIngredientMove => 'Drag to reorder';

  @override
  String get mealsNoIngredients => 'No ingredients listed.';

  @override
  String get mealsSteps => 'Steps';

  @override
  String get mealsStepsHint => 'One step per line';

  @override
  String get mealsTags => 'Tags';

  @override
  String get mealsTagsHint => 'Separated by commas, e.g. quick, vegetarian';

  @override
  String get mealsSourceUrl => 'Source link';

  @override
  String get mealsSource => 'Source';

  @override
  String get mealsRecipeSave => 'Save recipe';

  @override
  String get mealsRecipeDelete => 'Delete recipe';

  @override
  String mealsRecipeDeleteConfirm(String title) {
    return 'Delete “$title”? Meals that use it keep their name.';
  }

  @override
  String get mealsRecipeTitleRequired => 'A recipe needs a title.';

  @override
  String get mealsKioskHint => 'Tap a dot to change who is eating';

  @override
  String get errMealInvalid =>
      'That meal could not be saved. Check the entry and try again.';

  @override
  String get schoolSetupCardTitle => 'Set up the school';

  @override
  String get schoolSetupCardBody =>
      'Add the school. Bell times and subjects are proposed; then enter the timetable or read it in.';

  @override
  String get schoolSetupAction => 'Set up school';

  @override
  String get schoolEnterTimetableTitle => 'Enter the timetable';

  @override
  String schoolEnterTimetableBody(String name) {
    return '$name has no timetable for the week shown yet.';
  }

  @override
  String get schoolEnterTimetableAction => 'Enter timetable';

  @override
  String get schoolNoChildren => 'No child in the household yet.';

  @override
  String get schoolEditSchool => 'Edit school';

  @override
  String get schoolEditTimetable => 'Edit timetable';

  @override
  String get schoolPrevWeek => 'Previous week';

  @override
  String get schoolNextWeek => 'Next week';

  @override
  String get schoolThisWeek => 'This week';

  @override
  String schoolWeekLabel(int week, String from, String to) {
    return 'Week $week · $from – $to';
  }

  @override
  String get schoolChooseChild => 'Choose child';

  @override
  String schoolHolidayBand(String name, String range) {
    return '$name · $range';
  }

  @override
  String get schoolNoLessonsToday => 'No lessons';

  @override
  String get schoolPackTomorrowNone => 'Nothing to pack for tomorrow.';

  @override
  String schoolLessonActions(String subject, String day, String period) {
    return '$subject, $day, $period';
  }

  @override
  String get schoolCancelLesson => 'Cancelled';

  @override
  String get schoolSubstitute => 'Substitute';

  @override
  String get schoolRoomChange => 'Room changed';

  @override
  String get schoolResetException => 'Reset';

  @override
  String get schoolPickSubject => 'Subject';

  @override
  String get schoolSearchSubject => 'Find subject';

  @override
  String get schoolTeacher => 'Teacher';

  @override
  String get schoolNote => 'Note';

  @override
  String get schoolRoom => 'Room';

  @override
  String get schoolApply => 'Apply';

  @override
  String get schoolSaved => 'Saved.';

  @override
  String get schoolNoSubjects =>
      'No subjects yet. Add them in the school setup.';

  @override
  String get schoolSetupTitle => 'School';

  @override
  String get schoolSectionSchool => 'School';

  @override
  String get schoolName => 'Name of the school';

  @override
  String get schoolBellTimes => 'Bell times';

  @override
  String get schoolAddLesson => 'Add lesson';

  @override
  String get schoolAddBreak => 'Add break';

  @override
  String get schoolBellTimesHelp =>
      'The times of a school day: lessons, breaks, and named slots such as “Arrival” that are not lessons. Every child at this school shares them.';

  @override
  String get schoolAddNamedSlot => 'Add named slot';

  @override
  String get schoolSlotName => 'Name';

  @override
  String get schoolSlotNameHint => 'e.g. Arrival';

  @override
  String schoolSlotsTooMany(int count) {
    return 'A school has at most $count lessons and named slots, and $count breaks.';
  }

  @override
  String get schoolRemove => 'Remove';

  @override
  String get schoolStart => 'Start';

  @override
  String get schoolEnd => 'End';

  @override
  String get schoolTerms => 'Terms';

  @override
  String get schoolAddTerm => 'Add term';

  @override
  String get schoolTermEdit => 'Edit term';

  @override
  String get schoolTermNew => 'New term';

  @override
  String get schoolTermName => 'Name';

  @override
  String get schoolTermNameHint => 'e.g. School year 2026/27 or 1st half-year';

  @override
  String get schoolFrom => 'From';

  @override
  String get schoolTo => 'To';

  @override
  String get schoolTermPickDate => 'Choose a date';

  @override
  String get schoolTermEndBeforeStart => 'Ends before it starts';

  @override
  String schoolTermMustCoverWeek(String week) {
    return 'Must include the week shown ($week)';
  }

  @override
  String get schoolAbWeeks => 'A and B weeks';

  @override
  String get schoolAbWeeksHint =>
      'Turn on if the timetable alternates between two weeks.';

  @override
  String get schoolAbWeek => 'Calendar week of an A week';

  @override
  String get schoolAbWeekHint =>
      'Week number, for example 43. From there the weeks alternate: B, A, B, …';

  @override
  String schoolAbWeekShown(int week) {
    return 'The week shown is calendar week $week.';
  }

  @override
  String get schoolAbWeekInvalid => 'Enter a week number from 1 to 53';

  @override
  String get schoolCurrent => 'current';

  @override
  String get schoolCurrentTerm => 'Current term';

  @override
  String get schoolCurrentTermHint =>
      'Marks the term you are in now. Only one per school.';

  @override
  String get schoolSubjects => 'Subjects';

  @override
  String get schoolAddSubject => 'Add subject';

  @override
  String get schoolSubjectEdit => 'Subject';

  @override
  String get schoolSubjectShort => 'Short name';

  @override
  String get schoolTint => 'Colour';

  @override
  String get schoolEquipment => 'Things to bring';

  @override
  String get schoolNotable => 'Show on the wall';

  @override
  String get schoolSubjectInUse =>
      'This subject is still in a timetable. Remove it there first.';

  @override
  String get schoolInvalid => 'These details do not fit together.';

  @override
  String get schoolHolidays => 'Holidays and free days';

  @override
  String get settingsHolidaysSubtitle => 'Import them or enter them by hand';

  @override
  String get schoolAddHoliday => 'Add holiday';

  @override
  String get schoolHolidayEdit => 'Holiday';

  @override
  String get schoolHolidayName => 'Name';

  @override
  String get schoolEditorClass => 'Class';

  @override
  String get schoolWeekCycle => 'Week rhythm';

  @override
  String get schoolCycleWeekly => 'Every week';

  @override
  String get schoolCycleAb => 'A/B weeks';

  @override
  String get schoolParityAll => 'Every week';

  @override
  String get schoolParityA => 'A week';

  @override
  String get schoolParityB => 'B week';

  @override
  String get schoolClearDay => 'Clear day';

  @override
  String get schoolClearCell => 'Clear';

  @override
  String get schoolCopyFrom => 'Copy from…';

  @override
  String get schoolCopyPick => 'Copy timetable from';

  @override
  String get schoolCareRows => 'After school care';

  @override
  String get schoolAddCare => 'Add care';

  @override
  String get schoolCareTitle => 'Name';

  @override
  String get schoolCareDays => 'On';

  @override
  String get schoolSaveTimetable => 'Save timetable';

  @override
  String get schoolWeekdayPick => 'Days';

  @override
  String get feedTitle => 'Share the family calendar';

  @override
  String get feedSettingsSubtitle => 'Read-only, in Outlook or on an iPhone';

  @override
  String get feedNew => 'New subscription';

  @override
  String get feedEmpty =>
      'No subscriptions yet. A subscription shows appointments in Outlook or on an iPhone, read-only.';

  @override
  String get feedRevoked => 'Revoked';

  @override
  String get feedNeverFetched => 'Never fetched';

  @override
  String feedLastFetched(String when) {
    return 'Last fetched: $when';
  }

  @override
  String get feedAgoJustNow => 'just now';

  @override
  String feedAgoMinutes(int count) {
    return '$count min ago';
  }

  @override
  String feedAgoHours(int count) {
    return '$count h ago';
  }

  @override
  String feedAgoDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String feedFetchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fetched $count times',
      one: 'fetched once',
    );
    return '$_temp0';
  }

  @override
  String get feedSummaryAppointments => 'Appointments';

  @override
  String get feedSummaryPresence => 'Presence';

  @override
  String get feedSummaryEveryone => 'All members';

  @override
  String get feedSummarySchoolDay => 'School day';

  @override
  String get feedSummarySchoolLessons => 'Lessons';

  @override
  String get feedWhoseTitle => 'Whose events';

  @override
  String get feedWhoseHelp => 'Nothing selected: everyone';

  @override
  String get feedLabelField => 'Subscription name';

  @override
  String get feedLabelHint => 'e.g. work laptop Outlook';

  @override
  String get feedWhatTitle => 'What';

  @override
  String get feedKindPresenceTitle => 'Presence';

  @override
  String get feedPresenceHint =>
      'Shows who is where and when (work, home office, off …). Better left off for work devices and children.';

  @override
  String get feedSchoolTitle => 'School';

  @override
  String get feedSchoolOff => 'Off';

  @override
  String get feedSchoolHint =>
      'School days as one all-day entry, or every lesson.';

  @override
  String get feedCreate => 'Create subscription';

  @override
  String get feedUrlTitle => 'Subscription address';

  @override
  String get feedUrlOnce =>
      'This address is shown only once. Anyone who has it can see the events, so treat it like a password.';

  @override
  String get feedCopyUrl => 'Copy address';

  @override
  String get feedCopyWebcal => 'Copy webcal link';

  @override
  String get feedWebcalLabel => 'webcal link (opens the iPhone dialog)';

  @override
  String get feedCopied => 'Address copied.';

  @override
  String get feedQrLabel => 'QR code with the subscription address';

  @override
  String get feedHowTitle => 'How to subscribe';

  @override
  String get feedHowOutlook =>
      'Outlook on the web: Calendar → Add calendar → Subscribe from web → paste the address → name it “Family”.';

  @override
  String get feedHowIphone =>
      'iPhone: Settings → Apps → Calendar → Accounts → Add Account → Other → Add Subscribed Calendar → paste the address. Or tap the webcal link.';

  @override
  String get feedRevokeAction => 'Revoke';

  @override
  String feedRevokeConfirm(String label) {
    return 'Revoke “$label”? It stops receiving events at once.';
  }

  @override
  String get baselineTitle => 'Usual week';

  @override
  String get baselineSettingsSubtitle =>
      'Where everyone usually is, day by day';

  @override
  String get baselineHelp =>
      'Where you usually are on each day of the week. Only deviations get entered, so a normal week stays empty.';

  @override
  String get baselineNone => 'Nothing set';

  @override
  String get baselineLabelField => 'Own label (optional)';

  @override
  String get baselineLabelHint => 'e.g. at home';

  @override
  String get baselineSaved => 'Saved.';

  @override
  String get usualCopyMonday => 'Tuesday to Friday like Monday';

  @override
  String usualDayTitle(String name, String weekday) {
    return '$name on $weekday';
  }

  @override
  String get usualDayApply => 'Apply';

  @override
  String get usualWholeDay => 'Whole day';

  @override
  String get usualSlots => 'Time slots';

  @override
  String get usualSlotState => 'Where';

  @override
  String get usualSlotFrom => 'From';

  @override
  String get usualSlotUntil => 'Until';

  @override
  String get usualAddSlot => 'Add time slot';

  @override
  String get usualRemoveSlot => 'Remove time slot';

  @override
  String get usualSlotsInvalid =>
      'Each time slot ends after it starts, and slots do not overlap.';

  @override
  String get usualAlternating => 'Alternating weeks (A/B)';

  @override
  String get usualAlternatingHelp => 'For a plan that repeats every two weeks.';

  @override
  String get usualWeekA => 'Week A';

  @override
  String get usualWeekB => 'Week B';

  @override
  String usualThisWeekIs(String week) {
    return 'This week is $week.';
  }

  @override
  String get usualWhichWeek => 'Which week is this week?';

  @override
  String get errUsualWeekInvalid => 'This usual week is not valid.';

  @override
  String get busyTitle => 'Meetings until';

  @override
  String get busyPickTime => 'Choose a time';

  @override
  String get busyThisDay => 'This day only';

  @override
  String get busyWholeWeek => 'Apply to the whole week (Mon–Fri)';

  @override
  String get busyRemove => 'Remove';

  @override
  String get busyHelp =>
      'Until when you are not available. Just the time: no appointments, no details.';

  @override
  String get busyFor => 'For';

  @override
  String get tasksTabToday => 'Today';

  @override
  String get tasksTabApprovals => 'Approvals';

  @override
  String get tasksTabChores => 'Chores';

  @override
  String get tasksTabRewards => 'Rewards';

  @override
  String get tasksTabPoints => 'Points';

  @override
  String get tasksNothingToday => 'Nothing due today.';

  @override
  String get tasksOpenForAnyone => 'Open for anyone';

  @override
  String get tasksWaitingApproval => 'waiting for approval';

  @override
  String get tasksDone => 'Done';

  @override
  String get tasksUndo => 'Undo';

  @override
  String tasksCompletedSnack(String title) {
    return '$title done';
  }

  @override
  String tasksPointsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String tasksPointsUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'points',
      one: 'point',
    );
    return '$_temp0';
  }

  @override
  String tasksStreakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days in a row',
      one: '1 day in a row',
    );
    return '$_temp0';
  }

  @override
  String tasksOpenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open',
      one: '1 open',
      zero: 'none open',
    );
    return '$_temp0';
  }

  @override
  String get tasksKindDuty => 'Duty';

  @override
  String get tasksKindBonus => 'Bonus';

  @override
  String get tasksApprovalsEmpty => 'Nothing to check.';

  @override
  String get tasksCheckChores => 'Chores to check';

  @override
  String get tasksRewardRequests => 'Reward requests';

  @override
  String get tasksApprove => 'Approve';

  @override
  String get tasksDecline => 'Decline';

  @override
  String tasksRequestedBy(String name, String reward) {
    return '$name wants $reward';
  }

  @override
  String tasksDoneBy(String name) {
    return 'Done by $name';
  }

  @override
  String get tasksNoteOptional => 'Note (optional)';

  @override
  String get tasksNoChores => 'No chores yet.';

  @override
  String get tasksStarterHelp =>
      'Five chores, three rewards and four badges to begin with. Everything can be changed afterwards.';

  @override
  String get tasksStarterAdd => 'Add starter pack';

  @override
  String get tasksStarterDone => 'Starter pack added.';

  @override
  String get tasksNewChore => 'New chore';

  @override
  String get tasksEditChore => 'Edit chore';

  @override
  String get tasksFieldTitle => 'Title';

  @override
  String get tasksTitleRequired => 'Please enter a title.';

  @override
  String get tasksFieldIcon => 'Icon';

  @override
  String get taskIcon_dishes => 'Plate';

  @override
  String get taskIcon_table => 'Spoon';

  @override
  String get taskIcon_trash => 'Bin';

  @override
  String get taskIcon_bed => 'Bed';

  @override
  String get taskIcon_dog => 'Dog';

  @override
  String get taskIcon_plant => 'Plant';

  @override
  String get taskIcon_bike => 'Bike';

  @override
  String get taskIcon_book => 'Books';

  @override
  String get taskIcon_laundry => 'Laundry basket';

  @override
  String get taskIcon_teeth => 'Toothbrush';

  @override
  String get taskIcon_shopping => 'Shopping trolley';

  @override
  String get taskIcon_cooking => 'Frying pan';

  @override
  String get taskIcon_car => 'Car';

  @override
  String get taskIcon_toys => 'Teddy bear';

  @override
  String get taskIcon_star => 'Star';

  @override
  String get taskIcon_cinema => 'Film';

  @override
  String get taskIcon_moon => 'Moon';

  @override
  String get taskIcon_trip => 'Compass';

  @override
  String get tasksNoIcon => 'No icon';

  @override
  String get tasksFieldKind => 'Type';

  @override
  String get tasksKindDutyHelp => 'Expected of everyone; earns little.';

  @override
  String get tasksKindBonusHelp => 'Optional extra work; earns points.';

  @override
  String get tasksFieldPoints => 'Points';

  @override
  String get tasksFieldRepeat => 'Repeat';

  @override
  String get tasksRepeatOnce => 'Once';

  @override
  String get tasksRepeatDaily => 'Daily';

  @override
  String get tasksRepeatWeekdays => 'On weekdays';

  @override
  String get tasksRepeatWeekly => 'Weekly';

  @override
  String get tasksRepeatBiweekly => 'Every 2 weeks';

  @override
  String get tasksRepeatMonthly => 'Monthly';

  @override
  String get tasksWeekdayOne => 'Weekday';

  @override
  String get tasksWeekdayMany => 'Weekdays';

  @override
  String get tasksWeekdaysRequired => 'Pick at least one weekday.';

  @override
  String get tasksFieldStarts => 'Starts on';

  @override
  String get tasksFieldWindow => 'Can be done';

  @override
  String tasksWindowDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days from the due day',
      one: 'Only on the due day',
    );
    return '$_temp0';
  }

  @override
  String get tasksFieldWho => 'Who';

  @override
  String get tasksWhoFixed => 'One person';

  @override
  String get tasksWhoRotating => 'Taking turns';

  @override
  String get tasksWhoOpen => 'Whoever wants';

  @override
  String get tasksWhoEach => 'Everyone';

  @override
  String get tasksPickOne => 'Who does it?';

  @override
  String get tasksPickPool => 'Who takes part?';

  @override
  String get tasksPickOpenPool => 'Who may take it? Empty means everyone.';

  @override
  String get tasksPoolRequired => 'Pick at least one person.';

  @override
  String get tasksFieldVerification => 'Approval by a parent';

  @override
  String get tasksVerificationHelp => 'Points come after a check.';

  @override
  String get tasksArchive => 'Archive';

  @override
  String get tasksArchiveHelp =>
      'The chore disappears. Its open entries in the future are removed.';

  @override
  String get tasksNoRewards => 'No rewards yet.';

  @override
  String get tasksNewReward => 'New reward';

  @override
  String get tasksEditReward => 'Edit reward';

  @override
  String get tasksFieldCost => 'Cost in points';

  @override
  String get tasksFieldStock => 'Stock (empty means unlimited)';

  @override
  String get tasksFieldNeedsApproval => 'Needs approval first';

  @override
  String get tasksNeedsApprovalHelp => 'Off only suits small things.';

  @override
  String get tasksAskForReward => 'Ask for it';

  @override
  String get tasksRequestSent => 'Request sent.';

  @override
  String get tasksRedeemed => 'Redeemed.';

  @override
  String get tasksSoldOut => 'Sold out';

  @override
  String tasksMissingPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points short',
      one: '1 point short',
    );
    return '$_temp0';
  }

  @override
  String get tasksHistory => 'History';

  @override
  String get tasksNoHistory => 'Nothing redeemed yet.';

  @override
  String get tasksRedemptionRequested => 'Waiting for approval';

  @override
  String get tasksRedemptionApproved => 'Redeemed, not handed over yet';

  @override
  String get tasksRedemptionDeclined => 'Declined';

  @override
  String get tasksRedemptionFulfilled => 'Handed over';

  @override
  String get tasksHandOver => 'Mark as handed over';

  @override
  String get tasksNoLedger => 'No movements yet.';

  @override
  String get tasksLedgerTask => 'Chore done';

  @override
  String get tasksLedgerUndo => 'Taken back';

  @override
  String get tasksLedgerRedemption => 'Reward';

  @override
  String get tasksLedgerAdjustment => 'Correction';

  @override
  String get tasksLedgerBadge => 'Badge';

  @override
  String get tasksLedgerBonus => 'Bonus';

  @override
  String get tasksAdjust => 'Correct';

  @override
  String tasksAdjustTitle(String name) {
    return 'Correct points for $name';
  }

  @override
  String get tasksFieldAmount => 'Points (+ or −)';

  @override
  String get tasksAmountInvalid => 'Enter a number other than 0.';

  @override
  String get tasksFieldReason => 'Reason (required)';

  @override
  String get tasksReasonRequired => 'Please give a reason.';

  @override
  String get tasksBalanceTitle => 'Balance';

  @override
  String get tasksBoardStreakLabel => 'Streak';

  @override
  String get errTaskInvalid => 'That chore is not valid.';

  @override
  String get errTaskNotYours => 'Only the person it is for can do that.';

  @override
  String get errBalanceInsufficient => 'Not enough points for that.';

  @override
  String get errRewardOutOfStock => 'That reward is sold out.';

  @override
  String get errTaskNotOpen => 'This chore is no longer open.';

  @override
  String get tasksActionTick => 'Tick off';

  @override
  String get tasksPointsInvalid => 'Enter a whole number, 0 or more.';

  @override
  String get kidTabToday => 'My day';

  @override
  String get kidTabSchool => 'Timetable';

  @override
  String get kidTabPoints => 'Points';

  @override
  String get kidTabShopping => 'Shopping';

  @override
  String get kidTabFamily => 'Family';

  @override
  String get kidWhoAreYou => 'Hi! Tap your name.';

  @override
  String get kidSimpleBack => 'Back';

  @override
  String get kidSimpleTomorrow => 'Tomorrow';

  @override
  String get kidSimpleAppointments => 'My appointments';

  @override
  String get kidSimpleNoSchool => 'No school.';

  @override
  String kidSimpleNeeds(String items) {
    return 'You need: $items';
  }

  @override
  String get kidSimpleNothing => 'Nothing is planned yet.';

  @override
  String kidGreeting(String name) {
    return 'Hi, $name!';
  }

  @override
  String get kidTasksTitle => 'My chores';

  @override
  String get kidTasksNone => 'You have no chores today.';

  @override
  String get kidTasksAllDone => 'All done!';

  @override
  String get kidAwaitsCheck => 'being checked';

  @override
  String get kidDone => 'Done';

  @override
  String kidTaskDoneSnack(String title) {
    return '$title done!';
  }

  @override
  String get kidUndo => 'Undo';

  @override
  String get kidSchoolTitle => 'School today';

  @override
  String get kidNoSchoolToday => 'No school today.';

  @override
  String kidHoliday(String name) {
    return 'Holidays: $name';
  }

  @override
  String get kidNoTimetable => 'No timetable has been entered for you yet.';

  @override
  String kidRoom(String room) {
    return 'Room $room';
  }

  @override
  String get kidNow => 'Now';

  @override
  String get kidLessonCancelled => 'cancelled';

  @override
  String get kidLessonSubstituted => 'substitute teacher';

  @override
  String get kidLessonRoomChange => 'different room';

  @override
  String kidCareUntil(String time) {
    return 'Care until $time';
  }

  @override
  String kidSchoolNowSubject(String subject) {
    return 'Now: $subject';
  }

  @override
  String kidSchoolChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes today',
      one: '1 change today',
    );
    return '$_temp0';
  }

  @override
  String kidTomorrowNeeds(String items) {
    return 'Tomorrow you need: $items';
  }

  @override
  String kidMealDinner(String dish) {
    return 'Tonight we are having $dish';
  }

  @override
  String kidMealLunch(String dish) {
    return 'Lunch today is $dish';
  }

  @override
  String get kidMealNoneDinner => 'Nothing is planned for tonight yet.';

  @override
  String get kidMealNoneLunch => 'Nothing is planned for lunch yet.';

  @override
  String get kidMealNotPlanned => 'nothing planned yet';

  @override
  String get kidEventsTomorrowTitle => 'My appointments tomorrow';

  @override
  String get kidEventsTitle => 'My appointments today';

  @override
  String get kidAllDay => 'all day';

  @override
  String get kidTodayMarker => 'Today';

  @override
  String get kidYourPoints => 'Your points';

  @override
  String get kidRewardsTitle => 'Rewards';

  @override
  String get kidRedeem => 'Redeem';

  @override
  String kidNeedMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points to go',
      one: '1 point to go',
    );
    return '$_temp0';
  }

  @override
  String get kidWaitsApproval => 'waiting for approval';

  @override
  String get kidRequestSent => 'Your reward is waiting for approval.';

  @override
  String get kidRedeemed => 'Redeemed!';

  @override
  String get kidSoldOut => 'Sold out for now';

  @override
  String get kidBadgesTitle => 'My badges';

  @override
  String get kidBadgeEarned => 'Earned';

  @override
  String get kidBadgeNotYet => 'Not earned yet';

  @override
  String get kidStreaksTitle => 'My streaks';

  @override
  String kidStreak(int days, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days $title',
      one: '1 day $title',
    );
    return '$_temp0';
  }

  @override
  String kidOpenTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chores open',
      one: '1 chore open',
      zero: 'No chores open',
    );
    return '$_temp0';
  }

  @override
  String get schoolsUiAddSchool => 'Another school';

  @override
  String get schoolsUiNewSchool => 'New school';

  @override
  String get schoolsUiPickSchool => 'Choose school';

  @override
  String get schoolsUiAskSchool => 'Which school?';

  @override
  String schoolsUiSchoolOf(String name) {
    return 'School: $name';
  }

  @override
  String get schoolsUiDayMenu => 'Day actions';

  @override
  String get schoolsUiCopyDay => 'Copy day to…';

  @override
  String schoolsUiCopyDayTitle(String day) {
    return 'Copy $day to';
  }

  @override
  String get schoolsUiCopyDayApply => 'Copy';

  @override
  String get schoolsUiSwapDay => 'Swap with…';

  @override
  String schoolsUiSwapDayTitle(String day) {
    return 'Swap $day with';
  }

  @override
  String get schoolsUiDayCleared => 'Day cleared';

  @override
  String get schoolsUiDayCopied => 'Day copied';

  @override
  String get schoolsUiDaySwapped => 'Days swapped';

  @override
  String get schoolsUiUndo => 'Undo';

  @override
  String get mealsIdeasLabel => 'Ideas';

  @override
  String get mealsIdeasMore => 'Other ideas';

  @override
  String get mealsIdeasVegetarian => 'Vegetarian';

  @override
  String get mealsIdeasMeat => 'Meat';

  @override
  String get mealsIdeasPoultry => 'Poultry';

  @override
  String get mealsIdeasFish => 'Fish';

  @override
  String get mealsIdeasNone => 'No more ideas of this kind.';

  @override
  String mealsIdeaIngredients(int servings) {
    return 'To buy for $servings servings';
  }

  @override
  String get mealsIdeaAsRecipe => 'Save as a recipe';

  @override
  String get mealsIdeaAsRecipeHelp =>
      'Then its ingredients can go on the shopping list. You can change the recipe at any time.';

  @override
  String get starterUnitTbsp => 'tbsp';

  @override
  String get starterUnitTsp => 'tsp';

  @override
  String get starterUnitCan => 'tin';

  @override
  String get starterUnitClove => 'clove';

  @override
  String get starterUnitBunch => 'bunch';

  @override
  String get starterUnitSlice => 'slice';

  @override
  String get starterUnitPack => 'pack';

  @override
  String get mealsUxSuggestOften => 'Family favourites';

  @override
  String get mealsUxSuggestRare => 'Not had in a while';

  @override
  String mealsUxClearedSnack(String title) {
    return '$title removed';
  }

  @override
  String get mealsUxUndo => 'Undo';

  @override
  String get mealsUxFromMealPlan => 'From the meal plan';

  @override
  String mealsUxForMeal(String meal, String day) {
    return 'For: $meal · $day';
  }

  @override
  String get todayTitle => 'Today';

  @override
  String get todayEmpty => 'Nothing is planned for today yet. Enjoy the quiet.';

  @override
  String get todayAgendaTitle => 'Appointments';

  @override
  String get todayAllDay => 'all day';

  @override
  String get todayTasksTitle => 'Your chores today';

  @override
  String get todayMealTitle => 'Warm meal';

  @override
  String todayMealLine(String slot, String dish) {
    return '$slot: $dish';
  }

  @override
  String get todayShoppingTitle => 'Shopping list';

  @override
  String todayShoppingOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items still open',
      one: '1 item still open',
    );
    return '$_temp0';
  }

  @override
  String todayNoticeJoined(String name) {
    return '$name joined';
  }

  @override
  String todayNoticeSignIn(String device) {
    return 'New sign-in: $device';
  }

  @override
  String get todayNoticeDismiss => 'Got it';

  @override
  String todayNoticeShopping(String name, String list) {
    return '$name is shopping now ($list). Need anything?';
  }

  @override
  String get todayNoticeShoppingList => 'Open the list';

  @override
  String shoppingStartNotifyTitle(String name) {
    return '$name is going shopping';
  }

  @override
  String shoppingStartNotifyBody(String list) {
    return 'Need anything? Put it on the list “$list”.';
  }

  @override
  String get shoppingStartTold =>
      'The other adults can see that you are shopping.';

  @override
  String get todayNoticeMembers => 'Members';

  @override
  String get todayNoticeDevices => 'Devices';

  @override
  String get todayApprovalsTitle => 'Waiting for your approval';

  @override
  String todayApprovalsChecks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chores to check',
      one: '1 chore to check',
    );
    return '$_temp0';
  }

  @override
  String todayApprovalsRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reward requests',
      one: '1 reward request',
    );
    return '$_temp0';
  }

  @override
  String get todayStartTitle => 'Getting started';

  @override
  String todayStartProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get todayStartNotNeeded => 'Not needed';

  @override
  String get todayStartInvitePartner => 'Invite your partner';

  @override
  String get todayStartConnectTablet => 'Connect the children’s tablet';

  @override
  String get todayStartWallDisplay => 'Set up the family display';

  @override
  String get todayStartSetPin => 'Set your PIN';

  @override
  String get todayStartSubscribeFeed => 'Subscribe to the calendar';

  @override
  String get todayStartSchool => 'Add the timetable';

  @override
  String get settingsGettingStarted => 'Getting started';

  @override
  String get settingsGettingStartedSubtitle =>
      'Show the setup card on the Today tab again';

  @override
  String get settingsLicenses => 'Open-source licenses';

  @override
  String get settingsLicensesSubtitle =>
      'The licenses of the software and fonts WuselWall is built from';

  @override
  String get exportFamilyTitle => 'Family';

  @override
  String get exportAction => 'Export data';

  @override
  String get exportExplanation =>
      'All your family\'s data as a file, for example for a move to another server.';

  @override
  String get exportInProgress => 'Exporting data';

  @override
  String get exportPersonalDeviceRequired =>
      'The export works from your own phone only.';

  @override
  String boardHolidayLabel(String name) {
    return 'Public holiday · $name';
  }

  @override
  String get regionSettingTitle => 'Region';

  @override
  String get regionSettingHelp =>
      'Decides which public holidays apply and which school holidays you can import. Choose the canton, state or municipality.';

  @override
  String get regionFieldLabel => 'Region';

  @override
  String get regionFieldEmpty => 'No region chosen';

  @override
  String get regionFieldClear => 'Remove region';

  @override
  String get regionCountryDE => 'Germany';

  @override
  String get regionCountryAT => 'Austria';

  @override
  String get regionCountryCH => 'Switzerland';

  @override
  String get regionCountryLI => 'Liechtenstein';

  @override
  String get regionCountryOther => 'Other country (no region)';

  @override
  String get regionPickCountryTitle => 'Country';

  @override
  String get regionPickRegionTitle => 'Canton or state';

  @override
  String get regionPickSearch => 'Search';

  @override
  String regionPickWholeRegion(String name) {
    return 'All of $name';
  }

  @override
  String regionPickKindOf(String kind, String parent) {
    return '$kind · $parent';
  }

  @override
  String get regionPickDeeperTitle =>
      'Choose more precisely (district or municipality)';

  @override
  String get regionPickDeeperSearch => 'Type a municipality or district';

  @override
  String get regionPickNoMatch => 'Nothing found';

  @override
  String get regionPickLoading => 'Loading regions…';

  @override
  String get regionPickRetry => 'Try again';

  @override
  String get regionPickSkip => 'Continue without a region';

  @override
  String get regionPickEmpty => 'No regions for this country.';

  @override
  String get regionUnavailable =>
      'The region list is not available right now. Check the connection and try again.';

  @override
  String get regionCategoryCanton => 'Canton';

  @override
  String regionNameWithAbbreviation(String name, String abbreviation) {
    return '$name ($abbreviation)';
  }

  @override
  String regionNameTop(String category, String name) {
    return '$category $name';
  }

  @override
  String regionNameDeeper(String name, String category, String parent) {
    return '$name ($category), $parent';
  }

  @override
  String get regionImportAction => 'Import school holidays';

  @override
  String get regionImportNeedsRegion => 'Choose a region for the school first.';

  @override
  String get holidaysImportNeedsHouseholdRegion =>
      'Choose the family\'s region first (Settings → Family).';

  @override
  String get regionImportTitle => 'School holidays';

  @override
  String get regionImportIntro =>
      'Public holidays of the region apply automatically. Here you bring in the school holidays.';

  @override
  String get regionImportSwissHint =>
      'School holidays in Switzerland can differ by municipality. Check the dates.';

  @override
  String get regionImportNone =>
      'No school holidays found for the next 18 months.';

  @override
  String get regionImportAlready => 'already imported';

  @override
  String get regionImportOverlaps => 'overlaps an entry of your own';

  @override
  String get regionImportButton => 'Import';

  @override
  String regionImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count holidays imported',
      one: '1 holiday imported',
      zero: 'No holidays imported',
    );
    return '$_temp0';
  }

  @override
  String get regionImportAttribution => 'Data: OpenHolidays API · ODbL';

  @override
  String get regionImported => 'imported';

  @override
  String get extCalTitle => 'External calendars';

  @override
  String get extCalSettingsSubtitle =>
      'Club fixtures, bin collection and more in the family calendar';

  @override
  String get extCalEmpty =>
      'No calendar subscribed yet. A subscription brings outside appointments into the family calendar, such as a club’s fixture list.';

  @override
  String get extCalNew => 'Subscribe to a calendar';

  @override
  String get extCalNewTitle => 'New calendar';

  @override
  String get extCalEditTitle => 'Edit calendar';

  @override
  String get extCalEdit => 'Edit';

  @override
  String get extCalNameLabel => 'Name';

  @override
  String get extCalNameHint => 'e.g. FC fixtures';

  @override
  String get extCalNameRequired => 'Give the calendar a name.';

  @override
  String get extCalUrlLabel => 'Address (ICS)';

  @override
  String get extCalUrlHelp =>
      'The address the calendar is published at, usually ending in .ics. Examples: your town’s bin collection calendar, a club’s fixture list. webcal:// addresses work too.';

  @override
  String get extCalUrlInvalid =>
      'That does not look like a web address (https://…).';

  @override
  String get extCalColourLabel => 'Colour';

  @override
  String extCalColourOption(int number) {
    return 'Colour $number';
  }

  @override
  String get extCalMembersLabel => 'Who?';

  @override
  String get extCalMembersHelp =>
      'Without a choice, the calendar is for the whole family.';

  @override
  String get extCalMembersWhole => 'Whole family';

  @override
  String get extCalShowOnBoard => 'Show on the kitchen display';

  @override
  String get extCalShowOnBoardHelp =>
      'Its appointments appear as key appointments on the kitchen display’s week board.';

  @override
  String extCalDeleteConfirm(String name) {
    return '“$name” and all its appointments will be removed.';
  }

  @override
  String get extCalDeleted => 'Calendar removed.';

  @override
  String get extCalRefreshNow => 'Refresh now';

  @override
  String extCalRefreshed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appointments loaded',
      one: '1 appointment loaded',
      zero: 'No appointments found',
    );
    return '$_temp0';
  }

  @override
  String get extCalNotModified => 'No changes since the last fetch.';

  @override
  String get extCalRecent =>
      'Fetched a moment ago. Try again in a few minutes.';

  @override
  String extCalRefreshFailed(String reason) {
    return 'The calendar could not be loaded: $reason';
  }

  @override
  String get extCalStatusPaused => 'Paused';

  @override
  String get extCalStatusNever => 'Loading for the first time …';

  @override
  String extCalStatusUpdated(String when) {
    return 'Updated $when';
  }

  @override
  String get extCalReadOnlyHint =>
      'Only parents can subscribe to calendars or change them.';

  @override
  String get extCalErrUnreachable => 'The address cannot be reached right now.';

  @override
  String get extCalErrTimeout => 'The address answers too slowly.';

  @override
  String get extCalErrForbiddenHost => 'This address is not allowed.';

  @override
  String get extCalErrTooLarge => 'The calendar is too large (over 2 MB).';

  @override
  String get extCalErrNotIcs => 'That is not a calendar (ICS).';

  @override
  String get extCalErrHttp404 => 'Address not found (404).';

  @override
  String extCalErrHttp(int status) {
    return 'The address answers with error $status.';
  }

  @override
  String get extCalErrInternal =>
      'Something went wrong on the server. Try again later.';

  @override
  String get extCalErrDb => 'The appointments could not be stored.';

  @override
  String get extCalErrUnknown => 'The fetch did not work.';

  @override
  String get extCalErrInvalid =>
      'The calendar does not fit: check the name and colour.';

  @override
  String get extCalErrUrlInvalid =>
      'This address cannot be saved. It must start with https://.';

  @override
  String get extCalErrNotFound => 'This calendar no longer exists.';

  @override
  String get extCalImportedNote =>
      'Subscribed calendar — changes come from the source';

  @override
  String extCalFromCalendar(String name) {
    return 'From $name';
  }

  @override
  String get extCalAllDay => 'All day';

  @override
  String get extCalSheetTitle => 'Appointment from a subscription';

  @override
  String get extCalSettingsRefreshHint =>
      'The server fetches each calendar about once an hour.';

  @override
  String get extCalActive => 'Active';

  @override
  String get extCalUrlLoading => 'Loading the address';

  @override
  String get shoppingNavLabel => 'Shopping';

  @override
  String get scheduleNavLabel => 'School';

  @override
  String get scanHint =>
      'Hold the camera over the QR code on the other device.';

  @override
  String get scanCameraDenied =>
      'WuselWall has no access to the camera, so it cannot scan the code. Allow the camera in the system settings, or type the code instead.';

  @override
  String get scanCameraUnavailable =>
      'This device has no camera that WuselWall can use. Type the code instead.';

  @override
  String get scanWebUnsupported =>
      'This browser cannot scan QR codes. Type the code instead.';

  @override
  String get scanTypeCode => 'Type the code';

  @override
  String get feedSubTitle => 'Include outside calendars';

  @override
  String get feedSubHelp =>
      'Events from imported calendars (for example a club or the bin collection) also appear in this subscription.';

  @override
  String get feedSubSummary => 'Outside calendars';

  @override
  String get boardNextWeek => 'Next week';

  @override
  String get boardThisWeek => 'This week';

  @override
  String get boardNextWeekUnavailable => 'Next week can’t be loaded right now';

  @override
  String boardMemberDay(String name, String date) {
    return '$name, $date';
  }

  @override
  String get reminderStartLabel => 'Turn on reminders';

  @override
  String reminderMorningEventsAndTasks(int events, int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      events,
      locale: localeName,
      other: '$events appointments',
      one: '1 appointment',
    );
    String _temp1 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks chores',
      one: '1 chore',
    );
    return 'Today: $_temp0, $_temp1';
  }

  @override
  String reminderMorningEventsOnly(int events) {
    String _temp0 = intl.Intl.pluralLogic(
      events,
      locale: localeName,
      other: '$events appointments',
      one: '1 appointment',
    );
    return 'Today: $_temp0';
  }

  @override
  String reminderMorningTasksOnly(int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks chores',
      one: '1 chore',
    );
    return 'Today: $_temp0';
  }

  @override
  String reminderMorningApprovals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count approvals waiting',
      one: '1 approval waiting',
    );
    return '$_temp0';
  }

  @override
  String get reminderMorningNoEvents => 'Nothing is scheduled today.';

  @override
  String reminderMorningFirst(String time, String title) {
    return 'First up at $time: $title';
  }

  @override
  String reminderMorningAllDay(String title) {
    return 'All day: $title';
  }

  @override
  String reminderEventBody(String time) {
    return 'Starts at $time';
  }

  @override
  String reminderEventBodyAhead(int days, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'In $days days at $time',
      one: 'Tomorrow at $time',
    );
    return '$_temp0';
  }

  @override
  String reminderEventBodyAheadAllDay(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'In $days days, all day',
      one: 'Tomorrow, all day',
    );
    return '$_temp0';
  }

  @override
  String get reminderStatusOn =>
      'This phone shows notifications from WuselWall.';

  @override
  String get reminderStatusOff =>
      'This phone does not show notifications from WuselWall yet.';

  @override
  String get reminderStatusUnavailable =>
      'This device cannot show notifications.';

  @override
  String get reminderEnableAction => 'Turn on notifications';

  @override
  String get reminderDeniedNote =>
      'Without permission this phone shows nothing. You can give it in the system settings.';

  @override
  String get pairFrontDoorAction => 'Connect a shared tablet';

  @override
  String get pairTitle => 'Connect this device';

  @override
  String get pairScanHint => 'Open WuselWall on your phone and scan this code.';

  @override
  String get pairCodeHint =>
      'Or on the phone: Settings → Devices → Connect a device, then type the code.';

  @override
  String get pairQrLabel => 'QR code to connect this device';

  @override
  String get pairWaiting => 'Waiting for approval …';

  @override
  String pairConnected(String household) {
    return 'Connected to $household';
  }

  @override
  String get pairOldCodeLink => 'I have a code from a phone (older version)';

  @override
  String get pairConnectAction => 'Connect a device';

  @override
  String get pairOldCodeAction => 'Create a code for an older device';

  @override
  String get pairEntryBody =>
      'Scan the code the new device shows, or type it in.';

  @override
  String get pairCodeField => 'Code from the new device';

  @override
  String get pairNext => 'Next';

  @override
  String get pairReviewBody => 'This is the code of the device to connect.';

  @override
  String get pairConfirmHint =>
      'Only confirm if you can see this device in front of you.';

  @override
  String get pairKindLabel => 'What kind of device is this?';

  @override
  String get pairKindWall => 'Wall display';

  @override
  String get pairKindKid => 'Children\'s tablet';

  @override
  String get pairKindFamily => 'Family tablet (also for the wall)';

  @override
  String get pairKindChild => 'A child\'s phone';

  @override
  String get pairChildLabel => 'Which child?';

  @override
  String get pairNameLabel => 'Device name';

  @override
  String get pairDefaultWall => 'Wall display';

  @override
  String get pairDefaultKid => 'Children\'s tablet';

  @override
  String get pairDefaultFamily => 'Family tablet';

  @override
  String pairDefaultChild(String name) {
    return '$name\'s phone';
  }

  @override
  String get pairApproveAction => 'Connect';

  @override
  String get pairApproved => 'Device connected';

  @override
  String get pairOnlyOnPersonal => 'This works only on your own phone.';

  @override
  String get pairPinTitle => 'Set the parent PIN';

  @override
  String get pairPinBody =>
      'The PIN confirms changes on shared devices. Set it once.';

  @override
  String get pairPinConfirm => 'Enter the PIN again';

  @override
  String get pairPinMismatch => 'The PINs do not match. Try again.';

  @override
  String get firstRunKioskTitle => 'Set up the wall display';

  @override
  String get firstRunKioskBody =>
      'Three steps, once on this device. Then it shows the week.';

  @override
  String get firstRunPinTitle => 'Keep the app open';

  @override
  String get firstRunPinIos =>
      'Settings → Accessibility → Guided Access: turn it on. Open WuselWall and press the top button three times quickly.';

  @override
  String get firstRunPinAndroid =>
      'Settings → Security → App pinning (on some devices “Screen pinning”). Open WuselWall, open Recents and tap the pin.';

  @override
  String get firstRunAwakeTitle => 'Keep the screen on';

  @override
  String get firstRunAwakeIos =>
      'Settings → Display & Brightness → Auto-Lock → Never.';

  @override
  String get firstRunAwakeAndroid =>
      'Settings → Display → Screen timeout: the longest setting.';

  @override
  String get firstRunPowerTitle => 'Leave it plugged in';

  @override
  String get firstRunPowerBody =>
      'Keep it on the mains, so it is ready again after a power cut.';

  @override
  String get firstRunDone => 'Done';

  @override
  String get firstRunKidTitle => 'Welcome';

  @override
  String get firstRunKidBody =>
      'Tap your picture, and WuselWall knows who you are.';

  @override
  String get firstRunKidStart => 'Let’s go';

  @override
  String get householdNewTitle => 'New family';

  @override
  String get householdNewFamilyName => 'Family name';

  @override
  String get householdNewYourName => 'Your name';

  @override
  String get householdNewColour => 'Your colour';

  @override
  String householdNewColourOption(String number) {
    return 'Colour $number';
  }

  @override
  String householdNewFamilyPrefill(String name) {
    return 'Family $name';
  }

  @override
  String householdNewDefaults(String timezone, String language) {
    return 'Time zone $timezone · Language $language — from your device';
  }

  @override
  String get householdLanguageDe => 'German';

  @override
  String get householdLanguageEn => 'English';

  @override
  String get householdLanguageFr => 'French';

  @override
  String get householdLanguageEs => 'Spanish';

  @override
  String get householdNewFounderCode => 'Setup key';

  @override
  String get householdNewFounderHelp =>
      'Use the setup key shown when your server was installed, or ask the person who runs it. This is not the code from your sign-in email.';

  @override
  String get householdNewCodeSaved =>
      'Setup key saved from your setup link. You do not need to enter it again.';

  @override
  String get householdSeedExamples =>
      'Start with examples — 5 tasks, 3 rewards';

  @override
  String get householdNewCreate => 'Create family';

  @override
  String get householdNewCreating => 'Creating your family …';

  @override
  String get householdNewInvited => 'I was invited';

  @override
  String get householdInvitedNote => 'Invitations are not available here.';

  @override
  String get householdNewSignOut => 'Sign out';

  @override
  String get householdNewErrNoCode =>
      'This server needs a setup key to create a family. Use the key from the server installation, not your email code.';

  @override
  String get householdNewErrCodeWrong =>
      'This setup key is invalid or has already been used. Ask the person who runs your server for a new setup link or key.';

  @override
  String get householdNewErrRateLimited =>
      'Too many attempts. Wait a few minutes and try again.';

  @override
  String get householdNewStalled =>
      'This is taking longer than usual. Please wait, or sign out and sign in again. Do not create the family a second time.';

  @override
  String get claimTitle => 'Set up your server';

  @override
  String claimLead(String host) {
    return '$host has no family yet. The setup key from its installation lets you found it. Enter the email address that becomes the first parent account.';
  }

  @override
  String claimHeader(String host) {
    return 'Setting up $host';
  }

  @override
  String get claimKeyLabel => 'Setup key';

  @override
  String get claimKeyHelp =>
      'From the server installation: the setup link or QR code carries it. Otherwise ask the person who runs your server.';

  @override
  String get claimChecking => 'Checking the setup key…';

  @override
  String get claimKeyReady =>
      'Setup key accepted. The server is waiting for its family.';

  @override
  String get claimKeyUsed =>
      'This setup key has already been used. Ask the person who runs your server for a new one, or sign in if the family already exists.';

  @override
  String get claimKeyInvalid => 'This setup key is not valid.';

  @override
  String get claimNextCode => 'Next: a code from your email, then your family.';

  @override
  String get claimNextPassword =>
      'Next: a password for your account, then your family.';

  @override
  String get claimHaveAccount => 'I already have an account';

  @override
  String get doorUnclaimedTitle => 'This server has no family yet';

  @override
  String get doorUnclaimedBody =>
      'Whoever installed it has the setup key. With it you found the family; afterwards, others join by invitation.';

  @override
  String get doorUnclaimedAction => 'I have the setup key';

  @override
  String get errSetupKeyRequired =>
      'This server has no family yet. Only the setup key from its installation can create the first account.';

  @override
  String get setupPrivacy => 'Privacy policy';

  @override
  String get householdMembersTitle => 'Who else is in your family?';

  @override
  String householdMembersYou(String name) {
    return '$name (you)';
  }

  @override
  String get householdKindChild => 'Child';

  @override
  String get householdKindAdult => 'Adult';

  @override
  String get householdMembersName => 'Name';

  @override
  String get householdMembersAdd => 'Add a person';

  @override
  String get householdMembersRemove => 'Remove';

  @override
  String get householdMembersDone => 'Done';

  @override
  String get householdMembersSkip => 'Skip';

  @override
  String get householdMembersHelp => 'You can invite adults later.';

  @override
  String get householdFunctionsTitle => 'What should WuselWall do for you?';

  @override
  String get householdFunctionsIntro =>
      'The calendar and Today are always there. Choose what else you need.';

  @override
  String get householdFunctionsLater =>
      'You can change this any time under Settings → Family → Functions.';

  @override
  String get householdFunctionsContinue => 'Continue';

  @override
  String get householdFunctionsSaving => 'Saving …';

  @override
  String get householdFunctionsFailed =>
      'That didn’t work. Try again, or go on and change it later under Settings → Family → Functions.';

  @override
  String get householdFunctionsContinueAnyway => 'Continue anyway';

  @override
  String householdFunctionsAlsoOff(int count, String modules, String required) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$modules need $required and are now off too.',
      one: '$modules needs $required and is now off too.',
    );
    return '$_temp0';
  }

  @override
  String householdFunctionsAlsoOn(int count, String module, String required) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$module needs $required, so those are on now too.',
      one: '$module needs $required, so that is on now too.',
    );
    return '$_temp0';
  }

  @override
  String householdDeviceLabel(String owner, String device) {
    return '$owner $device';
  }

  @override
  String get householdDeviceIphone => 'iPhone';

  @override
  String get householdDeviceAndroid => 'Android phone';

  @override
  String get householdDeviceBrowser => 'browser';

  @override
  String get householdDeviceComputer => 'computer';

  @override
  String get emailContinue => 'Continue';

  @override
  String get emailSendCode => 'Send code';

  @override
  String get signInAccountTitle => 'Your account';

  @override
  String get signInCodeLead =>
      'We’ll send a 6-digit code to your email address. New here? The code creates your account. Already have one? The code signs you in.';

  @override
  String get signInCodeLeadUnclaimed =>
      'We’ll send a 6-digit code to your email address to sign you in. A new account needs the setup key first.';

  @override
  String get signInPasswordLead =>
      'For accounts that already have a password. No password yet, or forgot it? Use an email code instead.';

  @override
  String get passwordSignInLeadUnclaimed =>
      'For accounts that already exist. A new account needs the setup key first.';

  @override
  String get signInMethodReady => 'Your account is ready.';

  @override
  String get emailHavePassword => 'Sign in with a password';

  @override
  String get emailWrongCredentials => 'Email or password is incorrect.';

  @override
  String get emailUseCodeInstead => 'Use an email code instead';

  @override
  String get emailOffline => 'No connection – signing in by email needs one.';

  @override
  String get emailRequired => 'Enter your email address.';

  @override
  String get emailInvalid => 'Enter a valid email address.';

  @override
  String get passwordRequired => 'Enter your password.';

  @override
  String get emailSendingCode => 'Sending code…';

  @override
  String get signInProgress => 'Signing in…';

  @override
  String get emailCodeTitle => 'Code from the email';

  @override
  String emailCodeSent(String email) {
    return 'We sent a 6-digit code to $email. Enter it here within 10 minutes.';
  }

  @override
  String get emailCodeFieldLabel => 'Six-digit code';

  @override
  String get emailCodeWrong =>
      'That code is wrong or has expired. Try again, or ask for a new one.';

  @override
  String emailCodeResendIn(int seconds) {
    return 'No code? Send again (in $seconds s)';
  }

  @override
  String get emailCodeResend => 'No code? Send again';

  @override
  String get emailCodeSpam => 'Check your spam folder.';

  @override
  String get emailCodeResent => 'A new code is on its way.';

  @override
  String get emailCodeOtherMethod => 'Choose another way';

  @override
  String get emailCodeOtherAddress => 'Another email address';

  @override
  String get signInMethodTitle => 'How would you like to sign in next time?';

  @override
  String get signInMethodCode => 'With a code by email — nothing to remember';

  @override
  String get signInMethodPassword => 'With a password';

  @override
  String get passwordStrengthShort => 'Still too short';

  @override
  String get passwordStrengthWeak => 'Weak';

  @override
  String get passwordStrengthFair => 'Fair';

  @override
  String get passwordStrengthStrong => 'Strong';

  @override
  String get settingsPasswordTitle => 'Password';

  @override
  String get settingsPasswordSet =>
      'Set. You can also sign in with email and password.';

  @override
  String get settingsPasswordNotSet =>
      'Not set. Signing in with an email code still works.';

  @override
  String get passwordSetAction => 'Set password';

  @override
  String get passwordChangeAction => 'Change password';

  @override
  String get passwordSaved => 'Your password is saved.';

  @override
  String get passwordDialogBody =>
      'At least 10 characters. The email code always stays available.';

  @override
  String signInMethodEmailSubtitle(String email) {
    return '$email — always available';
  }

  @override
  String get signInMethodAlwaysAvailable => 'Always available';

  @override
  String get leaveLeaveTile => 'Leave family';

  @override
  String get leaveLeaveExplain =>
      'Your account leaves the family. Your devices sign out. Entries stay with the family; afterwards you can start another family or join one.';

  @override
  String get leaveLeaveBlocked =>
      'Invite a second adult first, or delete the family.';

  @override
  String get leaveLeaveDialogTitle => 'Leave the family?';

  @override
  String get leaveLeaveDialogBody =>
      'You lose access to this family. It stays as it is, and the others stay in it.';

  @override
  String get leaveLeaveConfirm => 'Leave';

  @override
  String get leaveCancel => 'Cancel';

  @override
  String get leaveDeleteTile => 'Delete family';

  @override
  String get leaveDeleteExplain =>
      'The family and all its data are deleted immediately and permanently. All devices sign out. This cannot be undone.';

  @override
  String get leaveDeleteDialogTitle => 'Delete the family?';

  @override
  String get leaveDeleteDialogBody =>
      'All devices sign out, and the family is permanently deleted with all its data.';

  @override
  String leaveDeleteNameLabel(String name) {
    return 'Type ‘$name’ to confirm';
  }

  @override
  String get leaveDeleteNext => 'Next';

  @override
  String get leaveDeleteWordTitle => 'Delete for good?';

  @override
  String get leaveDeleteWordBody =>
      'The family and all its data are deleted immediately and permanently. Nobody can restore them, not even a parent. Export the data first if you want to keep it.';

  @override
  String get leaveDeleteWord => 'DELETE';

  @override
  String leaveDeleteWordLabel(String word) {
    return 'Type $word to delete the family for good';
  }

  @override
  String get leaveDeleteConfirm => 'Delete family';

  @override
  String leaveDeletedTitle(String family, String date) {
    return '$family will be deleted for good on $date';
  }

  @override
  String get leaveDeletedBodyGuardian =>
      'You can restore the family. All data is still there. This phone becomes the family\'s phone again; the other devices sign in again.';

  @override
  String get leaveDeletedBodyMember =>
      'Only a parent can restore the family. You can also start afresh; then your account leaves this family.';

  @override
  String get leaveRestore => 'Restore';

  @override
  String get leaveStartAfresh => 'Start afresh';

  @override
  String get leaveStartAfreshHint =>
      'Your account leaves the deleted family, and you start a new one.';

  @override
  String get leaveErrConfirmName => 'The name does not match.';

  @override
  String get leaveErrHouseholdDeleted => 'This family has been deleted.';

  @override
  String get leaveErrRestoreExpired => 'This family can no longer be restored.';

  @override
  String get leaveErrNotDeleted => 'This family is not deleted.';

  @override
  String get leaveErrAdultRequired => 'Only adults have their own account.';

  @override
  String get leaveErrAlreadyInHousehold =>
      'This account already belongs to a family.';

  @override
  String get inviteDoorAction => 'I have an invitation code';

  @override
  String get inviteCodeTitle => 'Invitation';

  @override
  String get inviteCodeBody =>
      'Enter the code, or paste the link you were sent.';

  @override
  String get inviteCodeLabel => 'Code or link';

  @override
  String get inviteCheckAction => 'Check invitation';

  @override
  String get inviteCodeInvalidFormat =>
      'That is neither an invitation code nor a WuselWall link.';

  @override
  String get inviteCodeEmpty => 'Enter the code or link.';

  @override
  String get inviteNoLonger =>
      'This invitation is no longer valid. Ask the person who invited you for a new one.';

  @override
  String get inviteRateLimited =>
      'Too many attempts. Wait a few minutes and try again.';

  @override
  String inviteBanner(String inviter, String household) {
    return '$inviter has invited you to $household';
  }

  @override
  String inviteBannerNoInviter(String household) {
    return 'You are invited to $household';
  }

  @override
  String get inviteRoleLineGuardian =>
      'As a parent you see everything and approve rewards.';

  @override
  String get inviteRoleLineMember =>
      'As another adult you tick off tasks, without approving rewards.';

  @override
  String get inviteContinue => 'Continue to sign-in';

  @override
  String get inviteJoin => 'Join';

  @override
  String get inviteNewFamilyInstead => 'Start my own family';

  @override
  String inviteJoinTitle(String name, String household) {
    return 'You are $name in $household';
  }

  @override
  String get inviteJoinHint =>
      'Your name and colour, as the family sees them. You can change them later in Settings.';

  @override
  String get inviteJoinDecline => 'Don\'t join';

  @override
  String inviteAlreadyIn(String household) {
    return 'You are already in $household.';
  }

  @override
  String inviteAlreadyInTitle(String household) {
    return 'You\'re already in $household';
  }

  @override
  String inviteAlreadyInSame(String household) {
    return 'This invitation is for $household, and you\'re already in it. There\'s nothing more to do.';
  }

  @override
  String get inviteAlreadyInLeaveHint =>
      'An account belongs to one family only. To join, first leave the family you\'re in now; the invitation then carries on.';

  @override
  String get inviteAlreadyInLeaveHintUnknown =>
      'An account belongs to one family only. To join another, first leave the family you\'re in now, then open the invitation again.';

  @override
  String get inviteAlreadyInDevice =>
      'This device already belongs to a family. Open the invitation on the invited person\'s own phone.';

  @override
  String get invitePartnerPickTitle => 'Who would you like to invite?';

  @override
  String get invitePartnerExisting => 'Already in the family, no account yet';

  @override
  String get invitePartnerSomeoneElse => 'Someone else';

  @override
  String get invitePartnerSomeoneElseHint => 'Adds a new adult to the family';

  @override
  String get inviteNothingKept => 'There is no invitation to join any more.';

  @override
  String inviteResultTitle(String name) {
    return 'Invitation for $name';
  }

  @override
  String get inviteResultHint =>
      'The person enters the code in WuselWall, or scans the QR code.';

  @override
  String inviteValidUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get inviteQrLabel => 'QR code of the invitation';

  @override
  String get inviteShare => 'Share';

  @override
  String get inviteDone => 'Done';

  @override
  String inviteShareMessage(
    String household,
    String link,
    String code,
    String server,
  ) {
    return 'Join $household on WuselWall: $link — or enter the code $code in the app, on the server $server.';
  }

  @override
  String get inviteAdultTitle => 'Invite an adult';

  @override
  String get inviteAdultName => 'Name';

  @override
  String get inviteAdultRole => 'Role';

  @override
  String get inviteRoleGuardian => 'Parent';

  @override
  String get inviteRoleMember => 'Other adult';

  @override
  String get inviteRoleGuardianHelp => 'Sees everything and approves rewards.';

  @override
  String get inviteRoleMemberHelp =>
      'Ticks off tasks but does not approve rewards. For an au pair or grandparents.';

  @override
  String get inviteAdultEmail => 'Email (optional)';

  @override
  String get inviteAdultEmailHelp =>
      'With this address the person finds the invitation by itself when signing in.';

  @override
  String get inviteEmailInvalid => 'That does not look like an email address.';

  @override
  String get inviteCreate => 'Create invitation';

  @override
  String get inviteInviteAction => 'Invite';

  @override
  String inviteOpenUntil(String date) {
    return 'Invited · until $date';
  }

  @override
  String get inviteShareAgain => 'Share again';

  @override
  String get inviteWithdraw => 'Withdraw';

  @override
  String get inviteWithdrawn => 'Invitation withdrawn.';

  @override
  String get inviteScanTitle => 'Scan invitation';

  @override
  String get accountDeleteTile => 'Delete account';

  @override
  String get accountDeleteExplain =>
      'Your account and its sign-in methods are deleted, and you are signed out everywhere. Your profile stays in the family with its history.';

  @override
  String get accountDeleteBlocked =>
      'You are the last parent with an account in this family. Invite a second adult first, or delete the family.';

  @override
  String get accountDeleteDialogTitle => 'Delete account?';

  @override
  String get accountDeleteDialogBody =>
      'This cannot be undone. Your sign-in is removed, and your profile stays in the family.';

  @override
  String get accountDeleteConfirm => 'Delete account';

  @override
  String get accountDeleteRefused =>
      'The account could not be deleted. Try again later.';

  @override
  String get accountDeleteReauthTitle => 'Please confirm it is you';

  @override
  String accountDeleteReauthBody(String email) {
    return 'Deleting an account needs a fresh sign-in. We send a code to $email.';
  }

  @override
  String get accountDeleteReauthSend => 'Send code';

  @override
  String get accountDeleteReauthCodeLabel => 'Code from the email';

  @override
  String get accountDeleteReauthConfirm => 'Confirm';

  @override
  String get accountDeleteReauthSignInAgain =>
      'Sign in again first, then you can delete the account.';

  @override
  String get mfaResetAction => 'Reset two-factor';

  @override
  String get mfaResetHint => 'When the authenticator app is lost';

  @override
  String get mfaResetConfirmTitle => 'Reset two-factor?';

  @override
  String mfaResetConfirmBody(String name) {
    return '$name can sign in without a second factor afterwards and set it up again.';
  }

  @override
  String get mfaResetConfirm => 'Reset';

  @override
  String mfaResetDone(String name) {
    return '$name\'s second factor is reset.';
  }

  @override
  String get serverTitle => 'Which server?';

  @override
  String get serverLead =>
      'WuselWall keeps your family\'s data on your family\'s own server. Enter its address, or scan its QR code.';

  @override
  String get serverAddressLabel => 'Server address';

  @override
  String get serverAddressHint => 'e.g. api.example.org';

  @override
  String get serverAddressHelper =>
      'With an invitation: the link, or code and server like K7QM3XRP@api.example.org';

  @override
  String get serverConnect => 'Connect';

  @override
  String get serverScan => 'Scan QR code';

  @override
  String get serverDemo => 'Try it without a server';

  @override
  String get serverDemoHint =>
      'With an example family. Nothing leaves this device.';

  @override
  String get serverHelp =>
      'No server yet? The guide at wuselwall.app/docs shows how to set one up.';

  @override
  String get serverInvalid => 'That is not a server address.';

  @override
  String get serverEmpty => 'Enter the server\'s address.';

  @override
  String get serverUnreachable =>
      'The server does not answer. Is the address right, and are you online?';

  @override
  String get serverNotWuselwall =>
      'There is no WuselWall server at this address.';

  @override
  String get serverTooOld =>
      'This server needs an update. Ask whoever runs it to update WuselWall.';

  @override
  String get serverAppTooOld =>
      'This server needs a newer version of the app. Please update WuselWall.';

  @override
  String get serverLinkWithoutServer =>
      'This link does not say which server it belongs to. Enter the server\'s address above, then the code.';

  @override
  String inviteResultServer(String server) {
    return 'Server: $server';
  }

  @override
  String get linkOtherServerTitle => 'This link belongs to another server';

  @override
  String linkSwitchBody(String host, String current) {
    return 'The link points to $host, but this app is connected to $current. Switch to $host?';
  }

  @override
  String get linkSwitchAction => 'Switch server';

  @override
  String linkOtherServerBody(String host, String current) {
    return 'The link points to $host, but you are signed in on $current. Sign out first (Settings → Change server), then open the link again.';
  }

  @override
  String get serverIncompatibleTitle => 'Server and app don\'t fit together';

  @override
  String get serverChooseOther => 'Choose another server';

  @override
  String get demoBanner => 'Example family: nothing is saved';

  @override
  String get demoExit => 'Exit';

  @override
  String get settingsServer => 'Server';

  @override
  String settingsServerBody(String address) {
    return 'This app talks to $address. Scan this code with the WuselWall app on another device to connect it to the same server.';
  }

  @override
  String get settingsServerSwitch => 'Change server';

  @override
  String get settingsServerSwitchConfirm =>
      'This device will be signed out and forget everything stored on it. Then you can choose another server.';

  @override
  String get setupPhoneTitle => 'Continue on your phone';

  @override
  String get setupPhoneBody =>
      'Open the WuselWall app on your phone, choose this server by scanning the code, then sign in there.';

  @override
  String get shortcutTitle => 'Apps and automations';

  @override
  String get shortcutSettingsSubtitle =>
      'Siri and other automations, each with a key';

  @override
  String get shortcutIntro =>
      'A key lets another app use WuselWall as one person. An automation key, for example for a shortcut with Siri on the iPhone or any other app that can call a web address, reads and adds: it puts things on the shopping list and tells you what is on today, what there is to eat or who has PE tomorrow. It cannot delete or manage anything.';

  @override
  String get shortcutEmpty => 'No keys yet.';

  @override
  String get shortcutKioskNote =>
      'Keys are created on a personal phone, not on the wall display.';

  @override
  String get shortcutNew => 'New key';

  @override
  String get shortcutLabelField => 'Name';

  @override
  String get shortcutLabelHint => 'e.g. iPhone';

  @override
  String get shortcutForWhom => 'For whom?';

  @override
  String get shortcutForWhomHelp =>
      'The shortcut acts as this person: it ticks their tasks and tells their points.';

  @override
  String get shortcutCreate => 'Create key';

  @override
  String shortcutKeyTitle(String name) {
    return 'Key for $name';
  }

  @override
  String shortcutKeyOnce(String name) {
    return 'This key is shown only now. Whoever has it can read and add as $name, so treat it like a password. In Apple’s Shortcuts app it syncs through iCloud.';
  }

  @override
  String get shortcutCopyKey => 'Copy key';

  @override
  String get shortcutAddressLabel => 'Address';

  @override
  String get shortcutCopyAddress => 'Copy address';

  @override
  String get shortcutCopied => 'Copied.';

  @override
  String get shortcutHowTitle => 'How it works';

  @override
  String get shortcutHowSteps =>
      'Any app sends the same request. With Apple Shortcuts, create a shortcut with the action “Get Contents of URL”: the address with /today at the end, and a header “Authorization” with “Bearer ”, a space and the key. Then add “Show Result” or “Speak Text”. The guide at wuselwall.app/docs/en/settings/shortcuts shows every shortcut.';

  @override
  String shortcutLastUsed(String when) {
    return 'Last used: $when';
  }

  @override
  String get shortcutNeverUsed => 'Never used';

  @override
  String shortcutUseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests',
      one: '1 request',
    );
    return '$_temp0';
  }

  @override
  String get shortcutRevoked => 'Revoked';

  @override
  String get shortcutRevokeAction => 'Revoke';

  @override
  String shortcutRevokeConfirm(String label) {
    return 'Revoke “$label”? The shortcut stops working at once.';
  }

  @override
  String get shortcutErrLabel =>
      'Please enter a name of at most 60 characters.';

  @override
  String get shortcutErrLimit =>
      'This person already has ten keys. Please revoke one first.';

  @override
  String get shortcutSectionAutomations => 'Automations';

  @override
  String get shortcutSectionAssistants => 'AI assistants';

  @override
  String get shortcutKindShortcut => 'Automation';

  @override
  String get shortcutKindAssistant => 'AI assistant';

  @override
  String get shortcutKindShortcutHelp =>
      'For Siri and Apple Shortcuts, or any app that can call a web address: it reads and adds, for example to the shopping list.';

  @override
  String get shortcutKindAssistantHelp =>
      'For an AI assistant that speaks MCP, such as Claude: it only reads, and only adults get one.';

  @override
  String get shortcutAssistantLabelHint => 'e.g. Claude on the laptop';

  @override
  String shortcutAssistantKeyOnce(String name) {
    return 'This key is shown only now. With it, an assistant reads the whole family\'s week as $name: appointments, who is away, the children\'s timetables, tasks, meals and the shopping list. What it reads goes to the assistant\'s provider. Treat the key like a password.';
  }

  @override
  String get shortcutAssistantHowSteps =>
      'Add the address as an MCP server in your assistant and send the key as the header “Authorization” with “Bearer ”, a space and the key. The guide at wuselwall.app/docs/en/settings/shortcuts shows how for some assistants.';

  @override
  String get shortcutErrAdultOnly => 'Only adults get a key for an assistant.';

  @override
  String get reminderPackTitle => 'Pack for tomorrow';

  @override
  String reminderPackChild(String name, String items) {
    return '$name: $items';
  }

  @override
  String get settingNotifyPackingTitle => 'Packing reminder the evening before';

  @override
  String get settingNotifyPackingHelp =>
      'At this time your phone says what has to go in the school bag for tomorrow, from the timetables (for example PE kit). Only when there is something to pack.';

  @override
  String get settingNotifyShoppingStartTitle => 'When somebody goes shopping';

  @override
  String get settingNotifyShoppingStartHelp =>
      'When another adult taps Go shopping, you see it on Today, and as a notification while the app is running, so you can still put something on the list. A closed app cannot be reached.';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceSystem => 'Automatic';

  @override
  String get appearanceSystemHelp => 'Light or dark, as set on this device';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get appearanceNightNote =>
      'At night the wall display always shows its night view.';

  @override
  String get appearanceLookLight => 'Light theme';

  @override
  String get appearanceLookDark => 'Dark theme';

  @override
  String get lookFrisch => 'Fresh';

  @override
  String get lookSonnig => 'Sunny';

  @override
  String get lookBlaueStunde => 'Blue hour';

  @override
  String get lookSchiefer => 'Slate';

  @override
  String get lookPflaume => 'Plum';

  @override
  String get lookKakao => 'Cocoa';

  @override
  String get firstLookTitle => 'How should WuselWall look?';

  @override
  String get firstLookHelp =>
      'Only on this device. You can change it at any time under Settings, Appearance.';

  @override
  String get firstLookDone => 'Done';

  @override
  String get languageTitle => 'Language';

  @override
  String get languageSystem => 'Automatic';

  @override
  String languageSystemCurrent(String name) {
    return 'Automatic: $name';
  }

  @override
  String get languageSystemHelp =>
      'The language of this device; German when the app does not have it. German as it is written in your family’s country.';

  @override
  String get languageNameDe => 'Deutsch';

  @override
  String get languageNameDeDe => 'Deutsch (Deutschland)';

  @override
  String get languageNameDeCh => 'Deutsch (Schweiz)';

  @override
  String get languageNameDeAt => 'Deutsch (Österreich)';

  @override
  String get languageNameEn => 'English';

  @override
  String get languageNameFr => 'Français';

  @override
  String get languageNameEs => 'Español';

  @override
  String get settingsViewLabel => 'Which settings to show';

  @override
  String get settingsViewAdvanced => 'Advanced';

  @override
  String get settingsViewMoreHint =>
      'More under Advanced, above. Hidden settings still apply.';

  @override
  String get schoolTimetableNeedsTerm =>
      'The week shown is not in any term yet. Add the term it belongs to, then enter the lessons.';

  @override
  String get schoolTermContinue => 'Save term and continue';

  @override
  String get schoolSetupFirstHint =>
      'Bell times (from 8:00, 45 minutes) and a subject list are proposed. Both can be adjusted afterwards.';

  @override
  String get schoolSetupCreate => 'Add school';

  @override
  String get schoolNextSteps => 'Next steps';

  @override
  String schoolNextStepEnter(String name) {
    return 'Enter $name’s timetable';
  }

  @override
  String get schoolTermProposedHint =>
      'Proposed: the current school year. Adjust the name and dates if your school counts differently.';

  @override
  String schoolYearName(String from, String to) {
    return 'School year $from/$to';
  }

  @override
  String schoolCreateSubject(String name) {
    return 'Add “$name” as a subject';
  }

  @override
  String get schoolImportAction => 'Read in…';

  @override
  String get schoolImportFromText => 'Paste as text';

  @override
  String get schoolImportFromPhoto => 'Scan a photo';

  @override
  String get schoolImportTitle => 'Read in a timetable';

  @override
  String schoolImportProposedBy(String assistant) {
    return 'Proposed by $assistant';
  }

  @override
  String schoolImportLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons',
      one: '1 lesson',
    );
    return '$_temp0';
  }

  @override
  String schoolImportTermNew(String name) {
    return 'Term: $name (will be created)';
  }

  @override
  String schoolImportTermExisting(String name) {
    return 'Term: $name';
  }

  @override
  String schoolImportReplaces(String name, int count) {
    return 'Replaces $name’s existing timetable ($count lessons).';
  }

  @override
  String get schoolImportNewSubjects => 'New subjects';

  @override
  String schoolImportWarnUnmatchedTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons match no bell time and are left out.',
      one: '1 lesson matches no bell time and is left out.',
    );
    return '$_temp0';
  }

  @override
  String schoolImportWarnPeriodsExtended(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The bell times get $count more lessons.',
      one: 'The bell times get 1 more lesson.',
    );
    return '$_temp0';
  }

  @override
  String get schoolImportWarnPeriodsDiffer =>
      'The bell times on the sheet differ from the school’s; the school’s stay.';

  @override
  String schoolImportWarnSchoolDiffers(String name) {
    return 'The sheet names another school: $name.';
  }

  @override
  String get schoolImportApply => 'Apply';

  @override
  String get schoolImportDiscard => 'Discard';

  @override
  String get schoolImportApplied => 'Timetable applied.';

  @override
  String get schoolImportDiscarded => 'Proposal discarded.';

  @override
  String get schoolImportNoChild => 'Add a child under Members first.';

  @override
  String get schoolImportPasteTitle => 'Read in from text';

  @override
  String get schoolImportPasteIntro =>
      'Paste a timetable as JSON in the WuselWall format. You see a preview before anything is saved.';

  @override
  String get schoolImportCopyPrompt =>
      'Copy the instructions for the assistant';

  @override
  String get schoolImportPromptCopied => 'Instructions copied.';

  @override
  String get schoolImportPrompt =>
      'Please read the timetable in the photo and return it as JSON in the format below, with no other text. Days as Mo, Tu, We, Th, Fr; periods as a number (1 = first lesson) or with start and end times; subjects with the short code on the sheet and, if known, the full name. Leave empty cells out. For A and B weeks set week: a or b. After-school care goes under care.';

  @override
  String get schoolImportPasteHint => 'Paste timetable JSON here';

  @override
  String get schoolImportRead => 'Read in';

  @override
  String get schoolImportErrNotJson =>
      'That is not a timetable in the WuselWall format. Paste the complete JSON text.';

  @override
  String get schoolImportErrNoLessons => 'The text contains no lessons.';

  @override
  String get schoolImportErrTooMany =>
      'That is more entries than a timetable can have.';

  @override
  String get schoolImportErrBadLesson =>
      'A lesson has no day, no period or no subject.';

  @override
  String schoolImportErrBadDay(String value) {
    return '“$value” is no weekday.';
  }

  @override
  String schoolImportErrBadTime(String value) {
    return '“$value” is no time of day.';
  }

  @override
  String schoolProposalTitle(String assistant) {
    return 'Proposal from $assistant';
  }

  @override
  String schoolProposalSummary(String name, int count) {
    return 'Timetable for $name, $count lessons';
  }

  @override
  String get schoolProposalReview => 'Review';

  @override
  String get schoolProposalUnreadable =>
      'This proposal has a format this app version cannot read.';

  @override
  String get schoolProposalErrInvalid => 'The proposal has an invalid format.';

  @override
  String get schoolProposalErrLimit =>
      'Five proposals are already waiting. Review or discard them first.';

  @override
  String get schoolProposalErrGone =>
      'This proposal is already settled or has expired.';

  @override
  String get schoolScanIntro =>
      'Your server reads the photo or the PDF; nothing leaves your home. A straight, bright photo of the whole sheet works best; the school\'s PDF is the most exact.';

  @override
  String get schoolScanCamera => 'Take a photo';

  @override
  String get schoolScanPick => 'Choose a photo';

  @override
  String get schoolScanBusy => 'Reading the sheet…';

  @override
  String get schoolScanNotConfigured =>
      'Your server has no text recognition set up. The guide’s “Extras for the server” says how to add it. Until then: read in from text.';

  @override
  String get schoolScanNothingFound =>
      'No timetable was found in the photo. Try a straighter, brighter photo, or read the plan in from text.';

  @override
  String get schoolScanTooLarge => 'The photo is too large (6 MB at most).';

  @override
  String get schoolScanFailed =>
      'The server’s text recognition did not answer. Try again later.';

  @override
  String schoolScanWarnUnplaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count pieces of text fit no cell. Compare the preview with the sheet.',
      one: '1 piece of text fit no cell. Compare the preview with the sheet.',
    );
    return '$_temp0';
  }

  @override
  String get savedMessage => 'Saved.';

  @override
  String get settingsSectionThisDevice => 'This device';

  @override
  String get settingsSectionConnect => 'Sharing and connections';

  @override
  String get settingsMembersHint =>
      'Tap a person to change their name, colour, picture or role. Drag the handle to change the order on the wall.';

  @override
  String get familySettingsSubtitle => 'Name, time zone, data export, delete';

  @override
  String get familySettingsSubtitleBasic => 'Your family\'s name';

  @override
  String get familyTimezone => 'Time zone';

  @override
  String get familyTimezoneHelp => 'The wall and reminders follow this zone.';

  @override
  String get familyTimezoneSearch => 'Search time zone';

  @override
  String get familyLocale => 'Language on the wall';

  @override
  String get familyLocaleHelp =>
      'Public holidays on the wall display are named in this language.';

  @override
  String get familyErrTimezone => 'Unknown time zone.';

  @override
  String get memberColour => 'Colour';

  @override
  String get memberAvatar => 'Picture';

  @override
  String get memberAvatarInitial => 'Initial';

  @override
  String get memberKind => 'Child or adult';

  @override
  String get memberRole => 'Role';

  @override
  String get memberRoleHelp =>
      'Parents see everything and approve rewards. Other adults tick off tasks.';

  @override
  String get memberReadOnlyHint =>
      'Only parents change other people. You can change your own name, colour and picture.';

  @override
  String get memberKioskReadOnly =>
      'Nobody is changed on the wall display. Change names, colours, pictures and birthdays in the app on a phone or tablet.';

  @override
  String get memberInactive => 'No longer with us';

  @override
  String get memberInactiveBody =>
      'Off the wall, the avatar rows and new chores. History and points stay.';

  @override
  String get memberDeactivate => 'No longer with us';

  @override
  String memberDeactivateBody(String name) {
    return '$name disappears from the wall, the avatar rows and new chores. History and points stay, and you can bring the person back here.';
  }

  @override
  String memberDeactivateConfirm(String name) {
    return 'Remove $name from the family\'s screens? History and points stay.';
  }

  @override
  String get memberReactivate => 'Back with us';

  @override
  String memberHasAccountHint(String name) {
    return '$name has an account and leaves the family from their own phone (Settings → Leave family).';
  }

  @override
  String get memberReorderHandle => 'Change order';

  @override
  String get memberErrKindAdult =>
      'A parent, or someone with an account, is an adult.';

  @override
  String get memberErrRoleChild =>
      'A child cannot be a parent. Make the person an adult first.';

  @override
  String get memberErrSelf => 'You cannot remove yourself. Another parent can.';

  @override
  String get memberErrHasAccount =>
      'This person has an account and leaves from their own phone.';

  @override
  String get deviceRename => 'Rename device';

  @override
  String deviceLastSeen(String ago) {
    return 'last active $ago';
  }

  @override
  String get deviceNeverSeen => 'not active yet';

  @override
  String get shoppingEditList => 'Edit list';

  @override
  String get shoppingListDefault => 'Default list';

  @override
  String get shoppingListDefaultHelp =>
      'The wall display writes to the default list.';

  @override
  String get shoppingCategories => 'Categories';

  @override
  String get shoppingCategoriesHelp =>
      'In the order you walk through the shop. Drag the handle to reorder.';

  @override
  String get shoppingCategoryAdd => 'Add category';

  @override
  String get shoppingCategoryRename => 'Rename category';

  @override
  String get shoppingCategoryName => 'Category name';

  @override
  String shoppingCategoryDeleteConfirm(String name) {
    return 'Remove “$name”? Its items stay on the list without a category.';
  }

  @override
  String get shoppingListDelete => 'Delete list';

  @override
  String shoppingListDeleteConfirm(String name) {
    return 'Delete “$name”? Open items move to the default list; its history and tiles are gone.';
  }

  @override
  String get shoppingErrListDefault =>
      'The default list cannot be deleted. Make another list the default first.';

  @override
  String get shoppingErrTileExists => 'A tile with this name already exists.';

  @override
  String get shoppingTileAddEdit => 'Add and edit';

  @override
  String get shoppingTileRename => 'Rename tile';

  @override
  String get shoppingTileForget => 'Don\'t suggest any more';

  @override
  String get shoppingTileForgetHelp => 'The tile goes; the history keeps it.';

  @override
  String shoppingTileForgetConfirm(String name) {
    return 'Remove the tile “$name”? Buying it again brings it back.';
  }

  @override
  String get schoolScanFile => 'Choose a file (PDF or picture)';

  @override
  String get schoolImportPhotoUnavailable => 'Your server can\'t read photos.';

  @override
  String get settingsVersions => 'Versions';

  @override
  String settingsVersionsLine(String app, String server, String api) {
    return 'App $app · Server $server · API $api';
  }

  @override
  String get settingsVersionUnknown => 'unknown';

  @override
  String get settingMemberWuselTitle => 'Wusel';

  @override
  String get settingMemberWuselHelp =>
      'How much Wusel shows up for you. Automatic: lively for children, quiet for adults.';

  @override
  String get settingMemberWuselOutfitTitle => 'Wusel\'s outfit';

  @override
  String get settingMemberWuselOutfitHelp =>
      'What Wusel wears when talking to you. Every outfit is there from the start.';

  @override
  String get settingDeviceWuselTitle => 'Wusel on this device';

  @override
  String get settingDeviceWuselHelp =>
      'How lively Wusel is here while nobody is chosen. A person\'s own setting wins while they are chosen.';

  @override
  String get settingDeviceSoundsTitle => 'Sounds on this device';

  @override
  String get settingDeviceSoundsHelp =>
      'Automatic: off on the wall, on elsewhere. Never at night.';

  @override
  String get settingDeviceSkyTitle => 'Sky in the header';

  @override
  String get settingDeviceSkyHelp =>
      'The header shows a sky that changes with the time of day.';

  @override
  String get settingDevicePixelShiftTitle => 'Protect the screen from burn-in';

  @override
  String get settingDevicePixelShiftHelp =>
      'Moves everything by up to 2 pixels every 10 minutes, for OLED screens that stay on. Automatic: on for the wall.';

  @override
  String get settingAmbienceSeasonTitle => 'Seasons';

  @override
  String get settingAmbienceSeasonHelp =>
      'Blossom, sun, leaves or snowflakes in the sky.';

  @override
  String get settingAmbienceBirthdaysTitle => 'Birthdays';

  @override
  String get settingAmbienceBirthdaysHelp =>
      'Bunting in the person\'s colour and a party hat for Wusel on their birthday.';

  @override
  String get settingAmbienceFerienTitle => 'School holidays';

  @override
  String get settingAmbienceFerienHelp =>
      'A ribbon on the first and the last day of the holidays.';

  @override
  String get settingAmbienceAdventTitle => 'Advent';

  @override
  String get settingAmbienceAdventHelp =>
      'Candles in the header, one more on each of the four Sundays before Christmas.';

  @override
  String get settingAmbienceEasterWesternTitle => 'Easter';

  @override
  String get settingAmbienceEasterWesternHelp =>
      'Eggs in the hills from two days before to two days after Easter Sunday.';

  @override
  String get settingAmbienceEasterOrthodoxTitle => 'Orthodox Easter';

  @override
  String get settingAmbienceEasterOrthodoxHelp =>
      'The same eggs on the Orthodox date, which is calculated for every year.';

  @override
  String get settingAmbienceNewYearTitle => 'New Year\'s Eve';

  @override
  String get settingAmbienceNewYearHelp =>
      'Small fireworks in the night sky on 31 December and 1 January.';

  @override
  String get settingAmbienceChristmasTitle => 'Christmas';

  @override
  String get settingAmbienceChristmasHelp =>
      'A decorated tree on the hill from 24 to 26 December (6 and 7 January where Christmas follows the Orthodox calendar).';

  @override
  String get settingAmbienceStNicholasTitle => 'Saint Nicholas';

  @override
  String get settingAmbienceStNicholasHelp =>
      'A filled boot on 6 December (5 December in the Netherlands).';

  @override
  String get settingAmbienceNationalDayTitle => 'National day';

  @override
  String get settingAmbienceNationalDayHelp =>
      'Your country\'s flag on the hill on its national day, such as 1 August in Switzerland. The country comes from your region.';

  @override
  String get settingHouseholdKidShoppingTitle => 'Shopping for children';

  @override
  String get settingHouseholdKidShoppingHelp =>
      'Children add and tick items on the shopping list. Off: children have no shopping list, and on the tablet for everyone and the wall display it opens only once an adult has tapped their name.';

  @override
  String get settingHouseholdKidCalendarTitle => 'Calendar for children';

  @override
  String get settingHouseholdKidCalendarHelp =>
      'Children see their own appointments for today and the next three days. Off: only today. Until an adult taps their name, the tablet for everyone then has no Calendar tab.';

  @override
  String get settingRitualsCountdownDaysTitle => 'Start looking forward';

  @override
  String get settingRitualsCountdownDaysHelp =>
      'How many days before a birthday, the holidays or a marked event the countdown appears.';

  @override
  String get settingRitualsCountdownReturnTitle =>
      'Count down to a parent\'s return';

  @override
  String get settingRitualsCountdownReturnHelp =>
      '\"Back in 2 sleeps\" when an adult travels for two nights or more.';

  @override
  String get settingMealsWishesTitle => 'Meal wishes';

  @override
  String get settingMealsWishesHelp =>
      'Who may wish for a meal. A wish is never turned down in the app; it waits until it is planned.';

  @override
  String get settingMealsWishesPerWeekTitle => 'Open wishes per person';

  @override
  String get settingMealsWishesPerWeekHelp =>
      'How many wishes each person may have waiting at once.';

  @override
  String get settingTableQuestionTitle => 'Question at the table';

  @override
  String get settingTableQuestionHelp =>
      'A conversation question on the wall and in the app during the meal. It is answered aloud and nothing is recorded.';

  @override
  String get settingTableQuestionLunchTitle => 'Question at lunch';

  @override
  String get settingTableQuestionLunchHelp =>
      'When the question shows at lunch.';

  @override
  String get settingTableQuestionDinnerTitle => 'Question at dinner';

  @override
  String get settingTableQuestionDinnerHelp =>
      'When the question shows at dinner.';

  @override
  String get settingTableQuestionAgeLimitTitle => 'Age limit';

  @override
  String get settingTableQuestionAgeLimitHelp =>
      'Questions follow the children\'s ages, from their birthdays, with one question each when they are far apart. Turn this on to hide questions from an age upwards.';

  @override
  String get settingWeekReviewTitle => 'Our week';

  @override
  String get settingWeekReviewHelp =>
      'When the look back at the week appears. It stays until the next morning.';

  @override
  String get settingValueAuto => 'Automatic';

  @override
  String get settingValueLively => 'Lively';

  @override
  String get settingValueQuiet => 'Quiet';

  @override
  String get settingValueOn => 'On';

  @override
  String get settingValueOff => 'Off';

  @override
  String get settingValueChildren => 'Children';

  @override
  String get settingValueEveryone => 'Everyone';

  @override
  String get settingValueWarmMeal => 'Warm meal';

  @override
  String get settingValueMainMeals => 'Lunch and dinner';

  @override
  String settingUnitFromAge(int age) {
    return 'from age $age';
  }

  @override
  String settingUnitDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get wuselOutfitNone => 'Nothing';

  @override
  String get wuselOutfitParty => 'Party hat';

  @override
  String get wuselOutfitCrown => 'Crown';

  @override
  String get wuselOutfitWizard => 'Wizard hat';

  @override
  String get wuselOutfitWreath => 'Flower wreath';

  @override
  String get wuselOutfitSunglasses => 'Sunglasses';

  @override
  String get wuselOutfitScarf => 'Scarf';

  @override
  String get wuselOutfitHeadphones => 'Headphones';

  @override
  String get wuselOutfitBow => 'Bow';

  @override
  String wuselHelloMorning1(String name) {
    return 'Good morning, $name!';
  }

  @override
  String wuselHelloMorning2(String name) {
    return 'Morning, $name! A new day.';
  }

  @override
  String wuselHelloMorning3(String name) {
    return 'Hello $name, nice that you are up.';
  }

  @override
  String wuselHelloDay1(String name) {
    return 'Hi $name!';
  }

  @override
  String wuselHelloDay2(String name) {
    return 'There you are, $name!';
  }

  @override
  String wuselHelloDay3(String name) {
    return 'Nice to see you, $name.';
  }

  @override
  String wuselHelloEvening1(String name) {
    return 'Good evening, $name!';
  }

  @override
  String wuselHelloEvening2(String name) {
    return 'Evening, $name! What a day.';
  }

  @override
  String wuselHelloEvening3(String name) {
    return 'Hi $name! Time to rest soon.';
  }

  @override
  String wuselHelloNight(String name) {
    return 'Sleep well, $name.';
  }

  @override
  String get wuselFactBirthdayYou => 'Happy birthday!';

  @override
  String wuselFactBirthday(String name) {
    return 'It\'s $name\'s birthday!';
  }

  @override
  String wuselFactFirstLesson(String subject) {
    return 'Today you start with $subject.';
  }

  @override
  String wuselFactTradition(String tradition) {
    return 'Today is $tradition!';
  }

  @override
  String wuselFactMealDinner(String dish) {
    return 'Tonight there\'s $dish.';
  }

  @override
  String wuselFactMealLunch(String dish) {
    return 'For lunch there\'s $dish.';
  }

  @override
  String wuselFactCountdown(String what, String when) {
    return '$what: $when';
  }

  @override
  String wuselBirthdayCheer(String name) {
    return 'Happy birthday, $name!';
  }

  @override
  String get wuselAllDone1 => 'All done. That went well!';

  @override
  String get wuselAllDone2 => 'Everything\'s ticked off. Thank you!';

  @override
  String get wuselAllDone3 => 'Done for today. The house says thanks!';

  @override
  String get wuselAllDone4 => 'Your list is empty. Time to play!';

  @override
  String get wuselRewardSent1 => 'Sent! Your parents will decide.';

  @override
  String get wuselRewardSent2 => 'Your wish is on its way.';

  @override
  String get wuselRewardSent3 => 'Wish sent! Now your parents take a look.';

  @override
  String wuselBadge(String badge) {
    return 'A new badge: $badge!';
  }

  @override
  String get wuselWaiting => 'Just a moment…';

  @override
  String get wuselOffline => 'Hang on, looking for the internet…';

  @override
  String get wuselWallMorning1 => 'Good morning, everyone!';

  @override
  String get wuselWallMorning2 => 'Rise and shine, family!';

  @override
  String get wuselWallMorning3 => 'A new day for all of us.';

  @override
  String wuselWallMemberDone1(String name) {
    return '$name has done everything for today!';
  }

  @override
  String wuselWallMemberDone2(String name) {
    return 'All ticked off, $name. Thanks!';
  }

  @override
  String wuselWallMemberDone3(String name) {
    return '$name\'s tasks are all done today!';
  }

  @override
  String wuselWallTradition1(String name) {
    return 'It\'s $name today!';
  }

  @override
  String wuselWallTradition2(String name) {
    return 'Hooray, today is $name!';
  }

  @override
  String wuselWallTradition3(String name) {
    return 'Good morning! Today is $name.';
  }

  @override
  String get wuselSetupDone => 'That\'s everything set up. Welcome home!';

  @override
  String get wuselHideLine => 'Hide what Wusel says';

  @override
  String get wuselFerienFirst1 =>
      'The holidays start today. Enjoy the time off!';

  @override
  String get wuselFerienFirst2 => 'Holidays! The free days begin today.';

  @override
  String get wuselFerienFirst3 =>
      'First day of the holidays. Enjoy it together!';

  @override
  String get ambienceFerienFirst => 'Holidays!';

  @override
  String get ambienceFerienLast => 'School again tomorrow';

  @override
  String get shoppingEmptyTapTile => 'Nothing on the list yet. Tap a tile.';

  @override
  String get memberBirthday => 'Birthday';

  @override
  String get memberBirthdayHelp =>
      'Shown on the wall on the day, and counted down to before it. For a child it also sets which questions come up at the table.';

  @override
  String get memberBirthdayOptional => 'Birthday (optional)';

  @override
  String get memberBirthdayPick => 'Choose a date';

  @override
  String get memberBirthdayClear => 'Remove the birthday';

  @override
  String countdownBirthdayOf(String name) {
    return '$name\'s birthday';
  }

  @override
  String countdownBirthdayTurns(String name, int age) {
    String _temp0 = intl.Intl.pluralLogic(
      age,
      locale: localeName,
      other: '$name turns $age',
      one: '$name turns 1',
    );
    return '$_temp0';
  }

  @override
  String get countdownBirthdayYou => 'Your birthday';

  @override
  String countdownBirthdayYouTurn(int age) {
    String _temp0 = intl.Intl.pluralLogic(
      age,
      locale: localeName,
      other: 'You turn $age',
      one: 'You turn 1',
    );
    return '$_temp0';
  }

  @override
  String get countdownBirthdayYouToday => 'It\'s YOUR birthday!';

  @override
  String countdownHomecoming(String name) {
    return '$name comes home';
  }

  @override
  String countdownSleeps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more sleeps',
      one: '1 more sleep',
    );
    return '$_temp0';
  }

  @override
  String countdownDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more days',
      one: '1 more day',
    );
    return '$_temp0';
  }

  @override
  String countdownInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count days',
      one: 'in 1 day',
    );
    return '$_temp0';
  }

  @override
  String get countdownTomorrow => 'Tomorrow!';

  @override
  String get countdownToday => 'Today!';

  @override
  String get kidLookingForward => 'Looking forward to';

  @override
  String get todayLookingForward => 'Looking forward';

  @override
  String tripTodayDayOf(int day, int count) {
    return 'Day $day of $count';
  }

  @override
  String tripTodayMore(int count) {
    return '+$count more';
  }

  @override
  String tripTodayPacked(int packed, int total) {
    return '$packed of $total packed';
  }

  @override
  String get tripTodayTodos => 'Still to do';

  @override
  String get tripTodayTonight => 'Tonight';

  @override
  String get tripTodayTomorrow => 'Tomorrow';

  @override
  String get tripTodayNothing => 'Nothing planned today.';

  @override
  String get tripTodayCheckIn => 'Check-in';

  @override
  String get tripTodayCheckOut => 'Check-out';

  @override
  String get tripTodayPickUp => 'Pick-up';

  @override
  String get tripTodayReturn => 'Return';

  @override
  String get tripTodayDeparture => 'Departure';

  @override
  String get tripTodayArrival => 'Arrival';

  @override
  String tripTodayOpen(String title) {
    return 'Open the trip $title';
  }

  @override
  String get tripTodayCall => 'Call';

  @override
  String get tripTodayMap => 'Show on map';

  @override
  String get tripTodayCannotOpen => 'This can\'t be opened here.';

  @override
  String get tripTodayAllTrips => 'All trips';

  @override
  String get tripImportAction => 'Add to trip';

  @override
  String get tripImportTitle => 'Which trip?';

  @override
  String get tripImportIntro =>
      'Every event in the file becomes an entry of the trip, as booked.';

  @override
  String tripImportEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'These $count entries will be added',
      one: 'This entry will be added',
    );
    return '$_temp0';
  }

  @override
  String tripImportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count events in the file are skipped (cancelled or without a start).',
      one: '1 event in the file is skipped (cancelled or without a start).',
    );
    return '$_temp0';
  }

  @override
  String get tripImportNothing => 'No event in this file could be read.';

  @override
  String get tripImportConfirm => 'Add';

  @override
  String tripImportDone(int added, int updated) {
    return '$added added, $updated updated';
  }

  @override
  String get tripImportFallbackTitle => 'Booking';

  @override
  String get tripImportSeveral =>
      'This file holds several events. They can go into a trip.';

  @override
  String get tripCalendarNotice =>
      'This entry belongs to a trip and is changed there.';

  @override
  String get tripCalendarOpen => 'Open trip';

  @override
  String get tripCalendarPlanTitle => 'Plan a trip';

  @override
  String get tripCalendarPlanLine => 'Compare, book, pack';

  @override
  String get settingsServicesTitle => 'Weather and maps';

  @override
  String get settingsServicesSubtitle =>
      'Forecast, places and routes for trips';

  @override
  String get eventIconNone => 'No picture';

  @override
  String get eventIconLabel => 'Picture';

  @override
  String get eventCountdownTitle => 'We are looking forward to it';

  @override
  String get eventCountdownHelp =>
      'Counts down on the wall and on the children\'s tablet.';

  @override
  String get eventTraditionTitle => 'Family tradition';

  @override
  String get eventTraditionHelp =>
      'Something the family does again and again. Always on the wall, with a ribbon.';

  @override
  String get eventTraditionMeal => 'With a meal';

  @override
  String get eventTraditionMealHint => 'e.g. pizza';

  @override
  String get calendarNewTradition => 'New tradition';

  @override
  String get traditionStartersHelp =>
      'Pick one to start with. You can change the day and time next.';

  @override
  String get traditionStarterGameNight => 'Game night';

  @override
  String get traditionStarterPizzaFriday => 'Pizza Friday';

  @override
  String get traditionStarterFilmNight => 'Film night';

  @override
  String get traditionStarterSundayBreakfast => 'Sunday breakfast';

  @override
  String get traditionStarterStoryTime => 'Story time';

  @override
  String get traditionStarterDayOut => 'Day out';

  @override
  String get traditionStarterPizzaMeal => 'Pizza';

  @override
  String get traditionStarterOwn => 'Your own tradition';

  @override
  String get traditionStarterOwnHelp => 'You choose the name, picture and day.';

  @override
  String traditionStarterWhen(String weekday, String time) {
    return 'Every $weekday, $time';
  }

  @override
  String traditionStarterWhenAllDay(String weekday) {
    return 'Every $weekday, all day';
  }

  @override
  String get eventIcon_cake => 'Birthday cake';

  @override
  String get eventIcon_game_die => 'Game';

  @override
  String get eventIcon_pizza => 'Pizza';

  @override
  String get eventIcon_cinema => 'Film';

  @override
  String get eventIcon_croissant => 'Breakfast';

  @override
  String get eventIcon_book => 'Reading';

  @override
  String get eventIcon_hiking => 'Walk';

  @override
  String get eventIcon_beach => 'Holidays';

  @override
  String get eventIcon_plane => 'Trip';

  @override
  String get eventIcon_zoo => 'Zoo';

  @override
  String get eventIcon_tent => 'Camping';

  @override
  String get eventIcon_football => 'Football';

  @override
  String get eventIcon_music => 'Music';

  @override
  String get eventIcon_gift => 'Present';

  @override
  String get eventIcon_balloon => 'Party';

  @override
  String get eventIcon_backpack => 'School';

  @override
  String get eventIcon_swim => 'Swimming';

  @override
  String get eventIcon_ferris => 'Fair';

  @override
  String get eventIcon_house => 'Home';

  @override
  String get eventIcon_broom => 'Cleaning';

  @override
  String get eventIcon_cleaner => 'Cleaner comes';

  @override
  String get eventIcon_doctor => 'Doctor';

  @override
  String get eventIcon_dentist => 'Dentist';

  @override
  String get eventIcon_haircut => 'Hairdresser';

  @override
  String get eventIcon_vet => 'Vet';

  @override
  String get eventIcon_bicycle => 'Cycling';

  @override
  String get eventIcon_ski => 'Skiing';

  @override
  String get eventIcon_dance => 'Dance';

  @override
  String get eventIcon_riding => 'Riding';

  @override
  String get eventIcon_tennis => 'Tennis';

  @override
  String get eventIcon_guitar => 'Guitar';

  @override
  String get eventIcon_laundry => 'Laundry';

  @override
  String get eventIcon_garden => 'Garden';

  @override
  String get eventIcon_car => 'Car';

  @override
  String get eventIcon_work => 'Work';

  @override
  String get eventIcon_shopping => 'Shopping';

  @override
  String get eventIcon_star => 'Special';

  @override
  String get eventIcon_christmas => 'Christmas';

  @override
  String get eventIcon_nikolaus => 'St Nicholas';

  @override
  String get eventIcon_advent => 'Advent';

  @override
  String get eventIcon_easter => 'Easter';

  @override
  String get eventIcon_new_year => 'New Year';

  @override
  String get eventIcon_carnival => 'Carnival';

  @override
  String get eventIcon_halloween => 'Halloween';

  @override
  String get eventIcon_lantern => 'Lantern walk';

  @override
  String get eventIcon_valentine => 'Valentine’s Day';

  @override
  String get eventIcon_wedding => 'Wedding';

  @override
  String get eventIcon_church => 'Church';

  @override
  String get eventIcon_menorah => 'Hanukkah';

  @override
  String get eventIcon_diwali => 'Diwali';

  @override
  String get eventIcon_eid => 'Ramadan and Eid';

  @override
  String get eventIcon_eye => 'Optician';

  @override
  String get eventIcon_vaccine => 'Vaccination';

  @override
  String get eventIcon_hospital => 'Hospital';

  @override
  String get eventIcon_physio => 'Physio';

  @override
  String get eventIcon_talk => 'Talk';

  @override
  String get eventIcon_beauty => 'Beauty';

  @override
  String get eventIcon_repair => 'Repairs';

  @override
  String get eventIcon_office => 'Town hall';

  @override
  String get eventIcon_bank => 'Bank';

  @override
  String get eventIcon_law => 'Lawyer';

  @override
  String get eventIcon_meeting => 'Meeting';

  @override
  String get eventIcon_call => 'Call';

  @override
  String get eventIcon_basketball => 'Basketball';

  @override
  String get eventIcon_skating => 'Skating';

  @override
  String get eventIcon_sled => 'Sledging';

  @override
  String get eventIcon_gymnastics => 'Gymnastics';

  @override
  String get eventIcon_martial_arts => 'Martial arts';

  @override
  String get eventIcon_climbing => 'Climbing';

  @override
  String get eventIcon_running => 'Running';

  @override
  String get eventIcon_yoga => 'Yoga';

  @override
  String get eventIcon_singing => 'Singing';

  @override
  String get eventIcon_piano => 'Piano';

  @override
  String get eventIcon_violin => 'Violin';

  @override
  String get eventIcon_trumpet => 'Trumpet, trombone';

  @override
  String get eventIcon_flute => 'Flute';

  @override
  String get eventIcon_saxophone => 'Saxophone';

  @override
  String get eventIcon_drums => 'Drums';

  @override
  String get eventIcon_accordion => 'Accordion';

  @override
  String get eventIcon_maracas => 'Rhythm';

  @override
  String get eventIcon_party => 'Party';

  @override
  String get eventIcon_toast => 'Drinks';

  @override
  String get eventIcon_graduation => 'Graduation';

  @override
  String get eventIcon_baby => 'Baby';

  @override
  String get eventIcon_ring => 'Engagement';

  @override
  String get eventIcon_flowers => 'Flowers';

  @override
  String get eventIcon_national_day => 'National day';

  @override
  String get eventIcon_lunar_new_year => 'Lunar New Year';

  @override
  String get eventIcon_memorial => 'Funeral';

  @override
  String get eventIcon_harvest => 'Harvest festival';

  @override
  String get eventIcon_pharmacy => 'Pharmacy';

  @override
  String get eventIcon_blood => 'Blood test';

  @override
  String get eventIcon_ear => 'Ear doctor';

  @override
  String get eventIcon_xray => 'X-ray';

  @override
  String get eventIcon_pregnancy => 'Midwife';

  @override
  String get eventIcon_emergency => 'Emergency';

  @override
  String get eventIcon_ortho => 'Orthopaedist';

  @override
  String get eventIcon_post => 'Post office';

  @override
  String get eventIcon_photo => 'Photographer';

  @override
  String get eventIcon_tailor => 'Tailor';

  @override
  String get eventIcon_exam => 'Exam';

  @override
  String get eventIcon_school_trip => 'School trip';

  @override
  String get eventIcon_kindergarten => 'Nursery';

  @override
  String get eventIcon_school => 'Parents’ evening';

  @override
  String get eventIcon_report => 'Report card';

  @override
  String get eventIcon_computer => 'Computer';

  @override
  String get eventIcon_science => 'Science';

  @override
  String get eventIcon_language => 'Language class';

  @override
  String get eventIcon_presentation => 'Presentation';

  @override
  String get eventIcon_deadline => 'Deadline';

  @override
  String get eventIcon_volleyball => 'Volleyball';

  @override
  String get eventIcon_handball => 'Handball';

  @override
  String get eventIcon_table_tennis => 'Table tennis';

  @override
  String get eventIcon_badminton => 'Badminton';

  @override
  String get eventIcon_golf => 'Golf';

  @override
  String get eventIcon_bowling => 'Bowling';

  @override
  String get eventIcon_ice_hockey => 'Ice hockey';

  @override
  String get eventIcon_skateboard => 'Skateboarding';

  @override
  String get eventIcon_sailing => 'Sailing';

  @override
  String get eventIcon_canoe => 'Canoeing';

  @override
  String get eventIcon_boxing => 'Boxing';

  @override
  String get eventIcon_snowboard => 'Snowboarding';

  @override
  String get eventIcon_fishing => 'Fishing';

  @override
  String get eventIcon_horn => 'Horn';

  @override
  String get eventIcon_banjo => 'Banjo';

  @override
  String get eventIcon_djembe => 'Hand drum';

  @override
  String get eventIcon_concert => 'Concert';

  @override
  String get eventIcon_music_theory => 'Sheet music';

  @override
  String get eventIcon_headphones => 'Listening';

  @override
  String get eventIcon_recording => 'Recording';

  @override
  String get eventIcon_bell => 'Bells';

  @override
  String get eventIcon_disco => 'Disco';

  @override
  String get eventIcon_orchestra => 'Orchestra';

  @override
  String get eventIcon_museum => 'Museum';

  @override
  String get eventIcon_playground => 'Playground';

  @override
  String get eventIcon_park => 'Park';

  @override
  String get eventIcon_mountain => 'Mountains';

  @override
  String get eventIcon_boat => 'Boat';

  @override
  String get eventIcon_train => 'Train';

  @override
  String get eventIcon_aquarium => 'Aquarium';

  @override
  String get eventIcon_theme_park => 'Theme park';

  @override
  String get eventIcon_circus => 'Circus';

  @override
  String get eventIcon_farm => 'Farm';

  @override
  String get eventIcon_ice_cream => 'Ice cream';

  @override
  String get eventIcon_art => 'Arts and crafts';

  @override
  String get eventIcon_gaming => 'Video games';

  @override
  String get eventIcon_bonfire => 'Campfire';

  @override
  String get eventIcon_cooking => 'Cooking';

  @override
  String get eventIcon_baking => 'Baking';

  @override
  String get eventIcon_groceries => 'Food shop';

  @override
  String get eventIcon_moving => 'Moving house';

  @override
  String get eventIcon_delivery => 'Delivery';

  @override
  String get eventIcon_recycling => 'Recycling';

  @override
  String get eventIcon_dog => 'Dog';

  @override
  String get eventIcon_babysitter => 'Babysitter';

  @override
  String get eventIcon_diy => 'DIY';

  @override
  String get eventIcon_keys => 'Keys';

  @override
  String get eventIcon_bath => 'Bath time';

  @override
  String get eventIconGroup_family => 'Your recent and frequent';

  @override
  String get eventIconGroup_celebrations => 'Celebrations and holidays';

  @override
  String get eventIconGroup_appointments => 'Appointments';

  @override
  String get eventIconGroup_schoolWork => 'School and work';

  @override
  String get eventIconGroup_sport => 'Sport';

  @override
  String get eventIconGroup_music => 'Music';

  @override
  String get eventIconGroup_outings => 'Outings and free time';

  @override
  String get eventIconGroup_home => 'Home and errands';

  @override
  String get eventIconMore => 'More';

  @override
  String get eventIconMoreTooltip => 'All pictures';

  @override
  String get eventIconChooserTitle => 'Choose a picture';

  @override
  String get eventIconSearchHint => 'Search, e.g. trombone';

  @override
  String eventIconSearchEmpty(String query) {
    return 'No picture matches “$query”.';
  }

  @override
  String get iconProposedFromTitle =>
      'Suggested from the title. Tap a picture to choose another.';

  @override
  String get kidWishTitle => 'Your meal wish';

  @override
  String get kidWishInvite => 'What would you like to eat this week?';

  @override
  String kidWishWaiting(String title) {
    return 'You wished for $title. Your parents will find a day.';
  }

  @override
  String kidWishPlanned(String title, String day) {
    return 'Your wish $title is on $day!';
  }

  @override
  String get kidWishMake => 'Wish';

  @override
  String get kidWishChange => 'Change';

  @override
  String get kidWishSent => 'Your wish is on its way.';

  @override
  String get wishPickerTitle => 'What would you like to eat?';

  @override
  String get wishPickerOwn => 'Something else';

  @override
  String get wishPickerOwnHint => 'e.g. pancakes';

  @override
  String get wishPickerSend => 'Wish for this';

  @override
  String get wishPickerRecipes => 'Our recipes';

  @override
  String get wishPickerSearch => 'Find a recipe';

  @override
  String get wishPickerNoMatch => 'No recipe by that name. Wish for it below.';

  @override
  String get wishPickerIcon => 'Pick a picture';

  @override
  String get mealsWishEarlier => 'from last week';

  @override
  String get mealsWishOlder => 'from a few weeks ago';

  @override
  String get mealsWishMine => 'Make a wish';

  @override
  String get mealsWishMineChange => 'Change my wish';

  @override
  String get mealIcon_pizza => 'Pizza';

  @override
  String get mealIcon_pasta => 'Pasta';

  @override
  String get mealIcon_pancakes => 'Pancakes';

  @override
  String get mealIcon_waffle => 'Waffles';

  @override
  String get mealIcon_burger => 'Burger';

  @override
  String get mealIcon_fries => 'Chips';

  @override
  String get mealIcon_hotdog => 'Hot dog';

  @override
  String get mealIcon_sandwich => 'Sandwich';

  @override
  String get mealIcon_taco => 'Tacos';

  @override
  String get mealIcon_burrito => 'Wrap';

  @override
  String get mealIcon_kebab => 'Kebab';

  @override
  String get mealIcon_curry => 'Curry';

  @override
  String get mealIcon_rice => 'Rice';

  @override
  String get mealIcon_noodles => 'Noodle soup';

  @override
  String get mealIcon_soup => 'Soup or stew';

  @override
  String get mealIcon_paella => 'Paella';

  @override
  String get mealIcon_salad => 'Salad';

  @override
  String get mealIcon_sushi => 'Sushi';

  @override
  String get mealIcon_dumpling => 'Dumplings';

  @override
  String get mealIcon_chicken => 'Chicken';

  @override
  String get mealIcon_fish => 'Fish';

  @override
  String get mealIcon_meat => 'Meat';

  @override
  String get mealIcon_egg => 'Eggs';

  @override
  String get mealIcon_falafel => 'Falafel';

  @override
  String get mealIcon_fondue => 'Fondue';

  @override
  String get mealIcon_pie => 'Pie or quiche';

  @override
  String get mealIcon_cake => 'Cake';

  @override
  String get mealIcon_ice_cream => 'Ice cream';

  @override
  String get mealIcon_bread => 'Bread';

  @override
  String get mealIcon_pretzel => 'Pretzel';

  @override
  String get mealIcon_croissant => 'Croissant';

  @override
  String get mealIcon_potato => 'Potatoes';

  @override
  String get mealIcon_cheese => 'Cheese';

  @override
  String get mealIcon_porridge => 'Porridge';

  @override
  String get mealIcon_vegetables => 'Vegetables';

  @override
  String get mealsWishesTray => 'Wishes';

  @override
  String mealsWishChip(String name, String title) {
    return '$name: $title';
  }

  @override
  String get mealsWishPlan => 'Put on the plan';

  @override
  String mealsWishPlanTitle(String dish) {
    return 'Plan $dish';
  }

  @override
  String get mealsWishRemove => 'Remove the wish';

  @override
  String mealsWishedBy(String name) {
    return '$name\'s wish';
  }

  @override
  String mealsTraditionSuggestion(String meal, String tradition) {
    return 'Plan $meal ($tradition)';
  }

  @override
  String get tableQuestionTitle => 'Question at the table';

  @override
  String get tableQuestionNext => 'Another question';

  @override
  String get tableQuestionAnswer => 'Show the answer';

  @override
  String tableQuestionFrom(String name) {
    return 'Question from $name';
  }

  @override
  String get tableQuestionsManage => 'Our questions';

  @override
  String get tableQuestionAdd => 'Add a question';

  @override
  String get tableQuestionOwnLabel => 'Your question';

  @override
  String get tableQuestionAddHint => 'What would you like to ask at the table?';

  @override
  String get tableQuestionHide => 'Don\'t ask this one again';

  @override
  String get tableQuestionRemove => 'Remove the question';

  @override
  String get tableQuestionsHidden => 'Questions we left out';

  @override
  String get tableQuestionShowAgain => 'Ask again';

  @override
  String get kidWishWithdraw => 'Take back';

  @override
  String get kidWishAnother => 'Wish for another';

  @override
  String get mealsWishSlotFree => 'Nothing planned yet';

  @override
  String get mealsWishReplaceTitle => 'Replace the meal?';

  @override
  String mealsWishReplaceBody(
    String dish,
    String slot,
    String day,
    String wish,
  ) {
    return 'Already planned: $dish ($slot, $day). Plan the wish $wish instead? The cook, the time and the servings stay.';
  }

  @override
  String get mealsWishReplace => 'Replace';

  @override
  String get errSlotTaken => 'Something is already planned for that meal.';

  @override
  String get tableQuestionDismiss => 'Hide for this meal';

  @override
  String get weekReviewTitle => 'Our week';

  @override
  String get weekReviewOpen => 'Look back at our week';

  @override
  String get weekReviewTogether => 'What we did together';

  @override
  String weekReviewChores(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chores done',
      one: '1 chore done',
      zero: 'A week to catch our breath',
    );
    return '$_temp0';
  }

  @override
  String get weekReviewMoments => 'Everyone had a moment';

  @override
  String get weekReviewMeals => 'Yum';

  @override
  String get weekReviewNewRecipe => 'new';

  @override
  String get weekReviewTraditions => 'Our traditions';

  @override
  String get weekReviewNext => 'Next week we look forward to';

  @override
  String get weekReviewCalmAhead => 'A calm week ahead.';

  @override
  String weekReviewCardOf(int index, int count) {
    return 'Card $index of $count';
  }

  @override
  String get weekReviewNextCard => 'Next card';

  @override
  String get weekReviewPreviousCard => 'Previous card';

  @override
  String weekHighlightBadge(String title) {
    return 'New badge: $title';
  }

  @override
  String weekHighlightStreak(String title) {
    return '$title, every day';
  }

  @override
  String get weekHighlightAllDone => 'had a day with everything ticked off';

  @override
  String weekHighlightReward(String title) {
    return 'Reward: $title';
  }

  @override
  String weekHighlightWish(String title) {
    return 'Wish on the table: $title';
  }

  @override
  String weekHighlightCooked(String title) {
    return 'cooked $title';
  }

  @override
  String weekHighlightAttended(String title) {
    return 'was there for $title';
  }

  @override
  String get weekHighlightHelped => 'helped with the chores';

  @override
  String get weekHighlightHere => 'was part of our week';

  @override
  String get settingsGroupPersonalTitle => 'Personal';

  @override
  String get settingsGroupSharedPersonalSubtitle => 'Wusel and sounds for you';

  @override
  String get settingsGroupWallFamilySubtitle =>
      'Family name, region and features';

  @override
  String get settingsGroupPersonalSubtitle => 'Wusel and sounds for you';

  @override
  String get settingsGroupFamilyTitle => 'Family';

  @override
  String get settingsGroupFamilySubtitle =>
      'Name, region, members and the usual week';

  @override
  String get settingsGroupTasksTitle => 'Tasks & rewards';

  @override
  String get settingsGroupTasksShortTitle => 'Tasks';

  @override
  String get settingsGroupTasksSubtitle =>
      'Points, streak jokers and approvals';

  @override
  String get settingsGroupTasksSubtitleBasic => 'Streak jokers and approvals';

  @override
  String get settingsGroupCalendarTitle => 'Calendar & school';

  @override
  String get settingsGroupCalendarShortTitle => 'Calendar';

  @override
  String get settingsGroupCalendarSubtitle =>
      'Events, timetable changes and sharing';

  @override
  String get settingsGroupCalendarSubtitleBasic =>
      'Who may change their own events';

  @override
  String get settingsGroupMealsTitle => 'Meals';

  @override
  String get settingsGroupMealsSubtitle =>
      'Warm meals, meal wishes and care lunch';

  @override
  String get settingsGroupMealsSubtitleBasic => 'Warm meals and meal wishes';

  @override
  String get settingsGroupRitualsTitle => 'Rituals';

  @override
  String get settingsGroupRitualsSubtitle =>
      'Question at the table, our week, countdowns';

  @override
  String get settingsGroupRitualsSubtitleBasic =>
      'Question at the table and our week';

  @override
  String get settingsGroupCelebrationsTitle => 'Celebrations & seasons';

  @override
  String get settingsGroupCelebrationsShortTitle => 'Celebrations';

  @override
  String get settingsGroupCelebrationsSubtitle =>
      'Advent, Easter, New Year, birthdays and the seasons';

  @override
  String get settingsGroupCelebrationsSubtitleBasic =>
      'Advent, Easter and New Year';

  @override
  String get settingsGroupKitchenTitle => 'Kitchen wall';

  @override
  String get settingsGroupKitchenShortTitle => 'Kitchen wall';

  @override
  String get settingsGroupKitchenSubtitle =>
      'Names, the change of week and the parts of the day';

  @override
  String get settingsGroupDevicesTitle => 'Devices';

  @override
  String get settingsGroupDevicesSubtitle =>
      'This device and every device of the family';

  @override
  String get settingsGroupAccountTitle => 'Account & security';

  @override
  String get settingsGroupAccountShortTitle => 'Account';

  @override
  String get settingsGroupAccountSubtitle =>
      'Sign-in, password, two-factor, leaving the family';

  @override
  String get settingsGroupServerTitle => 'Server';

  @override
  String get settingsGroupServerSubtitle =>
      'Address, QR code and changing the server';

  @override
  String get settingsGroupHelpTitle => 'Help & about';

  @override
  String get settingsGroupHelpShortTitle => 'Help';

  @override
  String get settingsGroupHelpSubtitle => 'Getting started, versions, licenses';

  @override
  String get settingsSectionWusel => 'Wusel';

  @override
  String get settingsSectionSound => 'Sound';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsGroupNotificationsShortTitle => 'Notifications';

  @override
  String get settingsSectionTableQuestion => 'Question at the table';

  @override
  String get settingsSectionWeekReview => 'Week review';

  @override
  String get settingsSectionCountdowns => 'Countdowns';

  @override
  String get settingsSectionHolidays => 'Holiday celebrations';

  @override
  String get settingsSectionThroughYear => 'Through the year';

  @override
  String get settingsSectionAllDevices => 'All devices';

  @override
  String get settingsSectionLeave => 'Leave or delete';

  @override
  String get settingsSectionOther => 'Other settings';

  @override
  String get familyProfileTitle => 'Family profile';

  @override
  String get settingsMembersSubtitle =>
      'Names, colours, roles and the order on the wall';

  @override
  String get calendarMonth => 'Month';

  @override
  String get calendarWeekNumberShort => 'Wk';

  @override
  String calendarWeekNumberLabel(int week) {
    return 'Week $week';
  }

  @override
  String calendarMonthMore(int count) {
    return '+$count';
  }

  @override
  String calendarMonthOthers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more appointments',
      one: '1 more appointment',
    );
    return '$_temp0';
  }

  @override
  String calendarMonthFerien(String name) {
    return 'School holidays: $name';
  }

  @override
  String get calendarMonthOpenDay => 'Open the day';

  @override
  String get eventRepeatYearly => 'Yearly';

  @override
  String get eventTemplatesIntro =>
      'Pick a starting point. You can change everything next.';

  @override
  String get eventTemplatesSuggested => 'Often in your family';

  @override
  String get eventTemplatesSaved => 'Your templates';

  @override
  String get eventTemplatesBuiltIn => 'Templates';

  @override
  String get eventTemplatesBuiltInMore => 'More templates';

  @override
  String get eventTemplatesSchool => 'School';

  @override
  String get eventTemplateBlank => 'Start blank';

  @override
  String get eventTemplateBlankHelp => 'Fill in everything yourself';

  @override
  String get eventStarterBirthday => 'Birthday';

  @override
  String get eventStarterGuestDinner => 'Guests for dinner';

  @override
  String get eventStarterPlaydate => 'Playdate';

  @override
  String get eventStarterSportsPractice => 'Sports practice';

  @override
  String get eventStarterDoctor => 'Doctor’s appointment';

  @override
  String get eventStarterCinema => 'Cinema trip';

  @override
  String get eventStarterDayOut => 'Family day out';

  @override
  String get eventStarterHoliday => 'Family holiday';

  @override
  String get eventStarterCleaning => 'Cleaner visit';

  @override
  String get eventStarterParentsEvening => 'Class meeting for parents';

  @override
  String get eventStarterParentTeacherTalk => 'Parent–teacher meeting';

  @override
  String get eventStarterSchoolTrip => 'School trip';

  @override
  String get eventStarterSchoolTest => 'School test';

  @override
  String get eventStarterSchoolParty => 'School fair';

  @override
  String get eventStarterSportsDay => 'School sports day';

  @override
  String get eventTemplateAllDay => 'All day';

  @override
  String eventTemplateDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String eventTemplateHours(int count) {
    return '$count h';
  }

  @override
  String eventTemplateHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String eventTemplateMinutes(int count) {
    return '$count min';
  }

  @override
  String eventTemplateCount(int count) {
    return 'Used $count×';
  }

  @override
  String eventTemplateCountShort(int count) {
    return '$count×';
  }

  @override
  String eventTemplateMenu(String name) {
    return 'More for $name';
  }

  @override
  String get eventTemplateKeep => 'Keep as template';

  @override
  String get eventTemplateHide => 'Don’t suggest again';

  @override
  String get eventTemplateHidden => 'Won’t be suggested again.';

  @override
  String get eventTemplateDelete => 'Delete template';

  @override
  String get eventTemplateDeleted => 'Template deleted.';

  @override
  String get eventSaveAsTemplate => 'Save as template';

  @override
  String get eventTemplateSavedNote => 'Saved as a template.';

  @override
  String get eventTemplateErrLimit =>
      'Your family already has 50 templates. Delete one first.';

  @override
  String get tripListWindows => 'Time windows';

  @override
  String get tripListWindowsHelp => 'When can all of us get away?';

  @override
  String get tripListDiscover => 'Where to?';

  @override
  String get tripListDiscoverHelp => 'Where is it warm and dry then?';

  @override
  String get tripListNewIdea => 'New idea';

  @override
  String get tripListUpcoming => 'Under way and coming up';

  @override
  String get tripListIdeas => 'Ideas';

  @override
  String tripListPast(int count) {
    return 'Past trips ($count)';
  }

  @override
  String get tripListEmptyTitle => 'No trips yet';

  @override
  String get tripListEmpty =>
      'Start with an idea: a place you would like to go, with no dates yet.';

  @override
  String tripListInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count days',
      one: 'Tomorrow',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String tripListDayOf(int day, int total) {
    return 'Day $day of $total';
  }

  @override
  String get tripListNoDates => 'No dates yet';

  @override
  String get tripPageUnavailable => 'Trips are not available here.';

  @override
  String get tripPageNotFound => 'This trip no longer exists.';

  @override
  String get tripPageToList => 'To all trips';

  @override
  String get tripPageMore => 'More';

  @override
  String get tripPageEdit => 'Edit';

  @override
  String get tripPageBackToIdea => 'Back to idea';

  @override
  String get tripPageDelete => 'Delete trip';

  @override
  String tripPageDeleteConfirm(String title) {
    return 'Delete “$title” with its options, plan and lists?';
  }

  @override
  String get tripPageWholeFamily => 'The whole family';

  @override
  String tripPageDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get tripPageChooseDates => 'Choose dates';

  @override
  String get tripPageFindWindow => 'Find a time window';

  @override
  String get tripPageEnterDates => 'Enter dates';

  @override
  String get tripPageChangeDates => 'Change dates';

  @override
  String get tripPageDatesTooLong => 'A trip can last 366 days at most.';

  @override
  String get tripPageFix => 'We’re doing this';

  @override
  String get tripPagePencil => 'Pencil in these dates';

  @override
  String get tripPageDecided => 'Decided. The family can look forward to it.';

  @override
  String get tripPageUnfix => 'Back to planned';

  @override
  String get tripPageCalPlanned => 'In the calendar as a dashed entry.';

  @override
  String get tripPageCalFixed =>
      'In the calendar with a countdown, also on the wall.';

  @override
  String get tripPageTabPlan => 'Plan';

  @override
  String get tripPageTabPack => 'Pack';

  @override
  String get tripPageTabPrepare => 'Prepare';

  @override
  String get tripEditTitle => 'Edit trip';

  @override
  String get tripEditName => 'Name of the trip';

  @override
  String get tripEditNameHint => 'e.g. Sardinia in summer';

  @override
  String get tripEditNameRequired => 'Please give the trip a name.';

  @override
  String get tripEditDestination => 'Destination (optional)';

  @override
  String get tripEditFindPlace => 'Find place';

  @override
  String get tripEditNoPlaces => 'No place found.';

  @override
  String get tripEditPlaceFound => 'Place found';

  @override
  String get tripEditWho => 'Who is travelling?';

  @override
  String get tripEditWholeFamily =>
      'Nobody selected: the whole family travels.';

  @override
  String get tripEditCurrency => 'Currency';

  @override
  String get tripEditCurrencyHelp => 'Three letters, e.g. CHF or EUR';

  @override
  String get tripEditCurrencyInvalid => 'Three letters, please.';

  @override
  String get tripEditNote => 'Note';

  @override
  String tripPlanDay(int number, String date) {
    return 'Day $number · $date';
  }

  @override
  String get tripPlanToday => 'Today';

  @override
  String get tripPlanDayEmpty => 'Nothing planned yet';

  @override
  String tripPlanStayTonight(String title) {
    return 'Night: $title';
  }

  @override
  String get tripPlanRoleCheckIn => 'Check-in';

  @override
  String get tripPlanRoleCheckOut => 'Check-out';

  @override
  String get tripPlanRolePickUp => 'Pick-up';

  @override
  String get tripPlanRoleReturn => 'Return';

  @override
  String get tripPlanRoleDeparture => 'Departure';

  @override
  String get tripPlanRoleArrival => 'Arrival';

  @override
  String get tripPlanRoleStart => 'Start';

  @override
  String get tripPlanRoleEnd => 'End';

  @override
  String get tripPlanUndated => 'Without a date';

  @override
  String get tripPlanOutside => 'Outside the trip’s dates';

  @override
  String get tripPlanNoDatesHint =>
      'Choose dates and the days of the trip appear here, with everything you have chosen.';

  @override
  String get tripPlanChosen => 'Chosen and booked';

  @override
  String get tripPlanOptions => 'Options';

  @override
  String tripPlanOptionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count options',
      one: '1 option',
    );
    return '$_temp0';
  }

  @override
  String tripPlanPriceRange(String low, String high) {
    return '$low to $high';
  }

  @override
  String tripPlanPriceChecked(String date) {
    return 'Price from $date';
  }

  @override
  String tripPlanBookingRef(String ref) {
    return 'Booking $ref';
  }

  @override
  String get tripPlanCompare => 'Compare';

  @override
  String get tripPlanAddOption => 'Add option';

  @override
  String get tripPlanOpenLink => 'Open link';

  @override
  String get tripPlanCall => 'Call';

  @override
  String get tripPlanOpenMap => 'Show on map';

  @override
  String get tripPlanOpenFailed => 'That could not be opened.';

  @override
  String tripInfoSum(String amount) {
    return 'Chosen and booked: $amount';
  }

  @override
  String tripInfoSumAtLeast(String amount) {
    return 'Chosen and booked: at least $amount';
  }

  @override
  String get tripInfoForecast => 'Forecast';

  @override
  String get tripInfoClimate => 'Typical at this time of year';

  @override
  String tripInfoClimateMonth(String month, String tmax, String tmin) {
    return '$month: $tmax° / $tmin°';
  }

  @override
  String tripInfoRainDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rain days',
      one: '1 rain day',
    );
    return '$_temp0';
  }

  @override
  String tripInfoSea(String temp) {
    return 'Sea $temp°';
  }

  @override
  String tripInfoRoute(String time, String km) {
    return 'By car from home: $time, $km km';
  }

  @override
  String tripInfoDurationHM(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String tripInfoDurationM(int minutes) {
    return '$minutes min';
  }

  @override
  String get tripInfoMap => 'Map of the destination';

  @override
  String tripInfoForecastDay(
    String date,
    String weather,
    String tmax,
    String tmin,
  ) {
    return '$date: $weather, $tmax° / $tmin°';
  }

  @override
  String get tripInfoWeatherClear => 'Clear';

  @override
  String get tripInfoWeatherPartly => 'Partly cloudy';

  @override
  String get tripInfoWeatherCloudy => 'Cloudy';

  @override
  String get tripInfoWeatherFog => 'Fog';

  @override
  String get tripInfoWeatherRain => 'Rain';

  @override
  String get tripInfoWeatherSnow => 'Snow';

  @override
  String get tripInfoWeatherStorm => 'Thunderstorm';

  @override
  String tripPackProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get tripPackForAll => 'For everyone';

  @override
  String get tripPackAddHint => 'Add an item';

  @override
  String get tripPackAdd => 'Add';

  @override
  String get tripPackItem => 'Item';

  @override
  String get tripPackEmpty => 'Nothing on the list yet.';

  @override
  String get tripPackRename => 'Rename';

  @override
  String get tripPackRemove => 'Remove';

  @override
  String get tripPackSuggestions => 'Suggestions';

  @override
  String get tripPackSuggestionsHelp =>
      'Choose what to add. What each person needs is added for everyone who travels.';

  @override
  String get tripPackSuggestionsAdd => 'Add to list';

  @override
  String get tripPackLastTime => 'Like last time';

  @override
  String get tripPackLastTimeChoose => 'Copy the list of which trip?';

  @override
  String get tripPackLastTimeNone => 'No other trip has a packing list yet.';

  @override
  String tripPackAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items added.',
      one: '1 item added.',
      zero: 'Everything was already on the list.',
    );
    return '$_temp0';
  }

  @override
  String get tripPackGroupDocuments => 'Documents';

  @override
  String get tripPackGroupHealth => 'Health';

  @override
  String get tripPackGroupElectronics => 'Electronics';

  @override
  String get tripPackGroupClothes => 'Clothes';

  @override
  String get tripPackGroupBeach => 'Beach and sun';

  @override
  String get tripPackGroupKids => 'For the children';

  @override
  String get tripPackStarterPassports => 'Passport or ID';

  @override
  String get tripPackStarterHealthInsuranceCard => 'Health insurance card';

  @override
  String get tripPackStarterBookingConfirmations => 'Booking confirmations';

  @override
  String get tripPackStarterCashAndCards => 'Cash and bank cards';

  @override
  String get tripPackStarterPharmacyBag => 'First-aid kit';

  @override
  String get tripPackStarterRegularMedication => 'Medication';

  @override
  String get tripPackStarterSunscreen => 'Sunscreen';

  @override
  String get tripPackStarterInsectRepellent => 'Insect repellent';

  @override
  String get tripPackStarterChargers => 'Phone chargers';

  @override
  String get tripPackStarterPowerAdapter => 'Travel plug adapter';

  @override
  String get tripPackStarterPowerBank => 'Power bank';

  @override
  String get tripPackStarterHeadphones => 'Headphones';

  @override
  String get tripPackStarterUnderwearSocks => 'Underwear and socks';

  @override
  String get tripPackStarterTshirts => 'T-shirts';

  @override
  String get tripPackStarterTrousersShorts => 'Trousers and shorts';

  @override
  String get tripPackStarterWarmJumper => 'Warm jumper';

  @override
  String get tripPackStarterRainJacket => 'Rain jacket';

  @override
  String get tripPackStarterWalkingShoes => 'Comfortable shoes';

  @override
  String get tripPackStarterSleepwear => 'Sleepwear';

  @override
  String get tripPackStarterSwimwear => 'Swimwear';

  @override
  String get tripPackStarterBeachTowels => 'Beach towel';

  @override
  String get tripPackStarterSunHat => 'Sun hat';

  @override
  String get tripPackStarterSunglasses => 'Sunglasses';

  @override
  String get tripPackStarterCuddlyToy => 'Cuddly toy';

  @override
  String get tripPackStarterKidsGames => 'Games and books for the journey';

  @override
  String get tripPackStarterNappiesWipes => 'Nappies and wipes';

  @override
  String get tripPackStarterJourneySnacks => 'Snacks for the journey';

  @override
  String get tripTodoAdd => 'Add to-do';

  @override
  String get tripTodoEdit => 'Edit to-do';

  @override
  String get tripTodoTitleLabel => 'What needs to happen?';

  @override
  String get tripTodoDaysLabel => 'Days before the trip (optional)';

  @override
  String tripTodoDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '1 day before',
      zero: 'On the first day',
    );
    return '$_temp0';
  }

  @override
  String tripTodoDue(String date) {
    return 'By $date';
  }

  @override
  String tripTodoWasDue(String date) {
    return 'Was due $date';
  }

  @override
  String get tripTodoEmpty =>
      'Nothing to prepare yet. Passports, neighbours, the cat: note what has to happen before you leave.';

  @override
  String get tripTodoDone => 'Done';

  @override
  String get passwordSignUpTab => 'New account';

  @override
  String get passwordSignInTab => 'Sign in';

  @override
  String get passwordSignUpAction => 'Create account';

  @override
  String get passwordNoMailHint =>
      'This server sends no email. Choose a password you will remember: if you forget it, a parent in your family can give you a code for a new one.';

  @override
  String get passwordAccountExists =>
      'There is already an account with this address. Sign in with its password.';

  @override
  String get passwordForgot => 'Forgot your password?';

  @override
  String get passwordResetTitle => 'New password';

  @override
  String get passwordResetIntro =>
      'Ask a parent in your family for a code: in the app under Members, at your name, “Reset password”. It works once, for 10 minutes.';

  @override
  String get passwordResetCodeLabel => 'Reset code';

  @override
  String get passwordResetSave => 'Save and sign in';

  @override
  String get errResetCodeExpired => 'This code has expired. Ask for a new one.';

  @override
  String get passwordResetMemberAction => 'Reset password';

  @override
  String passwordResetConfirmTitle(String name) {
    return 'New password for $name?';
  }

  @override
  String passwordResetConfirmBody(String name) {
    return 'You get a code that $name enters on their own device to choose a new password. It works once, for 10 minutes. Hand it over in person.';
  }

  @override
  String get passwordResetConfirm => 'Create code';

  @override
  String passwordResetCodeTitle(String name) {
    return 'Code for $name';
  }

  @override
  String passwordResetCodeHint(String name, String time) {
    return 'On the device of $name: Sign in or create an account → Sign in → Forgot your password? Then the email address, this code and a new password. Valid until $time.';
  }

  @override
  String get settingsPasswordNoMail =>
      'Your family’s server sends no email: you sign in with your address and this password.';

  @override
  String get passwordDialogBodyNoMail =>
      'At least 10 characters. If you forget it, a parent in your family can give you a code for a new one.';

  @override
  String get errEmailNotConfirmed =>
      'This server wants to confirm the address by email but sends none. Ask whoever runs it.';

  @override
  String accountDeleteReauthPasswordBody(String email) {
    return 'Deleting an account needs a fresh sign-in. Enter the password of $email.';
  }

  @override
  String get shoppingModePlan => 'Plan mode';

  @override
  String get shoppingStartShopping => 'Go shopping';

  @override
  String get shoppingAddInStore => 'Add';

  @override
  String get shoppingShopEmpty =>
      'Nothing on the list. Tap “Add” or go back to “Plan”.';

  @override
  String get shoppingSearchClear => 'Clear and close';

  @override
  String shoppingTripTitle(String name, int open) {
    return '$name · $open';
  }

  @override
  String get shoppingItemDone => 'Done';

  @override
  String get shoppingAddOne => 'One more';

  @override
  String get shoppingCategoryAuto => 'Category set automatically from the name';

  @override
  String shoppingCountTimes(int count) {
    return '$count ×';
  }

  @override
  String get shoppingTilePin => 'Pin tile';

  @override
  String get shoppingTileUnpin => 'Unpin tile';

  @override
  String get shoppingTilePinHelp => 'Pinned tiles always come first.';

  @override
  String get shoppingTilePinned => 'Pinned';

  @override
  String get shoppingTileStarter => 'Suggested';

  @override
  String get tripEntryNewTitle => 'Add option';

  @override
  String get tripEntryEditTitle => 'Edit entry';

  @override
  String get tripEntryName => 'Name';

  @override
  String get tripEntryNameRequired => 'Please give it a name.';

  @override
  String get tripEntryMode => 'Type of transport';

  @override
  String tripEntryPrice(String currency) {
    return 'Price ($currency)';
  }

  @override
  String tripEntryPriceFrom(String date) {
    return 'Price from $date';
  }

  @override
  String get tripEntryPriceInvalid => 'Enter an amount such as 840 or 1249.50.';

  @override
  String get tripEntryLink => 'Link';

  @override
  String get tripEntryLinkInvalid =>
      'Use a web address that starts with http:// or https://.';

  @override
  String get tripEntryPasteLink => 'Paste link';

  @override
  String get tripEntryPasteNone => 'There is no web address on the clipboard.';

  @override
  String get tripEntryOpenLink => 'Open link';

  @override
  String get tripEntryOpenFailed => 'That could not be opened.';

  @override
  String get tripEntryMore => 'More details';

  @override
  String get tripEntryLess => 'Fewer details';

  @override
  String get tripEntryDetails => 'Details';

  @override
  String get tripEntryDetailsHint => '1 stop, baggage included';

  @override
  String get tripEntryFrom => 'From';

  @override
  String get tripEntryTo => 'To';

  @override
  String get tripEntryPickUpPlace => 'Pick-up place';

  @override
  String get tripEntryReturnPlace => 'Return place';

  @override
  String get tripEntryStartTransport => 'Departure';

  @override
  String get tripEntryEndTransport => 'Arrival';

  @override
  String get tripEntryStartStay => 'Check-in';

  @override
  String get tripEntryEndStay => 'Check-out';

  @override
  String get tripEntryStartRental => 'Pick-up';

  @override
  String get tripEntryEndRental => 'Return';

  @override
  String get tripEntryStartPlain => 'Start';

  @override
  String get tripEntryEndPlain => 'End';

  @override
  String get tripEntryAddDate => 'Add date';

  @override
  String get tripEntryAddTime => 'Add time';

  @override
  String get tripEntryClearDate => 'Remove date';

  @override
  String get tripEntryClearTime => 'Remove time';

  @override
  String get tripEntryEndBeforeStart => 'The end is before the start.';

  @override
  String get tripEntryCancelUntil => 'Free cancellation until';

  @override
  String get tripEntryAddress => 'Address';

  @override
  String get tripEntryOpenAddress => 'Show on map';

  @override
  String get tripEntryPhone => 'Phone';

  @override
  String get tripEntryCallPhone => 'Call';

  @override
  String get tripEntryBookingRef => 'Booking reference';

  @override
  String get tripEntryNote => 'Note';

  @override
  String get tripEntryState => 'State';

  @override
  String get tripEntryCopy => 'Copy as another option';

  @override
  String get tripEntryCopied => 'Copied. This is the copy.';

  @override
  String get tripEntryDelete => 'Delete entry';

  @override
  String get tripEntryDeleteTitle => 'Delete this entry?';

  @override
  String tripEntryDeleteBody(String title) {
    return '“$title” is removed from the trip and from kept combinations.';
  }

  @override
  String get tripEntryGone => 'This trip no longer exists.';

  @override
  String get tripEntryUnavailable => 'Trips are not available on this device.';

  @override
  String get tripCompareTitle => 'Compare';

  @override
  String get tripCompareUnavailable =>
      'Comparing is not available on this device.';

  @override
  String get tripCompareGone => 'This trip no longer exists.';

  @override
  String tripCompareSection(String kind, int count) {
    return '$kind · $count';
  }

  @override
  String tripCompareStripLabel(String kind) {
    return '$kind, options side by side';
  }

  @override
  String get tripCompareCheapest => 'Cheapest';

  @override
  String tripComparePerNight(String price) {
    return '$price per night';
  }

  @override
  String tripComparePerDay(String price) {
    return '$price per day';
  }

  @override
  String get tripCompareNoPrice => 'No price yet';

  @override
  String tripCompareFromTo(String from, String to) {
    return '$from – $to';
  }

  @override
  String tripCompareRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String tripCompareFreeCancel(String date) {
    return 'Free cancellation until $date';
  }

  @override
  String get tripCompareCancelPassed => 'Free cancellation has passed';

  @override
  String tripCompareTick(String title) {
    return 'Try “$title” in the combination';
  }

  @override
  String get tripCompareEdit => 'Edit';

  @override
  String get tripCompareAdd => 'Add option';

  @override
  String get tripCompareAddTransport => 'Add transport';

  @override
  String get tripCompareAddStay => 'Add accommodation';

  @override
  String get tripCompareAddRental => 'Add rental car';

  @override
  String get tripCompareEmptyTitle => 'No options yet';

  @override
  String get tripCompareEmptyMessage =>
      'Collect flights, accommodation and rental cars here, compare them and try out combinations.';

  @override
  String get tripCompareHint =>
      'Tick one option of each kind, then keep the combination.';

  @override
  String get tripComboSection => 'Kept combinations';

  @override
  String tripComboTotal(String amount) {
    return 'Total $amount';
  }

  @override
  String tripComboTotalAtLeast(String amount) {
    return 'At least $amount';
  }

  @override
  String tripComboNights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nights',
      one: '1 night',
    );
    return '$_temp0';
  }

  @override
  String tripComboDates(String dates, String nights) {
    return '$dates · $nights';
  }

  @override
  String get tripComboNoDates => 'No dates yet';

  @override
  String get tripComboFits => 'Fits together';

  @override
  String tripComboWarningsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things do not fit',
      one: '1 thing does not fit',
    );
    return '$_temp0';
  }

  @override
  String get tripComboShowAll => 'Show all';

  @override
  String get tripComboShowLess => 'Show less';

  @override
  String get tripComboKeep => 'Keep as combination';

  @override
  String tripComboWarnNights(int count, String dates) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nights without accommodation: $dates',
      one: '1 night without accommodation: $dates',
    );
    return '$_temp0';
  }

  @override
  String tripComboWarnRentalNoTransport(String name) {
    return '$name: rental car without any transport';
  }

  @override
  String tripComboWarnRentalBefore(String name) {
    return '$name starts before the arrival';
  }

  @override
  String tripComboWarnRentalAfter(String name) {
    return '$name ends after the departure';
  }

  @override
  String tripComboWarnOverlap(String first, String second, String dates) {
    return '$first and $second overlap: $dates';
  }

  @override
  String tripComboWarnPrice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count options have no price, the total is a minimum',
      one: '1 option has no price, the total is a minimum',
    );
    return '$_temp0';
  }

  @override
  String get tripComboKeepTitle => 'Keep this combination';

  @override
  String get tripComboName => 'Name of the combination';

  @override
  String get tripComboKept => 'Combination kept.';

  @override
  String get tripComboRename => 'Rename';

  @override
  String get tripComboLoad => 'Load into the ticks';

  @override
  String tripComboLoaded(String name) {
    return '“$name” is loaded. Change the ticks and keep it again.';
  }

  @override
  String get tripComboDelete => 'Delete combination';

  @override
  String tripComboDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get tripComboDeleteBody => 'The options themselves stay.';

  @override
  String get tripComboTake => 'Take this one';

  @override
  String tripComboTakeTitle(String name) {
    return 'Take “$name”?';
  }

  @override
  String get tripComboTakeBody =>
      'These become the chosen ones. Other chosen transport, accommodation and rental cars go back to options. Booked ones stay as they are.';

  @override
  String tripComboSetDates(String dates) {
    return 'Also set the trip\'s dates to $dates';
  }

  @override
  String tripComboTaken(int chosen, int released) {
    return 'Chosen: $chosen. Back to options: $released.';
  }

  @override
  String tripComboTakenDates(int chosen, int released) {
    return 'Chosen: $chosen. Back to options: $released. The trip\'s dates are set.';
  }

  @override
  String get settingsGroupShoppingTitle => 'Shopping';

  @override
  String get settingsGroupShoppingSubtitle => 'Learned words';

  @override
  String get settingsSectionLearnedWords => 'Learned words';

  @override
  String get tripWindowsTitle => 'Time windows';

  @override
  String get tripWindowsUnavailable => 'Trips are not available here.';

  @override
  String get tripWindowsIntro =>
      'When could we travel? These are the stretches when everyone who comes along is free.';

  @override
  String get tripWindowsLengthLabel => 'Shortest stay';

  @override
  String get tripWindowsWhoLabel => 'Who travels?';

  @override
  String get tripWindowsWhoHint => 'Nobody selected means everyone.';

  @override
  String tripWindowDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get tripWindowKindLongWeekend => 'Long weekend';

  @override
  String get tripWindowHolidaysFallback => 'Holidays';

  @override
  String tripWindowLeave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count leave days for the adults',
      one: '1 leave day for the adults',
      zero: 'No leave days needed',
    );
    return '$_temp0';
  }

  @override
  String tripWindowPartialBefore(String name, String date) {
    return '$name is free from $date already';
  }

  @override
  String tripWindowPartialAfter(String name, String date) {
    return '$name is still free until $date';
  }

  @override
  String get tripWindowFree => 'Nothing in the way';

  @override
  String get tripWindowConflicts => 'In the way';

  @override
  String get tripWindowTake => 'Take these dates';

  @override
  String get tripWindowTakeHelp => 'Dates of the trip';

  @override
  String get tripWindowTaken => 'The dates are in the trip now.';

  @override
  String get tripWindowWhere => 'Where is it nice then?';

  @override
  String get tripWindowNewTrip => 'New trip in this window';

  @override
  String get tripWindowNewTripTitle => 'New trip';

  @override
  String get tripWindowNewTripLabel => 'Name of the trip';

  @override
  String get tripWindowEmpty =>
      'No free stretch found yet. School holidays come from the region and school settings, and dates can always be entered by hand on a trip.';

  @override
  String get tripWindowEmptyAction => 'Region and school settings';

  @override
  String get tripDiscoverTitle => 'Where to?';

  @override
  String get tripDiscoverUnavailable => 'Trips are not available here.';

  @override
  String get tripDiscoverWhen => 'Time away';

  @override
  String get tripDiscoverChange => 'Change';

  @override
  String get tripDiscoverPickHelp => 'When do you want to go?';

  @override
  String get tripDiscoverWishes => 'Wishes';

  @override
  String get tripDiscoverWishesNone => 'No wishes yet';

  @override
  String tripDiscoverWishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishes',
      one: '1 wish',
    );
    return '$_temp0';
  }

  @override
  String get tripDiscoverAny => 'any';

  @override
  String tripDiscoverDegrees(int degrees) {
    return '$degrees °C';
  }

  @override
  String get tripDiscoverTempMinLabel => 'Days at least';

  @override
  String get tripDiscoverTempMaxLabel => 'Days at most';

  @override
  String get tripDiscoverDry => 'Little rain';

  @override
  String get tripDiscoverSeaLabel => 'Sea at least';

  @override
  String get tripDiscoverTagsLabel => 'Kind of place';

  @override
  String get tripDiscoverTagSea => 'Sea';

  @override
  String get tripDiscoverTagIsland => 'Island';

  @override
  String get tripDiscoverTagMountains => 'Mountains';

  @override
  String get tripDiscoverTagLake => 'Lake';

  @override
  String get tripDiscoverTagCity => 'City';

  @override
  String get tripDiscoverTagCountryside => 'Countryside';

  @override
  String get tripDiscoverTagNorth => 'The North';

  @override
  String get tripDiscoverTagLongHaul => 'Far away';

  @override
  String get tripDiscoverEffortLabel => 'Getting there, at most';

  @override
  String get tripDiscoverEffortNear => 'close by';

  @override
  String get tripDiscoverEffortCar => 'a long drive';

  @override
  String get tripDiscoverEffortShort => 'a short flight';

  @override
  String get tripDiscoverEffortMedium => 'a medium flight';

  @override
  String get tripDiscoverEffortLong => 'far away';

  @override
  String get tripDiscoverNeedsClimate =>
      'With a weather service, WuselWall shows how warm it is. A parent can switch one on.';

  @override
  String get tripDiscoverNeedsHome =>
      'Distances need a home place. A parent can set one.';

  @override
  String get tripDiscoverNeedsHomeInFamily =>
      'Distances need a home place. A parent can set one under Settings → Family.';

  @override
  String get tripDiscoverOpenServices => 'Weather and maps settings';

  @override
  String get tripDiscoverIdea => 'Your idea';

  @override
  String get tripDiscoverKeep => 'Keep as idea';

  @override
  String tripDiscoverKept(String name) {
    return 'Kept as an idea: $name';
  }

  @override
  String get tripDiscoverOpen => 'Open';

  @override
  String tripDiscoverDistance(String km, String effort) {
    return 'about $km km · $effort';
  }

  @override
  String tripDiscoverTemps(int max, int min) {
    return '$max° by day, $min° at night';
  }

  @override
  String tripDiscoverRain(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rain days',
      one: '1 rain day',
    );
    return '$_temp0';
  }

  @override
  String tripDiscoverSun(int hours) {
    return '$hours h of sun a day';
  }

  @override
  String tripDiscoverSea(int temp) {
    return 'Sea $temp°';
  }

  @override
  String get tripDiscoverNoClimate => 'No climate values yet';

  @override
  String get tripDiscoverMisses => 'Misses a wish';

  @override
  String tripDiscoverPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places to go',
      one: '1 place to go',
    );
    return 'Climate values are being loaded: $_temp0';
  }

  @override
  String get tripDiscoverPendingLater =>
      'More values will follow later; the provider only allows a few places a minute.';

  @override
  String get tripDiscoverEmpty =>
      'No place fits these wishes. Loosen one or two.';

  @override
  String get tripDiscoverNote =>
      'These are typical values for the time of year, not a forecast. WuselWall names no hotel, price or connection, and distances are estimates.';

  @override
  String get tripHomeTitle => 'Home';

  @override
  String get tripHomeSettingsTitle => 'Home for trips';

  @override
  String get tripHomeSettingsSubtitle => 'Where distances are counted from';

  @override
  String get tripHomeNotSet => 'Not set';

  @override
  String get tripHomeExplain =>
      'Stored rounded to about a kilometre. It is used for distances and, with a route service, sent to that service.';

  @override
  String get tripHomeSet => 'Set';

  @override
  String get tripHomeChange => 'Change';

  @override
  String get tripHomeForget => 'Forget';

  @override
  String get tripHomeForgetAsk =>
      'Forget the home place? Distances disappear until a new one is set.';

  @override
  String get tripHomeDialogTitle => 'Home place';

  @override
  String get tripHomeName => 'Name of the place';

  @override
  String get tripHomeSearch => 'Search';

  @override
  String get tripHomeNoResults => 'No place found.';

  @override
  String get tripHomeCoordsHint =>
      'Or type the coordinates yourself, with two decimals.';

  @override
  String get tripHomeNoGeocode =>
      'No place search is switched on, so type the coordinates yourself.';

  @override
  String get tripHomeLat => 'Latitude';

  @override
  String get tripHomeLon => 'Longitude';

  @override
  String get tripHomeInvalid =>
      'Between -90 and 90 for latitude, -180 and 180 for longitude.';

  @override
  String get serviceTitle => 'Weather and maps';

  @override
  String get serviceUnavailable => 'Weather and maps are not available here.';

  @override
  String get serviceNoProviders => 'This server offers no providers.';

  @override
  String get serviceIntro =>
      'Everything here is off until you switch it on. Only your server asks a provider, never a phone or the wall. A provider gets the place you look at or search for and your server’s address, nothing about your family.';

  @override
  String get serviceReadOnly => 'A parent can change this.';

  @override
  String get serviceProvidersHeading => 'Providers';

  @override
  String get serviceCostFree => 'Free, no key';

  @override
  String get serviceCostFreeKey => 'Free with your own key';

  @override
  String get serviceCostPaidKey => 'Your own key, may cost';

  @override
  String get serviceCapClimate => 'Typical climate';

  @override
  String get serviceCapForecast => 'Forecast';

  @override
  String get serviceCapGeocode => 'Place search';

  @override
  String get serviceCapRoute => 'Driving time';

  @override
  String get serviceCapMap => 'Map picture';

  @override
  String get serviceReceivesCoordinates => 'the coordinates of a place';

  @override
  String get serviceReceivesSearchText => 'the text you search';

  @override
  String get serviceReceivesHome => 'your home place, rounded';

  @override
  String serviceReceivesLine(String what) {
    return 'It receives: $what';
  }

  @override
  String get serviceWebsite => 'Website';

  @override
  String get serviceGetKey => 'Get a key';

  @override
  String get serviceSwitch => 'Switched on';

  @override
  String get serviceNeedsKeyFirst => 'Needs a key first';

  @override
  String get serviceKeyLabel => 'Key';

  @override
  String get serviceKeyHelp =>
      'Typed once, stored on your server and never shown again.';

  @override
  String get serviceKeySaveOn => 'Save key and switch on';

  @override
  String get serviceKeySave => 'Save key';

  @override
  String serviceKeyStored(String hint) {
    return 'Key stored $hint';
  }

  @override
  String get serviceKeyReplace => 'Replace';

  @override
  String get serviceKeyRemove => 'Remove';

  @override
  String serviceKeyRemoveAsk(String name) {
    return 'Remove the key of $name? The provider is switched off then.';
  }

  @override
  String get serviceTest => 'Test';

  @override
  String get serviceTestOk => 'Works';

  @override
  String get serviceErrorKeyMissing => 'This provider needs a key.';

  @override
  String get serviceErrorUnauthorized => 'The provider refused the key.';

  @override
  String get serviceErrorQuota =>
      'The provider’s allowance is used up for now.';

  @override
  String get serviceErrorTimeout => 'The provider did not answer in time.';

  @override
  String get serviceErrorGeneric => 'The provider did not work this time.';

  @override
  String serviceLastError(String reason) {
    return 'Last call: $reason';
  }

  @override
  String get serviceUsedFor => 'Used for';

  @override
  String get serviceMoveUp => 'Ask earlier';

  @override
  String get serviceMoveDown => 'Ask later';

  @override
  String get serviceOrderHint =>
      'Where several providers offer the same thing, the first one in this order that answers wins.';

  @override
  String serviceCallsToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count calls today',
      one: '1 call today',
    );
    return '$_temp0';
  }

  @override
  String get serviceClosing =>
      'A provider’s terms are yours to accept; some free offers are for private use only. Switching a provider off stops every call to it at once.';

  @override
  String get learnedWordsHelp =>
      'The family learned these words: from now on the item goes into this category. Forget takes a word away again.';

  @override
  String get learnedWordsEmpty =>
      'Nothing learned yet. When someone changes the category of an item, the family remembers the word here.';

  @override
  String learnedWordsMeta(String category, String date) {
    return '$category · $date';
  }

  @override
  String learnedWordsMetaBy(String category, String name, String date) {
    return '$category · by $name, $date';
  }

  @override
  String get learnedWordsForget => 'Forget';

  @override
  String learnedWordsForgetWord(String word) {
    return 'Forget “$word”';
  }

  @override
  String serverCaption(String host) {
    return 'Server: $host';
  }

  @override
  String get serverConfirmTitle => 'Connect to this server?';

  @override
  String get serverConfirmBody =>
      'This is where your family\'s data lives and where you sign in. Only connect if you know this address, for example from your family. If in doubt, cancel and type the address yourself.';

  @override
  String serverConfirmVia(String address) {
    return '$address points to this server.';
  }

  @override
  String serverMovedBody(String host) {
    return 'The server names a new address: $host. The app stays on the old one until you reconnect.';
  }

  @override
  String serverMovedConfirm(String host) {
    return 'Connect to $host? This device signs out, then you sign in there again. Only if you know the server has moved.';
  }

  @override
  String get serverKeyChangedBody =>
      'The server has new connection details for the app. Reconnect so the app uses them.';

  @override
  String get serverMovedAction => 'Reconnect';

  @override
  String get accountMfaRequired =>
      'Confirm the code from your authenticator app first, then try again.';

  @override
  String accountPasswordReauthBody(String email) {
    return 'Changing the password needs a fresh sign-in. We send a code to $email.';
  }

  @override
  String accountPasswordReauthPasswordBody(String email) {
    return 'Changing the password needs a fresh sign-in. Enter the current password of $email.';
  }

  @override
  String accountResetReauthBody(String email) {
    return 'Resetting someone\'s sign-in needs a fresh sign-in of your own. We send a code to $email.';
  }

  @override
  String accountResetReauthPasswordBody(String email) {
    return 'Resetting someone\'s sign-in needs a fresh sign-in of your own. Enter the password of $email.';
  }

  @override
  String accountMfaResetRecent(String name) {
    return 'You reset the two-factor sign-in of $name less than a day ago. Another parent can create the code, or wait a day.';
  }

  @override
  String accountPasswordResetRecent(String name) {
    return 'You created a password code for $name less than a day ago. Another parent can reset the two-factor sign-in, or wait a day.';
  }

  @override
  String get accountPasswordSavedOthersOut =>
      'Password saved. Your other devices have been signed out.';

  @override
  String trustFeedCreatedBy(String name) {
    return 'Created by $name';
  }

  @override
  String get errInvitationRequired =>
      'This server takes only invited people. Ask a parent in the family for an invitation.';

  @override
  String get errTripInvalid =>
      'This trip is not valid. Check the name and the dates.';

  @override
  String get errTripNotFound => 'This trip no longer exists.';

  @override
  String get errTripEntryInvalid =>
      'This entry is not valid. Check the name, the dates and the price.';

  @override
  String get errTripEntryNotFound => 'This entry no longer exists.';

  @override
  String get errTripComboInvalid =>
      'This combination is not valid. Check its name and its entries.';

  @override
  String get errTripComboNotFound => 'This combination no longer exists.';

  @override
  String get errTripCheckInvalid => 'This list item is not valid.';

  @override
  String get errTripCheckNotFound => 'This list item no longer exists.';

  @override
  String get errTripEvent =>
      'The calendar entry of a trip is changed in the trip, not in the calendar.';

  @override
  String get errTripHomeInvalid => 'That home place is not valid.';

  @override
  String get errAdultsOnly => 'Only adults can do that.';

  @override
  String get errServiceInvalid => 'That service setting is not valid.';

  @override
  String get errServiceOff =>
      'This needs a weather or map service. A parent can switch one on in the settings.';

  @override
  String get errServiceKeyMissing =>
      'This service needs a key. A parent can add it in the settings.';

  @override
  String get errServiceLimit =>
      'This service has been asked too often for now. Try again later.';

  @override
  String get errServiceFailed => 'The service did not answer. Try again later.';

  @override
  String get tripsTitle => 'Trips';

  @override
  String get tripStageIdea => 'Idea';

  @override
  String get tripStagePlanned => 'Planned';

  @override
  String get tripStageFixed => 'Decided';

  @override
  String get tripKindTransport => 'Transport';

  @override
  String get tripKindStay => 'Accommodation';

  @override
  String get tripKindRental => 'Rental car';

  @override
  String get tripKindActivity => 'Activity';

  @override
  String get tripKindNote => 'Note';

  @override
  String get tripKindTransportPlural => 'Transport';

  @override
  String get tripKindStayPlural => 'Accommodation';

  @override
  String get tripKindRentalPlural => 'Rental cars';

  @override
  String get tripKindActivityPlural => 'Activities';

  @override
  String get tripKindNotePlural => 'Notes';

  @override
  String get tripModeFlight => 'Flight';

  @override
  String get tripModeTrain => 'Train';

  @override
  String get tripModeCar => 'Car';

  @override
  String get tripModeFerry => 'Ferry';

  @override
  String get tripModeBus => 'Bus';

  @override
  String get tripModeOther => 'Other';

  @override
  String get tripStateOption => 'Option';

  @override
  String get tripStateChosen => 'Chosen';

  @override
  String get tripStateBooked => 'Booked';

  @override
  String accountNoticeMfaResetYou(String name) {
    return '$name reset your two-factor sign-in';
  }

  @override
  String accountNoticeMfaReset(String name, String target) {
    return '$name reset the two-factor sign-in of $target';
  }

  @override
  String accountNoticePasswordResetYou(String name) {
    return '$name created a password code for you';
  }

  @override
  String accountNoticePasswordReset(String name, String target) {
    return '$name created a password code for $target';
  }

  @override
  String get totpSingleGuardianWarning =>
      'You are the only parent with a signed-in account. If you lose access to your authenticator, another parent cannot reset your second factor. Invite a second parent and have them sign in first, or keep a separate backup of your authenticator. Otherwise you will need help from whoever runs your server. Turn on anyway?';

  @override
  String get packItemTile => 'Something to bring';

  @override
  String get packItemTileHelp => 'For one child, on one day';

  @override
  String get packItemAdd => 'Something to bring';

  @override
  String get packItemWho => 'Who brings it';

  @override
  String get packItemWhen => 'When';

  @override
  String get packItemToday => 'Today';

  @override
  String get packItemTomorrow => 'Tomorrow';

  @override
  String get packItemDayAfter => 'Day after tomorrow';

  @override
  String get packItemOtherDay => 'Another day …';

  @override
  String get packItemWhat => 'What';

  @override
  String get packItemWhatHint => 'e.g. gym bag, signed form';

  @override
  String get packItemSave => 'Add';

  @override
  String packItemSaved(String name, String title) {
    return 'Noted for $name: $title';
  }

  @override
  String packItemRemove(String title) {
    return 'Remove $title';
  }

  @override
  String packItemRemoved(String title) {
    return '$title removed';
  }

  @override
  String get errPackItemInvalid =>
      'That can’t be noted: up to 80 characters, for a child of the family, at most 20 things a day.';

  @override
  String get errPackItemNotFound =>
      'This thing to bring is no longer on the list.';

  @override
  String get errPackItemNotYours => 'You can note things only for yourself.';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'What are you looking for?';

  @override
  String get searchIntro =>
      'Finds events, chores and rewards, recipes, items on your shopping lists and settings.';

  @override
  String get searchIntroLocal =>
      'Finds chores and rewards, recipes, items on your shopping lists and settings.';

  @override
  String get searchEventsTitle => 'Search events';

  @override
  String get searchEventsHint => 'Title, place or note';

  @override
  String get searchEventsIntro =>
      'Finds events by title, place and note: coming and past ones, and those from external calendars.';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchNothingFound => 'Nothing found.';

  @override
  String get searchSectionEvents => 'Events';

  @override
  String get searchSectionPast => 'Past events';

  @override
  String get searchSectionTasks => 'Chores and rewards';

  @override
  String get searchKindChore => 'Chore';

  @override
  String get searchKindReward => 'Reward';

  @override
  String get searchEventRepeats => 'Repeats';

  @override
  String get searchMore => 'There are more. Another word narrows it down.';

  @override
  String get settingsSearchHint => 'Search settings';

  @override
  String get tasksFilterChores => 'Filter chores';

  @override
  String get tasksFilterRewards => 'Filter rewards';

  @override
  String searchShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show all $count',
      one: 'Show 1',
    );
    return '$_temp0';
  }

  @override
  String get birthdayListTitle => 'Birthday list';

  @override
  String get birthdayListSubtitle =>
      'Birthdays of grandparents, godparents and friends, with their age';

  @override
  String get birthdayListEmpty =>
      'No birthdays yet. This list holds the birthdays of people outside the family, such as Grandma or a best friend. With the year of birth, the calendar shows the age every year.';

  @override
  String get birthdayListAdd => 'Add birthday';

  @override
  String get birthdayEntryEditTitle => 'Edit birthday';

  @override
  String get birthdayEntryName => 'Name';

  @override
  String get birthdayEntryDay => 'Day';

  @override
  String get birthdayEntryMonth => 'Month';

  @override
  String get birthdayEntryYear => 'Year of birth (if known)';

  @override
  String get birthdayEntryYearHelp =>
      'With the year of birth, the age is shown every year.';

  @override
  String get birthdayEntryYearInvalid => 'A year between 1900 and today';

  @override
  String get birthdayEntryDayInvalid => 'That month has no such day.';

  @override
  String get birthdayEntryNameRequired => 'Please enter a name.';

  @override
  String get birthdayEntryCountdown => 'Countdown to look forward to';

  @override
  String get birthdayEntryCountdownDefault => 'As set for the family';

  @override
  String get birthdayEntryCountdownOn => 'Always';

  @override
  String get birthdayEntryCountdownOff => 'Never';

  @override
  String birthdayEntrySaved(String name) {
    return '$name is on the birthday list';
  }

  @override
  String birthdayEntryRemoved(String name) {
    return '$name removed from the birthday list';
  }

  @override
  String birthdayEntryTurns(int age) {
    return 'turns $age';
  }

  @override
  String get eventMakeBirthday => 'Make it a birthday';

  @override
  String get eventMakeBirthdayHelp =>
      'Goes on the birthday list instead of the calendar, and then shows every year with the age.';

  @override
  String get settingRitualsCountdownBirthdayListTitle =>
      'Countdown for the birthday list';

  @override
  String get settingRitualsCountdownBirthdayListHelp =>
      'Also counts down to the birthdays of the birthday list. Each entry can be set differently.';

  @override
  String get errBirthdayEntryInvalid =>
      'That can’t be saved: a name of up to 80 characters, a day that exists, and a year of birth from 1900.';

  @override
  String get settingsSectionFunctions => 'Functions';

  @override
  String get moduleRitualsName => 'Rituals';

  @override
  String get moduleServicesName => 'Weather and maps';

  @override
  String get moduleAssistantsName => 'Siri and assistants';

  @override
  String get moduleTasksHelp => 'Chores, points and rewards.';

  @override
  String get moduleShoppingHelp => 'Shopping lists and the shopping mode.';

  @override
  String get moduleMealsHelp => 'The meal plan with recipes and ideas.';

  @override
  String get moduleSchoolHelp => 'Timetable, schools and what to bring.';

  @override
  String get moduleTripsHelp => 'Planning, comparing and packing for trips.';

  @override
  String get moduleRitualsHelp =>
      'Table question, weekly review, countdowns and meal wishes.';

  @override
  String get moduleServicesHelp =>
      'Weather, place search, routes and map pictures from providers you switch on.';

  @override
  String get moduleAssistantsHelp =>
      'Siri through Apple Shortcuts and the keys for it.';

  @override
  String get modulePocketMoneyName => 'Pocket money';

  @override
  String get modulePocketMoneyHelp =>
      'An account for each child, with a regular allowance, payouts and a savings goal.';

  @override
  String get settingsGroupPocketMoneyShortTitle => 'Pocket money';

  @override
  String get pocketMoneyMine => 'My pocket money';

  @override
  String get pocketMoneyYouHave => 'You have';

  @override
  String get pocketMoneyBalance => 'Balance';

  @override
  String get pocketMoneyIntro =>
      'You hold the money; the app keeps each child’s account.';

  @override
  String get pocketMoneyNoChildren =>
      'Pocket money is for the children of the family. Add a child to the family first.';

  @override
  String get pocketMoneyNoAccount => 'This account is not here.';

  @override
  String pocketMoneyNext(String amount, String date) {
    return '$amount on $date';
  }

  @override
  String pocketMoneyHas(String name, String amount) {
    return '$name has $amount.';
  }

  @override
  String get pocketMoneyToAccount => 'Open account';

  @override
  String get pocketMoneyAmount => 'Amount';

  @override
  String get pocketMoneyAmountMissing => 'Enter an amount.';

  @override
  String get pocketMoneyAllowance => 'Regular amount';

  @override
  String get pocketMoneyRuleNone => 'No regular amount yet.';

  @override
  String get pocketMoneyRuleSet => 'Set a regular amount';

  @override
  String get pocketMoneyRuleChange => 'Change';

  @override
  String get pocketMoneyRulePause => 'Pause';

  @override
  String get pocketMoneyRuleResume => 'Resume';

  @override
  String get pocketMoneyRulePaused => 'Paused';

  @override
  String pocketMoneyRulePausedLine(String rule) {
    return '$rule · paused';
  }

  @override
  String pocketMoneyRuleNextLine(String rule, String date) {
    return '$rule · next on $date';
  }

  @override
  String pocketMoneyRuleWeekly(String amount, String weekday) {
    return '$amount every $weekday';
  }

  @override
  String pocketMoneyRuleMonthly(String amount, int day) {
    return '$amount on day $day of every month';
  }

  @override
  String pocketMoneyRuleMonthlyLast(String amount) {
    return '$amount on the last day of every month';
  }

  @override
  String pocketMoneyRuleTitle(String name) {
    return 'Regular amount for $name';
  }

  @override
  String get pocketMoneyRuleWeeklyLabel => 'Weekly';

  @override
  String get pocketMoneyRuleMonthlyLabel => 'Monthly';

  @override
  String get pocketMoneyRuleMonthDay => 'Day of the month';

  @override
  String pocketMoneyRuleDayOfMonth(int day) {
    return 'Day $day';
  }

  @override
  String get pocketMoneyRuleLastDay => 'Last day of the month';

  @override
  String get pocketMoneyRuleStarts => 'Starts on';

  @override
  String pocketMoneyRuleStartsHelp(String name) {
    return 'Not before today. What $name has until then is the starting balance.';
  }

  @override
  String get pocketMoneyRuleStartedHelp =>
      'The start stays as it is unless you choose a new one.';

  @override
  String get pocketMoneyRuleSaved => 'Saved.';

  @override
  String pocketMoneyRuleSavedNext(String date) {
    return 'Saved. Next on $date.';
  }

  @override
  String pocketMoneyRulePausedDone(String name) {
    return 'Paused for $name. Paused days are not made up later.';
  }

  @override
  String pocketMoneyRuleResumedDone(String name) {
    return 'Running again for $name.';
  }

  @override
  String get pocketMoneyBook => 'Book';

  @override
  String pocketMoneyBookTitle(String name) {
    return 'Book for $name';
  }

  @override
  String pocketMoneyBooked(String amount) {
    return 'Booked. New balance: $amount.';
  }

  @override
  String get pocketMoneyReasonGift => 'Gift';

  @override
  String get pocketMoneyReasonPayout => 'Paid out';

  @override
  String get pocketMoneyReasonPurchase => 'Bought for the child';

  @override
  String get pocketMoneyReasonAdjustment => 'Correction';

  @override
  String get pocketMoneyReasonOpening => 'Starting balance';

  @override
  String get pocketMoneyAdjustAdd => 'Add';

  @override
  String get pocketMoneyAdjustSubtract => 'Take away';

  @override
  String pocketMoneyOpeningHelp(String name) {
    return 'What $name has today, booked once when the account starts.';
  }

  @override
  String get pocketMoneyGiftFrom => 'From whom?';

  @override
  String get pocketMoneyGiftFromHint => 'e.g. Grandma';

  @override
  String get pocketMoneyNoteWhat => 'What for?';

  @override
  String get pocketMoneyNoteWhatHint => 'e.g. sweets';

  @override
  String get pocketMoneyNoteWhy => 'Why the correction?';

  @override
  String get pocketMoneyNoteOptional => 'Note (optional)';

  @override
  String get pocketMoneyNoteRequired => 'A correction needs a note.';

  @override
  String pocketMoneyBelowZero(String name, String amount) {
    return 'That is more than $name has ($amount).';
  }

  @override
  String get pocketMoneyHistory => 'Bookings';

  @override
  String get pocketMoneyHistoryEmpty => 'No bookings yet.';

  @override
  String get pocketMoneyHistoryMore => 'Show older';

  @override
  String get pocketMoneyWordAllowance => 'Pocket money';

  @override
  String get pocketMoneyWordOpening => 'Starting balance';

  @override
  String get pocketMoneyWordGift => 'Gift';

  @override
  String pocketMoneyWordGiftFrom(String name) {
    return 'From $name';
  }

  @override
  String get pocketMoneyWordPayout => 'Paid out';

  @override
  String pocketMoneyWordPayoutFor(String note) {
    return 'Paid out: $note';
  }

  @override
  String get pocketMoneyWordPurchase => 'Bought';

  @override
  String pocketMoneyWordPurchaseFor(String note) {
    return 'Bought: $note';
  }

  @override
  String get pocketMoneyWordAdjustment => 'Correction';

  @override
  String pocketMoneyWordAdjustmentFor(String note) {
    return 'Correction: $note';
  }

  @override
  String get pocketMoneyAskPayout => 'Ask for a payout';

  @override
  String get pocketMoneyAskTitle => 'How much would you like?';

  @override
  String pocketMoneyAskTooMuch(String amount) {
    return 'You have $amount. Ask for that much or less.';
  }

  @override
  String pocketMoneyAskConfirm(String amount) {
    return 'Ask for $amount?';
  }

  @override
  String get pocketMoneyAskNote => 'What is it for? (optional)';

  @override
  String get pocketMoneyAskSend => 'Ask';

  @override
  String get pocketMoneyAskSent => 'Asked. A parent decides.';

  @override
  String pocketMoneyAskWaiting(String amount) {
    return 'You asked for $amount. A parent decides.';
  }

  @override
  String get pocketMoneyAskWithdraw => 'Take it back';

  @override
  String get pocketMoneyAskWithdrawn => 'Taken back.';

  @override
  String pocketMoneyRequestLine(String name, String amount) {
    return '$name would like $amount';
  }

  @override
  String pocketMoneyRequestNote(String note) {
    return 'For: $note';
  }

  @override
  String get pocketMoneyNoticeDecide => 'Decide';

  @override
  String get pocketMoneyApprove => 'Pay out';

  @override
  String pocketMoneyApproved(String amount, String name) {
    return '$amount paid out to $name.';
  }

  @override
  String get pocketMoneyDecline => 'Decline';

  @override
  String get pocketMoneyDeclineTitle => 'Decline the request';

  @override
  String pocketMoneyDeclineLabel(String name) {
    return 'Why not? $name reads it.';
  }

  @override
  String get pocketMoneyDeclineHint => 'A short sentence';

  @override
  String pocketMoneyDeclined(String name) {
    return 'Declined. $name reads why.';
  }

  @override
  String pocketMoneyDecidedYes(String name, String amount) {
    return '$name paid you $amount.';
  }

  @override
  String pocketMoneyDecidedNo(String name, String amount, String reason) {
    return '$name said no to $amount: $reason';
  }

  @override
  String todayNoticeMoneyRequest(String name, String amount) {
    return '$name would like $amount from their pocket money.';
  }

  @override
  String todayNoticeMoneyRequestNote(String name, String amount, String note) {
    return '$name would like $amount from their pocket money, for: $note';
  }

  @override
  String get pocketMoneyGoal => 'Savings goal';

  @override
  String get pocketMoneyGoalNone => 'No savings goal yet.';

  @override
  String get pocketMoneyGoalSet => 'Set a goal';

  @override
  String get pocketMoneyGoalChange => 'Change goal';

  @override
  String get pocketMoneyGoalClose => 'Close goal';

  @override
  String pocketMoneyGoalCloseConfirm(String title) {
    return 'Close the goal “$title”? Nothing is booked.';
  }

  @override
  String get pocketMoneyGoalClosed => 'Goal closed.';

  @override
  String get pocketMoneyGoalSaved => 'Goal saved.';

  @override
  String get pocketMoneyGoalTitleOwn => 'What are you saving for?';

  @override
  String pocketMoneyGoalTitleFor(String name) {
    return 'What is $name saving for?';
  }

  @override
  String get pocketMoneyGoalTitleHint => 'e.g. a Lego set';

  @override
  String get pocketMoneyGoalTitleMissing => 'Say what the goal is.';

  @override
  String get pocketMoneyGoalPrice => 'Price';

  @override
  String get pocketMoneyGoalPicture => 'Picture';

  @override
  String pocketMoneyGoalLeft(String amount) {
    return '$amount to go';
  }

  @override
  String get pocketMoneyGoalEnough => 'Enough saved!';

  @override
  String pocketMoneyGoalOf(String saved, String price) {
    return '$saved of $price';
  }

  @override
  String pocketMoneyGoalPercent(int percent) {
    return '$percent percent saved';
  }

  @override
  String pocketMoneyGoalCheer(String title) {
    return 'You did it! You have enough for: $title';
  }

  @override
  String get pocketMoneyLater => 'Later';

  @override
  String pocketMoneyNotifyRequestTitle(String name, String amount) {
    return '$name would like $amount';
  }

  @override
  String get pocketMoneyNotifyRequestBody => 'Open WuselWall to decide.';

  @override
  String get pocketMoneyNotifyDecidedBody =>
      'Open WuselWall to see your account.';

  @override
  String get pocketMoneyNotifyAllowanceTitle => 'Pocket money day';

  @override
  String pocketMoneyNotifyAllowanceBody(String amount) {
    return '$amount comes to your account today.';
  }

  @override
  String get settingsGroupPocketMoneySubtitle =>
      'Children’s accounts, currency, advances';

  @override
  String get pocketMoneySettingsTile => 'Children’s accounts';

  @override
  String get pocketMoneySettingsTileHelp =>
      'Balance, regular amount, bookings and savings goal of each child';

  @override
  String get settingPocketMoneyCurrencyTitle => 'Currency';

  @override
  String get settingPocketMoneyCurrencyHelp =>
      'The currency of every account. The first booking fixes it; after that it cannot change.';

  @override
  String get settingPocketMoneyAdvanceTitle => 'Allow advances';

  @override
  String get settingPocketMoneyAdvanceHelp =>
      'A payout or a purchase may take a balance below zero. Off: never more than the child has.';

  @override
  String get settingPocketMoneyOnWallTitle =>
      'Savings goals on the kitchen wall';

  @override
  String get settingPocketMoneyOnWallHelp =>
      'Each child’s goal as a bar when the child taps its name on the wall, without any amount. Every visitor reads what a kitchen wall shows.';

  @override
  String get settingNotifyPocketMoneyRequestTitle =>
      'When a child asks for a payout';

  @override
  String get settingNotifyPocketMoneyRequestHelp =>
      'For parents: a card on Today and, while the app runs, a message on your phone.';

  @override
  String get settingNotifyPocketMoneyBookedTitle =>
      'When my pocket money comes';

  @override
  String get settingNotifyPocketMoneyBookedHelp =>
      'For children: a message on your phone on the morning your pocket money comes, and when a parent answers your request.';

  @override
  String get moneyCurrencyChf => 'Swiss franc (CHF)';

  @override
  String get moneyCurrencyEur => 'Euro (EUR)';

  @override
  String get moneyCurrencyGbp => 'Pound sterling (GBP)';

  @override
  String get moneyCurrencyUsd => 'US dollar (USD)';

  @override
  String moneySpokenChf(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count francs',
      one: '1 franc',
    );
    return '$_temp0';
  }

  @override
  String moneySpokenEur(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count euros',
      one: '1 euro',
    );
    return '$_temp0';
  }

  @override
  String moneySpokenGbp(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pounds',
      one: '1 pound',
    );
    return '$_temp0';
  }

  @override
  String moneySpokenUsd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dollars',
      one: '1 dollar',
    );
    return '$_temp0';
  }

  @override
  String moneySpokenMinus(String amount) {
    return 'minus $amount';
  }

  @override
  String get amountPadDone => 'Done';

  @override
  String get amountPadBack => 'Delete the last digit';

  @override
  String get amountPadDecimal => 'Decimal point';

  @override
  String get amountPadEmpty => 'No amount yet';

  @override
  String amountPadMax(String amount) {
    return 'At most $amount';
  }

  @override
  String get errMoneyInvalid => 'This amount or entry is not valid.';

  @override
  String get errMoneyNotChild =>
      'Pocket money is only for the children of the family.';

  @override
  String get errMoneyBalanceInsufficient =>
      'That is more than there is on the account.';

  @override
  String get errMoneyOpeningExists =>
      'There is already a different starting balance.';

  @override
  String get errMoneyKeyReused =>
      'This booking was already made with other values. Look at the bookings.';

  @override
  String get errMoneyRequestOpen => 'There is already an open request.';

  @override
  String get errMoneyRequestNotFound => 'This request is no longer there.';

  @override
  String get errMoneyRequestNotOpen => 'This request has already been decided.';

  @override
  String get errMoneyReasonRequired => 'Say why in a short sentence.';

  @override
  String get errMoneyGoalNotFound => 'There is no open goal.';

  @override
  String get errMoneyCurrencyLocked =>
      'The currency is fixed since the first booking and cannot change any more.';

  @override
  String get errMoneyNotYours => 'This is someone else’s account.';

  @override
  String get errMoneyRuleNotFound => 'There is no regular amount to pause.';

  @override
  String get moduleOffNote =>
      'Off: gone from every screen. Nothing is deleted.';

  @override
  String get errModuleOff => 'This function is switched off for your family.';

  @override
  String get settingsGroupNotificationsSubtitle =>
      'What this phone reminds you of';

  @override
  String get notifySectionMorning => 'In the morning';

  @override
  String get notifyKindEvents => 'Events';

  @override
  String get notifyKindBirthdays => 'Birthdays';

  @override
  String get notifyKindSchool => 'School';

  @override
  String get settingNotifyBirthdayTitle => 'Birthday reminder';

  @override
  String get settingNotifyBirthdayHelp =>
      'At this time your phone tells you whose birthday it is today: the others in the family and everyone on the birthday list.';

  @override
  String reminderBirthdayTitle(String name) {
    return 'It’s $name’s birthday today';
  }

  @override
  String get reminderBirthdayBody => 'Time to say happy birthday.';

  @override
  String get notifyAccessTitle => 'Notifications on this phone';

  @override
  String get notifyAccessHelp =>
      'Whether this phone may show them, how to change that, and a test';

  @override
  String get notifyStatusRefused =>
      'Notifications from WuselWall are switched off on this phone.';

  @override
  String get notifyStepsAndroid =>
      'To turn them on: the phone’s Settings › Apps › WuselWall › Notifications.';

  @override
  String get notifyStepsIos =>
      'To turn them on: the iPhone’s Settings › Notifications › WuselWall › Allow Notifications.';

  @override
  String get notifySystemSettingsAction => 'Open system settings';

  @override
  String get notifySystemSettingsShort => 'Open';

  @override
  String get notifyExactOff =>
      'Android may hold a reminder back for up to an hour. For reminders on time, allow WuselWall “Alarms & reminders”.';

  @override
  String get notifyExactAction => 'Remind on time';

  @override
  String get notifyTestAction => 'Send a test';

  @override
  String get notifyTestTitle => 'This is how WuselWall gets in touch';

  @override
  String get notifyTestBody => 'All good: this phone shows notifications.';

  @override
  String get notifyTestSent =>
      'The test is on its way. If you do not see it, check Do Not Disturb and the system settings.';

  @override
  String get notifyTestFailed => 'The test could not be shown.';

  @override
  String get notifyPromptTitle => 'May WuselWall remind you?';

  @override
  String get notifyPromptBody =>
      'Of events, of birthdays and of what today holds. Your phone will ask next whether it may show that.';

  @override
  String get notifyPromptWhere =>
      'The reminders are made on this phone; nothing goes to anyone else. You choose what you get under Settings › Notifications.';

  @override
  String get notifyPromptLater => 'Not now';

  @override
  String get notifyOffHint =>
      'This phone shows no notifications, so it will not show this reminder either.';

  @override
  String get schoolSetupWizardTitle => 'Set up a timetable';

  @override
  String get schoolSetupWizardCardBody =>
      'Add the school or kindergarten with its times and the first timetable in one go, by hand or from a photo.';

  @override
  String schoolSetupStep(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get schoolSetupBack => 'Back';

  @override
  String get schoolSetupNext => 'Next';

  @override
  String get schoolSetupLeave => 'Leave the setup';

  @override
  String get schoolSetupLeaveTitle => 'Discard the setup?';

  @override
  String get schoolSetupLeaveBody =>
      'Nothing is saved yet. What you entered here will be lost.';

  @override
  String get schoolSetupLeaveStay => 'Keep going';

  @override
  String get schoolSetupWhoTitle => 'Who and where';

  @override
  String get schoolSetupWhichSchool => 'School or kindergarten';

  @override
  String get schoolSetupOwnTimes =>
      'Each school and each kindergarten has its own times.';

  @override
  String get schoolSetupOtherSchool => 'Another school or kindergarten';

  @override
  String get schoolSetupNewSchoolName => 'Name';

  @override
  String get schoolSetupNewSchoolHint => 'e.g. Sunflower Kindergarten';

  @override
  String get schoolSetupNewSchoolNote =>
      'It is created when you apply the timetable.';

  @override
  String get schoolSetupHowTitle => 'How do you enter the timetable?';

  @override
  String get schoolSetupHowHand => 'By hand';

  @override
  String get schoolSetupHowHandHelp =>
      'You set the times now and fill in the lessons afterwards.';

  @override
  String get schoolSetupHowPhoto => 'Photo or PDF';

  @override
  String get schoolSetupHowPhotoHelp =>
      'Your server reads the sheet. You check every time and subject before anything is saved.';

  @override
  String get schoolSetupHowTextHelp =>
      'A timetable as text in the WuselWall format, for example from an assistant.';

  @override
  String get schoolSetupSlotsTitle => 'The times of the day';

  @override
  String get schoolSetupSlotsIntro =>
      'Times are the parts of the school day: lessons, breaks and named times such as arrival, which are not lessons.';

  @override
  String get schoolSetupSlotsFromSheet => 'These times come from the sheet.';

  @override
  String schoolSetupSlotsFromSchool(String school) {
    return 'These are the times of $school.';
  }

  @override
  String get schoolSetupSlotsFromTemplate =>
      'These are usual times to start from.';

  @override
  String schoolSetupSlotsShared(String school) {
    return 'Changes apply to every child at $school.';
  }

  @override
  String get schoolSetupSlotsFine => 'Looks right';

  @override
  String get schoolSetupSlotsWalk => 'Go through them one by one';

  @override
  String schoolSetupSlotPosition(int current, int total) {
    return 'Time $current of $total';
  }

  @override
  String get schoolSetupKindLesson => 'Lesson';

  @override
  String get schoolSetupKindLessonHelp => 'Counted, with a subject';

  @override
  String get schoolSetupKindBreakHelp => 'Between lessons';

  @override
  String get schoolSetupKindNamed => 'Named time';

  @override
  String get schoolSetupKindNamedHelp =>
      'Such as arrival: no lesson, no subject';

  @override
  String get schoolSetupKind => 'What is this time?';

  @override
  String get schoolSlotArrival => 'Arrival';

  @override
  String get schoolSlotPickup => 'Pick-up';

  @override
  String get schoolSlotDropOff => 'Drop-off window';

  @override
  String get schoolSlotLunch => 'Lunch club';

  @override
  String get schoolSetupSlotDays => 'Applies on';

  @override
  String get schoolSetupSlotRemove => 'Remove this time';

  @override
  String get schoolSetupSlotAdd => 'Add another time';

  @override
  String schoolSetupSlotOverlap(String slot) {
    return 'Overlaps with $slot.';
  }

  @override
  String get schoolSetupSlotNoName => 'Give this time a name.';

  @override
  String get schoolSetupSlotUnnamed => 'Named time without a name';

  @override
  String get schoolSetupSlotOverviewTitle => 'The whole day';

  @override
  String get schoolSetupSlotOverviewHelp => 'Tap a time to change it.';

  @override
  String get schoolSetupFixSlots => 'Put the marked times right first.';

  @override
  String schoolSetupImpactMoved(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons of $name move with their time.',
      one: '1 lesson of $name moves with its time.',
    );
    return '$_temp0';
  }

  @override
  String schoolSetupImpactLost(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons of $name lose their time.',
      one: '1 lesson of $name loses its time.',
    );
    return '$_temp0';
  }

  @override
  String schoolSetupSubjectPosition(int current, int total) {
    return 'Subject $current of $total';
  }

  @override
  String get schoolSetupSubjectsTitle => 'New subjects';

  @override
  String schoolSetupSubjectWord(String word) {
    return 'On the sheet: “$word”';
  }

  @override
  String schoolSetupSubjectPlace(String day, int period) {
    return '$day $period';
  }

  @override
  String schoolSetupSubjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times on the sheet',
      one: 'Once on the sheet',
    );
    return '$_temp0';
  }

  @override
  String schoolSetupSubjectGenericHelp(String word) {
    return 'The sheet marks lessons with “$word” without naming a subject. Give them a name.';
  }

  @override
  String get schoolSetupGenericSubject => 'Lessons';

  @override
  String get schoolSetupSubjectCreate => 'Create as a new subject';

  @override
  String get schoolSetupSubjectSame => 'Same as an existing subject';

  @override
  String get schoolSetupSubjectSameHelp =>
      'WuselWall remembers the sheet’s word for it.';

  @override
  String get schoolSetupSubjectSkip => 'Leave out';

  @override
  String get schoolSetupSubjectSkipHelp => 'Its lessons are not taken.';

  @override
  String get schoolSetupSubjectsAll => 'Take all as they are';

  @override
  String get schoolSetupOverviewTitle => 'Check and apply';

  @override
  String schoolSetupChild(String name) {
    return 'Child: $name';
  }

  @override
  String schoolSetupSchoolNew(String name) {
    return 'School: $name (will be created)';
  }

  @override
  String get schoolSetupEdit => 'Change';

  @override
  String schoolSetupEditSection(String section) {
    return 'Change: $section';
  }

  @override
  String schoolSetupSubjectMapped(String word, String subject) {
    return '“$word” is $subject';
  }

  @override
  String schoolSetupSubjectsLeftOut(String names) {
    return 'Left out: $names';
  }

  @override
  String get schoolSetupNothingToApply =>
      'Every subject is left out, so there is nothing to apply.';

  @override
  String get schoolSetupByHandNext =>
      'After applying, you fill in the lessons in the timetable.';

  @override
  String get schoolSetupWriting => 'Saving…';

  @override
  String get schoolSetupFailedSchool => 'The school could not be created.';

  @override
  String get schoolSetupFailedTerm => 'The school year could not be created.';

  @override
  String get schoolSetupFailedSlots => 'The times could not be saved.';

  @override
  String get schoolSetupFailedOthers =>
      'The other timetables at this school could not be updated.';

  @override
  String get schoolSetupFailedSubjects => 'The subjects could not be saved.';

  @override
  String get schoolSetupFailedTimetable =>
      'The timetable could not be created.';

  @override
  String get schoolSetupFailedLessons => 'The lessons could not be saved.';

  @override
  String get schoolSetupFailedKept =>
      'What was saved stays. Try again to finish.';

  @override
  String schoolSetupStepOpen(int current) {
    return 'Step $current';
  }

  @override
  String schoolSetupSheetChild(String sheet, String chosen) {
    return 'The sheet names $sheet, but you are setting up the timetable for $chosen.';
  }

  @override
  String schoolSetupSheetSchool(String sheet, String chosen) {
    return 'The sheet names the school $sheet, but you are setting up the timetable for $chosen.';
  }

  @override
  String get schoolSetupBreakName => 'Name (optional)';

  @override
  String schoolSetupSubjectPick(String word) {
    return 'Choose a subject for “$word” or decide otherwise.';
  }

  @override
  String schoolSetupSubjectsKnown(String names) {
    return 'Already known: $names';
  }

  @override
  String get modulePhotosName => 'Photos';

  @override
  String get modulePhotosHelp =>
      'Your own pictures from your photo library: as a slideshow on the wall, as memories and after a trip.';

  @override
  String get settingsGroupPhotosSubtitle =>
      'Photo library, slideshow, memories';

  @override
  String get photosSourceTitle => 'Photo library';

  @override
  String get photosEveryoneSees =>
      'Everyone in the family sees these photos, on the wall too.';

  @override
  String get photosAddress => 'Address';

  @override
  String get photosApiKey => 'API key';

  @override
  String get photosConnect => 'Connect';

  @override
  String get photosTest => 'Test';

  @override
  String get photosDisconnect => 'Disconnect';

  @override
  String photosDisconnectAsk(String name) {
    return 'Disconnect $name?';
  }

  @override
  String get photosConnected => 'Connected';

  @override
  String get photosNotConnected => 'Not connected';

  @override
  String photosKeyHint(String hint) {
    return 'Key …$hint';
  }

  @override
  String get photosTestOk => 'Works';

  @override
  String get photosErrAddress => 'Address refused';

  @override
  String get photosErrKey => 'Key refused';

  @override
  String get photosErrUnreachable => 'Not reachable';

  @override
  String get photosErrUnexpected => 'Unexpected answer';

  @override
  String get photosAlbum => 'Album';

  @override
  String get photosAllPhotos => 'All photos';

  @override
  String get photosMemories => 'Memories';

  @override
  String photosYearsAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years ago',
      one: '1 year ago',
    );
    return '$_temp0';
  }

  @override
  String get photosNone => 'No photos';

  @override
  String photosPictureLabel(String date) {
    return 'Photo from $date';
  }

  @override
  String get photosPictureUnavailable => 'Photo not available';

  @override
  String get photosSlideshowEnd => 'End the slideshow';

  @override
  String get settingPhotosScreensaverTitle => 'Slideshow on the wall';

  @override
  String get settingPhotosScreensaverMinutesTitle => 'Starts after';

  @override
  String get settingPhotosTripWeeksTitle => 'Photos after a trip';

  @override
  String settingUnitWeeksOrOff(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
      zero: 'Off',
    );
    return '$_temp0';
  }

  @override
  String get errPhotoInvalid =>
      'This address or album is not valid. The address starts with https://.';

  @override
  String get errPhotosOff => 'No photo library is connected.';

  @override
  String get errPhotosKeyMissing =>
      'The API key of the photo library is missing.';

  @override
  String get errPhotosLimit =>
      'Too many requests to the photo library today. Tomorrow it works again.';

  @override
  String get errPhotosFailed =>
      'The photo library did not answer. Try again later.';
}
