import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:task_manager_backend_client/task_manager_backend_client.dart'
    as sp;

import '../../features/all_tasks/model/user_task_model.dart';
import '../models/comment_model.dart';
import '../models/task_status.dart';
import '../models/task_version_model.dart';
import '../models/waiting_on.dart';
import '../network/serverpod_client.dart';
import '../theme/app_colors.dart';

final taskServerpodServiceProvider = Provider<TaskServerpodService>((ref) {
  final client = ref.watch(serverpodClientProvider);
  return TaskServerpodService(client);
});

class TaskServerpodService {
  final sp.Client _client;

  TaskServerpodService(this._client);

  /// Fetch tasks from Serverpod endpoint with optional filters.
  Future<List<UserTaskModel>> fetchTasks({
    TaskStatus? status,
    int? clientId,
    WaitingOn? waitingOn,
    String? search,
  }) async {
    final spStatus = status != null ? _toServerpodStatus(status) : null;
    final spWaitingOn = waitingOn != null ? _toServerpodWaitingOn(waitingOn) : null;

    final items = await _client.task.getTasks(
      status: spStatus,
      clientId: clientId,
      waitingOn: spWaitingOn,
      search: search,
    );

    // Map each item to UserTaskModel, concurrently fetching comments and versions
    return Future.wait(items.map((item) => _mapToUserTask(item)));
  }

  /// Fetch a single task by ID.
  Future<UserTaskModel?> getTaskById(int id) async {
    final item = await _client.task.getTaskById(id);
    if (item == null) return null;
    return _mapToUserTask(item);
  }

  /// Create a task on Serverpod.
  Future<UserTaskModel> createTask({
    required String title,
    String? description,
    required String category,
    DateTime? dueDate,
    bool isUrgent = false,
    Color priorityColor = AppColors.primary,
    TaskStatus status = TaskStatus.inProgress,
    WaitingOn waitingOn = WaitingOn.none,
    int? clientId,
    int? serviceId,
    int? blockedByTaskId,
  }) async {
    final taskItem = sp.TaskItem(
      title: title,
      description: description,
      category: category,
      dueDate: dueDate,
      isDone: status == TaskStatus.completed || status == TaskStatus.approved,
      isUrgent: isUrgent,
      priorityColorValue: priorityColor.toARGB32(),
      status: _toServerpodStatus(status),
      waitingOn: _toServerpodWaitingOn(waitingOn),
      clientId: clientId,
      serviceId: serviceId,
      blockedByTaskId: blockedByTaskId,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final created = await _client.task.createTask(taskItem);
    return _mapToUserTask(created);
  }

  /// Update status of a task.
  Future<UserTaskModel> updateStatus(
    int taskId,
    TaskStatus newStatus, {
    String? reason,
  }) async {
    final updated = await _client.task.updateTaskStatus(
      taskId,
      _toServerpodStatus(newStatus),
      reason: reason,
    );
    return _mapToUserTask(updated);
  }

  /// Set waiting on bottleneck.
  Future<UserTaskModel> setWaitingOn(
    int taskId,
    WaitingOn waitingOn,
  ) async {
    final updated = await _client.task.setWaitingOn(
      taskId,
      _toServerpodWaitingOn(waitingOn),
    );
    return _mapToUserTask(updated);
  }

  /// Add comment to a task.
  Future<CommentModel> addComment({
    required int taskId,
    required String text,
    required bool isClientVisible,
    required String authorName,
    String? authorAvatar,
  }) async {
    final comment = await _client.task.addComment(
      taskId,
      text,
      isClientVisible,
      authorName,
      authorAvatar: authorAvatar,
    );
    return _mapToComment(comment);
  }

  /// Fetch comments for a task.
  Future<List<CommentModel>> getComments(
    int taskId, {
    bool includeInternal = true,
  }) async {
    final comments = await _client.task.getComments(
      taskId,
      includeInternal: includeInternal,
    );
    return comments.map(_mapToComment).toList();
  }

  /// Fetch versions for a task.
  Future<List<TaskVersionModel>> getVersions(int taskId) async {
    final versions = await _client.task.getVersions(taskId);
    return versions.map(_mapToVersion).toList();
  }

  // --- Mappers ---

  Future<UserTaskModel> _mapToUserTask(sp.TaskItem item) async {
    List<CommentModel> comments = const [];
    List<TaskVersionModel> versions = const [];

    if (item.id != null) {
      try {
        final results = await Future.wait([
          _client.task.getComments(item.id!, includeInternal: true),
          _client.task.getVersions(item.id!),
        ]);
        comments = (results[0] as List<sp.TaskComment>).map(_mapToComment).toList();
        versions = (results[1] as List<sp.TaskVersion>).map(_mapToVersion).toList();
      } catch (_) {
        // Fall back gracefully if comments/versions can't be fetched
      }
    }

    final dueDateStr = item.dueDate != null
        ? DateFormat('d MMM, h:mm a').format(item.dueDate!)
        : 'No due date';

    return UserTaskModel(
      id: item.id?.toString() ?? '0',
      title: item.title,
      category: item.category,
      dueDate: dueDateStr,
      isDone: item.isDone,
      isUrgent: item.isUrgent,
      priorityColor: Color(item.priorityColorValue),
      status: _fromServerpodStatus(item.status),
      blockedByTaskTitle: item.blockedByTaskId != null
          ? 'Task #${item.blockedByTaskId}'
          : null,
      waitingOn: _fromServerpodWaitingOn(item.waitingOn),
      clientName: item.clientId != null ? 'Client #${item.clientId}' : null,
      serviceName: item.serviceId != null ? 'Service #${item.serviceId}' : null,
      description: item.description,
      comments: comments,
      versions: versions,
    );
  }

  CommentModel _mapToComment(sp.TaskComment c) {
    return CommentModel(
      id: c.id?.toString() ?? '',
      authorName: c.authorName,
      body: c.text,
      createdAt: c.createdAt,
      isClientVisible: c.isClientVisible,
    );
  }

  TaskVersionModel _mapToVersion(sp.TaskVersion v) {
    return TaskVersionModel(
      versionNumber: v.versionNumber,
      uploadedBy: v.authorName,
      uploadedAt: v.createdAt,
      revisionNote: v.description ?? v.title,
      approved: false,
    );
  }

  static sp.TaskStatus _toServerpodStatus(TaskStatus status) {
    switch (status) {
      case TaskStatus.toDo:
        return sp.TaskStatus.toDo;
      case TaskStatus.readyToStart:
        return sp.TaskStatus.readyToStart;
      case TaskStatus.inProgress:
        return sp.TaskStatus.inProgress;
      case TaskStatus.internalReview:
        return sp.TaskStatus.internalReview;
      case TaskStatus.revisionRequestedInternal:
        return sp.TaskStatus.revisionRequestedInternal;
      case TaskStatus.readyForClientReview:
        return sp.TaskStatus.readyForClientReview;
      case TaskStatus.clientReview:
        return sp.TaskStatus.clientReview;
      case TaskStatus.revisionRequestedClient:
        return sp.TaskStatus.revisionRequestedClient;
      case TaskStatus.approved:
        return sp.TaskStatus.approved;
      case TaskStatus.completed:
        return sp.TaskStatus.completed;
    }
  }

  static TaskStatus _fromServerpodStatus(sp.TaskStatus status) {
    switch (status) {
      case sp.TaskStatus.toDo:
        return TaskStatus.toDo;
      case sp.TaskStatus.readyToStart:
        return TaskStatus.readyToStart;
      case sp.TaskStatus.inProgress:
        return TaskStatus.inProgress;
      case sp.TaskStatus.internalReview:
        return TaskStatus.internalReview;
      case sp.TaskStatus.revisionRequestedInternal:
        return TaskStatus.revisionRequestedInternal;
      case sp.TaskStatus.readyForClientReview:
        return TaskStatus.readyForClientReview;
      case sp.TaskStatus.clientReview:
        return TaskStatus.clientReview;
      case sp.TaskStatus.revisionRequestedClient:
        return TaskStatus.revisionRequestedClient;
      case sp.TaskStatus.approved:
        return TaskStatus.approved;
      case sp.TaskStatus.completed:
        return TaskStatus.completed;
    }
  }

  static sp.WaitingOn _toServerpodWaitingOn(WaitingOn waitingOn) {
    switch (waitingOn) {
      case WaitingOn.none:
        return sp.WaitingOn.none;
      case WaitingOn.client:
        return sp.WaitingOn.client;
      case WaitingOn.team:
        return sp.WaitingOn.team;
    }
  }

  static WaitingOn _fromServerpodWaitingOn(sp.WaitingOn waitingOn) {
    switch (waitingOn) {
      case sp.WaitingOn.none:
        return WaitingOn.none;
      case sp.WaitingOn.client:
        return WaitingOn.client;
      case sp.WaitingOn.team:
        return WaitingOn.team;
    }
  }
}
