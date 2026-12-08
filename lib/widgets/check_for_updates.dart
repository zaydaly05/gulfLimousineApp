import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/locale_service.dart';
import '../motion/haptics.dart';
import '../services/app_update_service.dart';
import 'app_feedback.dart';

/// "Check for updates" row for the customer Profile screen. Shows the
/// installed version and installs the newest tester build when tapped.
class CheckForUpdatesTile extends StatefulWidget {
  const CheckForUpdatesTile({super.key, this.service});
  final AppUpdateService? service;

  @override
  State<CheckForUpdatesTile> createState() => _CheckForUpdatesTileState();
}

class _CheckForUpdatesTileState extends State<CheckForUpdatesTile>
    with _UpdateCheck {
  @override
  AppUpdateService? get injected => widget.service;

  @override
  Widget build(BuildContext context) {
    if (!service.isSupported) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(Icons.system_update, color: Colors.orange),
      title: Text(context.t('checkForUpdates')),
      subtitle: version == null
          ? null
          : Text(
              context.t('currentVersionIs', args: {'version': version!.label}),
            ),
      trailing: busy ? const _Spinner() : const Icon(Icons.chevron_right),
      onTap: runCheck,
    );
  }
}

/// Icon button for the admin dashboard app bar.
class CheckForUpdatesButton extends StatefulWidget {
  const CheckForUpdatesButton({super.key, this.service});
  final AppUpdateService? service;

  @override
  State<CheckForUpdatesButton> createState() => _CheckForUpdatesButtonState();
}

class _CheckForUpdatesButtonState extends State<CheckForUpdatesButton>
    with _UpdateCheck {
  @override
  AppUpdateService? get injected => widget.service;

  @override
  Widget build(BuildContext context) {
    if (!service.isSupported) return const SizedBox.shrink();
    return IconButton(
      tooltip: context.t('checkForUpdates'),
      onPressed: runCheck,
      icon: busy
          ? const _Spinner()
          : const Icon(Icons.system_update, color: Colors.orange),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();
  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.orange),
  );
}

/// Shared behaviour: load the version, run one check at a time, and say
/// what happened.
mixin _UpdateCheck<T extends StatefulWidget> on State<T> {
  AppUpdateService? get injected;
  AppUpdateService get service => injected ?? AppUpdateService.instance;

  AppVersion? version;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    if (service.isSupported) unawaited(_loadVersion());
  }

  Future<void> _loadVersion() async {
    final v = await service.currentVersion();
    if (mounted) setState(() => version = v);
  }

  Future<void> runCheck() async {
    if (busy) return;
    setState(() => busy = true);
    unawaited(Haptics.selection());
    final outcome = await service.checkAndUpdate(
      failedMessage: context.t('updateInstallFailed'),
    );
    if (!mounted) return;
    setState(() => busy = false);
    final messenger = ScaffoldMessenger.of(context);
    final label = version?.label ?? '';
    switch (outcome) {
      case UpdateOutcome.cancelled:
        return;
      case UpdateOutcome.upToDate:
        messenger.showSuccess(
          label.isEmpty
              ? context.t('upToDatePlain')
              : context.t('upToDate', args: {'version': label}),
        );
      case UpdateOutcome.started:
        messenger.showInfo(context.t('updateDownloading'));
      case UpdateOutcome.notTester:
        messenger.showInfo(context.t('updateNotTester'));
      case UpdateOutcome.network:
        messenger.showInfo(context.t('updateNetwork'));
      case UpdateOutcome.failed:
        messenger.showInfo(context.t('updateFailed'));
    }
  }
}
