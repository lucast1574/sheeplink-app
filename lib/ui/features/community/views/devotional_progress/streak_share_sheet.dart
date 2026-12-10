import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/feedback_panel.dart';
import 'streak_labels.dart';
import '../../../../core/widgets/app_modal.dart';

Future<void> showStreakShareSheet(BuildContext context, int days) =>
    showAppSheet<void>(
      context: context,
      builder: (_) => _StreakShareSheet(days: days),
    );

class _StreakShareSheet extends StatefulWidget {
  const _StreakShareSheet({required this.days});

  final int days;

  @override
  State<_StreakShareSheet> createState() => _StreakShareSheetState();
}

class _StreakShareSheetState extends State<_StreakShareSheet> {
  final _poster = GlobalKey();
  bool _sharing = false;
  bool _failed = false;

  Future<void> _share(BuildContext buttonContext) async {
    if (_sharing) return;
    final button = buttonContext.findRenderObject()! as RenderBox;
    final origin = button.localToGlobal(Offset.zero) & button.size;
    setState(() {
      _sharing = true;
      _failed = false;
    });
    var failed = false;
    try {
      final poster =
          _poster.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await poster.toImage(pixelRatio: 1080 / poster.size.width);
      final ByteData? png;
      try {
        png = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (!mounted) return;
      if (png == null) throw StateError('PNG encoding failed');

      final title = tr('Mi racha devocional');
      final result = await SharePlus.instance.share(
        ShareParams(
          title: title,
          subject: title,
          text: '$title\n${streakDaysLabel(widget.days)} · SheepLink',
          files: [
            XFile.fromData(
              png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
              mimeType: 'image/png',
            ),
          ],
          fileNameOverrides: const ['sheeplink-racha.png'],
          sharePositionOrigin: origin,
        ),
      );
      failed = result.status == ShareResultStatus.unavailable;
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) {
        setState(() {
          _sharing = false;
          _failed = failed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sharing,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('Compartir racha'),
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 216),
                child: AspectRatio(
                  aspectRatio: 9 / 16,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: RepaintBoundary(
                      key: _poster,
                      child: FittedBox(
                        child: SizedBox(
                          width: 216,
                          height: 384,
                          child: _StreakPoster(days: widget.days),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_failed) ...[
              FeedbackPanel(
                tr('No se pudo compartir. Inténtalo de nuevo.'),
                error: true,
              ),
              const SizedBox(height: 12),
            ],
            Builder(
              builder: (buttonContext) => FilledButton.icon(
                onPressed: _sharing ? null : () => _share(buttonContext),
                icon: const AppIcon(Symbol.share, size: 18),
                label: Text(tr('Compartir')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StreakPoster extends StatelessWidget {
  const _StreakPoster({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme;
    return ColoredBox(
      color: AppTheme.forest,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SvgPicture.asset(
                  'assets/brand/mark-white.svg',
                  width: 24,
                  height: 24,
                  colorFilter: const ColorFilter.mode(
                    AppTheme.paper,
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'SheepLink',
                    textScaler: TextScaler.noScaling,
                    style: titles.titleMedium?.copyWith(color: AppTheme.paper),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: AppTheme.leaf,
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircleAvatar(
                      radius: 32,
                      backgroundColor: AppTheme.paper,
                      child: AppIcon(
                        Symbol.flame,
                        size: 40,
                        color: AppTheme.forest,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr('Mi racha devocional'),
                      textScaler: TextScaler.noScaling,
                      style: titles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        streakDaysLabel(days),
                        textScaler: TextScaler.noScaling,
                        style: titles.headlineLarge?.copyWith(
                          color: AppTheme.forest,
                          fontSize: 36,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'sheeplink.app',
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: titles.bodyMedium?.copyWith(color: AppTheme.paper),
            ),
          ],
        ),
      ),
    );
  }
}
