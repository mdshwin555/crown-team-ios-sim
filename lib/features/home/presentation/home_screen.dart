import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../core/assets/app_images.dart';
import '../../../core/di/injection.dart';
import '../../../core/lifecycle/connection_status.dart';
import '../../../core/routing/routes.dart';
import '../../../core/session/session_cubit.dart';
import '../../../core/session/session_state.dart';
import '../../../core/state/resource_cubit.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/count_badge.dart';
import '../../../core/widgets/guest_prompt.dart';
import '../../../core/widgets/state_views.dart';
import '../../archive/presentation/widgets/archive_entry_card.dart';
import '../../chat/data/chat_unread.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../subjects/data/models/subject.dart';
import '../../subjects/presentation/cubit/subjects_cubit.dart';
import '../../subjects/presentation/widgets/subject_card.dart';
import '../../tasks/presentation/cubit/tasks_cubit.dart';
import '../../tasks/presentation/widgets/week_strip.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, session) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                context.read<SubjectsCubit>().refreshIfSignedIn(),
                context.read<TasksCubit>().load(),
                context.read<SessionCubit>().refreshProfile(),
              ]);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0),
                  sliver: SliverList.list(
                    children: [
                      _Greeting(name: session.user?.name),
                      SizedBox(height: 20.h),
                      if (session.isAuthenticated) ...[
                        const ArchiveEntryCard(),
                        Center(
                          child: Text(
                            Formatters.longDate(WeekStrip.firstDay()),
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(height: 12.h),
                        WeekStrip(onDayTap: (_) => context.go(Routes.tasks)),
                        SizedBox(height: 24.h),
                      ],
                    ],
                  ),
                ),
                if (!session.isAuthenticated)
                  const SliverFillRemaining(hasScrollBody: false, child: GuestPrompt(scrollable: false))
                else
                  const _SubjectsSection(),
                SliverToBoxAdapter(child: SizedBox(height: 110.h)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final firstName = (name ?? '').trim().split(RegExp(r'\s+')).first;
    return Row(
      children: [
        CircleAvatar(
            radius: 24.r, backgroundColor: AppColors.primary, backgroundImage: const AssetImage(AppImages.profile)),
        SizedBox(width: 10.w),
        Expanded(
          // No network, or the last refresh failed: say so here (the only
          // place it is shown) instead of the greeting.
          child: ValueListenableBuilder<bool>(
            valueListenable: ConnectionStatus.offline,
            builder: (context, offline, _) => BlocSelector<SubjectsCubit, ResourceState<List<Subject>>, bool>(
              selector: (state) => state.error != null,
              builder: (context, refreshFailed) {
                final reconnecting = offline || refreshFailed;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reconnecting ? 'غير متصل' : (firstName.isEmpty ? 'أهلاً بك 👋' : 'أهلاً $firstName 👋'),
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: reconnecting ? AppColors.warning : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(reconnecting ? 'جارٍ محاولة الاتصال…' : 'جاهز تحقق أهدافك؟',
                        style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800)),
                  ],
                );
              },
            ),
          ),
        ),
        if (name != null) const _HeaderActions(),
      ],
    );
  }
}

/// The notifications bell at the top of home. It also keeps the unread chat
/// replies count fresh (shown on the settings tab and its "تواصل مع الإدارة"
/// tile): counts are checked when home shows, when the app comes back, after
/// leaving the notifications, and once a minute while the app is open (tiny
/// requests that are almost always "nothing new").
class _HeaderActions extends StatefulWidget {
  const _HeaderActions();

  @override
  State<_HeaderActions> createState() => _HeaderActionsState();
}

class _HeaderActionsState extends State<_HeaderActions> with WidgetsBindingObserver {
  final _chat = sl<ChatUnread>();
  final _notifications = sl<NotificationsRepository>();
  Timer? _timer;

  int get _userId => sl<SessionCubit>().state.user?.id ?? 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _check());
  }

  void _check() {
    if (_userId == 0) return;
    _chat.check(_userId);
    _notifications.checkUnread();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _check();
      _startTimer();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _open(String route) async {
    await context.push(route);
    _check();
  }

  @override
  Widget build(BuildContext context) {
    return BadgedIcon(
      count: _notifications.unread,
      offset: -4,
      child: _RoundIconButton(
        icon: Iconsax.notification,
        tooltip: 'الإشعارات',
        onTap: () => _open(Routes.notifications),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: Colors.black12,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(padding: EdgeInsets.all(11.r), child: Icon(icon, color: AppColors.primary, size: 22.r)),
        ),
      ),
    );
  }
}

class _SubjectsSection extends StatelessWidget {
  const _SubjectsSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SubjectsCubit, ResourceState<List<Subject>>>(
      builder: (context, state) {
        if (state.isLoading || state.status == LoadStatus.initial) {
          return const SliverFillRemaining(hasScrollBody: false, child: LoadingView(message: 'جاري التحميل...'));
        }
        if (state.status == LoadStatus.failure) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView.error(
                message: state.error!, onRetry: context.read<SubjectsCubit>().load, scrollable: false),
          );
        }

        final subjects = state.data!;
        if (subjects.isEmpty) {
          return const SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(
              icon: Iconsax.book,
              title: 'لا توجد مواد متاحة حالياً',
              subtitle: 'اسحب للتحديث',
              scrollable: false,
            ),
          );
        }

        return SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          sliver: SliverList.list(
            children: [
              Text.rich(
                TextSpan(
                  style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800),
                  children: [
                    TextSpan(
                        text: '${subjects.length} ',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900)),
                    const TextSpan(text: 'مواد متوفرة حالياً'),
                  ],
                ),
              ),
              SizedBox(height: 8.h),
              SubjectsGrid(subjects: subjects, onTap: (s) => context.push(Routes.subject, extra: s)),
            ],
          ),
        );
      },
    );
  }
}
