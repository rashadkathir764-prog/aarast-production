import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../experience_v3/aarast_v3.dart';
import '../l10n/aarast_text.dart';

/// RA-MO-97: what the app shows when it cannot open the phone's secure store
/// or its offline database at start. It used to be a sentence with nothing
/// to press, the same on every launch. [onRetry] starts the app again;
/// [onReset], given only when the secure store is what failed, erases what
/// this phone keeps (after saying what is lost) and starts again.
class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({required this.onRetry, this.onReset, super.key});

  final Future<void> Function() onRetry;
  final Future<void> Function()? onReset;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: _StartupFailure(onRetry: onRetry, onReset: onReset),
    );
  }
}

class _StartupFailure extends StatefulWidget {
  const _StartupFailure({required this.onRetry, required this.onReset});

  final Future<void> Function() onRetry;
  final Future<void> Function()? onReset;

  @override
  State<_StartupFailure> createState() => _StartupFailureState();
}

class _StartupFailureState extends State<_StartupFailure> {
  bool _busy = false;

  /// One action at a time; a start that fails again leaves the screen as
  /// it was, with its buttons.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on Object {
      // The app could still not open: this screen stays.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmReset(Future<void> Function() reset) async {
    final text = aarastText;
    final yes = await showJourneySheet<bool>(
      context: context,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: JourneySheetBody(
          title: text.startupFailureResetTitle,
          subtitle: text.startupFailureResetBody,
          children: [
            JourneyButton(
              key: const ValueKey('startup-failure-reset-confirm'),
              label: text.startupFailureResetConfirm,
              background: AarastV3Color.danger,
              expand: true,
              large: true,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            const SizedBox(height: AarastV3Space.x2),
            JourneyButton.quiet(
              key: const ValueKey('startup-failure-reset-cancel'),
              label: text.startupFailureResetCancel,
              expand: true,
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      ),
    );
    if (yes == true) await _run(reset);
  }

  @override
  Widget build(BuildContext context) {
    final text = aarastText;
    final reset = widget.onReset;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AarastV3Space.x8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(LucideIcons.shieldCheck, size: AarastV3Icon.hero),
                  const SizedBox(height: AarastV3Space.x5),
                  Text(
                    text.startupFailureTitle,
                    textAlign: TextAlign.center,
                    style: JourneyType.of(
                      JourneyType.pageTitle,
                      weight: JourneyType.bold,
                    ),
                  ),
                  const SizedBox(height: AarastV3Space.x3),
                  Text(
                    text.startupFailureBody,
                    textAlign: TextAlign.center,
                    style: JourneyType.of(JourneyType.lead),
                  ),
                  const SizedBox(height: AarastV3Space.x6),
                  JourneyButton(
                    key: const ValueKey('startup-failure-retry'),
                    label: text.startupFailureRetry,
                    expand: true,
                    large: true,
                    onPressed: _busy ? null : () => _run(widget.onRetry),
                  ),
                  if (reset != null) ...[
                    const SizedBox(height: AarastV3Space.x2),
                    JourneyButton.quiet(
                      key: const ValueKey('startup-failure-reset'),
                      label: text.startupFailureReset,
                      expand: true,
                      onPressed: _busy ? null : () => _confirmReset(reset),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
