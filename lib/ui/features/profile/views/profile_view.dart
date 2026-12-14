import '../../../../data/repositories/devotional_progress_api.dart';
import '../../../../data/repositories/community_repository.dart';
import 'devotional_challenges_panel.dart';
import '../../../../data/services/store_updates.dart';
import '../../../../l10n/locale.dart';
import '../../../core/widgets/report_content.dart';
import '../../community/views/workspace_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'profile_header.dart';
import 'contact_sheet.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import '../../../../data/services/notification_service.dart';
import '../../community/view_models/community_view_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback_panel.dart';
import '../../../core/widgets/app_icon.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    required this.model,
    required this.notifications,
  });
  final CommunityViewModel model;
  final NotificationService notifications;
  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  bool working = false;
  String? error;
  Future<void> action(Future<void> Function() run) async {
    if (working) return;
    setState(() => working = true);
    try {
      await run();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = tr(
            "No pudimos completar la acción. Revisa tu conexión e inténtalo de nuevo.",
          ),
        );
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> logout() async {
    if (widget.model.pickingPhoto) return;
    if (widget.model.dirty && !await confirmDiscard(context)) return;
    await action(() async {
      try {
        await widget.notifications.disable().timeout(
          const Duration(seconds: 3),
        );
      } catch (_) {
        /* Notification cleanup must not block signing out. */
      }
      await widget.model.logout();
    });
  }

  Future<void> changeChurch() async {
    if (widget.model.dirty && !await confirmDiscard(context)) return;
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkspacePicker(model: widget.model),
      ),
    );
  }

  Future<void> openLink(Uri url) => action(() async {
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw StateError(tr('No browser'));
    }
  });

  @override
  Widget build(BuildContext context) {
    final notices = widget.notifications;
    final profile = widget.model.personal;
    final rating = switch (Theme.of(context).platform) {
      TargetPlatform.android => (
        url: playStoreListing,
        label: 'Valorar en Google Play',
      ),
      TargetPlatform.iOS => (
        url: appStoreReviewListing,
        label: 'Valorar en App Store',
      ),
      _ => null,
    };
    final session = widget.model.session!;
    final details = [
      if (session.permissions.contains('platform'))
        _ProfileRow(
          icon: Symbol.home,
          label: 'Iglesia seleccionada',
          value: session.churchName,
          onTap: changeChurch,
          actionLabel: 'Cambiar iglesia',
        ),
      if (profile.ministries.isNotEmpty)
        _ProfileRow(
          icon: Symbol.people,
          label: 'Ministerios',
          value: profile.ministries.join(' · '),
        ),
      if (widget.model.cell case final cell?)
        _ProfileRow(icon: Symbol.people, label: 'Mi célula', value: cell.name),
      if (profile.responsibilities.isNotEmpty)
        _ProfileRow(
          icon: Symbol.check,
          label: 'A mi cargo',
          value: profile.responsibilities.join('\n'),
        ),
    ];
    return ListenableBuilder(
      listenable: notices,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileHeader(model: widget.model),
          const SizedBox(height: 20),
          _ProfileGroup(
            rows: [
              _ProfileRow(
                icon: Symbol.edit,
                label: 'Editar mis datos',
                value: [
                  profile.phone.isEmpty ? tr('Teléfono') : profile.phone,
                  profile.birthday == null
                      ? tr('Cumpleaños')
                      : DateFormat.yMMMd(appLocale).format(profile.birthday!),
                ].join(' · '),
                onTap: () => showContactSheet(context, widget.model),
              ),
            ],
          ),
          if (widget.model.repository case ApiCommunityRepository repo) ...[
            const SizedBox(height: 24),
            DevotionalChallengesPanel(api: DevotionalProgressApi(repo.client)),
          ],
          if (details.isNotEmpty) ...[
            const SizedBox(height: 24),
            _ProfileGroup(rows: details),
          ],
          if (notices.enabled) ...[
            const SizedBox(height: 24),
            const _ProfileGroup(
              rows: [
                _ProfileRow(
                  icon: Symbol.bell,
                  label: 'Notificaciones activadas',
                ),
              ],
            ),
          ] else if (notices.canActivate) ...[
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: working || notices.activating
                    ? null
                    : () => action(
                        () => notices.enable(
                          widget.model.members,
                          widget.model.cell?.timezone ?? 'America/Lima',
                          assignments: profile.assignments,
                        ),
                      ),
                child: Text(tr("Activar notificaciones")),
              ),
            ),
          ],
          if (notices.activationStatus case final status?) ...[
            const SizedBox(height: 12),
            FeedbackPanel(status),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            FeedbackPanel(error!, error: true),
          ],
          const SizedBox(height: 24),
          _ProfileGroup(
            rows: [
              if (rating != null)
                _ProfileRow(
                  icon: Symbol.award,
                  label: rating.label,
                  onTap: () => openLink(rating.url),
                ),
              _ProfileRow(
                icon: Symbol.shield,
                label: 'Privacidad',
                onTap: () =>
                    openLink(Uri.parse('https://sheeplink.app/privacidad')),
              ),
              _ProfileRow(
                icon: Symbol.document,
                label: 'Términos',
                onTap: () =>
                    openLink(Uri.parse('https://sheeplink.app/terminos')),
              ),
              _ProfileRow(
                icon: Symbol.flag,
                label: 'Reportar contenido o usuario',
                onTap: () => openContentReport(
                  context,
                  widget.model.repository,
                  tr('Perfil móvil; comunidad {{p0}}', {
                    'p0': session.churchName,
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF80524A),
                backgroundColor: const Color(0xFFF6EFEB),
                side: const BorderSide(color: Color(0xFFE5D7D0)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const AppIcon(Symbol.logout, size: 20),
              onPressed:
                  working || widget.model.busy || widget.model.pickingPhoto
                  ? null
                  : logout,
              label: Text(tr("Cerrar sesión")),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileGroup extends StatelessWidget {
  const _ProfileGroup({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index != 0)
            const Divider(
              height: 1,
              indent: 48,
              endIndent: 16,
              color: AppTheme.control,
            ),
          row,
        ],
      ],
    ),
  );
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.actionLabel,
  });

  final Symbol icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme;
    final subtitle = switch ((value, actionLabel)) {
      (final String value, final String action) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: titles.bodyLarge),
          const SizedBox(height: 4),
          Text(
            tr(action),
            style: titles.labelLarge?.copyWith(color: AppTheme.forest),
          ),
        ],
      ),
      (final String value, _) => Text(value, style: titles.bodyLarge),
      _ => null,
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      minLeadingWidth: 20,
      horizontalTitleGap: 12,
      leading: AppIcon(icon, color: AppTheme.forest, size: 20),
      title: Text(
        tr(label),
        style: value == null
            ? titles.bodyLarge
            : titles.labelMedium?.copyWith(color: AppTheme.muted),
      ),
      subtitle: subtitle,
      onTap: onTap,
      trailing: onTap == null
          ? null
          : const AppIcon(Symbol.chevron, color: AppTheme.muted, size: 20),
    );
  }
}
