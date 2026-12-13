import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/features/settings/application/settings_groups.dart';

/// Title and one-line explanation of a catalogue setting (specs/21, the Context column).
typedef SettingText = ({String title, String help});

/// The texts of [key]. An unknown key shows its own name, so a new catalogue entry is
/// visible (and visibly unlabelled) before the app has its strings.
SettingText settingText(AppLocalizations l10n, String key) => switch (key) {
  'household.region' => (
    title: l10n.regionSettingTitle,
    help: l10n.regionSettingHelp,
  ),
  'board.member_label' => (
    title: l10n.settingBoardMemberLabelTitle,
    help: l10n.settingBoardMemberLabelHelp,
  ),
  'tasks.points.duty_default' => (
    title: l10n.settingTasksDutyPointsTitle,
    help: l10n.settingTasksDutyPointsHelp,
  ),
  'tasks.points.bonus_default' => (
    title: l10n.settingTasksBonusPointsTitle,
    help: l10n.settingTasksBonusPointsHelp,
  ),
  'tasks.kind_default' => (
    title: l10n.settingTasksKindTitle,
    help: l10n.settingTasksKindHelp,
  ),
  'tasks.verification_default' => (
    title: l10n.settingTasksVerificationTitle,
    help: l10n.settingTasksVerificationHelp,
  ),
  'tasks.jokers_per_month' => (
    title: l10n.settingTasksJokersTitle,
    help: l10n.settingTasksJokersHelp,
  ),
  'tasks.reward_approval_default' => (
    title: l10n.settingTasksRewardApprovalTitle,
    help: l10n.settingTasksRewardApprovalHelp,
  ),
  'calendar.members_edit_own_events' => (
    title: l10n.settingCalendarMembersEditTitle,
    help: l10n.settingCalendarMembersEditHelp,
  ),
  'calendar.key_default' => (
    title: l10n.settingCalendarKeyDefaultTitle,
    help: l10n.settingCalendarKeyDefaultHelp,
  ),
  'school.members_report_changes' => (
    title: l10n.settingSchoolReportTitle,
    help: l10n.settingSchoolReportHelp,
  ),
  'school.equipment_hint' => (
    title: l10n.settingSchoolEquipmentTitle,
    help: l10n.settingSchoolEquipmentHelp,
  ),
  'meals.warm_meal.school_day' => (
    title: l10n.settingMealsSchoolDayTitle,
    help: l10n.settingMealsSchoolDayHelp,
  ),
  'meals.warm_meal.free_day' => (
    title: l10n.settingMealsFreeDayTitle,
    help: l10n.settingMealsFreeDayHelp,
  ),
  'meals.away_means_not_eating' => (
    title: l10n.settingMealsAwayTitle,
    help: l10n.settingMealsAwayHelp,
  ),
  'meals.care_lunch_cutoff' => (
    title: l10n.settingMealsCareCutoffTitle,
    help: l10n.settingMealsCareCutoffHelp,
  ),
  'board.rollover' => (
    title: l10n.settingBoardRolloverTitle,
    help: l10n.settingBoardRolloverHelp,
  ),
  'board.day_parts' => (
    title: l10n.settingBoardDayPartsTitle,
    help: l10n.settingBoardDayPartsHelp,
  ),
  'device.night_hours' => (
    title: l10n.settingDeviceNightHoursTitle,
    help: l10n.settingDeviceNightHoursHelp,
  ),
  'device.idle_revert_seconds' => (
    title: l10n.settingDeviceIdleRevertTitle,
    help: l10n.settingDeviceIdleRevertHelp,
  ),
  'member.completion_sound' => (
    title: l10n.settingMemberCompletionSoundTitle,
    help: l10n.settingMemberCompletionSoundHelp,
  ),
  'calendar.tentative_nudge' => (
    title: l10n.settingCalendarTentativeTitle,
    help: l10n.settingCalendarTentativeHelp,
  ),
  'notify.morning_summary' => (
    title: l10n.settingNotifyMorningTitle,
    help: l10n.settingNotifyMorningHelp,
  ),
  'notify.event_reminder' => (
    title: l10n.settingNotifyEventReminderTitle,
    help: l10n.settingNotifyEventReminderHelp,
  ),
  'notify.birthday_reminder' => (
    title: l10n.settingNotifyBirthdayTitle,
    help: l10n.settingNotifyBirthdayHelp,
  ),
  'notify.packing_reminder' => (
    title: l10n.settingNotifyPackingTitle,
    help: l10n.settingNotifyPackingHelp,
  ),
  'notify.shopping_start' => (
    title: l10n.settingNotifyShoppingStartTitle,
    help: l10n.settingNotifyShoppingStartHelp,
  ),
  'notify.task_verified' => (
    title: l10n.settingNotifyTaskVerifiedTitle,
    help: l10n.settingNotifyTaskVerifiedHelp,
  ),
  'notify.redemption_request' => (
    title: l10n.settingNotifyRedemptionTitle,
    help: l10n.settingNotifyRedemptionHelp,
  ),
  'member.wusel' => (
    title: l10n.settingMemberWuselTitle,
    help: l10n.settingMemberWuselHelp,
  ),
  'member.wusel_outfit' => (
    title: l10n.settingMemberWuselOutfitTitle,
    help: l10n.settingMemberWuselOutfitHelp,
  ),
  'device.wusel' => (
    title: l10n.settingDeviceWuselTitle,
    help: l10n.settingDeviceWuselHelp,
  ),
  'device.sounds' => (
    title: l10n.settingDeviceSoundsTitle,
    help: l10n.settingDeviceSoundsHelp,
  ),
  'device.sky' => (
    title: l10n.settingDeviceSkyTitle,
    help: l10n.settingDeviceSkyHelp,
  ),
  'device.pixel_shift' => (
    title: l10n.settingDevicePixelShiftTitle,
    help: l10n.settingDevicePixelShiftHelp,
  ),
  'ambience.season' => (
    title: l10n.settingAmbienceSeasonTitle,
    help: l10n.settingAmbienceSeasonHelp,
  ),
  'ambience.birthdays' => (
    title: l10n.settingAmbienceBirthdaysTitle,
    help: l10n.settingAmbienceBirthdaysHelp,
  ),
  'ambience.ferien' => (
    title: l10n.settingAmbienceFerienTitle,
    help: l10n.settingAmbienceFerienHelp,
  ),
  'ambience.advent' => (
    title: l10n.settingAmbienceAdventTitle,
    help: l10n.settingAmbienceAdventHelp,
  ),
  'ambience.easter_western' => (
    title: l10n.settingAmbienceEasterWesternTitle,
    help: l10n.settingAmbienceEasterWesternHelp,
  ),
  'ambience.easter_orthodox' => (
    title: l10n.settingAmbienceEasterOrthodoxTitle,
    help: l10n.settingAmbienceEasterOrthodoxHelp,
  ),
  'ambience.new_year' => (
    title: l10n.settingAmbienceNewYearTitle,
    help: l10n.settingAmbienceNewYearHelp,
  ),
  'ambience.christmas' => (
    title: l10n.settingAmbienceChristmasTitle,
    help: l10n.settingAmbienceChristmasHelp,
  ),
  'ambience.st_nicholas' => (
    title: l10n.settingAmbienceStNicholasTitle,
    help: l10n.settingAmbienceStNicholasHelp,
  ),
  'ambience.national_day' => (
    title: l10n.settingAmbienceNationalDayTitle,
    help: l10n.settingAmbienceNationalDayHelp,
  ),
  // The family's functions (ADR-024): the row is called like the module.
  'module.school' => (
    title: l10n.scheduleTitle,
    help: '${l10n.moduleSchoolHelp} ${l10n.moduleOffNote}',
  ),
  'module.tasks' => (
    title: l10n.tasksTitle,
    help: '${l10n.moduleTasksHelp} ${l10n.moduleOffNote}',
  ),
  'module.meals' => (
    title: l10n.mealsTitle,
    help: '${l10n.moduleMealsHelp} ${l10n.moduleOffNote}',
  ),
  'module.shopping' => (
    title: l10n.shoppingTitle,
    help: '${l10n.moduleShoppingHelp} ${l10n.moduleOffNote}',
  ),
  'module.trips' => (
    title: l10n.tripsTitle,
    help: '${l10n.moduleTripsHelp} ${l10n.moduleOffNote}',
  ),
  'module.rituals' => (
    title: l10n.moduleRitualsName,
    help: '${l10n.moduleRitualsHelp} ${l10n.moduleOffNote}',
  ),
  'module.services' => (
    title: l10n.moduleServicesName,
    help: '${l10n.moduleServicesHelp} ${l10n.moduleOffNote}',
  ),
  'module.assistants' => (
    title: l10n.moduleAssistantsName,
    help: '${l10n.moduleAssistantsHelp} ${l10n.moduleOffNote}',
  ),
  'module.pocket_money' => (
    title: l10n.modulePocketMoneyName,
    help: '${l10n.modulePocketMoneyHelp} ${l10n.moduleOffNote}',
  ),
  'module.photos' => (
    title: l10n.modulePhotosName,
    help: '${l10n.modulePhotosHelp} ${l10n.moduleOffNote}',
  ),
  // The photos' own settings (specs/32): the titles say it all.
  'photos.screensaver' => (title: l10n.settingPhotosScreensaverTitle, help: ''),
  'photos.screensaver_minutes' => (
    title: l10n.settingPhotosScreensaverMinutesTitle,
    help: '',
  ),
  'photos.memories' => (title: l10n.photosMemories, help: ''),
  'photos.trip_weeks' => (title: l10n.settingPhotosTripWeeksTitle, help: ''),
  'pocket_money.currency' => (
    title: l10n.settingPocketMoneyCurrencyTitle,
    help: l10n.settingPocketMoneyCurrencyHelp,
  ),
  'pocket_money.allow_advance' => (
    title: l10n.settingPocketMoneyAdvanceTitle,
    help: l10n.settingPocketMoneyAdvanceHelp,
  ),
  'pocket_money.on_wall' => (
    title: l10n.settingPocketMoneyOnWallTitle,
    help: l10n.settingPocketMoneyOnWallHelp,
  ),
  'notify.pocket_money_request' => (
    title: l10n.settingNotifyPocketMoneyRequestTitle,
    help: l10n.settingNotifyPocketMoneyRequestHelp,
  ),
  'notify.pocket_money_booked' => (
    title: l10n.settingNotifyPocketMoneyBookedTitle,
    help: l10n.settingNotifyPocketMoneyBookedHelp,
  ),
  'household.kid_shopping' => (
    title: l10n.settingHouseholdKidShoppingTitle,
    help: l10n.settingHouseholdKidShoppingHelp,
  ),
  'household.kid_calendar' => (
    title: l10n.settingHouseholdKidCalendarTitle,
    help: l10n.settingHouseholdKidCalendarHelp,
  ),
  'rituals.countdown_days' => (
    title: l10n.settingRitualsCountdownDaysTitle,
    help: l10n.settingRitualsCountdownDaysHelp,
  ),
  'rituals.countdown_return' => (
    title: l10n.settingRitualsCountdownReturnTitle,
    help: l10n.settingRitualsCountdownReturnHelp,
  ),
  'rituals.countdown_birthday_list' => (
    title: l10n.settingRitualsCountdownBirthdayListTitle,
    help: l10n.settingRitualsCountdownBirthdayListHelp,
  ),
  'meals.wishes' => (
    title: l10n.settingMealsWishesTitle,
    help: l10n.settingMealsWishesHelp,
  ),
  'meals.wishes_per_week' => (
    title: l10n.settingMealsWishesPerWeekTitle,
    help: l10n.settingMealsWishesPerWeekHelp,
  ),
  'rituals.table_question' => (
    title: l10n.settingTableQuestionTitle,
    help: l10n.settingTableQuestionHelp,
  ),
  'rituals.table_question.lunch' => (
    title: l10n.settingTableQuestionLunchTitle,
    help: l10n.settingTableQuestionLunchHelp,
  ),
  'rituals.table_question.dinner' => (
    title: l10n.settingTableQuestionDinnerTitle,
    help: l10n.settingTableQuestionDinnerHelp,
  ),
  'rituals.table_question_age_limit' => (
    title: l10n.settingTableQuestionAgeLimitTitle,
    help: l10n.settingTableQuestionAgeLimitHelp,
  ),
  'rituals.week_review' => (
    title: l10n.settingWeekReviewTitle,
    help: l10n.settingWeekReviewHelp,
  ),
  _ => (title: key, help: ''),
};

/// The label of an enum value (`values` in the catalogue).
String settingValueLabel(AppLocalizations l10n, String value) =>
    switch (value) {
      'name' => l10n.settingValueName,
      'initial' => l10n.settingValueInitial,
      'duty' => l10n.settingValueDuty,
      'bonus' => l10n.settingValueBonus,
      'required' => l10n.settingValueRequired,
      'self_serve' => l10n.settingValueSelfServe,
      'whole_family' => l10n.settingValueWholeFamily,
      'all' => l10n.settingValueAll,
      'none' => l10n.settingValueNone,
      'lunch' => l10n.settingValueLunch,
      'dinner' => l10n.settingValueDinner,
      'auto' => l10n.settingValueAuto,
      'lively' => l10n.settingValueLively,
      'quiet' => l10n.settingValueQuiet,
      'on' => l10n.settingValueOn,
      'off' => l10n.settingValueOff,
      'children' => l10n.settingValueChildren,
      'everyone' => l10n.settingValueEveryone,
      'warm_meal' => l10n.settingValueWarmMeal,
      'main_meals' => l10n.settingValueMainMeals,
      // The currencies of pocket money (`pocket_money.currency`).
      'CHF' => l10n.moneyCurrencyChf,
      'EUR' => l10n.moneyCurrencyEur,
      'GBP' => l10n.moneyCurrencyGbp,
      'USD' => l10n.moneyCurrencyUsd,
      _ => value,
    };

/// An integer with its unit: points, minutes or seconds where the setting has one.
String settingIntegerLabel(AppLocalizations l10n, String key, int n) =>
    switch (key) {
      'tasks.points.duty_default' ||
      'tasks.points.bonus_default' => l10n.settingUnitPoints(n),
      'notify.event_reminder' ||
      'photos.screensaver_minutes' => l10n.settingUnitMinutes(n),
      'photos.trip_weeks' => l10n.settingUnitWeeksOrOff(n),
      'device.idle_revert_seconds' => l10n.settingUnitSeconds(n),
      'rituals.countdown_days' => l10n.settingUnitDays(n),
      'rituals.table_question_age_limit' => l10n.settingUnitFromAge(n),
      _ => '$n',
    };

/// Title and one line about a row that is not a catalogue setting: what its tile says, or
/// for a row without a tile of its own (the devices, the sign-in, the security) the
/// heading it stands under and the words on it. The search reads both ([SettingsHit]), so
/// "PIN" finds Security.
SettingText settingsTileText(AppLocalizations l10n, SettingsTile tile) =>
    switch (tile) {
      SettingsTile.familyProfile => (
        title: l10n.familyProfileTitle,
        help: l10n.familySettingsSubtitle,
      ),
      SettingsTile.members => (
        title: l10n.settingsMembers,
        help: l10n.settingsMembersSubtitle,
      ),
      SettingsTile.baselines => (
        title: l10n.baselineTitle,
        help: l10n.baselineSettingsSubtitle,
      ),
      SettingsTile.birthdayList => (
        title: l10n.birthdayListTitle,
        help: l10n.birthdayListSubtitle,
      ),
      SettingsTile.notificationAccess => (
        title: l10n.notifyAccessTitle,
        help: l10n.notifyAccessHelp,
      ),
      SettingsTile.familyQuestions => (
        title: l10n.tableQuestionsManage,
        help: l10n.settingsSectionTableQuestion,
      ),
      SettingsTile.language => (
        title: l10n.languageTitle,
        help: l10n.languageSystemHelp,
      ),
      SettingsTile.appearance => (
        title: l10n.appearanceTitle,
        help: _words([l10n.appearanceLight, l10n.appearanceDark]),
      ),
      SettingsTile.devices => (
        title: l10n.settingsSectionAllDevices,
        help: _words([l10n.addDevice, l10n.deviceRename, l10n.revoke]),
      ),
      SettingsTile.feedTokens => (
        title: l10n.feedTitle,
        help: l10n.feedSettingsSubtitle,
      ),
      SettingsTile.externalCalendars => (
        title: l10n.extCalTitle,
        help: l10n.extCalSettingsSubtitle,
      ),
      SettingsTile.services => (
        title: l10n.settingsServicesTitle,
        help: l10n.settingsServicesSubtitle,
      ),
      SettingsTile.schoolHolidays => (
        title: l10n.schoolHolidays,
        help: l10n.settingsHolidaysSubtitle,
      ),
      SettingsTile.shortcutKeys => (
        title: l10n.shortcutTitle,
        help: l10n.shortcutSettingsSubtitle,
      ),
      SettingsTile.tripHome => (
        title: l10n.tripHomeSettingsTitle,
        help: l10n.tripHomeSettingsSubtitle,
      ),
      SettingsTile.photoSource => (
        title: l10n.photosSourceTitle,
        help: l10n.photosEveryoneSees,
      ),
      SettingsTile.pocketMoney => (
        title: l10n.pocketMoneySettingsTile,
        help: l10n.pocketMoneySettingsTileHelp,
      ),
      SettingsTile.learnedWords => (
        title: l10n.settingsSectionLearnedWords,
        help: l10n.learnedWordsHelp,
      ),
      SettingsTile.signInMethods => (
        title: l10n.signInMethodsTitle,
        help: _words([l10n.signInMethodEmail, l10n.settingsPasswordTitle]),
      ),
      SettingsTile.security => (
        title: l10n.settingsSecurity,
        help: _words([l10n.totpTitle, l10n.pinChangeTitle, l10n.passkeyTitle]),
      ),
      SettingsTile.leaveFamily => (
        title: l10n.leaveLeaveTile,
        help: l10n.leaveLeaveExplain,
      ),
      SettingsTile.deleteAccount => (title: l10n.accountDeleteTile, help: ''),
      SettingsTile.server => (
        title: l10n.settingsServer,
        help: l10n.settingsServerSwitch,
      ),
      SettingsTile.gettingStarted => (
        title: l10n.settingsGettingStarted,
        help: l10n.settingsGettingStartedSubtitle,
      ),
      SettingsTile.versions => (title: l10n.settingsVersions, help: ''),
      SettingsTile.licences => (
        title: l10n.settingsLicenses,
        help: l10n.settingsLicensesSubtitle,
      ),
    };

String _words(List<String> words) => words.join(', ');
