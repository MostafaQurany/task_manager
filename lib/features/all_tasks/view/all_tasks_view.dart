import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:task_manager/core/models/task_status.dart';
import 'package:task_manager/core/routes/routes_name.dart';
import 'package:task_manager/core/theme/app_colors.dart';
import 'package:task_manager/features/all_tasks/providers/tasks_provider.dart';
import 'package:task_manager/features/all_tasks/widget/all_tasks_filter_chips.dart';
import 'package:task_manager/features/all_tasks/widget/all_tasks_header.dart';
import 'package:task_manager/features/all_tasks/widget/all_tasks_list.dart';

class AllTasksView extends ConsumerStatefulWidget {
  const AllTasksView({super.key});

  @override
  ConsumerState<AllTasksView> createState() => _AllTasksViewState();
}

class _AllTasksViewState extends ConsumerState<AllTasksView> {
  int _selectedFilterIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(serverpodTasksProvider);
    final tasks = tasksAsync.value ?? [];

    final filteredTasks = tasks.where((t) {
      switch (_selectedFilterIndex) {
        case 0: // Today
          return t.dueDate.toLowerCase().contains('today') || !t.isDone;
        case 1: // Ready to Start
          return t.status == TaskStatus.readyToStart;
        case 2: // In Progress
          return t.status == TaskStatus.inProgress;
        case 3: // Blocked
          return t.blockedByTaskTitle != null && t.blockedByTaskTitle!.isNotEmpty;
        case 4: // Revisions
          return t.status.isRevision;
        case 5: // Waiting for Review
          return t.status.isReview;
        default:
          return true;
      }
    }).toList();

    return Container(
      decoration: const BoxDecoration(gradient: AppColors.softPeachGradient),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: RefreshIndicator(
            onRefresh: () => ref.read(serverpodTasksProvider.notifier).refreshTasks(),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: AllTasksHeader(
                    activeCount: tasks.where((t) => !t.isDone).length,
                    completedCount: tasks.where((t) => t.isDone).length,
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 16.h)),
                SliverToBoxAdapter(
                  child: AllTasksFilterChips(
                    selectedIndex: _selectedFilterIndex,
                    onFilterSelected: (index) =>
                        setState(() => _selectedFilterIndex = index),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 16.h)),
                if (tasksAsync.isLoading && tasks.isEmpty)
                  const SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(color: AppColors.primary),
                      ),
                    ),
                  )
                else
                  AllTasksList(
                    tasks: filteredTasks,
                    onToggleTask: (task) {
                      ref.read(serverpodTasksProvider.notifier).toggleDone(task.id);
                    },
                    onTaskTap: (task) {
                      context.push(
                        RoutesName.taskDetailScreen,
                        extra: task,
                      );
                    },
                  ),
                SliverToBoxAdapter(child: SizedBox(height: 100.h)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

