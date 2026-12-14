import 'package:flutter/material.dart';
import 'package:task_manager/core/models/comment_model.dart';
import 'package:task_manager/core/models/task_status.dart';
import 'package:task_manager/core/models/task_version_model.dart';
import 'package:task_manager/core/models/waiting_on.dart';

class UserTaskModel {
  final String id;
  final String title;
  final String category;
  final String dueDate;
  bool isDone;
  final bool isUrgent;
  final Color priorityColor;

  // New Agency Workflow fields
  final TaskStatus status;
  final String? blockedByTaskTitle;
  final WaitingOn waitingOn;
  final String? clientName;
  final String? serviceName;
  final List<CommentModel> comments;
  final List<TaskVersionModel> versions;
  final String? description;

  UserTaskModel({
    required this.id,
    required this.title,
    required this.category,
    required this.dueDate,
    required this.isDone,
    required this.isUrgent,
    required this.priorityColor,
    this.status = TaskStatus.inProgress,
    this.blockedByTaskTitle,
    this.waitingOn = WaitingOn.none,
    this.clientName,
    this.serviceName,
    this.comments = const [],
    this.versions = const [],
    this.description,
  });

  UserTaskModel copyWith({
    String? id,
    String? title,
    String? category,
    String? dueDate,
    bool? isDone,
    bool? isUrgent,
    Color? priorityColor,
    TaskStatus? status,
    String? blockedByTaskTitle,
    WaitingOn? waitingOn,
    String? clientName,
    String? serviceName,
    List<CommentModel>? comments,
    List<TaskVersionModel>? versions,
    String? description,
  }) {
    return UserTaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      isDone: isDone ?? this.isDone,
      isUrgent: isUrgent ?? this.isUrgent,
      priorityColor: priorityColor ?? this.priorityColor,
      status: status ?? this.status,
      blockedByTaskTitle: blockedByTaskTitle ?? this.blockedByTaskTitle,
      waitingOn: waitingOn ?? this.waitingOn,
      clientName: clientName ?? this.clientName,
      serviceName: serviceName ?? this.serviceName,
      comments: comments ?? this.comments,
      versions: versions ?? this.versions,
      description: description ?? this.description,
    );
  }
}

