import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/file_host.dart';
import 'package:wuselwall/app/link_host.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/server_session.dart';
import 'package:wuselwall/app/theme/app_theme.dart';
import 'package:wuselwall/app/theme/appearance.dart';
import 'package:wuselwall/app/theme/night.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/core/l10n/app_locale.dart';
import 'package:wuselwall/core/l10n/austrian_dates.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/empty_view.dart';
import 'package:wuselwall/core/ui/motion.dart';
import 'package:wuselwall/core/ui/system_bars.dart';
import 'package:wuselwall/core/wusel/wusel_stage.dart';
import 'package:wuselwall/features/board/application/board_providers.dart'
    show boardAllEventsProvider, boardNextWeekProvider;
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/identity/application/acting_profile.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/domain/models.dart';
import 'package:wuselwall/features/identity/ui/acting_profile_bar.dart';
import 'package:wuselwall/features/pocket_money/ui/pocket_money_host.dart';
import 'package:wuselwall/features/reminders/application/reminder_providers.dart';
import 'package:wuselwall/features/settings/application/app_locale_provider.dart';
import 'package:wuselwall/features/shopping/ui/shopping_start_host.dart';
import 'package:wuselwall/features/wusel/ui/empty_wusel.dart';

export 'package:wuselwall/core/l10n/app_locale.dart'
    show appLocales, supportedLocales;

const localizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  // After the Global delegates: it copies the German date symbols they load.
  AustrianDatesDelegate(),
];

class WuselWallApp extends ConsumerWidget {
  const WuselWallApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final register = ref.watch(uiRegisterProvider);
    // The wall display switches to its night shade in its night hours
    // (`device.night_hours`) whatever the OS or the device's appearance says;
    // otherwise the appearance picks light or dark, by default as the OS does.
    final familyDisplay = ref.watch(familyDisplayProvider);
    final night = familyDisplay && ref.watch(nightProvider);
    final router = ref.watch(routerProvider);

    void resetBoard() {
      ref.read(boardAllEventsProvider.notifier).set(false);
      ref.read(boardNextWeekProvider.notifier).set(false);
    }

    if (familyDisplay) {
      ref.listen(actingProfileProvider, (previous, next) {
        if (previous != null && next == null) {
          resetBoard();
          ref.read(homeTabProvider.notifier).select(HomeTab.today);
        }
      });
    }
    // Each device shows the light and the dark theme it chose (specs/17 "Themes").
    final looks = ref.watch(looksProvider).value ?? const Looks();

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      routerConfig: router,
      // The chosen language, else the device's; German as the family's country writes
      // it unless a variant was chosen (specs/09 "Regional German"). Set explicitly:
      // MaterialApp would not resolve again when the family's country arrives.
      locale: ref.watch(appLocaleProvider),
      supportedLocales: appLocales,
      localizationsDelegates: localizationsDelegates,
      theme: AppTheme.look(register, night ? Look.night : looks.light),
      darkTheme: AppTheme.look(register, night ? Look.night : looks.dark),
      themeMode: ref.watch(appearanceProvider).value ?? ThemeMode.system,
      // A visit swaps layouts immediately. The adult and child pages must not
      // inherit the display's larger type during that transition.
      themeAnimationDuration: familyDisplay
          ? Duration.zero
          : kThemeAnimationDuration,
      builder: (context, child) {
        // Wusel's stage sits above the navigator, so a trip can cross a dialog
        // (specs/25 "Wusel on the move").
        final app = MotionScope(
          child: WuselStage(
            child: LinkHost(
              child: FileHost(
                child: _ReminderHost(
                  child: ShoppingStartHost(
                    child: PocketMoneyHost(
                      child: _MemberAccent(
                        child: EmptyIllustration(
                          builder: _emptyWusel,
                          child: familyDisplay
                              ? IdleReverter(
                                  onIdle: resetBoard,
                                  onVisitExpired: () {
                                    router
                                        .routerDelegate
                                        .navigatorKey
                                        .currentState
                                        ?.popUntil(
                                          (route) => route is PageRoute,
                                        );
                                    router.go(Routes.home);
                                  },
                                  child: child!,
                                )
                              : child!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final banner = ref.watch(appBannerProvider);
        return SystemBars(
          navigationColor: Theme.of(context).scaffoldBackgroundColor,
          child: banner == null
              ? app
              : Column(
                  children: [
                    banner(context),
                    Expanded(
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: app,
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

Widget _emptyWusel(BuildContext context) => const EmptyWusel();

/// On shared and kiosk devices, the acting member's colour becomes the accent of the
/// whole interface (specs/08). Personal devices keep the brand accent.
class _MemberAccent extends ConsumerWidget {
  const _MemberAccent({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.watch(deviceProvider).value;
    final acting = ref.watch(actingProfileProvider);
    if (device == null || !device.deviceClass.isTapToSwitch || acting == null) {
      return child;
    }
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final member = members.where((m) => m.id == acting).firstOrNull;
    if (member == null) return child;
    return Theme(
      data: AppTheme.forMember(Theme.of(context), member.color),
      child: child,
    );
  }
}

/// Keeps the phone's local reminders in step (features/reminders): reads the sync once
/// at start, and re-plans whenever the app comes back to the foreground, since the days
/// and the OS permission may have moved on while it was closed.
class _ReminderHost extends ConsumerStatefulWidget {
  const _ReminderHost({required this.child});

  final Widget child;

  @override
  ConsumerState<_ReminderHost> createState() => _ReminderHostState();
}

class _ReminderHostState extends ConsumerState<_ReminderHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    ref
      ..invalidate(reminderPlanProvider)
      ..invalidate(notificationPermissionProvider)
      ..invalidate(reminderSetupProvider);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(reminderSyncProvider);
    return widget.child;
  }
}
