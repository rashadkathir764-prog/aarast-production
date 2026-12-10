import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../models/guest.dart';
import '../providers/guests_provider.dart';
import '../utils/guest_display.dart';

/// Owner 2026-12-09: a reply heard by phone is set from the list with a
/// swipe: from the start «أكّد», from the end «اعتذر», and «تراجع» in the
/// toast puts the answer back. The guest's page keeps both answers, and a
/// screen reader hears them as the row's actions. A guest the reader may
/// not change does not slide.
class GuestReplySwipe extends StatefulWidget {
  const GuestReplySwipe({
    required this.guest,
    required this.onSaved,
    required this.child,
    super.key,
  });

  final Guest guest;

  /// After an answer or its undo is saved: the screen tells the plan.
  final VoidCallback onSaved;
  final Widget child;

  @override
  State<GuestReplySwipe> createState() => _GuestReplySwipeState();
}

class _GuestReplySwipeState extends State<GuestReplySwipe> {
  String get _plan => context.journeyProfile.isBride ? 'bride' : 'groom';

  @override
  Widget build(BuildContext context) {
    final guest = widget.guest;
    if (!guest.editable) return widget.child;
    final text = context.text;
    return AarastV3SwipeActions(
      itemKey: ValueKey('guest-swipe-${guest.id}'),
      radius: AarastV3Radius.card,
      primaryLabel: text.guestsSwipeReply(_plan, 'CONFIRMED'),
      primaryIcon: LucideIcons.userCheck,
      onPrimary: () => _reply('CONFIRMED'),
      secondaryLabel: text.guestsSwipeReply(_plan, 'DECLINED'),
      secondaryIcon: LucideIcons.userX,
      secondaryColor: AarastV3Color.danger,
      onSecondary: () => _reply('DECLINED'),
      child: widget.child,
    );
  }

  Future<void> _reply(String status) async {
    final guest = widget.guest;
    if (guest.attendanceStatus == status) return;
    final provider = context.read<GuestsProvider>();
    final ok = await provider.updateGuest(
      guest: guest,
      status: status,
      attendanceStatus: guestAttendanceForStatus(status),
    );
    if (!mounted) return;
    final text = context.text;
    if (!ok) {
      AarastToast.showError(
        context,
        provider.errorMessage ?? text.guestsReplySaveFailed,
      );
      return;
    }
    widget.onSaved();
    final word = text.guestsSwipeReply(_plan, status);
    final name = guest.name.trim();
    AarastToast.showSuccess(
      context,
      name.isEmpty ? word : '$word $name',
      action: SnackBarAction(
        label: text.guestsSwipeUndo,
        textColor: AarastV3Color.onPrimary,
        onPressed: () => unawaited(_undo(provider, guest)),
      ),
    );
  }

  /// Puts [guest]'s answer back; a failed undo is said, not swallowed.
  Future<void> _undo(GuestsProvider provider, Guest guest) async {
    final ok = await provider.updateGuest(
      guest: guest,
      status: guest.status,
      attendanceStatus: guest.attendanceStatus,
    );
    if (!mounted) return;
    if (ok) {
      widget.onSaved();
      return;
    }
    AarastToast.showError(
      context,
      provider.errorMessage ?? context.text.guestsReplyUndoFailed,
    );
  }
}
