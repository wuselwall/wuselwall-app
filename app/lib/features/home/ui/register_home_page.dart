import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/app/theme/palette.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ui_register.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/ui/header_icon_button.dart';
import 'package:wuselwall/core/ui/module_band.dart';
import 'package:wuselwall/core/ui/nav_labels.dart';
import 'package:wuselwall/core/ui/system_bars.dart';
import 'package:wuselwall/features/board/application/board_providers.dart';
import 'package:wuselwall/features/board/ui/kiosk_canvas.dart';
import 'package:wuselwall/features/board/ui/kiosk_display.dart';
import 'package:wuselwall/features/board/ui/last_updated.dart';
import 'package:wuselwall/features/board/ui/week_board_page.dart';
import 'package:wuselwall/features/home/application/home_section.dart';
import 'package:wuselwall/features/home/application/home_slots.dart';
import 'package:wuselwall/features/home/application/home_tab.dart';
import 'package:wuselwall/features/identity/application/device_providers.dart';
import 'package:wuselwall/features/identity/ui/acting_profile_bar.dart';
import 'package:wuselwall/features/kid/ui/kid_home.dart';
import 'package:wuselwall/features/kid/ui/kid_simple_home.dart';
import 'package:wuselwall/features/reminders/ui/notification_prompt.dart';
import 'package:wuselwall/features/settings/application/settings_access.dart';
import 'package:wuselwall/features/settings/ui/look_chooser.dart';
import 'package:wuselwall/features/settings/ui/open_settings.dart';
import 'package:wuselwall/features/wusel/ui/ambience_sky.dart';
import 'package:wuselwall/features/wusel/ui/pixel_shift.dart';

/// Home for every register (specs/09 "Screens by register"). The adult home has one tab
/// per module, each a [HomeSection] owned by its feature. The kid
/// home is [KidHome] (features/kid). The kiosk shows the week board
/// (specs/09 "The week board") with no app bar and no navigation, and reverts to nobody
/// after 60 s idle. Nothing in the kiosk is smaller than 24 px.
class RegisterHomePage extends ConsumerWidget {
  const RegisterHomePage({required this.register, super.key});

  final UiRegister register;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A child under twelve has their simple view on every device (specs/09 "The simple
    // view"); [register] is the kid register for them, whatever the device is.
    final young = ref.watch(youngChildActingProvider)
        ? ref.watch(actingMemberProvider)
        : null;
    // The wall stays the wall while it shows a child's simple view: the device's own
    // register decides, and [register] alone where a caller names the kiosk.
    if (register == UiRegister.kiosk ||
        ref.watch(deviceRegisterProvider) == UiRegister.kiosk) {
      return IdleReverter(
        // The board goes back to key appointments (FR-8.11) and to this week when
        // nobody touches it; a child's simple view goes with the child.
        onIdle: () {
          ref.read(boardAllEventsProvider.notifier).set(false);
          ref.read(boardNextWeekProvider.notifier).set(false);
        },
        child: young != null
            // On the board's canvas, so a large panel shows it at the board's scale.
            ? KioskDisplay(
                child: PixelShift(
                  child: KioskCanvas(
                    child: KidSimpleHome(
                      key: ValueKey('simple-${young.id}'),
                      member: young,
                      onWall: true,
                    ),
                  ),
                ),
              )
            : const Scaffold(
                body: SafeArea(child: PixelShift(child: WeekBoardPage())),
              ),
      );
    }
    // `device.pixel_shift` may be on for any device (specs/26); PixelShift does
    // nothing while it is off.
    if (register == UiRegister.kid) {
      // A child's own phone has notifications too (the allowance, a birthday), so it
      // is offered them; the colours are not offered in this register, so nothing
      // is waited for.
      return NotificationPrompt(
        afterLooks: false,
        child: PixelShift(
          child: young != null
              ? KidSimpleHome(
                  key: ValueKey('simple-${young.id}'),
                  member: young,
                )
              : const KidHome(),
        ),
      );
    }

    final l10n = context.l10n;
    final adult = register == UiRegister.adult;
    final rail = adult && MediaQuery.sizeOf(context).width >= 840;
    final tabs = ref.watch(homeTabsProvider);
    final chosen = adult ? ref.watch(homeTabProvider) : HomeTab.shopping;
    // A tab switched off for whoever is here now (a child took the tablet): Today.
    final tab = tabs.contains(chosen) ? chosen : HomeTab.today;
    final sections = ref.watch(homeSectionsProvider);
    final section = sections[tab]!;
    // What waits on a destination, such as a guardian's approvals on Tasks (specs/16
    // step 10.5): each section counts its own.
    final badges = {
      for (final t in tabs)
        if (adult) t: sections[t]!.badge?.call(ref) ?? 0,
    };

    final controls = <Widget>[
      if (kDebugMode)
        IconButton(
          tooltip: l10n.systemTitle,
          icon: const Icon(Icons.developer_mode),
          onPressed: () => context.go(Routes.system),
        ),
      // The search (FR-10.3), for adults. The Calendar tab has its own way in, which
      // starts with the appointments: its bar is full, so the toolbar finds the place
      // (CalendarToolbar).
      if (adult && tab != HomeTab.calendar) const _SearchButton(),
      // A family tablet with nobody selected has no gear (specs/09).
      if (ref.watch(settingsGearVisibleProvider))
        HeaderIconButton(
          tooltip: l10n.settingsTitle,
          icon: Icons.settings,
          onPressed: () => unawaited(openSettings(context, ref)),
        ),
      // The last disc keeps its distance from the screen's edge.
      const SizedBox(width: 8),
    ];
    // Each module has its band (specs/26): the app bar and the selected destination
    // take it, so moving between modules is moving between colours.
    final module = homeTabModule(tab);
    final band = context.ww.band(module);
    // The module's picture stands before the buttons where the bar has room: beside a
    // plain title when the title leaves it, beside a section's own toolbar only on a
    // wide screen. Today's picture is its sky.
    final illustrated =
        tab != HomeTab.today &&
        (section.appBar == null
            ? ModuleIllustration.fits(
                context,
                title: section.label(l10n),
                controls: kMinInteractiveDimension * controls.length,
              )
            : homeBarIsWide(context));
    final actions = [if (illustrated) ModuleIllustration(module), ...controls];
    final base = Theme.of(context);
    final home = Theme(
      data: base.copyWith(
        appBarTheme: base.appBarTheme.copyWith(backgroundColor: band),
        navigationRailTheme: base.navigationRailTheme.copyWith(
          indicatorColor: band,
        ),
        navigationBarTheme: base.navigationBarTheme.copyWith(
          indicatorColor: band,
        ),
      ),
      child: Scaffold(
        appBar:
            section.appBar?.call(context, actions) ??
            AppBar(
              title: tab == HomeTab.today
                  // The Ferien's first and last day hang their ribbon beside the
                  // title, where it never covers it (specs/26).
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text(section.label(l10n))),
                        const Flexible(
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: Tokens.space3,
                            ),
                            child: FerienRibbon(),
                          ),
                        ),
                      ],
                    )
                  : Text(section.label(l10n)),
              bottom: section.bottom,
              actions: actions,
              // Today's header is the sky of the hour (specs/26 "Ambience").
              flexibleSpace: tab == HomeTab.today
                  ? AmbienceSky(
                      fallback: band,
                      ribbon: false,
                      child: const SizedBox.expand(),
                    )
                  : null,
            ),
        body: SafeArea(
          bottom: rail,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (rail) ...[
                _AdultNavRail(
                  tabs: tabs,
                  tab: tab,
                  sections: sections,
                  badges: badges,
                  onSelect: (t) => ref.read(homeTabProvider.notifier).select(t),
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(
                child: Column(
                  children: [
                    const StaleStrip(),
                    Expanded(child: WithActingProfileBar(child: section.body)),
                  ],
                ),
              ),
            ],
          ),
        ),
        // A page's own floating buttons sit above the person bar of a shared device.
        floatingActionButton: section.fab == null
            ? null
            : Padding(
                padding: EdgeInsets.only(
                  bottom: ActingProfileBar.extentOf(context, ref),
                ),
                child: section.fab!(context),
              ),
        bottomNavigationBar: adult && !rail
            ? _AdultNavBar(
                tabs: tabs,
                tab: tab,
                sections: sections,
                badges: badges,
                onSelect: (t) => ref.read(homeTabProvider.notifier).select(t),
              )
            : null,
      ),
    );
    // A personal device is offered its colours once, here (specs/20), and on a later
    // start its notifications (specs/09 "Asking for notifications").
    return FirstLookPrompt(
      child: NotificationPrompt(child: PixelShift(child: home)),
    );
  }
}

/// Opens the search over everything (FR-10.3).
class _SearchButton extends StatelessWidget {
  const _SearchButton();

  @override
  Widget build(BuildContext context) => HeaderIconButton(
    key: const ValueKey('home-search'),
    tooltip: context.l10n.searchTitle,
    icon: Icons.search,
    onPressed: () => unawaited(context.push(Routes.search)),
  );
}

/// Same destinations and tab state as the phone, with room for all labels. Scrolling
/// keeps every destination reachable in short landscape windows and at large text sizes.
class _AdultNavRail extends StatelessWidget {
  const _AdultNavRail({
    required this.tabs,
    required this.tab,
    required this.sections,
    required this.badges,
    required this.onSelect,
  });

  /// The destinations offered to whoever is at the device ([homeTabsProvider]).
  final List<HomeTab> tabs;
  final HomeTab tab;
  final Map<HomeTab, HomeSection> sections;
  final Map<HomeTab, int> badges;
  final ValueChanged<HomeTab> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: IntrinsicHeight(
          child: NavigationRail(
            selectedIndex: tabs.indexOf(tab),
            onDestinationSelected: (i) => onSelect(tabs[i]),
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final t in tabs)
                NavigationRailDestination(
                  icon: Badge.count(
                    count: badges[t] ?? 0,
                    isLabelVisible: (badges[t] ?? 0) > 0,
                    child: Icon(sections[t]!.icon),
                  ),
                  label: Text(
                    (sections[t]!.navLabel ?? sections[t]!.label)(context.l10n),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The adult home's six destinations (specs/09). The labels keep to one line: their
/// font shrinks until the longest fits, the Stundenplan takes its short label where
/// even that is not enough, and the text scale grows only to 1.3 here.
class _AdultNavBar extends StatelessWidget {
  const _AdultNavBar({
    required this.tabs,
    required this.tab,
    required this.sections,
    required this.badges,
    required this.onSelect,
  });

  /// The destinations offered to whoever is at the device ([homeTabsProvider]).
  final List<HomeTab> tabs;
  final HomeTab tab;
  final Map<HomeTab, HomeSection> sections;
  final Map<HomeTab, int> badges;
  final ValueChanged<HomeTab> onSelect;

  String _label(AppLocalizations l10n, HomeTab t, {bool short = false}) {
    if (short && t == HomeTab.schedule) return l10n.scheduleNavLabel;
    return (sections[t]!.navLabel ?? sections[t]!.label)(l10n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final base = theme.textTheme.labelMedium ?? const TextStyle(fontSize: 12);
    final full = fitNavLabels(context, [
      for (final t in tabs) _label(l10n, t),
    ], base: base);
    final short = !full.fits;
    final style = short
        ? fitNavLabels(
            context,
            [for (final t in tabs) _label(l10n, t, short: true)],
            base: base,
            // A very small phone: smaller still rather than a broken word.
            minSize: 9,
          ).style
        : full.style;
    return SystemBars(
      navigationColor: theme.colorScheme.surfaceContainer,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Theme(
          data: theme.copyWith(
            navigationBarTheme: theme.navigationBarTheme.copyWith(
              labelTextStyle: WidgetStateProperty.resolveWith(
                (states) =>
                    (theme.navigationBarTheme.labelTextStyle?.resolve(states) ??
                            base)
                        .copyWith(fontSize: style.fontSize),
              ),
            ),
          ),
          // The floor: at a very large text scale a label shortens with "…" rather
          // than break inside its word.
          child: DefaultTextStyle.merge(
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            child: NavigationBar(
              selectedIndex: tabs.indexOf(tab),
              onDestinationSelected: (i) => onSelect(tabs[i]),
              // A phone's bar is lower than Material's (specs/09 "the bottom bar").
              height: navBarHeight(context),
              // Six destinations do not fit a phone with their labels: there only
              // the selected one is labelled, the others keep their tooltip.
              labelBehavior: MediaQuery.sizeOf(context).width < navBarPhoneWidth
                  ? NavigationDestinationLabelBehavior.onlyShowSelected
                  : null,
              destinations: [
                for (final t in tabs)
                  NavigationDestination(
                    icon: Badge.count(
                      count: badges[t] ?? 0,
                      isLabelVisible: (badges[t] ?? 0) > 0,
                      child: Icon(sections[t]!.icon),
                    ),
                    label: unbreakable(_label(l10n, t, short: short)),
                    tooltip: sections[t]!.label(l10n),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The colour of each destination (specs/26 "Module bands").
AppModule homeTabModule(HomeTab tab) => switch (tab) {
  HomeTab.today => AppModule.today,
  HomeTab.calendar => AppModule.calendar,
  HomeTab.schedule => AppModule.schedule,
  HomeTab.tasks => AppModule.tasks,
  HomeTab.meals => AppModule.meals,
  HomeTab.shopping => AppModule.shopping,
};
