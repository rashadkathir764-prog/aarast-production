import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../experience_v3/aarast_v3.dart';
import '../widgets/aarast_pressable.dart';
import 'app_lock_controller.dart';

/// Covers the app with the lock screen while the account's app lock is
/// closed (V1 checklist 4.15). The app underneath keeps its navigation, so
/// unlocking returns exactly where the user was.
class AppLockGate extends StatelessWidget {
  const AppLockGate({
    required this.child,
    required this.onForgotCode,
    this.name,
    super.key,
  });

  final Widget child;

  /// Signs the account out after its code was cleared.
  final Future<void> Function() onForgotCode;

  /// The account's name, for the letter on the lock (w07).
  final String? name;

  @override
  Widget build(BuildContext context) {
    AppLockController? lock;
    try {
      lock = context.watch<AppLockController>();
    } on ProviderNotFoundException {
      return child;
    }
    final covered = lock.isPending || lock.isLocked;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Hidden content cannot be read by accessibility services either.
        ExcludeSemantics(excluding: covered, child: child),
        if (lock.isPending)
          const ColoredBox(color: AarastV3Color.canvas)
        else if (lock.isLocked)
          AppLockScreen(lock: lock, onForgotCode: onForgotCode, name: name),
      ],
    );
  }
}

/// w07 «أدخل رمز القفل», and w08 once codes go wrong.
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({
    required this.lock,
    required this.onForgotCode,
    this.name,
    super.key,
  });

  final AppLockController lock;
  final Future<void> Function() onForgotCode;
  final String? name;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  bool _wrong = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    if (widget.lock.waitRemaining > Duration.zero) _tick();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _submit(String code) async {
    final opened = await widget.lock.unlock(code);
    if (!mounted || opened) return;
    setState(() => _wrong = true);
    if (widget.lock.waitRemaining > Duration.zero) _tick();
  }

  void _tick() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() {});
      if (widget.lock.waitRemaining == Duration.zero) timer.cancel();
    });
  }

  /// The lock covers the app's navigator, so a sheet or dialog would open
  /// under it; the forgotten-code question is asked on the lock itself.
  bool _confirmingForgot = false;

  Future<void> _forget() async {
    await widget.lock.forgetForSignOut();
    await widget.onForgotCode();
  }

  @override
  Widget build(BuildContext context) {
    final wait = widget.lock.waitRemaining;
    final waiting = wait > Duration.zero;
    final failures = widget.lock.failedAttempts;
    final name = widget.name?.trim() ?? '';
    final String title;
    final String? line;
    if (waiting) {
      title = failures >= AppLockController.freeAttempts
          ? 'الرمز غير صحيح، المحاولات: $failures'
          : 'الرمز غير صحيح';
      line = '${context.say('أعد', 'أعيدي')} المحاولة بعد ${_clock(wait)}';
    } else if (_wrong) {
      title = 'الرمز غير صحيح';
      line = '${context.say('أعد', 'أعيدي')} المحاولة';
    } else {
      title = context.say('أدخل رمز القفل', 'أدخلي رمز القفل');
      line = null;
    }
    final error = waiting || _wrong;
    return Material(
      key: const Key('app-lock-screen'),
      color: AarastV3Color.canvas,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AarastV3Space.x6,
              AarastV3Space.x8,
              AarastV3Space.x6,
              AarastV3Space.x6,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AarastV3Density.narrowWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const JourneyWordmark(),
                  const SizedBox(height: AarastV3Space.x5),
                  JourneyAvatar(
                    letter: name.isEmpty ? '' : name.characters.first,
                    color: AarastV3Color.saffron,
                    size: AarastV3Size.markLarge,
                  ),
                  const SizedBox(height: AarastV3Space.x3),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: JourneyType.of(
                      JourneyType.pageTitle,
                      weight: JourneyType.bold,
                      color: error ? AarastV3Color.danger : AarastV3Color.text,
                    ),
                  ),
                  if (line != null) ...[
                    const SizedBox(height: AarastV3Space.x1),
                    Text(
                      line,
                      textAlign: TextAlign.center,
                      style: JourneyType.of(
                        JourneyType.body,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ],
                  const SizedBox(height: AarastV3Space.x5),
                  if (_confirmingForgot)
                    _ForgotConfirm(
                      onForget: _forget,
                      onBack: () => setState(() => _confirmingForgot = false),
                    )
                  else
                    AppLockCodePad(
                      enabled: !waiting,
                      failed: waiting,
                      onCompleted: _submit,
                    ),
                  const SizedBox(height: AarastV3Space.x4),
                  // w08: while the pad waits the note is the way out, so it
                  // opens the same confirmation as the link it replaces.
                  if (waiting && !_confirmingForgot)
                    AarastPressable(
                      key: const Key('app-lock-forgot'),
                      onTap: () => setState(() => _confirmingForgot = true),
                      borderRadius: BorderRadius.circular(
                        AarastV3Radius.surface,
                      ),
                      child: JourneyNote(
                        icon: LucideIcons.keyRound,
                        text: context.say(
                          'نسيت الرمز؟ ادخل برقم جوالك ورمز واتساب، فيُزال '
                              'القفل وتختار رمزًا جديدًا.',
                          'نسيتِ الرمز؟ ادخلي برقم جوالك ورمز واتساب، فيُزال '
                              'القفل وتختارين رمزًا جديدًا.',
                        ),
                      ),
                    )
                  else if (!_confirmingForgot)
                    JourneyTextAction(
                      key: const Key('app-lock-forgot'),
                      label: context.say('نسيت الرمز؟', 'نسيتِ الرمز؟'),
                      color: context.accent.primary,
                      onPressed: () => setState(() => _confirmingForgot = true),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «نسيت الرمز؟» answered on the lock: sign out and clear the code.
class _ForgotConfirm extends StatelessWidget {
  const _ForgotConfirm({required this.onForget, required this.onBack});

  final VoidCallback onForget;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return JourneyBox(
      padding: const EdgeInsets.all(AarastV3Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.say('نسيت الرمز؟', 'نسيتِ الرمز؟'),
            style: JourneyType.of(JourneyType.lead, weight: JourneyType.bold),
          ),
          const SizedBox(height: AarastV3Space.x1),
          Text(
            'نخرجك من الحساب ونزيل الرمز. '
            '${context.say('ادخل', 'ادخلي')} من جديد برقم جوالك '
            'ورمز واتساب، وبياناتك محفوظة في حسابك.',
            style: JourneyType.of(
              JourneyType.body,
              color: AarastV3Color.textMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.x4),
          JourneyButton(
            key: const Key('app-lock-forgot-confirm'),
            label: ReaderVoice.say('اخرج وأزل الرمز', 'اخرجي وأزيلي الرمز'),
            expand: true,
            onPressed: onForget,
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyButton.quiet(
            label: ReaderVoice.say('ارجع', 'ارجعي'),
            expand: true,
            onPressed: onBack,
          ),
        ],
      ),
    );
  }
}

/// «0:30».
String _clock(Duration wait) {
  final seconds = wait.inSeconds + (wait.inMilliseconds % 1000 > 0 ? 1 : 0);
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Four dots and a digit pad (no system keyboard, so nothing is predicted
/// or remembered). Calls [onCompleted] with the full code and clears. On
/// the teal of g08 [dark] draws it in white.
class AppLockCodePad extends StatefulWidget {
  const AppLockCodePad({
    required this.onCompleted,
    this.enabled = true,
    this.failed = false,
    this.dark = false,
    super.key,
  });

  final FutureOr<void> Function(String code) onCompleted;
  final bool enabled;

  /// w08: the dots turn red while the pad waits.
  final bool failed;
  final bool dark;

  @override
  State<AppLockCodePad> createState() => _AppLockCodePadState();
}

class _AppLockCodePadState extends State<AppLockCodePad> {
  String _code = '';

  Future<void> _press(String digit) async {
    if (!widget.enabled || _code.length >= AppLockController.codeLength) return;
    setState(() => _code += digit);
    if (_code.length == AppLockController.codeLength) {
      final code = _code;
      await widget.onCompleted(code);
      if (mounted) setState(() => _code = '');
    }
  }

  void _erase() {
    if (_code.isEmpty) return;
    setState(() => _code = _code.substring(0, _code.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final dot = widget.dark
        ? AarastV3Color.onPrimary
        : widget.failed
        ? AarastV3Color.danger
        : context.accent.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'أُدخل ${_code.length} من ${AppLockController.codeLength}',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < AppLockController.codeLength; index++)
                Container(
                  width: AarastV3Icon.sm,
                  height: AarastV3Icon.sm,
                  margin: const EdgeInsets.symmetric(
                    horizontal: AarastV3Space.x2,
                  ),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index < _code.length || widget.failed
                        ? dot
                        : Colors.transparent,
                    border: Border.all(
                      color: dot,
                      width: AarastV3Size.lineStrong,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AarastV3Space.x8),
        // Digits read left to right like a phone pad, even in Arabic. The
        // wide g08 pad shrinks to fit a 320-point phone.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ])
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (final digit in row) _key(digit)],
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _tile(null),
                    _key('0'),
                    _tile(
                      erase: true,
                      Semantics(
                        button: true,
                        label: 'مسح',
                        child: Tooltip(
                          message: 'مسح',
                          child: AarastPressable(
                            onTap: widget.enabled ? _erase : null,
                            borderRadius: BorderRadius.circular(
                              AarastV3Radius.card,
                            ),
                            child: Center(
                              child: Icon(
                                LucideIcons.delete,
                                size: AarastV3Icon.lg,
                                color: _ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color get _ink {
    if (widget.dark) return AarastV3Color.onPrimary;
    return widget.enabled ? AarastV3Color.text : AarastV3Color.textFaint;
  }

  /// g08 draws round 78-point keys spread wide, with the erase key bare;
  /// w07 draws rounded 74×62 tiles.
  Widget _tile(Widget? child, {bool erase = false}) {
    final Color fill;
    if (widget.dark) {
      fill = child == null || erase
          ? Colors.transparent
          : AarastV3Color.paper.withValues(alpha: 0.14);
    } else {
      fill = widget.enabled ? AarastV3Color.paper : AarastV3Color.line;
    }
    return Padding(
      padding: widget.dark
          ? const EdgeInsets.symmetric(
              horizontal: AarastV3Space.x4,
              vertical: AarastV3Space.x2,
            )
          : const EdgeInsets.all(AarastV3Space.x1),
      child: Container(
        width: widget.dark ? 78 : 74,
        height: widget.dark ? AarastV3Size.markHero : AarastV3Size.markLarge,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(widget.dark ? 39 : 22),
        ),
        child: child,
      ),
    );
  }

  Widget _key(String digit) {
    return _tile(
      AarastPressable(
        key: Key('app-lock-key-$digit'),
        onTap: widget.enabled ? () => _press(digit) : null,
        semanticLabel: digit,
        borderRadius: BorderRadius.circular(AarastV3Radius.card),
        child: Center(
          child: Text(
            digit,
            style: JourneyType.of(
              JourneyType.pageTitle,
              weight: JourneyType.bold,
              color: _ink,
            ),
          ),
        ),
      ),
    );
  }
}
