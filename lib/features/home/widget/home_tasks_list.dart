import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:task_manager/core/routes/routes_name.dart';
import 'package:task_manager/core/theme/app_colors.dart';
import 'package:task_manager/features/all_tasks/model/user_task_model.dart';
import 'package:task_manager/features/all_tasks/providers/tasks_provider.dart';
import 'package:task_manager/features/home/widget/home_task_card.dart';
import 'package:task_manager/features/home/widget/home_task_tag.dart';

class HomeTasksList extends ConsumerStatefulWidget {
  const HomeTasksList({super.key});

  @override
  ConsumerState<HomeTasksList> createState() => _HomeTasksListState();
}

class _HomeTasksListState extends ConsumerState<HomeTasksList>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimationsLeft;
  late Animation<Offset> _slideAnimationsRight;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _slideAnimationsLeft = Tween<Offset>(
      begin: const Offset(-1, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOutCubicEmphasized,
      ),
    );
    _slideAnimationsRight = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOutCubicEmphasized,
      ),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubicEmphasized,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Widget _buildCardForTask(UserTaskModel task, int index) {
    final isFirst = index == 0;
    final backgroundColor = isFirst ? AppColors.lightCardBg : AppColors.darkCardBg;
    final borderColor = isFirst ? Colors.white : AppColors.darkCardBorder;
    final titleColor = isFirst ? Colors.black : Colors.white;
    final descriptionColor =
        isFirst ? AppColors.cardDescLight : AppColors.cardDescDark;
    final checkButtonColor = isFirst ? Colors.black : Colors.white;
    final checkIconColor = isFirst ? Colors.white : Colors.black;
    final dateColor = isFirst ? AppColors.cardDateLight : AppColors.cardDateDark;

    return TaskCard(
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      titleColor: titleColor,
      descriptionColor: descriptionColor,
      checkButtonColor: checkButtonColor,
      checkIconColor: checkIconColor,
      dateColor: dateColor,
      title: task.title,
      description: task.description ?? task.title,
      date: task.dueDate,
      moreText: '+2 More',
      status: task.status,
      waitingOn: task.waitingOn,
      blockedByTaskTitle: task.blockedByTaskTitle,
      tags: [
        TaskTag(
          text: task.category,
          backgroundColor: isFirst ? Colors.white : AppColors.orangeTag,
          textColor: Colors.black,
        ),
        if (task.serviceName != null)
          TaskTag(
            text: task.serviceName!,
            backgroundColor: AppColors.lightBlueTag,
            textColor: Colors.black,
          ),
      ],
      onTap: () {
        context.push(
          RoutesName.taskDetailScreen,
          extra: task,
        );
      },
      onToggleDone: () {
        ref.read(serverpodTasksProvider.notifier).toggleDone(task.id);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(serverpodTasksProvider);
    final tasks = tasksAsync.value ?? [];

    if (tasksAsync.isLoading && tasks.isEmpty) {
      return const SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      );
    }

    final displayTasks = tasks.take(4).toList();

    return SliverList.separated(
      itemCount: displayTasks.length,
      separatorBuilder: (context, index) => SizedBox(height: 16.h),
      itemBuilder: (context, index) {
        final card = _buildCardForTask(displayTasks[index], index);
        switch (index) {
          case 0:
            return SlideTransition(
              position: _slideAnimationsLeft,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: card,
              ),
            );
          case 1:
            return SlideTransition(
              position: _slideAnimationsRight,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: card,
              ),
            );
          default:
            return FadeTransition(
              opacity: _fadeAnimation,
              child: card,
            );
        }
      },
    );
  }
}

