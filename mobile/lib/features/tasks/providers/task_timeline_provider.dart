import 'package:flutter/foundation.dart';

import '../../../core/experience_v3/aarast_journey_profile.dart'
    show ReaderVoice;

import '../../../core/network/api_client.dart';
import '../../../core/offline/cache_policy.dart';
import '../../../core/offline/cached_first_load.dart';
import '../../../core/offline/local_plan_id.dart';
import '../../../core/session/session_scoped_change_notifier.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/arabic_for.dart';
import '../../../core/utils/plan_day.dart';
import '../data/task_timeline_api.dart';
import '../models/task_checklist_item.dart';
import '../models/task_starter_catalog.dart';
import '../models/task_summary.dart';
import '../models/timeline.dart';
import '../models/wedding_task.dart';

class TaskTimelineProvider extends ChangeNotifier with SessionScopedNotifier {
  TaskTimelineProvider(this._api);

  final TaskTimelineApi _api;

  bool _isLoading = false;
  bool _isSubmitting = false;

  /// The last action that failed (save, finish, delete, link...). Read
  /// right after the action; a fresh form clears it.
  String? _errorMessage;

  /// The tasks could not be read, so what shows may be old. Only a load or
  /// the refresh after a save sets it, and the next good read clears it.
  String? _loadErrorMessage;
  String? _noticeMessage;
  List<WeddingTask> _tasks = const [];
  Timeline _timeline = Timeline.empty();
  TaskSummary _summary = TaskSummary.empty('');
  final Map<String, int> _statusMutationVersions = {};
  final Map<String, String> _lastMeaningfulStatuses = {};
  bool _isSavingChecklist = false;
  ({String taskId, String message})? _checklistError;

  bool get isSavingChecklist => _isSavingChecklist;

  /// A step that did not save says so on its own task alone (RA-MO-58: one
  /// field showed it on whichever task opened next).
  String? checklistErrorFor(String taskId) {
    final error = _checklistError;
    return error != null && error.taskId == taskId ? error.message : null;
  }

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get loadErrorMessage => _loadErrorMessage;
  String? get noticeMessage => _noticeMessage;
  List<WeddingTask> get tasks => _tasks;
  Timeline get timeline => _timeline;
  TaskSummary get summary => _summary;

  /// D85: the copy stays because the server did not answer.
  bool _isStale = false;
  bool get isStale => _isStale;

  /// D85: the phone's copy shows at once; the server's answer replaces it.
  /// The tasks are the list; the timeline and the summary follow them and
  /// never fail a list that arrived.
  Future<void> load(String weddingPlanId) async {
    await readCachedFirst<_TasksBundle>(
      cached: () async {
        final tasks = await _api.cachedTasks(weddingPlanId);
        if (tasks.isEmpty) return null;
        return _TasksBundle(
          tasks,
          await _api.cachedTimeline(weddingPlanId),
          await _api.cachedTaskSummary(weddingPlanId),
        );
      },
      remote: () async {
        final tasks = await _api.getTasks(weddingPlanId);
        Timeline? timeline;
        TaskSummary? summary;
        try {
          timeline = await _api.getTimeline(weddingPlanId);
        } on Object {
          timeline = null;
        }
        try {
          summary = await _api.getTaskSummary(weddingPlanId);
        } on Object {
          summary = null;
        }
        return _TasksBundle(tasks, timeline, summary);
      },
      apply: (bundle) {
        _tasks = bundle.tasks;
        _timeline = bundle.timeline ?? Timeline.empty();
        _summary =
            bundle.summary ??
            TaskSummary.fromTasks(weddingPlanId: weddingPlanId, tasks: _tasks);
      },
      state: ({required loading, required stale, error}) {
        _isLoading = loading;
        _isStale = stale;
        _loadErrorMessage = error;
        if (error != null) {
          _tasks = _tasks
              .where((task) => task.weddingPlanId == weddingPlanId)
              .toList();
        }
        notifyListeners();
      },
      describe: _messageForLoadError,
    );
  }

  String _messageForLoadError(Object error) {
    if (error is ApiException) {
      return error.message;
    }
    return 'لم نتمكن من تحميل المهام الآن.';
  }

  Future<bool> createTask({
    required String weddingPlanId,
    required String title,
    String? description,
    DateTime? dueDate,
    String? taskCategory,
    String? assigneeUserId,
    String? assigneeName,
    String? assigneePhone,
    String? assigneeRole,
    String? responsibleName,
    String? responsiblePhone,
    String? responsibleSource,
    String status = 'TODO',
    String priority = 'MEDIUM',
    bool isPrivate = false,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();

    try {
      final task = await _api.createTask(
        isPrivate: isPrivate,
        weddingPlanId: weddingPlanId,
        title: title,
        description: description,
        dueDate: dueDate,
        taskCategory: _taskCategoryForPayload(taskCategory),
        assigneeUserId: assigneeUserId,
        assigneeName: assigneeName,
        assigneePhone: assigneePhone,
        assigneeRole: assigneeRole,
        responsibleName: responsibleName,
        responsiblePhone: responsiblePhone,
        responsibleSource: responsibleSource,
        status: status,
        priority: priority,
      );
      _tasks = [task, ..._tasks.where((item) => item.id != task.id)];
      if (_isLocalGuestPlanId(weddingPlanId)) {
        _noticeMessage = CachePolicy.localPlanningSaveMessage;
        await _refreshTaskData(weddingPlanId);
      } else if (task.id.startsWith('local-')) {
        _noticeMessage = CachePolicy.offlineWriteMessage;
        await _refreshTaskData(weddingPlanId);
      } else {
        await _refreshTaskData(weddingPlanId);
      }
      return true;
    } on TaskAssignRefused catch (refused) {
      // Saved, not given: the form closes on the saved task and says what
      // did not happen, so nobody saves it a second time (RA-MO-65).
      final task = refused.task;
      _tasks = [task, ..._tasks.where((item) => item.id != task.id)];
      final name = assigneeName?.trim();
      _noticeMessage =
          'أُضيفت المهمة، ولم تُسند '
          '${name == null || name.isEmpty ? 'للمشارك' : arabicFor(name)}: '
          '${refused.reason}';
      await _refreshTaskData(weddingPlanId);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'لم تُحفظ المهمة الآن.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Adds the chosen suggested tasks. A template whose title the plan
  /// already has is skipped, so adding twice never duplicates. Returns how
  /// many were added; a partial failure keeps what was saved and says so.
  Future<int> addStarterTasks({
    required String weddingPlanId,
    required List<TaskStarterTemplate> templates,
    required DateTime? weddingDate,
    DateTime? today,
  }) async {
    final existing = {
      for (final task in _tasks)
        if (task.weddingPlanId == weddingPlanId)
          taskStarterTitleKey(task.title),
    };
    final pending = templates
        .where((item) => existing.add(taskStarterTitleKey(item.title)))
        .toList(growable: false);
    if (pending.isEmpty) {
      _noticeMessage = ReaderVoice.say(
        'كل المهام التي اخترتها موجودة في الخطة من قبل.',
        'كل المهام التي اخترتِها موجودة في الخطة من قبل.',
      );
      notifyListeners();
      return 0;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();

    final now = today ?? appNow();
    final longestDaysBefore = pending
        .map((item) => item.daysBefore ?? 0)
        .fold(0, (longest, value) => value > longest ? value : longest);
    var added = 0;
    var queuedOffline = false;
    String? failure;
    try {
      for (final template in pending) {
        try {
          final task = await _api.createTask(
            weddingPlanId: weddingPlanId,
            title: template.title,
            taskCategory: template.taskCategory,
            starterKey: template.key,
            dueDate: taskStarterDueDate(
              weddingDate,
              template.daysBefore,
              now,
              longestDaysBefore: longestDaysBefore,
            ),
          );
          added += 1;
          queuedOffline = queuedOffline || task.id.startsWith('local-');
          _tasks = [task, ..._tasks.where((item) => item.id != task.id)];
        } on ApiException catch (error) {
          failure = error.message;
          break;
        } catch (_) {
          failure = 'لم نتمكن من حفظ المهمة.';
          break;
        }
      }
      if (added > 0) await _refreshTaskData(weddingPlanId);
    } finally {
      if (failure != null) {
        _errorMessage = added == 0
            ? failure
            : 'أُضيف $added من ${pending.length} '
                  '${arabicCountWord(pending.length, one: 'مهمة', two: 'مهمة', few: 'مهام', many: 'مهمة')}'
                  '، ولم نتمكن من حفظ الباقي: $failure';
      } else if (_isLocalGuestPlanId(weddingPlanId)) {
        _noticeMessage = CachePolicy.localPlanningSaveMessage;
      } else if (queuedOffline) {
        _noticeMessage = CachePolicy.offlineWriteMessage;
      }
      _isSubmitting = false;
      notifyListeners();
    }
    return added;
  }

  /// A change to [task] waits on the phone: a task not sent yet, or one the
  /// server has, changed offline (RA-MO-192: that one said «انحفظت»).
  bool _waitsOnPhone(WeddingTask task) =>
      task.id.startsWith('local-') || _api.hasUnsentChange(task.id);

  /// V1 checklist 4.10: shows a private task to the whole plan. A shared
  /// task never becomes private again.
  Future<bool> shareTaskWithPlan(String weddingPlanId, WeddingTask task) async {
    _isSubmitting = true;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();
    try {
      final updated = await _api.updateTask(task.id, {'isPrivate': false});
      _replaceTask(updated);
      if (_waitsOnPhone(updated)) {
        _noticeMessage = CachePolicy.offlineWriteMessage;
      }
      await _refreshTaskData(weddingPlanId);
      return true;
    } on ApiException catch (error) {
      _errorMessage = await _saveFailure(weddingPlanId, error);
      return false;
    } catch (_) {
      _errorMessage = 'لم نتمكن من مشاركة المهمة الآن.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// R4: what the task waits on: one item, one payment, or nothing.
  Future<bool> linkTask(
    String weddingPlanId,
    WeddingTask task, {
    String? budgetCategoryId,
    String? scheduleId,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();
    try {
      final updated = await _api.updateTask(task.id, {
        'linkedBudgetCategoryId': budgetCategoryId,
        'linkedScheduleId': scheduleId,
      });
      _replaceTask(updated);
      await _refreshTaskData(weddingPlanId);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'لم نتمكن من ربط المهمة الآن.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> markTaskDone(String weddingPlanId, WeddingTask task) async {
    return updateTaskStatus(weddingPlanId, task, 'DONE');
  }

  Future<bool> reopenTask(String weddingPlanId, WeddingTask task) async {
    final previousStatus = _lastMeaningfulStatuses[task.id];
    final nextStatus = previousStatus != null && previousStatus != 'DONE'
        ? previousStatus
        : 'TODO';
    return updateTaskStatus(weddingPlanId, task, nextStatus);
  }

  Future<bool> updateTaskStatus(
    String weddingPlanId,
    WeddingTask task,
    String nextStatus,
  ) async {
    final previousTask = _currentTask(task);
    final mutationVersion = _nextStatusMutationVersion(task.id);
    _isSubmitting = true;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();

    try {
      final updated = await _api.updateTask(task.id, {'status': nextStatus});
      if (_isCurrentStatusMutation(task.id, mutationVersion)) {
        if (nextStatus == 'DONE' && previousTask.status != 'DONE') {
          _lastMeaningfulStatuses[task.id] = previousTask.status;
        }
        _replaceTask(updated);
        if (_waitsOnPhone(updated)) {
          _noticeMessage = CachePolicy.offlineWriteMessage;
        }
        await _refreshTaskData(weddingPlanId);
      }
      return true;
    } on ApiException catch (error) {
      if (_isCurrentStatusMutation(task.id, mutationVersion)) {
        _errorMessage = await _saveFailure(weddingPlanId, error);
      }
      return false;
    } catch (_) {
      if (_isCurrentStatusMutation(task.id, mutationVersion)) {
        _errorMessage = 'لم يُحفظ التغيير الآن.';
      }
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> updateTask({
    required String weddingPlanId,
    required WeddingTask task,
    required String title,
    String? description,
    DateTime? dueDate,
    String? taskCategory,
    String? assigneeUserId,
    String? assigneeName,
    String? assigneePhone,
    String? assigneeRole,
    String? responsibleName,
    String? responsiblePhone,
    String? responsibleSource,
    required String status,
    required String priority,
  }) async {
    final normalizedCategory = _taskCategoryForPayload(taskCategory);
    final previousTask = _currentTask(task);
    final optimisticTask = previousTask.copyWith(
      title: title.trim(),
      description: description,
      dueDate: dueDate,
      taskCategory: normalizedCategory,
      assigneeUserId: assigneeUserId,
      assigneeName: assigneeName,
      assigneePhone: assigneePhone,
      assigneeRole: assigneeRole,
      responsibleName: responsibleName,
      responsiblePhone: responsiblePhone,
      responsibleSource: responsibleSource,
      status: status,
      priority: priority,
      updatedAt: appNow(),
    );
    final Map<String, dynamic> payload;
    if (task.id.startsWith('local-task-')) {
      // Not on the server yet: this is still the task's own creation.
      payload = <String, dynamic>{
        'title': title.trim(),
        'description': description,
        // RA-BE-184: the day with its zone, not read in the server's.
        'dueDate': dueDate == null ? null : planDayToUtcIso(dueDate),
        'taskCategory': normalizedCategory,
        'status': status,
        'priority': priority,
        ..._responsibilityPayload(
          assigneeUserId: assigneeUserId,
          assigneeName: assigneeName,
          assigneePhone: assigneePhone,
          assigneeRole: assigneeRole,
          responsibleName: responsibleName,
          responsiblePhone: responsiblePhone,
          responsibleSource: responsibleSource,
        ),
      };
    } else {
      // RA-MO-183: a change sends what was changed. The whole task used to
      // go as the phone held it, so «أجّلها» from a copy a little old
      // reopened a task the partner had finished since, and brought back a
      // title or an assignment someone else had changed.
      String? dueDay(DateTime? day) =>
          day == null ? null : planDayToUtcIso(day);
      String? named(String? value, String? assignee) =>
          assignee == null ? value : null;
      final responsible = {
        'responsibleName': named(responsibleName, assigneeUserId),
        'responsiblePhone': named(responsiblePhone, assigneeUserId),
        'responsibleSource': named(responsibleSource, assigneeUserId),
      };
      final responsibleBefore = {
        'responsibleName': named(
          previousTask.responsibleName,
          previousTask.assigneeUserId,
        ),
        'responsiblePhone': named(
          previousTask.responsiblePhone,
          previousTask.assigneeUserId,
        ),
        'responsibleSource': named(
          previousTask.responsibleSource,
          previousTask.assigneeUserId,
        ),
      };
      final responsibleChanged = responsible.keys.any(
        (key) => responsible[key] != responsibleBefore[key],
      );
      payload = <String, dynamic>{
        if (title.trim() != previousTask.title.trim()) 'title': title.trim(),
        if (description != previousTask.description) 'description': description,
        // RA-BE-184: compared and sent as the day with its zone; the same
        // day picked again is no change.
        if (dueDay(dueDate) != dueDay(previousTask.dueDate))
          'dueDate': dueDay(dueDate),
        if (normalizedCategory !=
            _taskCategoryForPayload(previousTask.taskCategory))
          'taskCategory': normalizedCategory,
        if (status != previousTask.status) 'status': status,
        if (priority != previousTask.priority) 'priority': priority,
        if (responsibleChanged) ...responsible,
      };
    }

    _isSubmitting = true;
    _errorMessage = null;
    _noticeMessage = null;
    _replaceTask(optimisticTask);
    notifyListeners();

    try {
      // Nothing of the task's own fields changed (only who does it, sent
      // below, or nothing at all): no request is made for them.
      var updated = payload.isEmpty
          ? previousTask
          : await _api.updateTask(task.id, payload);
      if (!task.id.startsWith('local-task-') &&
          _assigneeChanged(previousTask.assigneeUserId, assigneeUserId)) {
        // The field update above is already saved; the assignment is a
        // separate request. If it fails, show the saved fields and say that
        // only the assignee was not changed, so a retry is understood.
        final fieldsSaved = updated;
        try {
          updated = await _api.assignTask(
            task.id,
            assigneeUserId: assigneeUserId,
            assigneeName: assigneeName,
            assigneePhone: assigneePhone,
            assigneeRole: assigneeRole,
          );
        } catch (error) {
          _replaceTask(fieldsSaved);
          final reason = error is ApiException
              ? error.message
              : 'لم نتمكن من تغيير المسؤول.';
          await _refreshTaskData(weddingPlanId);
          _errorMessage = 'حُفظت تفاصيل المهمة، لكن المسؤول لم يتغيّر: $reason';
          return false;
        }
      }
      _replaceTask(updated);
      if (_isLocalGuestPlanId(weddingPlanId)) {
        _noticeMessage = CachePolicy.localPlanningSaveMessage;
      } else if (_waitsOnPhone(updated)) {
        _noticeMessage = CachePolicy.offlineWriteMessage;
      }
      await _refreshTaskData(weddingPlanId);
      return true;
    } on ApiException catch (error) {
      _replaceTask(previousTask);
      _errorMessage = await _saveFailure(weddingPlanId, error);
      return false;
    } catch (_) {
      _replaceTask(previousTask);
      _errorMessage = 'لم يُحفظ التغيير الآن.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// «أجّلها» and «غيّر موعدها»: moves the day only, everything else is
  /// sent as the task has it.
  /// G36: sets or clears the task's «ذكّرني» time; the server reminds then.
  Future<bool> setTaskReminder(
    String weddingPlanId,
    WeddingTask task,
    DateTime? reminderAt,
  ) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = await _api.updateTask(task.id, {
        'reminderAt': reminderAt?.toUtc().toIso8601String(),
      });
      _replaceTask(updated);
      if (_waitsOnPhone(updated)) {
        _noticeMessage = CachePolicy.offlineWriteMessage;
      }
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'لم نتمكن من حفظ التذكير';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> rescheduleTask(
    String weddingPlanId,
    WeddingTask task,
    DateTime dueDate,
  ) {
    final current = _currentTask(task);
    return updateTask(
      weddingPlanId: weddingPlanId,
      task: current,
      title: current.title,
      description: current.description,
      dueDate: dueDate,
      taskCategory: current.taskCategory,
      assigneeUserId: current.assigneeUserId,
      assigneeName: current.assigneeName,
      assigneePhone: current.assigneePhone,
      assigneeRole: current.assigneeRole,
      responsibleName: current.responsibleName,
      responsiblePhone: current.responsiblePhone,
      responsibleSource: current.responsibleSource,
      status: current.status,
      priority: current.priority,
    );
  }

  Future<bool> deleteTask(String weddingPlanId, String taskId) async {
    _isSubmitting = true;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();

    try {
      await _api.deleteTask(taskId);
      _tasks = _tasks.where((item) => item.id != taskId).toList();
      await _refreshTaskData(weddingPlanId);
      return true;
    } on ApiException catch (error) {
      // RA-MO-344: changed on another phone since this one read it: the task
      // stays, read again, and the delete is the person's to repeat.
      _errorMessage = await _saveFailure(weddingPlanId, error, deleting: true);
      return false;
    } catch (_) {
      _errorMessage = 'لم تُحذف المهمة الآن.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();
  }

  Future<bool> addChecklistItem(WeddingTask task, String title) {
    return _changeChecklist(task, (current) async {
      final item = await _api.createChecklistItem(current, title);
      return [...current.checklist, item];
    });
  }

  Future<bool> updateChecklistItem(
    WeddingTask task,
    TaskChecklistItem item, {
    String? title,
    bool? isDone,
  }) {
    return _changeChecklist(task, (current) async {
      final updated = await _api.updateChecklistItem(
        current,
        item,
        title: title,
        isDone: isDone,
      );
      return [
        for (final entry in current.checklist)
          entry.id == updated.id ? updated : entry,
      ];
    });
  }

  Future<bool> removeChecklistItem(WeddingTask task, TaskChecklistItem item) {
    return _changeChecklist(task, (current) async {
      await _api.deleteChecklistItem(current, item);
      return [
        for (final entry in current.checklist)
          if (entry.id != item.id) entry,
      ];
    });
  }

  /// Applies one confirmed checklist change at a time. The task only shows
  /// what the server saved; a failure keeps it unchanged and says why.
  Future<bool> _changeChecklist(
    WeddingTask task,
    Future<List<TaskChecklistItem>> Function(WeddingTask current) change,
  ) async {
    if (_isSavingChecklist) return false;
    _isSavingChecklist = true;
    _checklistError = null;
    notifyListeners();
    try {
      final checklist = await change(_currentTask(task));
      _replaceTask(_currentTask(task).copyWith(checklist: checklist));
      return true;
    } on ApiException catch (error) {
      _checklistError = (taskId: task.id, message: error.message);
      return false;
    } catch (_) {
      _checklistError = (
        taskId: task.id,
        message: 'لم تُحفظ الخطوة، ولم يتغيّر شيء',
      );
      return false;
    } finally {
      _isSavingChecklist = false;
      notifyListeners();
    }
  }

  WeddingTask _currentTask(WeddingTask fallback) {
    for (final task in _tasks) {
      if (task.id == fallback.id) return task;
    }
    return fallback;
  }

  void _replaceTask(WeddingTask updated) {
    final index = _tasks.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      _tasks = [updated, ..._tasks];
      return;
    }
    _tasks = [
      for (var i = 0; i < _tasks.length; i++)
        if (i == index) updated else _tasks[i],
    ];
  }

  int _nextStatusMutationVersion(String taskId) {
    final next = (_statusMutationVersions[taskId] ?? 0) + 1;
    _statusMutationVersions[taskId] = next;
    return next;
  }

  bool _isCurrentStatusMutation(String taskId, int mutationVersion) {
    return _statusMutationVersions[taskId] == mutationVersion;
  }

  /// RA-MO-344, as the budget (D112, Q-4): the task changed on another
  /// phone since this one read it, and the server kept that. It is read
  /// again, so the screen shows it and the next edit is made from it.
  Future<String> _saveFailure(
    String weddingPlanId,
    ApiException error, {
    bool deleting = false,
  }) async {
    if (!error.isChangedElsewhere) return error.message;
    await load(weddingPlanId);
    return _loadErrorMessage == null
        // Said to either reader, with no verb to a man or a woman.
        ? deleting
              ? 'تغيّرت المهمة من جهاز آخر قبل الحذف، فلم تُحذف. '
                    'المعروض الآن هو الجديد.'
              : 'تغيّرت المهمة من جهاز آخر قبل تعديلك، فلم يُحفظ. '
                    'المعروض الآن هو الجديد.'
        : error.message;
  }

  Future<void> _refreshTaskData(String weddingPlanId) async {
    try {
      _timeline = await _api.getTimeline(weddingPlanId);
      _summary = await _api.getTaskSummary(weddingPlanId);
      _loadErrorMessage = null;
    } on Object catch (error) {
      // The save itself went through; only the refreshed view is old.
      _summary = TaskSummary.fromTasks(
        weddingPlanId: weddingPlanId,
        tasks: _tasks,
      );
      _loadErrorMessage = _messageForLoadError(error);
    }
  }

  String? _taskCategoryForPayload(String? taskCategory) {
    final trimmed = taskCategory?.trim();
    if (trimmed == null || trimmed.isEmpty || trimmed == 'GENERAL') {
      return null;
    }
    return trimmed;
  }

  Map<String, dynamic> _responsibilityPayload({
    String? assigneeUserId,
    String? assigneeName,
    String? assigneePhone,
    String? assigneeRole,
    String? responsibleName,
    String? responsiblePhone,
    String? responsibleSource,
  }) {
    if (_hasValue(assigneeUserId)) {
      return {
        'assigneeUserId': assigneeUserId!.trim(),
        if (_hasValue(assigneeName)) 'assigneeName': assigneeName!.trim(),
        if (_hasValue(assigneePhone)) 'assigneePhone': assigneePhone!.trim(),
        if (_hasValue(assigneeRole)) 'assigneeRole': assigneeRole!.trim(),
        'responsibleName': null,
        'responsiblePhone': null,
        'responsibleSource': null,
      };
    }

    return {
      'assigneeUserId': null,
      'assigneeName': null,
      'assigneePhone': null,
      'assigneeRole': null,
      if (_hasValue(responsibleName))
        'responsibleName': responsibleName!.trim()
      else
        'responsibleName': null,
      if (_hasValue(responsiblePhone))
        'responsiblePhone': responsiblePhone!.trim()
      else
        'responsiblePhone': null,
      if (_hasValue(responsibleSource))
        'responsibleSource': responsibleSource!.trim()
      else
        'responsibleSource': null,
    };
  }

  bool _assigneeChanged(String? previous, String? next) {
    return (previous?.trim().isNotEmpty == true ? previous!.trim() : null) !=
        (next?.trim().isNotEmpty == true ? next!.trim() : null);
  }

  bool _hasValue(String? value) {
    return value != null && value.trim().isNotEmpty;
  }
}

bool _isLocalGuestPlanId(String? planId) => isLocalPlanId(planId);

class _TasksBundle {
  const _TasksBundle(this.tasks, this.timeline, this.summary);

  final List<WeddingTask> tasks;
  final Timeline? timeline;
  final TaskSummary? summary;
}
