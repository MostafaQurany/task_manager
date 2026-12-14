import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:task_manager/core/models/task_status.dart';
import 'package:task_manager/core/models/waiting_on.dart';
import 'package:task_manager/core/services/task_serverpod_service.dart';
import 'package:task_manager/core/theme/app_colors.dart';
import 'package:task_manager/features/all_tasks/model/user_task_model.dart';
import 'package:task_manager/features/all_tasks/providers/tasks_provider.dart';
import 'package:task_manager/features/task/widget/create_task_save_button.dart';
import 'package:task_manager/features/task/widget/create_task_success_dialog.dart';
import 'package:task_manager/features/task/widget/create_task_view_assign_people.dart';
import 'package:task_manager/features/task/widget/create_task_view_company.dart';
import 'package:task_manager/features/task/widget/create_task_view_content.dart';
import 'package:task_manager/features/task/widget/create_task_view_dependency.dart';
import 'package:task_manager/features/task/widget/create_task_view_header.dart';
import 'package:task_manager/features/task/widget/create_task_view_service.dart';
import 'package:task_manager/features/task/widget/create_task_view_timer.dart';

enum DayFilter { am, pm }

class CreateTaskView extends ConsumerStatefulWidget {
  const CreateTaskView({super.key});

  @override
  ConsumerState<CreateTaskView> createState() => _CreateTaskViewState();
}

class _CreateTaskViewState extends ConsumerState<CreateTaskView> {
  final ValueNotifier<DayFilter> _selectedFilter = ValueNotifier<DayFilter>(
    DayFilter.am,
  );

  // Widget State Keys for modular validation & data access
  final GlobalKey<CreateTaskViewAssignPeopleState> _peopleKey = GlobalKey();
  final GlobalKey<CreateTaskViewCompanyState> _companyKey = GlobalKey();
  final GlobalKey<CreateTaskViewServiceState> _serviceKey = GlobalKey();
  final GlobalKey<CreateTaskViewDependencyState> _dependencyKey = GlobalKey();
  final GlobalKey<CreateTaskViewTimerState> _timerKey = GlobalKey();
  final GlobalKey<CreateTaskViewContentState> _contentKey = GlobalKey();

  @override
  void dispose() {
    _selectedFilter.dispose();
    super.dispose();
  }

  void _onSaveTask() async {
    final isContentValid = _contentKey.currentState?.validate() ?? false;
    if (!isContentValid) return;

    final people =
        _peopleKey.currentState?.assignedPeople ?? const ['Just Me'];
    final companyIndex = _companyKey.currentState?.selectedCompany;
    final serviceName = _serviceKey.currentState?.selectedServiceName;
    final blockedByTaskTitle = _dependencyKey.currentState?.blockedByTaskTitle;
    final startDate = _timerKey.currentState?.startDate;
    final endDate = _timerKey.currentState?.endDate;
    final startTime = _timerKey.currentState?.startTime;
    final endTime = _timerKey.currentState?.endTime;
    final description = _contentKey.currentState?.description ?? '';
    final checklist = _contentKey.currentState?.checklist ?? [];

    final title = description.isNotEmpty
        ? (description.length > 30
            ? '${description.substring(0, 30)}...'
            : description)
        : 'New Deliverable Task';

    // Persist via Serverpod service asynchronously
    try {
      final service = ref.read(taskServerpodServiceProvider);
      final createdTask = await service.createTask(
        title: title,
        description: description,
        category: serviceName ?? 'General',
        dueDate: endDate ?? startDate,
        isUrgent: false,
        priorityColor: AppColors.primary,
        status: TaskStatus.inProgress,
        waitingOn: WaitingOn.none,
        clientId: companyIndex != null ? companyIndex + 1 : null,
      );
      ref.read(serverpodTasksProvider.notifier).addCreatedTask(createdTask);
    } catch (_) {
      // Local optimistic fallback
      final localTask = UserTaskModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        category: serviceName ?? 'General',
        dueDate: endDate != null
            ? '${endDate.day}/${endDate.month}'
            : 'Today',
        isDone: false,
        isUrgent: false,
        priorityColor: AppColors.primary,
        status: TaskStatus.inProgress,
        clientName: companyIndex != null ? 'Client ${companyIndex + 1}' : null,
        serviceName: serviceName,
        blockedByTaskTitle: blockedByTaskTitle,
        description: description,
      );
      ref.read(serverpodTasksProvider.notifier).addCreatedTask(localTask);
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => CreateTaskSuccessDialog(
        people: people,
        companyIndex: companyIndex,
        serviceName: serviceName,
        blockedByTaskTitle: blockedByTaskTitle,
        startDate: startDate,
        endDate: endDate,
        startTime: startTime,
        endTime: endTime,
        description: description,
        checklist: checklist,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff242424),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: SingleChildScrollView(
            child: Column(
              children: [
                CreateTaskViewHeader(selectedFilter: _selectedFilter),
                SizedBox(height: 24.h),
                CreateTaskViewAssignPeople(key: _peopleKey),
                SizedBox(height: 24.h),
                CreateTaskViewCompany(key: _companyKey),
                SizedBox(height: 24.h),
                CreateTaskViewService(key: _serviceKey),
                SizedBox(height: 24.h),
                CreateTaskViewDependency(key: _dependencyKey),
                SizedBox(height: 24.h),
                CreateTaskViewTimer(key: _timerKey),
                SizedBox(height: 24.h),
                CreateTaskViewContent(key: _contentKey),
                SizedBox(height: 30.h),
                CreateTaskSaveButton(onPressed: _onSaveTask),
                SizedBox(height: 30.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
