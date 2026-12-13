import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wuselwall/app/theme/tokens.dart';
import 'package:wuselwall/app/theme/ww_colors.dart';
import 'package:wuselwall/core/error/result.dart';
import 'package:wuselwall/core/l10n/l10n.dart';
import 'package:wuselwall/core/links/open_links.dart';
import 'package:wuselwall/core/ui/async_value_view.dart';
import 'package:wuselwall/core/ui/snackbars.dart';
import 'package:wuselwall/features/identity/ui/guardian_gate.dart';
import 'package:wuselwall/features/photos/application/photo_actions.dart';
import 'package:wuselwall/features/photos/application/photo_providers.dart';
import 'package:wuselwall/features/photos/domain/photo_models.dart';
import 'package:wuselwall/features/photos/ui/photo_text.dart';
import 'package:wuselwall/features/settings/application/settings_view.dart';

/// The family's photo source on Einstellungen → Fotos (specs/32 "The settings page"):
/// who sees the pictures, then a card per kind of library the server knows. A guardian
/// connects, tests and disconnects it and chooses the album; another adult reads the
/// state.
class PhotoSourcesTile extends ConsumerWidget {
  const PhotoSourcesTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final catalogue = ref.watch(photoCatalogueProvider);
    final sources = ref.watch(photoSourcesProvider);
    final canEdit = ref.watch(photoGuardianProvider);
    final advanced = ref.watch(showAdvancedSettingsProvider);
    return Column(
      key: const ValueKey('settings-photos'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.photosEveryoneSees),
        const SizedBox(height: Tokens.space3),
        AsyncValueView<List<PhotoProviderInfo>>(
          value: catalogue,
          onRetry: () => ref.invalidate(photoCatalogueProvider),
          data: (kinds) => AsyncValueView<List<PhotoSource>>(
            value: sources,
            onRetry: () => ref.invalidate(photoSourcesProvider),
            data: (states) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final kind in kinds)
                  PhotoSourceCard(
                    key: ValueKey('photo-source-${kind.id}'),
                    info: kind,
                    source: states
                        .where((s) => s.provider == kind.id)
                        .firstOrNull,
                    canEdit: canEdit,
                    advanced: advanced,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One kind of library: its address and key while it is not connected, then its state,
/// the album, *Testen* and *Trennen*.
class PhotoSourceCard extends ConsumerStatefulWidget {
  const PhotoSourceCard({
    required this.info,
    required this.source,
    required this.canEdit,
    required this.advanced,
    super.key,
  });

  final PhotoProviderInfo info;

  /// Null for a kind the household never touched.
  final PhotoSource? source;
  final bool canEdit;
  final bool advanced;

  @override
  ConsumerState<PhotoSourceCard> createState() => _PhotoSourceCardState();
}

class _PhotoSourceCardState extends ConsumerState<PhotoSourceCard> {
  final _address = TextEditingController();
  final _key = TextEditingController();
  var _busy = false;

  /// The outcome of the last test: null before one.
  String? _testText;
  var _testOk = false;

  PhotoActions get _actions => ref.read(photoActionsProvider);
  String get _id => widget.info.id;

  @override
  void dispose() {
    _address.dispose();
    _key.dispose();
    super.dispose();
  }

  /// Runs a write as a guardian and shows a failure.
  Future<bool> _write(Future<Result<void>> Function() write) async {
    if (!await ensureGuardian(context, ref) || !mounted) return false;
    setState(() {
      _busy = true;
      _testText = null;
    });
    final result = await write();
    if (!mounted) return false;
    setState(() => _busy = false);
    if (result case Err(:final failure)) {
      context.showFailure(failure);
      return false;
    }
    return true;
  }

  Future<void> _connect() async {
    final ok = await _write(
      () => _actions.connect(
        _id,
        address: _address.text.trim(),
        key: _key.text.trim(),
      ),
    );
    if (!ok || !mounted) return;
    _key.clear();
    await _test();
  }

  Future<void> _disconnect() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.photosDisconnectAsk(widget.info.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('photo-disconnect-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.photosDisconnect),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _write(() => _actions.disconnect(_id));
  }

  Future<void> _test() async {
    final l10n = context.l10n;
    if (!await ensureGuardian(context, ref) || !mounted) return;
    setState(() {
      _busy = true;
      _testText = null;
    });
    final result = await _actions.test(_id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case Ok(:final value):
          _testOk = value.ok;
          _testText = value.ok
              ? l10n.photosTestOk
              : photoProblemText(l10n, value.error);
        case Err(:final failure):
          _testOk = false;
          _testText = failure.message(l10n);
      }
    });
  }

  Future<void> _chooseAlbum() async {
    if (!await ensureGuardian(context, ref) || !mounted) return;
    setState(() => _busy = true);
    final result = await _actions.albums(_id);
    if (!mounted) return;
    setState(() => _busy = false);
    final List<PhotoAlbum> albums;
    switch (result) {
      case Ok(:final value):
        albums = value;
      case Err(:final failure):
        context.showFailure(failure);
        return;
    }
    final current = widget.source?.albumId;
    final chosen = await showDialog<_AlbumChoice>(
      context: context,
      builder: (context) => _AlbumDialog(albums: albums, current: current),
    );
    if (chosen == null || !mounted || chosen.album?.id == current) return;
    await _write(() => _actions.setAlbum(_id, chosen.album));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ww = context.ww;
    final info = widget.info;
    final source = widget.source;
    final connected = source?.connected ?? false;
    final canEdit = widget.canEdit && !_busy;
    final address = ref.watch(photoAddressesProvider).value?[info.id];
    final lastError = connected ? source?.lastError : null;
    final small = theme.textTheme.bodySmall?.copyWith(color: ww.ink2);

    return Card(
      margin: const EdgeInsets.only(bottom: Tokens.space3),
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(info.name, style: theme.textTheme.titleMedium),
                  ),
                ),
                Icon(
                  connected ? Icons.check_circle_outline : Icons.link_off,
                  size: 18,
                  color: connected ? ww.success : ww.ink3,
                ),
                const SizedBox(width: Tokens.space1),
                Text(
                  connected ? l10n.photosConnected : l10n.photosNotConnected,
                  key: const ValueKey('photo-source-state'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: ww.ink2),
                ),
              ],
            ),
            if (!connected && widget.canEdit) ...[
              const SizedBox(height: Tokens.space2),
              if (info.needsAddress)
                TextField(
                  key: const ValueKey('photo-address'),
                  controller: _address,
                  enabled: canEdit,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.photosAddress,
                    hintText: 'https://',
                  ),
                ),
              const SizedBox(height: Tokens.space2),
              if (info.needsKey)
                TextField(
                  key: const ValueKey('photo-key'),
                  controller: _key,
                  enabled: canEdit,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l10n.photosApiKey),
                ),
              const SizedBox(height: Tokens.space2),
              Wrap(
                spacing: Tokens.space2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton(
                    key: const ValueKey('photo-connect'),
                    onPressed:
                        canEdit &&
                            (!info.needsKey || _key.text.trim().isNotEmpty) &&
                            (!info.needsAddress ||
                                _address.text.trim().startsWith('https://'))
                        ? _connect
                        : null,
                    child: Text(l10n.photosConnect),
                  ),
                  if (info.docsUrl ?? info.keyUrl case final url?)
                    TextButton(
                      onPressed: () => openTripLink(url),
                      child: Text(l10n.serviceGetKey),
                    ),
                ],
              ),
            ],
            if (connected) ...[
              const SizedBox(height: Tokens.space2),
              if (address != null)
                Text(
                  '${l10n.photosAddress}: $address',
                  key: const ValueKey('photo-address-line'),
                ),
              if (widget.canEdit && (source?.keyHint ?? '').isNotEmpty)
                Text(l10n.photosKeyHint(source!.keyHint!)),
              ListTile(
                key: const ValueKey('photo-album'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.photosAlbum),
                subtitle: Text(source?.albumName ?? l10n.photosAllPhotos),
                trailing: widget.canEdit
                    ? const Icon(Icons.chevron_right)
                    : null,
                onTap: canEdit ? _chooseAlbum : null,
                enabled: !widget.canEdit || canEdit,
              ),
              if (lastError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Tokens.space1),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 18, color: ww.ink2),
                      const SizedBox(width: Tokens.space2),
                      Expanded(
                        child: Text(
                          photoProblemText(l10n, lastError),
                          key: const ValueKey('photo-last-error'),
                          style: small,
                        ),
                      ),
                    ],
                  ),
                ),
              if (widget.canEdit)
                Wrap(
                  spacing: Tokens.space2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton(
                      key: const ValueKey('photo-test'),
                      onPressed: canEdit ? _test : null,
                      child: Text(l10n.photosTest),
                    ),
                    TextButton(
                      key: const ValueKey('photo-disconnect'),
                      onPressed: canEdit ? _disconnect : null,
                      child: Text(l10n.photosDisconnect),
                    ),
                  ],
                ),
              if (widget.advanced)
                Padding(
                  padding: const EdgeInsets.only(top: Tokens.space1),
                  child: Text(
                    l10n.serviceCallsToday(source?.callsToday ?? 0),
                    style: small,
                  ),
                ),
            ],
            if (_testText != null)
              Padding(
                padding: const EdgeInsets.only(top: Tokens.space2),
                child: Row(
                  children: [
                    Icon(
                      _testOk
                          ? Icons.check_circle_outline
                          : Icons.error_outline,
                      size: 18,
                      color: _testOk ? ww.success : theme.colorScheme.error,
                    ),
                    const SizedBox(width: Tokens.space1),
                    Expanded(
                      child: Text(
                        _testText!,
                        key: const ValueKey('photo-test-result'),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// What the album dialog answers: [album] null is the whole library.
class _AlbumChoice {
  const _AlbumChoice(this.album);

  final PhotoAlbum? album;
}

class _AlbumDialog extends StatelessWidget {
  const _AlbumDialog({required this.albums, required this.current});

  final List<PhotoAlbum> albums;
  final String? current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget row(PhotoAlbum? album) => ListTile(
      key: ValueKey('photo-album-${album?.id ?? 'all'}'),
      title: Text(album?.name ?? l10n.photosAllPhotos),
      trailing: album?.id == current ? const Icon(Icons.check) : null,
      onTap: () => Navigator.pop(context, _AlbumChoice(album)),
    );
    return AlertDialog(
      title: Text(l10n.photosAlbum),
      contentPadding: const EdgeInsets.symmetric(vertical: Tokens.space2),
      content: SizedBox(
        width: 360,
        child: ListView(
          shrinkWrap: true,
          children: [row(null), for (final album in albums) row(album)],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
