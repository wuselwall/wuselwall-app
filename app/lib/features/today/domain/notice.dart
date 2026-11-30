/// What a notice on the adult Today tab tells (specs/20 J2 and J4).
enum NoticeKind {
  /// An invited adult joined the household (shown to guardians).
  join('join'),

  /// The account signed in on another device (shown on its other personal devices).
  signIn('signin'),

  /// A guardian reset someone's second factor (shown to that person and the other
  /// guardians; security review 2026-11-01, F3).
  mfaReset('mfa_reset'),

  /// A guardian issued a password reset code for someone (shown likewise).
  passwordResetIssued('password_reset_issued'),

  /// Another adult started a shopping trip that still runs (shown to the adults who
  /// have not switched `notify.shopping_start` off; specs/07 "Telling the others").
  shopping('shopping'),

  /// A child asks for a payout from its pocket money (shown to the guardians who have
  /// not switched `notify.pocket_money_request` off; specs/31 "Notices").
  moneyRequest('money_request'),

  /// A guardian decided the child's request (shown to that child; specs/31).
  moneyDecided('money_decided');

  const NoticeKind(this.wire);

  final String wire;

  /// Null for a kind this app does not know yet (a newer server): it is not shown.
  static NoticeKind? parse(String? wire) {
    for (final kind in values) {
      if (kind.wire == wire) return kind;
    }
    return null;
  }
}

/// One notice. The server derives it from the audit log and the device list; [key]
/// identifies it for dismissal, and [name] is the joiner's name, the new device's label or,
/// for a reset, the guardian who did it; [profileId] is then the person it was done for.
/// A shopping trip's [name] is the shopper, with the list in [listId] and [listName].
/// A module's kind reads the rest of what the server sent from [data].
class AppNotice {
  const AppNotice({
    required this.key,
    required this.kind,
    required this.name,
    required this.at,
    this.profileId,
    this.listId,
    this.listName,
    this.data = const {},
  });

  final String key;
  final NoticeKind kind;
  final String name;
  final DateTime at;
  final String? profileId;

  /// The list a shopping trip is for; null for every other kind.
  final String? listId;
  final String? listName;

  /// The notice's `data` as the server sent it: a module's kind reads its own fields
  /// there (a pocket money request's amount and currency).
  final Map<String, dynamic> data;

  /// Null for a notice this app cannot show (unknown kind, or a row without a key).
  static AppNotice? fromJson(Map<String, dynamic> json) {
    final kind = NoticeKind.parse(json['kind'] as String?);
    final key = json['key'] as String?;
    if (kind == null || key == null) return null;
    final data = json['data'];
    final list = data is Map<String, dynamic>
        ? data
        : const <String, dynamic>{};
    return AppNotice(
      key: key,
      kind: kind,
      name: (json['name'] as String?) ?? '',
      profileId: json['profile_id'] as String?,
      listId: list['list_id'] as String?,
      listName: list['list_name'] as String?,
      data: list,
      at:
          DateTime.tryParse(json['at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}
