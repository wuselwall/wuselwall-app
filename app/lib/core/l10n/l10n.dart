import 'package:flutter/widgets.dart';
import 'package:wuselwall/core/error/failure.dart';
import 'package:wuselwall/l10n/generated/app_localizations.dart';

export 'package:wuselwall/l10n/generated/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Whether times are written on a 24-hour clock here: always, except in English on a
/// device set to 12 hours. The time wheels ask the same question as the texts that show
/// a time, so "2:30 PM" is never chosen on a 24-hour wheel.
bool clockIs24Hour(BuildContext context) =>
    Localizations.localeOf(context).languageCode != 'en' ||
    MediaQuery.alwaysUse24HourFormatOf(context);

extension FailureL10n on Failure {
  /// A message fit for a household member, in the current language. A stable domain
  /// code from the backend (the `hint` of an `api` function's exception) wins over the
  /// generic message for the failure's kind.
  String message(AppLocalizations l10n) {
    final byCode = switch (code) {
      'setup_token_invalid' => l10n.errSetupTokenInvalid,
      'setup_key_required' => l10n.errSetupKeyRequired,
      'invitation_required' => l10n.errInvitationRequired,
      'setup_closed' => l10n.errSetupClosed,
      'password_too_short' => l10n.errPasswordTooShort,
      'pin_format' => l10n.errPinFormat,
      'code_invalid' => l10n.errCodeInvalid,
      'guardian_required' => l10n.errGuardianRequired,
      'device_revoked' => l10n.errDeviceRevoked,
      'actor_required' => l10n.errActorRequired,
      'name_required' => l10n.errNameRequired,
      'list_exists' => l10n.errListExists,
      'spec_too_long' => l10n.errSpecTooLong,
      'kiosk_forbidden' => l10n.errKioskForbidden,
      'category_not_found' => l10n.errCategoryNotFound,
      'name_too_long' => l10n.errNameTooLong,
      'actor_invalid' => l10n.errActorInvalid,
      'invalid_credentials' => l10n.errInvalidLogin,
      'rate_limited' => l10n.errRateLimited,
      'mfa_required' => l10n.errMfaRequired,
      'session_invalid' => l10n.errorAuth,
      'signup_disabled' => l10n.errSignupDisabled,
      'email_exists' || 'user_already_exists' => l10n.errEmailExists,
      'weak_password' => l10n.errPasswordTooShort,
      'signup_needs_mail' => l10n.errEmailNotConfirmed,
      'reset_code_expired' => l10n.errResetCodeExpired,
      'setting_invalid' => l10n.errSettingInvalid,
      'setting_unknown' => l10n.errSettingUnknown,
      'setting_target' => l10n.errSettingTarget,
      'event_invalid' => l10n.errEventInvalid,
      'usual_week_invalid' => l10n.errUsualWeekInvalid,
      'rrule_invalid' => l10n.errRruleInvalid,
      'attendee_invalid' => l10n.errAttendeeInvalid,
      'event_not_found' => l10n.errEventNotFound,
      'template_invalid' => l10n.errorValidation,
      'template_limit' => l10n.eventTemplateErrLimit,
      'template_not_found' => l10n.errorNotFound,
      'subject_in_use' => l10n.schoolSubjectInUse,
      'school_invalid' => l10n.schoolInvalid,
      'task_invalid' => l10n.errTaskInvalid,
      'task_not_yours' => l10n.errTaskNotYours,
      'balance_insufficient' => l10n.errBalanceInsufficient,
      'reward_out_of_stock' => l10n.errRewardOutOfStock,
      'task_not_open' => l10n.errTaskNotOpen,
      'meal_invalid' => l10n.errMealInvalid,
      'slot_taken' => l10n.errSlotTaken,
      'external_calendar_invalid' => l10n.extCalErrInvalid,
      'external_calendar_url_invalid' => l10n.extCalErrUrlInvalid,
      'external_calendar_not_found' => l10n.extCalErrNotFound,
      'personal_device_required' => l10n.exportPersonalDeviceRequired,
      'last_guardian' => l10n.leaveLeaveBlocked,
      'confirm_name_mismatch' => l10n.leaveErrConfirmName,
      'household_deleted' => l10n.leaveErrHouseholdDeleted,
      'restore_expired' => l10n.leaveErrRestoreExpired,
      'not_deleted' => l10n.leaveErrNotDeleted,
      'adult_required' => l10n.leaveErrAdultRequired,
      'already_in_household' => l10n.leaveErrAlreadyInHousehold,
      'shortcut_label_invalid' => l10n.shortcutErrLabel,
      'shortcut_token_limit' => l10n.shortcutErrLimit,
      'assistant_adult_only' => l10n.shortcutErrAdultOnly,
      'proposal_invalid' => l10n.schoolProposalErrInvalid,
      'proposal_limit' => l10n.schoolProposalErrLimit,
      'proposal_not_found' || 'proposal_not_open' => l10n.schoolProposalErrGone,
      'ocr_not_configured' => l10n.schoolScanNotConfigured,
      'scan_nothing_found' => l10n.schoolScanNothingFound,
      'image_too_large' => l10n.schoolScanTooLarge,
      'image_invalid' || 'ocr_failed' => l10n.schoolScanFailed,
      'name_invalid' => l10n.errNameRequired,
      'color_invalid' ||
      'avatar_invalid' ||
      'kind_invalid' => l10n.errorValidation,
      'kind_adult_required' => l10n.memberErrKindAdult,
      'members_invalid' || 'categories_invalid' => l10n.errorValidation,
      'role_invalid' => l10n.errorValidation,
      'role_child' => l10n.memberErrRoleChild,
      'member_self' => l10n.memberErrSelf,
      'member_has_account' => l10n.memberErrHasAccount,
      'member_not_found' => l10n.errorNotFound,
      'household_name_invalid' => l10n.errNameRequired,
      'timezone_invalid' => l10n.familyErrTimezone,
      'locale_invalid' => l10n.errorValidation,
      'label_invalid' => l10n.errNameRequired,
      'device_not_found' => l10n.errorNotFound,
      'list_not_found' || 'catalog_not_found' => l10n.errorNotFound,
      'list_default' => l10n.shoppingErrListDefault,
      'catalog_exists' => l10n.shoppingErrTileExists,
      'trip_invalid' => l10n.errTripInvalid,
      'trip_not_found' => l10n.errTripNotFound,
      'trip_entry_invalid' => l10n.errTripEntryInvalid,
      'trip_entry_not_found' => l10n.errTripEntryNotFound,
      'trip_combo_invalid' => l10n.errTripComboInvalid,
      'trip_combo_not_found' => l10n.errTripComboNotFound,
      'trip_check_invalid' => l10n.errTripCheckInvalid,
      'trip_check_not_found' => l10n.errTripCheckNotFound,
      'trip_event' => l10n.errTripEvent,
      'trip_home_invalid' => l10n.errTripHomeInvalid,
      'adults_only' => l10n.errAdultsOnly,
      'pack_item_invalid' => l10n.errPackItemInvalid,
      'birthday_entry_invalid' => l10n.errBirthdayEntryInvalid,
      // A module the family switched off (ADR-024): the server refused the write.
      'module_off' => l10n.errModuleOff,
      'pack_item_not_found' => l10n.errPackItemNotFound,
      'pack_item_not_yours' => l10n.errPackItemNotYours,
      'service_invalid' => l10n.errServiceInvalid,
      'service_off' => l10n.errServiceOff,
      'service_key_missing' => l10n.errServiceKeyMissing,
      'service_limit' => l10n.errServiceLimit,
      'service_failed' => l10n.errServiceFailed,
      // Photo sources (specs/32): the database's refusal and the function's words.
      'photo_invalid' => l10n.errPhotoInvalid,
      'photos_off' => l10n.errPhotosOff,
      'photos_key_missing' => l10n.errPhotosKeyMissing,
      'photos_limit' => l10n.errPhotosLimit,
      'photos_failed' => l10n.errPhotosFailed,
      // Pocket money (specs/31 "Errors", WW-MONEY-001 to 013).
      'money_invalid' => l10n.errMoneyInvalid,
      'money_not_child' => l10n.errMoneyNotChild,
      'money_balance_insufficient' => l10n.errMoneyBalanceInsufficient,
      'money_opening_exists' => l10n.errMoneyOpeningExists,
      'money_key_reused' => l10n.errMoneyKeyReused,
      'money_request_open' => l10n.errMoneyRequestOpen,
      'money_request_not_found' => l10n.errMoneyRequestNotFound,
      'money_request_not_open' => l10n.errMoneyRequestNotOpen,
      'money_reason_required' => l10n.errMoneyReasonRequired,
      'money_goal_not_found' => l10n.errMoneyGoalNotFound,
      'money_currency_locked' => l10n.errMoneyCurrencyLocked,
      'money_not_yours' => l10n.errMoneyNotYours,
      'money_rule_not_found' => l10n.errMoneyRuleNotFound,
      _ => null,
    };
    if (byCode != null) return byCode;
    return switch (this) {
      NetworkFailure() => l10n.errorNetwork,
      AuthFailure() => l10n.errorAuth,
      PermissionFailure() => l10n.errorPermission,
      NotFoundFailure() => l10n.errorNotFound,
      ConflictFailure() => l10n.errorConflict,
      ValidationFailure() => l10n.errorValidation,
      UnknownFailure() => l10n.errorUnknown,
    };
  }
}
