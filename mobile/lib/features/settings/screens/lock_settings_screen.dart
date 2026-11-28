import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/security/app_lock_controller.dart';
import '../../../core/security/app_lock_gate.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';

/// g08 «قفل التطبيق», drawn as the lock's settings (C50): with no code, the
/// pad chooses one and asks it again; with a code, change it or take the
/// lock off. The fingerprint key is left out (no biometric support in this
/// build, D24).
class LockSettingsScreen extends StatefulWidget {
  const LockSettingsScreen({super.key});

  @override
  State<LockSettingsScreen> createState() => _LockSettingsScreenState();
}

class _LockSettingsScreenState extends State<LockSettingsScreen> {
  /// Choosing a code: null before the first entry, then the first entry.
  bool _choosing = false;
  String? _first;
  bool _mismatch = false;

  /// RA-MO-156: what waits for the current code (change it, or take the
  /// lock off); null when nothing does.
  _AfterCode? _confirming;
  bool _wrongCode = false;

  @override
  Widget build(BuildContext context) {
    AppLockController? lock;
    try {
      lock = context.watch<AppLockController>();
    } on ProviderNotFoundException {
      lock = null;
    }
    final controller = lock;
    final choosing = _choosing || (controller != null && !controller.isEnabled);

    final Widget body;
    if (controller == null || controller.userId == null) {
      body = Text(
        context.say(
          'ادخل حسابك أولًا لتقفل التطبيق برمز.',
          'ادخلي حسابك أولًا لتقفلي التطبيق برمز.',
        ),
        textAlign: TextAlign.center,
        style: JourneyType.of(JourneyType.lead, color: AarastV3Color.onPrimary),
      );
    } else if (_confirming case final action?) {
      final wait = controller.waitRemaining;
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.say('اكتب رمزك الحالي', 'اكتبي رمزك الحالي'),
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.lead,
              weight: JourneyType.bold,
              color: AarastV3Color.onPrimary,
            ),
          ),
          const SizedBox(height: AarastV3Space.x1),
          Text(
            wait > Duration.zero
                ? context.say(
                    'أعد المحاولة بعد ${wait.inSeconds + 1} ثانية.',
                    'أعيدي المحاولة بعد ${wait.inSeconds + 1} ثانية.',
                  )
                : _wrongCode
                ? 'الرمز غير صحيح.'
                : action == _AfterCode.turnOff
                ? 'لنتأكد أنك صاحب الجوال قبل إزالة القفل.'
                : 'لنتأكد أنك صاحب الجوال قبل تغييره.',
            key: const Key('lock-confirm-line'),
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.small,
              color: context.accent.onPrimaryMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.x5),
          AppLockCodePad(
            key: ValueKey('confirm-$_wrongCode'),
            dark: true,
            onCompleted: (code) => _confirmed(controller, action, code),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyTextAction(
            key: const Key('lock-confirm-cancel'),
            label: 'رجوع',
            color: AarastV3Color.onPrimary,
            onPressed: () => setState(() {
              _confirming = null;
              _wrongCode = false;
            }),
          ),
        ],
      );
    } else if (choosing) {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _mismatch
                ? context.say(
                    'الرمزان مختلفان، ابدأ من جديد',
                    'الرمزان مختلفان، ابدئي من جديد',
                  )
                : _first == null
                ? context.say(
                    'اختر رمزًا من 4 أرقام',
                    'اختاري رمزًا من 4 أرقام',
                  )
                : context.say('اكتبه مجددًا', 'اكتبيه مجددًا'),
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.lead,
              weight: JourneyType.bold,
              color: AarastV3Color.onPrimary,
            ),
          ),
          const SizedBox(height: AarastV3Space.x1),
          Text(
            context.say(
              'لا تستخدم تاريخ ميلاد أو رقمًا يعرفه غيرك.',
              // «لا» forbids: the jussive, «لا تستخدمي».
              'لا تستخدمي تاريخ ميلاد أو رقمًا يعرفه غيرك.',
            ),
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.small,
              color: context.accent.onPrimaryMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.x5),
          AppLockCodePad(
            key: ValueKey(_first == null ? 'first' : 'confirm'),
            dark: true,
            onCompleted: (code) => _entered(controller, code),
          ),
        ],
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            LucideIcons.lock,
            size: AarastV3Icon.feature,
            color: AarastV3Color.onPrimary,
          ),
          const SizedBox(height: AarastV3Space.x3),
          Text(
            'التطبيق مقفل برمزك',
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.lead,
              weight: JourneyType.bold,
              color: AarastV3Color.onPrimary,
            ),
          ),
          const SizedBox(height: AarastV3Space.x1),
          Text(
            context.say(
              'نطلبه حين تفتح التطبيق، وبعد دقيقة خارجه.',
              'نطلبه حين تفتحين التطبيق، وبعد دقيقة خارجه.',
            ),
            textAlign: TextAlign.center,
            style: JourneyType.of(
              JourneyType.body,
              color: context.accent.onPrimaryMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.x5),
          JourneyButton(
            key: const Key('lock-change-code'),
            label: context.say('غيّر الرمز', 'غيّري الرمز'),
            background: AarastV3Color.paper,
            foreground: context.accent.primary,
            expand: true,
            onPressed: () => setState(() {
              _confirming = _AfterCode.change;
              _wrongCode = false;
            }),
          ),
          const SizedBox(height: AarastV3Space.x2),
          Center(
            child: JourneyTextAction(
              key: const Key('lock-turn-off'),
              label: context.say('أزل القفل', 'أزيلي القفل'),
              color: AarastV3Color.onPrimary,
              onPressed: () => setState(() {
                _confirming = _AfterCode.turnOff;
                _wrongCode = false;
              }),
            ),
          ),
        ],
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AarastScreenFrame(
        backgroundColor: context.accent.primary,
        child: ListView(
          padding: AarastV3Density.pageInsets,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: JourneyRoundButton(
                icon: LucideIcons.arrowRight,
                tooltip: 'رجوع',
                size: AarastV3Size.mark,
                onPressed: _close,
              ),
            ),
            const SizedBox(height: AarastV3Space.x4),
            const Center(
              child: JourneyWordmark(color: AarastV3Color.onPrimary),
            ),
            const SizedBox(height: AarastV3Space.x6),
            body,
          ],
        ),
      ),
    );
  }

  Future<void> _entered(AppLockController lock, String code) async {
    final first = _first;
    if (first == null) {
      setState(() {
        _first = code;
        _mismatch = false;
      });
      return;
    }
    if (first != code) {
      setState(() {
        _first = null;
        _mismatch = true;
      });
      return;
    }
    await lock.setCode(code);
    if (!mounted) return;
    setState(() {
      _choosing = false;
      _first = null;
    });
    AarastToast.showSuccess(context, 'قُفل التطبيق برمزك.');
  }

  Future<void> _confirmed(
    AppLockController lock,
    _AfterCode action,
    String code,
  ) async {
    final ok = await lock.confirmCode(code);
    if (!mounted) return;
    if (!ok) {
      setState(() => _wrongCode = true);
      return;
    }
    setState(() {
      _confirming = null;
      _wrongCode = false;
    });
    switch (action) {
      case _AfterCode.change:
        setState(() {
          _choosing = true;
          _first = null;
          _mismatch = false;
        });
      case _AfterCode.turnOff:
        await _turnOff(lock);
    }
  }

  Future<void> _turnOff(AppLockController lock) async {
    await lock.disable();
    if (!mounted) return;
    AarastToast.showInfo(context, 'أزلنا قفل التطبيق.');
    _close();
  }

  void _close() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      GoRouter.maybeOf(context)?.go(AppRouter.more);
    }
  }
}

/// What the current code is asked for (RA-MO-156).
enum _AfterCode { change, turnOff }
