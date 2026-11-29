import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/session/session_state.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/arc_header.dart';
import '../../../../core/widgets/guest_prompt.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../exams/data/exam_models.dart';
import '../cubit/favorites_cubit.dart';
import '../widgets/subject_filter_sheet.dart';

/// "المفضلة": saved questions, with a filter by subject in the top bar.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  /// The subject shown, or null for all of them.
  String? _subject;

  Future<void> _openFilter(List<Question> questions) async {
    final picked = await showSubjectFilterSheet(context, questions: questions, selected: _subject);
    if (picked != null && mounted) setState(() => _subject = picked.subject);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<SessionCubit, SessionState>(
        buildWhen: (a, b) => a.status != b.status,
        builder: (context, session) => BlocBuilder<FavoritesCubit, ResourceState<List<Question>>>(
          builder: (context, state) {
            final questions = state.data ?? const <Question>[];
            // A subject whose questions were all removed no longer filters anything.
            final subject = questions.any((q) => q.subjectTitle == _subject) ? _subject : null;
            return Column(
              children: [
                ArcHeader(
                  title: 'المفضلة',
                  trailing: session.isAuthenticated && questions.isNotEmpty
                      ? _FilterButton(active: subject != null, onTap: () => _openFilter(questions))
                      : null,
                ),
                Expanded(child: session.isAuthenticated ? _Body(subject: subject) : const GuestPrompt()),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The filter icon in the top bar; a dot while a subject is picked.
class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'تصفية حسب المادة',
      onPressed: onTap,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Iconsax.filter, color: Colors.white, size: 24.r),
          if (active)
            PositionedDirectional(
              top: -2.r,
              end: -2.r,
              child: Container(
                width: 10.r,
                height: 10.r,
                decoration: BoxDecoration(
                  color: AppColors.warning,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.subject});

  /// Only this subject's questions, or all when null.
  final String? subject;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavoritesCubit, ResourceState<List<Question>>>(
      builder: (context, state) {
        final cubit = context.read<FavoritesCubit>();
        if (!state.hasData) {
          return state.status == LoadStatus.failure
              ? MessageView.error(message: state.error!, onRetry: cubit.load)
              : const _FavoritesSkeleton();
        }
        final questions = subject == null ? state.data! : state.data!.where((q) => q.subjectTitle == subject).toList();
        return RefreshIndicator(
          onRefresh: cubit.load,
          child: questions.isEmpty
              ? const MessageView(
                  icon: Iconsax.heart,
                  title: 'لا توجد أسئلة في المفضلة',
                  subtitle: 'أثناء حل أي اختبار اضغط على القلب لحفظ السؤال هنا.',
                )
              : ListView.builder(
                  // Room under the arc, so its lowest point does not touch the first card.
                  padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 110.h),
                  itemCount: questions.length,
                  itemBuilder: (context, i) {
                    final q = questions[i];
                    return _FavoriteCard(
                      question: q,
                      onTap: () => context.push(Routes.favoriteQuestion, extra: q),
                      onRemove: () async {
                        // The card leaving the list is the feedback; only failures get a message.
                        final error = await cubit.remove(q.id);
                        if (error != null) AppFeedback.error(error);
                      },
                    );
                  },
                ),
        );
      },
    );
  }
}

/// A saved question as a flash card in the app's teal: the subject on a chip,
/// the question in large type, the exam it came from and a big faded "؟" in
/// the corner; the heart removes it.
class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({required this.question, required this.onTap, required this.onRemove});

  final Question question;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22.r);
    final subject = question.subjectTitle;
    final exam = question.examTitle;
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Material(
        color: Color.alphaBlend(AppColors.primary.withValues(alpha: 0.09), scheme.surface),
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              PositionedDirectional(
                end: 4.w,
                bottom: -30.h,
                child: Text('؟',
                    style: TextStyle(
                        fontSize: 120.sp,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary.withValues(alpha: 0.1))),
              ),
              // The subject as a tab sticking out from the card's start edge.
              if (subject != null)
                PositionedDirectional(
                  start: 0,
                  top: 18.h,
                  child: Container(
                    constraints: BoxConstraints(maxWidth: 240.w),
                    padding: EdgeInsetsDirectional.fromSTEB(14.w, 5.h, 14.w, 5.h),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(14.r)),
                    ),
                    child: Text(subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(16.w, 14.h, 12.w, 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Spacer(),
                        Tooltip(
                          message: 'إزالة من المفضلة',
                          child: Material(
                            color: scheme.surface,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: onRemove,
                              child: SizedBox.square(
                                dimension: 34.r,
                                child: Icon(Icons.favorite_rounded, size: 18.r, color: AppColors.danger),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Padding(
                      padding: EdgeInsetsDirectional.only(end: 30.w),
                      child: Text(
                        question.content,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16.sp, height: 1.55, fontWeight: FontWeight.w800, color: ink),
                      ),
                    ),
                    if (exam != null) ...[
                      SizedBox(height: 12.h),
                      Row(
                        children: [
                          Icon(Iconsax.document_text, size: 14.r, color: AppColors.primary),
                          SizedBox(width: 5.w),
                          Flexible(
                            child: Text(exam,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600, color: AppColors.primary)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shimmering cards while the favourites load.
class _FavoritesSkeleton extends StatelessWidget {
  const _FavoritesSkeleton();

  @override
  Widget build(BuildContext context) {
    final placeholders = [
      for (var i = 0; i < 4; i++)
        Question(
          id: i,
          content: i.isEven ? 'نص السؤال يظهر هنا على سطرين تقريباً حتى يأخذ شكله' : 'سؤال أقصر هنا',
          choices: const [],
          subjectTitle: 'اسم المادة',
          examTitle: 'اسم الاختبار',
        ),
    ];
    return Skeletonizer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 110.h),
        children: [for (final q in placeholders) _FavoriteCard(question: q, onTap: () {}, onRemove: () {})],
      ),
    );
  }
}
