import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/app_theme.dart';
import 'release_field_focus.dart';
import '../experience_v3/aarast_v3_foundations.dart';

/// Every Aarast sheet is a picker or a choice: it releases the field being
/// edited first, so closing it does not reopen the keyboard on that field.
Future<T?> showAarastBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  Color? backgroundColor,
  Color? barrierColor,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? showDragHandle,
  bool useRootNavigator = false,
}) {
  releaseFieldFocus();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    backgroundColor: backgroundColor ?? AppTheme.surfaceRaised,
    barrierColor: barrierColor ?? AppTheme.textPrimary.withAlpha(105),
    shape:
        shape ??
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusXl),
          ),
        ),
    clipBehavior: clipBehavior,
    constraints: constraints,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    useRootNavigator: useRootNavigator,
    builder: (context) {
      return _OpenSheetMark(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(builder: builder),
        ),
      );
    },
  );
}

/// How many sheets are open now. A sheet opened from a plan tab is drawn in
/// the tab's own navigator, under the shell's floating «+», so the «+» steps
/// aside while one is open (seen on a phone, 2026-12-06: it covered
/// «اختاري يومًا» in the postpone sheet).
final ValueNotifier<int> aarastOpenSheets = ValueNotifier<int>(0);

/// Counts its sheet in [aarastOpenSheets] for as long as it is shown. The
/// count changes after the frame (open) and after the tree settles (close),
/// so the shell it rebuilds is never mid-build.
class _OpenSheetMark extends StatefulWidget {
  const _OpenSheetMark({required this.child});

  final Widget child;

  @override
  State<_OpenSheetMark> createState() => _OpenSheetMarkState();
}

class _OpenSheetMarkState extends State<_OpenSheetMark> {
  bool _counted = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _counted = true;
      aarastOpenSheets.value++;
    });
  }

  @override
  void dispose() {
    if (_counted) {
      scheduleMicrotask(() => aarastOpenSheets.value--);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class AarastBottomSheetHandle extends StatelessWidget {
  const AarastBottomSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: AarastV3Size.handleWidth,
        height: AarastV3Size.handleHeight,
        margin: const EdgeInsets.only(
          top: AarastV3Space.x2,
          bottom: AarastV3Space.x3,
        ),
        decoration: BoxDecoration(
          color: AppTheme.brandMuted,
          borderRadius: BorderRadius.circular(AarastV3Radius.pill),
        ),
      ),
    );
  }
}
