import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/contacts/contact_duplicate_utils.dart';
import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/forms/aarast_form_draft_store.dart';
import '../../../core/phone/phone_number_utils.dart';
import '../../../shared/widgets/contact_phone_field.dart';
import '../models/guest.dart';
import '../utils/guest_display.dart';

/// D83: one of the plan's events beyond the wedding, as the form offers it.
class GuestFormEvent {
  const GuestFormEvent({required this.id, required this.label});

  final String id;
  final String label;
}

/// e06 «ضيف جديد» and editing a guest: the name, an optional number, the
/// family (a new one made right here), how many come with them, which of
/// the plan's events beyond the wedding they are invited to (D83), and,
/// under «تفاصيل أكثر», the side, the answer and a note. Presentational:
/// the caller saves the result.
class GuestFormSheet extends StatefulWidget {
  const GuestFormSheet({
    required this.existingGuests,
    required this.groups,
    required this.blockDuplicatePhone,
    this.guest,
    this.draftScope,
    this.onCreateGroup,
    this.events = const [],
    this.onAddEvent,
    this.saveError,
    super.key,
  });

  final Guest? guest;

  /// Why the last save failed; the sheet opens again with what was typed
  /// (its draft) and says it by the button (critique ط4).
  final String? saveError;
  final List<Guest> existingGuests;
  final List<GuestGroup> groups;
  final bool blockDuplicatePhone;
  final String? draftScope;

  /// The plan's events beyond the wedding; none hides the choice.
  final List<GuestFormEvent> events;

  /// D116: makes an occasion from the form and gives it back to be chosen;
  /// null where occasions are not made (a plan kept on the phone).
  final Future<GuestFormEvent?> Function()? onAddEvent;

  /// Makes a group by name and returns its id; null hides «جديدة» (a
  /// phone-only plan keeps no groups).
  final Future<String?> Function(String name)? onCreateGroup;

  @override
  State<GuestFormSheet> createState() => _GuestFormSheetState();
}

class _GuestFormSheetState extends State<GuestFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _notesController;
  late String _side;
  late String _status;
  late String? _groupId;
  late int _seatsCount;
  late int _companionsCount;

  /// RA-MO-60: a guest and who comes with them take at most the server's
  /// 20 seats (`CreateGuestDto.seatsCount`), so at most 19 come with them.
  static const _seatsMax = 20;
  static const _companionsMax = _seatsMax - 1;
  late List<GuestGroup> _groups = List.of(widget.groups);
  late Set<String> _eventIds;

  /// D116: occasions made from this form, offered beside the plan's.
  final List<GuestFormEvent> _addedEvents = [];
  late bool _showMore;
  String? _nameError;
  String? _phoneError;
  bool _creatingGroup = false;
  AarastFormDraftCoordinator? _draft;
  bool _didConfigureDraft = false;
  bool _restoringDraft = false;

  bool get _editing => widget.guest != null;

  @override
  void initState() {
    super.initState();
    final guest = widget.guest;
    _nameController = TextEditingController(text: guest?.name ?? '');
    _phoneController = TextEditingController(text: guest?.phone ?? '');
    _notesController = TextEditingController(text: guest?.notes ?? '');
    for (final controller in [
      _nameController,
      _phoneController,
      _notesController,
    ]) {
      controller.addListener(_handleChanged);
    }
    _side = _sideValues.contains(guest?.side) ? guest!.side : 'OTHER';
    _status = guest?.status ?? 'INVITED';
    _groupId = widget.groups.any((group) => group.id == guest?.groupId)
        ? guest?.groupId
        : null;
    _seatsCount = guest?.seatsCount ?? 1;
    _companionsCount = guest?.companionsCount ?? 0;
    // Only events the plan still has: a deleted one is not offered back.
    final offered = {for (final event in widget.events) event.id};
    _eventIds = {
      for (final id in guest?.eventIds ?? const <String>[])
        if (offered.contains(id)) id,
    };
    _showMore =
        guest != null &&
        (guest.side != 'OTHER' ||
            guest.status != 'INVITED' ||
            (guest.notes ?? '').trim().isNotEmpty);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didConfigureDraft) return;
    _didConfigureDraft = true;
    final scope = widget.draftScope?.trim();
    if (scope == null || scope.isEmpty) return;
    final store = context.read<AarastFormDraftStore?>();
    if (store == null) return;
    _draft = AarastFormDraftCoordinator(
      store: store,
      scope: scope,
      onStatusChanged: () {
        if (mounted) setState(() {});
      },
    );
    unawaited(_restoreDraft());
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _phoneController,
      _notesController,
    ]) {
      controller
        ..removeListener(_handleChanged)
        ..dispose();
    }
    _draft?.dispose();
    super.dispose();
  }

  void _handleChanged() {
    if (!mounted) return;
    setState(() {});
    _scheduleDraft();
  }

  Future<void> _restoreDraft() async {
    final data = await _draft?.restore();
    if (!mounted || data == null) return;
    _restoringDraft = true;
    _nameController.text = data['name']?.toString() ?? _nameController.text;
    _phoneController.text = data['phone']?.toString() ?? _phoneController.text;
    _notesController.text = data['notes']?.toString() ?? _notesController.text;
    final side = data['side']?.toString();
    final status = data['status']?.toString();
    final groupId = data['groupId']?.toString();
    final eventIds = data['eventIds'];
    setState(() {
      if (_sideValues.contains(side)) _side = side!;
      if (_statusValues.contains(status)) _status = status!;
      if (_groups.any((group) => group.id == groupId)) _groupId = groupId;
      if (eventIds is List) {
        final offered = {for (final event in widget.events) event.id};
        _eventIds = {
          for (final id in eventIds)
            if (offered.contains(id.toString())) id.toString(),
        };
      }
      _companionsCount = _draftInt(
        data['companionsCount'],
        _companionsCount,
      ).clamp(0, _companionsMax);
      _seatsCount = _draftInt(
        data['seatsCount'],
        _seatsCount,
      ).clamp(_companionsCount + 1, _seatsMax);
    });
    _restoringDraft = false;
  }

  bool get _typedSomething =>
      _nameController.text.trim().isNotEmpty ||
      _phoneController.text.trim().isNotEmpty ||
      _notesController.text.trim().isNotEmpty;

  int _draftInt(Object? value, int fallback) =>
      value is int ? value : int.tryParse(value?.toString() ?? '') ?? fallback;

  void _scheduleDraft() {
    if (_restoringDraft) return;
    _draft?.schedule({
      'name': _nameController.text,
      'phone': _phoneController.text,
      'notes': _notesController.text,
      'side': _side,
      'status': _status,
      'groupId': _groupId,
      'seatsCount': _seatsCount,
      'companionsCount': _companionsCount,
      'eventIds': _eventIds.toList(),
    });
  }

  void _mutate(VoidCallback change) {
    setState(change);
    _scheduleDraft();
  }

  /// «كم معه؟»: the seats follow, never fewer than the guest and them.
  void _setCompanions(int companions) => _mutate(() {
    _companionsCount = companions;
    _seatsCount = companions + 1;
  });

  Guest? get _duplicatePhoneGuest => ContactDuplicateUtils.findByPhone(
    widget.existingGuests,
    candidatePhone: _phoneController.text,
    phoneOf: (guest) => guest.phone,
    exclude: (guest) => guest.id == widget.guest?.id,
  );

  bool get _hasSoftNameDuplicate {
    if (_phoneController.text.trim().isNotEmpty) return false;
    return widget.existingGuests.any(
      (guest) =>
          guest.id != widget.guest?.id &&
          ContactDuplicateUtils.sameName(guest.name, _nameController.text),
    );
  }

  Future<void> _createGroup() async {
    final create = widget.onCreateGroup;
    if (create == null) return;
    final name = await showJourneySheet<String>(
      context: context,
      builder: (_) => const _NewGroupSheet(),
    );
    final trimmed = name?.trim();
    if (trimmed == null || trimmed.isEmpty || !mounted) return;
    setState(() => _creatingGroup = true);
    final id = await create(trimmed);
    if (!mounted) return;
    setState(() {
      _creatingGroup = false;
      if (id != null) {
        _groups = [
          ..._groups,
          GuestGroup(id: id, weddingPlanId: '', name: trimmed),
        ];
        _groupId = id;
      }
    });
    _scheduleDraft();
  }

  void _submit({bool addAnother = false}) {
    final name = _nameController.text.trim();
    final phone = PhoneNumberUtils.analyze(_phoneController.text);
    final duplicate =
        widget.blockDuplicatePhone && _duplicatePhoneGuest != null;
    setState(() {
      _nameError = name.isEmpty
          ? '${context.say('اكتب', 'اكتبي')} ${context.planWord('اسمه', 'اسمها')}'
          : null;
      // RA-MO-232: a repeated number is said once, by the phone field
      // itself; the save only stops on it.
      _phoneError = phone.isInvalid
          ? phone.message ?? PhoneNumberUtils.invalidMessage
          : null;
    });
    if (_nameError != null || _phoneError != null || duplicate) return;
    // The list clears the draft once this guest is saved: nothing is left
    // pending to write it back when this sheet goes.
    unawaited(_draft?.flush());
    Navigator.of(context).pop(
      GuestFormResult(
        name: name,
        phone: PhoneNumberUtils.normalizeOptional(_phoneController.text),
        groupId: _groupId,
        side: _side,
        status: _status,
        seatsCount: _seatsCount,
        companionsCount: _companionsCount,
        notes: _notesController.text,
        eventIds: [
          for (final event in widget.events)
            if (_eventIds.contains(event.id)) event.id,
        ],
        addAnother: addAnother,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final duplicate = _duplicatePhoneGuest;
    return JourneySheetBody(
      title: _editing
          ? context.planWord('تعديل ضيف', 'تعديل ضيفة')
          : GuestWords.of(context).newGuest,
      children: [
        // The draft line speaks only once something was typed: an empty
        // form has nothing saved, and a «حُفظت» over empty fields claims a
        // save that never happened.
        if (_draft != null && _typedSomething) ...[
          AarastV3DraftStatusLine(status: _draft!.status),
          const SizedBox(height: AarastV3Space.x2),
        ],
        JourneyTextField(
          key: const ValueKey('guest-form-name'),
          label: 'الاسم',
          hint: context.say('مثلًا: خالد الحمدي', 'مثلًا: خلود الحمدي'),
          controller: _nameController,
          autofocus: !_editing,
          errorText: _nameError,
          textInputAction: TextInputAction.next,
          // RA-BE-15: the server's GUEST_NAME_MAX, counted the same way.
          maxLength: 120,
        ),
        // Critique ض4: the design system's 12 between fields, not 8.
        const SizedBox(height: AarastV3Space.x3),
        ContactPhoneField(
          key: const ValueKey('guest-form-phone'),
          nameController: _nameController,
          phoneController: _phoneController,
          label: 'رقم الجوال (اختياري)',
          // The one hint every phone field shows (JourneyPhoneField): its
          // X's never read as a number already typed.
          hintText: '7XX XXX XXX',
          duplicateMessage: duplicate == null
              ? null
              : '${context.planWord('رقمه', 'رقمها')} عندك لـ${duplicate.name}',
          duplicateIsBlocking: widget.blockDuplicatePhone,
          onDraftChanged: (_) {
            if (!mounted) return;
            setState(() => _phoneError = null);
            _scheduleDraft();
          },
        ),
        if (_phoneError != null)
          Text(
            _phoneError!,
            key: const ValueKey('guest-form-phone-error'),
            style: JourneyType.of(
              JourneyType.small,
              weight: JourneyType.bold,
              color: AarastV3Color.danger,
            ),
          ),
        if (_hasSoftNameDuplicate)
          Text(
            // RA-MO-236: the verb is the reader's, the guest is the
            // plan's side («كان» in his, «كانت» in hers).
            'يوجد اسم مشابه بدون رقم؛ '
            '${context.say('أكمل', 'أكملي')} إن '
            '${context.planWord('كان شخصًا آخر', 'كانت ضيفة أخرى')}.',
            style: JourneyType.of(
              JourneyType.small,
              weight: JourneyType.bold,
              color: AarastV3Color.brandAccentStrong,
            ),
          ),
        if (_groups.isNotEmpty || widget.onCreateGroup != null) ...[
          // RA-MO-228: one name for one thing, «المجموعة», as in its sheet
          // and the import (a group of friends is not a family).
          _label('المجموعة'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final group in _groups)
                JourneyChip(
                  key: ValueKey('guest-form-group-${group.id}'),
                  label: group.name,
                  selected: _groupId == group.id,
                  selectedColor: context.accent.primary,
                  onTap: () => _mutate(
                    () => _groupId = _groupId == group.id ? null : group.id,
                  ),
                ),
              if (widget.onCreateGroup != null)
                JourneyChip(
                  key: const ValueKey('guest-form-group-new'),
                  label: _creatingGroup ? 'نحفظها…' : 'جديدة',
                  icon: LucideIcons.plus,
                  selected: false,
                  onTap: _creatingGroup ? null : _createGroup,
                ),
            ],
          ),
        ],
        _label(context.planWord('كم معه؟', 'كم معها؟')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final count in const [0, 1, 2, 3])
              JourneyChip(
                key: ValueKey('guest-form-companions-$count'),
                label: count == 0
                    ? context.planWord('وحده', 'وحدها')
                    : PhoneNumberUtils.isolateLtr('+$count'),
                selected: _companionsCount == count,
                selectedColor: context.accent.primary,
                onTap: () => _setCompanions(count),
              ),
            JourneyChip(
              key: const ValueKey('guest-form-companions-more'),
              label: _companionsCount > 3
                  ? PhoneNumberUtils.isolateLtr('+$_companionsCount')
                  : 'أكثر',
              selected: _companionsCount > 3,
              selectedColor: context.accent.primary,
              onTap: _companionsCount < _companionsMax
                  ? () => _setCompanions(
                      _companionsCount < 4 ? 4 : _companionsCount + 1,
                    )
                  : null,
            ),
          ],
        ),
        // D83: the wedding needs no choice; the plan's other events do.
        // D116: the wedding is every guest's; the other occasions are
        // chosen here, and one not made yet is made from here.
        if (widget.events.isNotEmpty || widget.onAddEvent != null) ...[
          _label(context.planWord('يحضر أيضًا', 'تحضر أيضًا')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final event in [...widget.events, ..._addedEvents])
                JourneyChip(
                  key: ValueKey('guest-form-event-${event.id}'),
                  label: event.label,
                  selected: _eventIds.contains(event.id),
                  selectedColor: context.accent.primary,
                  onTap: () => _mutate(() {
                    if (!_eventIds.remove(event.id)) _eventIds.add(event.id);
                  }),
                ),
              if (widget.onAddEvent case final addEvent?)
                JourneyChip(
                  key: const ValueKey('guest-form-add-event'),
                  label: '+ مناسبة',
                  selected: false,
                  onTap: () async {
                    final event = await addEvent();
                    if (event == null || !mounted) return;
                    _mutate(() {
                      if (!widget.events.any((e) => e.id == event.id)) {
                        _addedEvents.add(event);
                      }
                      _eventIds.add(event.id);
                    });
                  },
                ),
            ],
          ),
        ],
        const SizedBox(height: AarastV3Space.x2),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: JourneyTextAction(
            key: const ValueKey('guest-form-more'),
            label: _showMore ? 'أقل' : 'تفاصيل أكثر',
            icon: _showMore ? LucideIcons.chevronUp : LucideIcons.chevronDown,
            color: context.accent.primary,
            onPressed: () => setState(() => _showMore = !_showMore),
          ),
        ),
        if (_showMore) ...[
          _label('من أي طرف؟'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final side in _sideValues)
                JourneyChip(
                  key: ValueKey('guest-form-side-$side'),
                  label: guestSideLabel(side),
                  selected: _side == side,
                  selectedColor: context.accent.primary,
                  onTap: () => _mutate(() => _side = side),
                ),
            ],
          ),
          _label(context.planWord('ردّه', 'ردّها')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (status, label) in [
                ('INVITED', context.planWord('لم يردّ', 'لم تردّ')),
                ('CONFIRMED', context.planWord('أكّد', 'أكّدت')),
                ('DECLINED', context.planWord('اعتذر', 'اعتذرت')),
              ])
                JourneyChip(
                  key: ValueKey('guest-form-status-$status'),
                  label: label,
                  selected:
                      _status == status ||
                      (status == 'INVITED' && _status == 'PENDING'),
                  selectedColor: context.accent.primary,
                  onTap: () => _mutate(() => _status = status),
                ),
            ],
          ),
          const SizedBox(height: AarastV3Space.x3),
          JourneyTextField(
            key: const ValueKey('guest-form-notes'),
            label: 'ملاحظة',
            controller: _notesController,
            maxLength: 500,
          ),
        ],
        const SizedBox(height: AarastV3Space.x4),
        // Critique ط4: a save that failed says why here, by the button, and
        // stays until the next try; it used to be a passing message after
        // the sheet had closed.
        if (widget.saveError case final error?) ...[
          JourneyNote(
            key: const ValueKey('guest-form-save-error'),
            text: error,
            icon: LucideIcons.alertCircle,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final save = JourneyButton(
              key: const ValueKey('guest-form-save'),
              // Critique ض8, ع1: «حفظ + الاسم»; one word for an edit.
              label: _editing
                  ? 'حفظ التعديلات'
                  : context.planWord('حفظ الضيف', 'حفظ الضيفة'),
              background: context.accent.primary,
              expand: true,
              large: true,
              onPressed: _submit,
            );
            if (_editing) return save;
            final nextLabel =
                'حفظ و${context.say('أضف', 'أضيفي')} '
                '${context.planWord('التالي', 'التالية')}';
            final next = JourneyButton(
              key: const ValueKey('guest-form-save-next'),
              label: nextLabel,
              background: context.accent.primarySoft,
              foreground: context.accent.primary,
              large: true,
              expand: true,
              onPressed: () => _submit(addAnother: true),
            );
            // The two share the row evenly (the second took its whole width
            // first and broke «حفظ الضيف»), unless the second's words do not
            // fit half the row in two lines: at 320 with text 1.3 it read
            // «حفظ وأضيفي التا…» (route sweep 2026-12-09); then it goes
            // under the first, whole.
            final half =
                (constraints.maxWidth - AarastV3Space.x2) / 2 -
                2 * AarastV3Space.x4;
            final painter = TextPainter(
              text: TextSpan(
                text: nextLabel,
                style: JourneyType.of(
                  JourneyType.lead,
                  weight: JourneyType.bold,
                  height: AarastV3Line.tight,
                ),
              ),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: 2,
            )..layout(maxWidth: half);
            final fits = !painter.didExceedMaxLines;
            painter.dispose();
            if (!fits) {
              return Column(
                children: [
                  save,
                  const SizedBox(height: AarastV3Space.x2),
                  next,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: save),
                const SizedBox(width: AarastV3Space.x2),
                Expanded(child: next),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(
      top: AarastV3Space.x3,
      bottom: AarastV3Space.x2,
    ),
    child: Text(
      text,
      style: JourneyType.of(
        JourneyType.small,
        weight: JourneyType.bold,
        color: AarastV3Color.textMuted,
      ),
    ),
  );
}

class GuestFormResult {
  const GuestFormResult({
    required this.name,
    required this.side,
    required this.status,
    required this.seatsCount,
    required this.companionsCount,
    this.phone,
    this.groupId,
    this.notes,
    this.eventIds = const [],
    this.addAnother = false,
  });

  final String name;
  final String? phone;
  final String? groupId;
  final String side;
  final String status;
  final int seatsCount;
  final int companionsCount;
  final String? notes;

  /// D83: the plan's events beyond the wedding the guest is invited to.
  final List<String> eventIds;

  /// «حفظ وأضف التالي»: open the form again once this one is saved.
  final bool addAnother;
}

/// «مجموعة جديدة», a journey sheet over the guest form (e06). Owns its
/// controller so it is disposed after the sheet route is gone.
class _NewGroupSheet extends StatefulWidget {
  const _NewGroupSheet();

  @override
  State<_NewGroupSheet> createState() => _NewGroupSheetState();
}

class _NewGroupSheetState extends State<_NewGroupSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return JourneySheetBody(
      title: 'مجموعة جديدة',
      children: [
        JourneyTextField(
          key: const ValueKey('guest-form-group-name'),
          label: 'اسم المجموعة',
          hint: 'مثلًا: آل السقاف',
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          // RA-BE-15: the server's GUEST_GROUP_NAME_MAX.
          maxLength: 120,
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        const SizedBox(height: AarastV3Space.x4),
        JourneyButton(
          key: const ValueKey('guest-form-group-create'),
          label: context.say('أضفها', 'أضيفيها'),
          background: context.accent.primary,
          expand: true,
          large: true,
          onPressed: () => Navigator.pop(context, _controller.text),
        ),
      ],
    );
  }
}

const _sideValues = ['GROOM', 'BRIDE', 'OTHER'];
const _statusValues = ['INVITED', 'CONFIRMED', 'PENDING', 'DECLINED'];
