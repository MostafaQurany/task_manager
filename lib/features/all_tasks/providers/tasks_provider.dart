import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:task_manager/core/data/fallback_tasks.dart';
import 'package:task_manager/core/models/comment_model.dart';
import 'package:task_manager/core/models/task_status.dart';
import 'package:task_manager/core/models/waiting_on.dart';
import 'package:task_manager/core/services/task_serverpod_service.dart';
import 'package:task_manager/features/all_tasks/model/user_task_model.dart';

/// Provider for list of all tasks, fetching from Serverpod and falling back to default tasks.
final serverpodTasksProvider =
    AsyncNotifierProvider<ServerpodTasksNotifier, List<UserTaskModel>>(
      ServerpodTasksNotifier.new,
    );

class ServerpodTasksNotifier extends AsyncNotifier<List<UserTaskModel>> {
  @override
  Future<List<UserTaskModel>> build() async {
    final service = ref.watch(taskServerpodServiceProvider);
    try {
      final remoteTasks = await service.fetchTasks();
      if (remoteTasks.isNotEmpty) {
        return remoteTasks;
      }
      return fallbackTasks;
    } catch (_) {
      // Graceful offline fallback
      return fallbackTasks;
    }
  }

  /// Toggle task completion
  Future<void> toggleDone(String taskId) async {
    final currentList = state.value ?? fallbackTasks;
    final index = currentList.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final task = currentList[index];
    final newDone = !task.isDone;
    final newStatus = newDone ? TaskStatus.completed : TaskStatus.inProgress;

    final updated = task.copyWith(
      isDone: newDone,
      status: newStatus,
    );

    state = AsyncData([
      ...currentList.sublist(0, index),
      updated,
      ...currentList.sublist(index + 1),
    ]);

    final intId = int.tryParse(taskId);
    if (intId != null) {
      try {
        final service = ref.read(taskServerpodServiceProvider);
        await service.updateStatus(intId, newStatus);
      } catch (_) {
        // Keep optimistic state update
      }
    }
  }

  /// Update task status
  Future<void> updateTaskStatus(String taskId, TaskStatus newStatus, {String? reason}) async {
    final currentList = state.value ?? fallbackTasks;
    final index = currentList.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final task = currentList[index];
    final updated = task.copyWith(
      status: newStatus,
      isDone: newStatus == TaskStatus.completed || newStatus == TaskStatus.approved,
    );

    state = AsyncData([
      ...currentList.sublist(0, index),
      updated,
      ...currentList.sublist(index + 1),
    ]);

    final intId = int.tryParse(taskId);
    if (intId != null) {
      try {
        final service = ref.read(taskServerpodServiceProvider);
        await service.updateStatus(intId, newStatus, reason: reason);
      } catch (_) {
        // Optimistic update retained
      }
    }
  }

  /// Set waiting on bottleneck
  Future<void> setWaitingOn(String taskId, WaitingOn waitingOn) async {
    final currentList = state.value ?? fallbackTasks;
    final index = currentList.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final task = currentList[index];
    final updated = task.copyWith(waitingOn: waitingOn);

    state = AsyncData([
      ...currentList.sublist(0, index),
      updated,
      ...currentList.sublist(index + 1),
    ]);

    final intId = int.tryParse(taskId);
    if (intId != null) {
      try {
        final service = ref.read(taskServerpodServiceProvider);
        await service.setWaitingOn(intId, waitingOn);
      } catch (_) {}
    }
  }

  /// Add comment
  Future<void> addComment({
    required String taskId,
    required String text,
    required bool isClientVisible,
    required String authorName,
  }) async {
    final currentList = state.value ?? fallbackTasks;
    final index = currentList.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final newComment = CommentModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      authorName: authorName,
      body: text,
      createdAt: DateTime.now(),
      isClientVisible: isClientVisible,
    );

    final task = currentList[index];
    final updated = task.copyWith(
      comments: [newComment, ...task.comments],
    );

    state = AsyncData([
      ...currentList.sublist(0, index),
      updated,
      ...currentList.sublist(index + 1),
    ]);

    final intId = int.tryParse(taskId);
    if (intId != null) {
      try {
        final service = ref.read(taskServerpodServiceProvider);
        await service.addComment(
          taskId: intId,
          text: text,
          isClientVisible: isClientVisible,
          authorName: authorName,
        );
      } catch (_) {}
    }
  }

  /// Refresh task list from server
  Future<void> refreshTasks() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final service = ref.read(taskServerpodServiceProvider);
      try {
        final remote = await service.fetchTasks();
        return remote.isNotEmpty ? remote : fallbackTasks;
      } catch (_) {
        return fallbackTasks;
      }
    });
  }

  /// Add newly created task
  void addCreatedTask(UserTaskModel task) {
    final currentList = state.value ?? fallbackTasks;
    state = AsyncData([task, ...currentList]);
  }
}

/// Provider for single task detail by ID with fallback.
final serverpodTaskDetailProvider =
    FutureProvider.family<UserTaskModel?, String>((ref, taskId) async {
  final tasks = await ref.watch(serverpodTasksProvider.future);
  try {
    return tasks.firstWhere((t) => t.id == taskId);
  } catch (_) {
    final intId = int.tryParse(taskId);
    if (intId != null) {
      final service = ref.watch(taskServerpodServiceProvider);
      try {
        return await service.getTaskById(intId);
      } catch (_) {
        return null;
      }
    }
    return null;
  }
});
