import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/config/platform_features.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/session/session_state.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/arc_header.dart';
import '../../../../core/widgets/guest_prompt.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/models/subject.dart';
import '../cubit/subjects_cubit.dart';
import '../widgets/subject_card.dart';

/// "محاضراتي": the subjects the student subscribed to.
class MyLecturesScreen extends StatelessWidget {
  const MyLecturesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const ArcHeader(title: 'محاضراتي'),
          Expanded(
            child: BlocBuilder<SessionCubit, SessionState>(
              buildWhen: (a, b) => a.status != b.status,
              builder: (context, session) => session.isAuthenticated ? const _Body() : const GuestPrompt(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SubjectsCubit, ResourceState<List<Subject>>>(
      builder: (context, state) {
        final cubit = context.read<SubjectsCubit>();
        if (!state.hasData && state.status != LoadStatus.failure) {
          return const LoadingView();
        }
        if (!state.hasData) {
          return MessageView.error(message: state.error!, onRetry: cubit.load);
        }

        final mine = state.data!.where((s) => PlatformFeatures.freeContentOnly || s.isSubscribed).toList();

        return RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 110.h),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (mine.isEmpty)
                SizedBox(
                  height: 360.h,
                  child: MessageView(
                    icon: Iconsax.book_saved,
                    title: PlatformFeatures.freeContentOnly ? 'المواد المجانية' : 'لا توجد مواد مشترك بها',
                    subtitle: PlatformFeatures.freeContentOnly
                        ? 'تظهر هنا المواد المجانية المتاحة للدراسة.'
                        : 'افتح أي مادة من الرئيسية واشترك بها بكود الاشتراك.',
                    scrollable: false,
                  ),
                )
              else ...[
                Text.rich(
                  TextSpan(
                    style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800),
                    children: [
                      TextSpan(
                        text: '${mine.length} ',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900),
                      ),
                      TextSpan(text: PlatformFeatures.freeContentOnly ? 'مواد دراسية' : 'مواد مشترك بها'),
                    ],
                  ),
                ),
                SizedBox(height: 8.h),
                SubjectsGrid(
                  subjects: mine,
                  showSubscribed: false,
                  onTap: (s) => context.push(Routes.subject, extra: s),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
