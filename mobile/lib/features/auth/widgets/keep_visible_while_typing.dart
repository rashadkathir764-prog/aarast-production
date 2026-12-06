import 'package:flutter/widgets.dart';

/// D139: the sign-in forms put their main button right under their fields,
/// in the page's scroll, not anchored over the keyboard. While the keyboard
/// is up, [child] is scrolled into view at the bottom of what shows, so the
/// button under the field being typed stays in reach, on the narrowest phone
/// and at large text too.
class KeepVisibleWhileTyping extends StatefulWidget {
  const KeepVisibleWhileTyping({required this.child, super.key});

  final Widget child;

  @override
  State<KeepVisibleWhileTyping> createState() => _KeepVisibleWhileTypingState();
}

class _KeepVisibleWhileTypingState extends State<KeepVisibleWhileTyping>
    with WidgetsBindingObserver {
  double _keyboard = 0;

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
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  void _reveal() {
    if (!mounted) return;
    // From the view: a Scaffold that resizes for the keyboard removes it from
    // its body's MediaQuery, where this read 0 and never scrolled (the
    // button stayed under the keyboard on a phone, 2026-12-06).
    final keyboard = View.of(context).viewInsets.bottom;
    final rose = keyboard > _keyboard;
    _keyboard = keyboard;
    if (!rose || keyboard == 0) return;
    Scrollable.ensureVisible(
      context,
      alignment: 1,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 150),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
