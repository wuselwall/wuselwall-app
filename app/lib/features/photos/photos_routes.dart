import 'package:go_router/go_router.dart';
import 'package:wuselwall/app/router.dart';
import 'package:wuselwall/features/photos/ui/photo_viewer_page.dart';

/// The page of the photos (ADR-024, specs/32): the router has it only while the module
/// is on. The module's settings are a group of Einstellungen (`Routes.settingsPhotos`),
/// whose page is Settings' own.
final List<RouteBase> photosRoutes = [
  materialRoute(
    path: Routes.photosView,
    builder: (_, state) => PhotoViewerPage(
      args: switch (state.extra) {
        final PhotoViewArgs args => args,
        _ => null,
      },
    ),
  ),
];
