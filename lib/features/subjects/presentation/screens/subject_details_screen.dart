import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/config/platform_features.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/accent_tile.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/guest_prompt.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../archive/presentation/widgets/archive_folder.dart';
import '../../../exams/presentation/screens/quiz_screen.dart';
import '../../../lecture_viewer/presentation/lecture_viewer_screen.dart';
import '../../../reviews/presentation/cubit/reviews_cubit.dart';
import '../../../reviews/presentation/reviews_tab.dart';
import '../../data/models/subject.dart';
import '../../data/models/subject_details.dart';
import '../cubit/subject_details_cubit.dart';
import '../widgets/lecture_paper.dart';
import '../widgets/subscribe_sheet.dart';

const _ink = Color(0xFF1E1E1E);

/// One subject: a photo header with the full name, a sheet rising over it
/// with the tabs (about, lectures, exams, review sheets).
///
/// One scroll for the whole page (not a NestedScrollView): the photo only
/// collapses as far as the tab's content needs, so a short tab never leaves
/// an empty gap under it.
class SubjectDetailsScreen extends StatelessWidget {
  const SubjectDetailsScreen({super.key, required this.subject});

  final Subject subject;

  @override
  Widget build(BuildContext context) {
    final signedIn = context.read<SessionCubit>().state.isAuthenticated;
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SubjectDetailsCubit(sl(), subject.id)),
        // Review sheets are per account.
        if (signedIn)
          BlocProvider(
            create: (_) => ReviewsCubit(sl(), sl(), subjectId: subject.id),
          ),
      ],
      child: _SubjectPage(subject: subject, signedIn: signedIn),
    );
  }
}

class _SubjectPage extends StatefulWidget {
  const _SubjectPage({required this.subject, required this.signedIn});

  final Subject subject;
  final bool signedIn;

  @override
  State<_SubjectPage> createState() => _SubjectPageState();
}

class _SubjectPageState extends State<_SubjectPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 4, vsync: this)
    ..addListener(_onTab);

  /// The subject's own pastel, used by its lecture papers.
  Color get _color => ArchiveFolderPalette.of(widget.subject.id);

  void _onTab() {
    if (!_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _refresh() => Future.wait([
    context.read<SubjectDetailsCubit>().load(),
    if (widget.signedIn) context.read<ReviewsCubit>().load(),
  ]);

  /// Swiping sideways still moves between tabs, as a TabBarView would. In
  /// Arabic the next tab is on the left, so a swipe to the right reveals it.
  void _onSwipe(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v.abs() < 300) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final next = (rtl ? v > 0 : v < 0) ? _tabs.index + 1 : _tabs.index - 1;
    if (next >= 0 && next < _tabs.length) _tabs.animateTo(next);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SubjectDetailsCubit, ResourceState<SubjectDetails>>(
      builder: (context, state) {
        final cubit = context.read<SubjectDetailsCubit>();
        final details = state.data;
        final padding = EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h);

        final Widget content = switch (details) {
          null when state.status == LoadStatus.failure => SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView.error(
              message: state.error!,
              onRetry: cubit.load,
              scrollable: false,
            ),
          ),
          null => const SliverFillRemaining(
            hasScrollBody: false,
            child: LoadingView(),
          ),
          final details => switch (_tabs.index) {
            0 => _AboutSliver(
              details: details,
              offlineError: state.error,
              padding: padding,
            ),
            1 => _LecturesSliver(
              details: details,
              color: _color,
              padding: padding,
            ),
            2 => _ExamsSliver(details: details, padding: padding),
            _ =>
              widget.signedIn
                  ? SliverReviewSheets(padding: padding)
                  : const SliverFillRemaining(
                      hasScrollBody: false,
                      child: GuestPrompt(scrollable: false),
                    ),
          },
        };

        return Scaffold(
          // Pinned under every tab, outside the scroll.
          bottomNavigationBar: widget.signedIn
              ? _ActionBar(
                  subscribed:
                      details?.isSubscribed ?? widget.subject.isSubscribed,
                  onSubscribe: details == null
                      ? null
                      : () => _openSubscribe(context, details),
                )
              : null,
          body: RefreshIndicator(
            onRefresh: _refresh,
            child: GestureDetector(
              onHorizontalDragEnd: _onSwipe,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _Header(
                    subject: details?.subject ?? widget.subject,
                    tabs: _tabs,
                  ),
                  content,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

Future<void> _openSubscribe(
  BuildContext context,
  SubjectDetails details,
) async {
  if (!PlatformFeatures.courseActivation) return;
  final subscribed = await showSubscribeSheet(
    context,
    subjectId: details.subject.id,
    subjectTitle: details.subject.title,
  );
  if (subscribed == true && context.mounted) {
    await context.read<SubjectDetailsCubit>().load();
  }
}

void _lockedNotice(BuildContext context, SubjectDetails details, String what) {
  if (PlatformFeatures.freeContentOnly) {
    AppFeedback.info(
      'هذا المحتوى غير متاح في إصدار iOS. يمكنك استخدام المواد المجانية وأدوات الدراسة.',
    );
    return;
  }
  AppFeedback.info('يجب الاشتراك في المادة للوصول إلى $what');
  _openSubscribe(context, details);
}

// ───────────────────────────── Header ─────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.subject, required this.tabs});

  final Subject subject;
  final TabController tabs;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final tabsHeight = 68.h;
    final expanded = 300.h;
    final background = Theme.of(context).scaffoldBackgroundColor;

    return SliverAppBar(
      pinned: true,
      expandedHeight: expanded,
      backgroundColor: AppColors.primary,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      // Back sits at the start (the right in Arabic), drawn as a round
      // button over the photo.
      leading: Center(
        child: _GlassButton(
          // Iconsax glyphs never flip: arrow_right_3 points right, which is
          // "back" in Arabic.
          icon: Iconsax.arrow_right_3,
          tooltip: 'رجوع',
          onTap: () => Navigator.of(context).maybePop(),
        ),
      ),
      leadingWidth: 64.w,
      flexibleSpace: LayoutBuilder(
        builder: (context, box) {
          final min = top + kToolbarHeight + tabsHeight;
          final t = ((box.maxHeight - min) / (top + expanded - min)).clamp(
            0.0,
            1.0,
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              AppNetworkImage(
                path: subject.image,
                placeholderImage: AppImages.subjectPlaceholder,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.35, 1],
                    colors: [
                      Colors.black.withValues(alpha: 0.35),
                      Colors.transparent,
                      AppColors.primaryDark.withValues(alpha: 0.95),
                    ],
                  ),
                ),
              ),
              // Solid bar once collapsed, so the title stays readable.
              Opacity(
                opacity: 1 - t,
                child: const ColoredBox(color: AppColors.primary),
              ),
              // Expanded: the full name, above the tabs.
              PositionedDirectional(
                start: 20.w,
                end: 20.w,
                bottom: tabsHeight + 14.h,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: Curves.easeIn.transform(t),
                    // The whole name, wrapping rather than being cut.
                    child: Text(
                      subject.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22.sp,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              // Collapsed: the name in the toolbar.
              PositionedDirectional(
                top: top,
                start: 64.w,
                end: 20.w,
                height: kToolbarHeight,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: t < 0.25 ? 1 - t * 4 : 0,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        subject.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(tabsHeight),
        // The page's sheet rising over the photo, carrying the tabs.
        child: Container(
          height: tabsHeight,
          padding: EdgeInsets.fromLTRB(12.w, 14.h, 12.w, 4.h),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
          ),
          child: _SubjectTabs(controller: tabs),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Material(
            color: Colors.white.withValues(alpha: 0.22),
            shape: CircleBorder(
              side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox.square(
                dimension: 42.r,
                child: Icon(icon, size: 20.r, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The four tabs as plain words; the selected one is underlined in the app
/// colour, as wide as its word.
class _SubjectTabs extends StatelessWidget {
  const _SubjectTabs({required this.controller});

  final TabController controller;

  static const _labels = [
    'عن المادة',
    'المحاضرات',
    'الاختبارات',
    'أوراق المراجعة',
  ];

  @override
  Widget build(BuildContext context) {
    return TabBar(
      controller: controller,
      indicatorSize: TabBarIndicatorSize.label,
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(width: 3.5.h, color: AppColors.primary),
        borderRadius: BorderRadius.circular(3.h),
      ),
      dividerColor: Colors.transparent,
      labelColor: AppColors.primary,
      unselectedLabelColor: AppColors.textSecondary,
      labelPadding: EdgeInsets.symmetric(horizontal: 4.w),
      labelStyle: TextStyle(
        fontFamily: AppTheme.font,
        fontSize: 14.sp,
        fontWeight: FontWeight.w800,
      ),
      unselectedLabelStyle: TextStyle(
        fontFamily: AppTheme.font,
        fontSize: 14.sp,
        fontWeight: FontWeight.w600,
      ),
      tabs: [
        for (final label in _labels)
          // Four equal tabs: a long label shrinks instead of being cut.
          Tab(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1),
            ),
          ),
      ],
    );
  }
}

/// Pinned at the bottom. Not subscribed: subscribing is the main action, with
/// a small chat button beside it. Subscribed: contacting the administration.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.subscribed, required this.onSubscribe});

  final bool subscribed;

  /// Null while the subject is still loading.
  final VoidCallback? onSubscribe;

  @override
  Widget build(BuildContext context) {
    void openChat() => context.push(Routes.chat);
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 10.h),
          child: subscribed || !PlatformFeatures.courseActivation
              ? AppOutlinedButton(
                  label: 'تواصل مع الإدارة',
                  icon: Iconsax.message_text,
                  onPressed: openChat,
                )
              : Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'اشترك الآن',
                        icon: Iconsax.ticket,
                        onPressed: onSubscribe,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    // Square, as tall as AppButton.
                    Tooltip(
                      message: 'تواصل مع الإدارة',
                      child: SizedBox.square(
                        dimension: 52.h,
                        child: OutlinedButton(
                          onPressed: openChat,
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(
                              color: AppColors.primary,
                              width: 1.4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          child: Icon(Iconsax.message_text, size: 22.r),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ───────────────────────────── About ─────────────────────────────

class _AboutSliver extends StatelessWidget {
  const _AboutSliver({
    required this.details,
    required this.offlineError,
    required this.padding,
  });

  final SubjectDetails details;
  final String? offlineError;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverList.list(
        children: [
          Row(
            children: [
              _StatTile(
                icon: Iconsax.book_1,
                value: details.lectures.length,
                label: 'محاضرة',
                color: ArchiveFolderPalette.of(0),
              ),
              SizedBox(width: 10.w),
              _StatTile(
                icon: Iconsax.message_question,
                value: details.exams.length,
                label: 'اختبار',
                color: ArchiveFolderPalette.of(1),
              ),
              SizedBox(width: 10.w),
              _StatTile(
                icon: Iconsax.document_text,
                value: details.totalPages,
                label: 'صفحة',
                color: ArchiveFolderPalette.of(2),
              ),
            ],
          ),
          SizedBox(height: 20.h),
          const _SectionTitle(icon: Iconsax.info_circle, title: 'عن المادة'),
          SizedBox(height: 10.h),
          _Surface(
            child: Text(
              details.description.isEmpty
                  ? 'لا يوجد وصف لهذه المادة بعد.'
                  : details.description,
              style: TextStyle(
                fontSize: 14.sp,
                height: 1.8,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          if (details.professors.isNotEmpty) ...[
            SizedBox(height: 22.h),
            const _SectionTitle(icon: Iconsax.teacher, title: 'الدكاترة'),
            SizedBox(height: 10.h),
            for (final (i, p) in details.professors.indexed)
              _ProfessorCard(professor: p, color: ArchiveFolderPalette.of(i)),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20.r, color: AppColors.primary),
        SizedBox(width: 8.w),
        Text(
          title,
          style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _Surface extends StatelessWidget {
  const _Surface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: child,
    );
  }
}

/// One number about the subject on a pastel tile, with a faded emblem.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 84.h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Stack(
          children: [
            PositionedDirectional(
              end: -10.w,
              bottom: -12.h,
              child: Transform.rotate(
                angle: -0.25,
                child: Icon(
                  icon,
                  size: 56.r,
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(14.w, 10.h, 10.w, 10.h),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Scales down rather than overflowing with a large system font.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$value',
                        style: TextStyle(
                          fontSize: 24.sp,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                          color: _ink,
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: _ink.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfessorCard extends StatelessWidget {
  const _ProfessorCard({required this.professor, required this.color});

  final Professor professor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final description = professor.description?.trim() ?? '';
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: _Surface(
        // The name sits centred beside the photo.
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(3.r),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: ClipOval(
                child: SizedBox.square(
                  dimension: 48.r,
                  child: ColoredBox(
                    color: Colors.white,
                    child: AppNetworkImage(
                      path: professor.image,
                      placeholderIcon: Iconsax.user,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    professor.name,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    SizedBox(height: 4.h),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12.sp,
                        height: 1.6,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────── Lectures ─────────────────────────────

/// An empty tab's message, centred in the room left under the header.
Widget _emptySliver(IconData icon, String title) => SliverFillRemaining(
  hasScrollBody: false,
  child: MessageView(icon: icon, title: title, scrollable: false),
);

class _LecturesSliver extends StatelessWidget {
  const _LecturesSliver({
    required this.details,
    required this.color,
    required this.padding,
  });

  final SubjectDetails details;
  final Color color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (details.lectures.isEmpty) {
      return _emptySliver(Iconsax.book, 'لا توجد محاضرات متاحة بعد');
    }
    return SliverPadding(
      padding: padding,
      sliver: SliverList.builder(
        itemCount: details.lectures.length,
        itemBuilder: (context, i) {
          final lecture = details.lectures[i];
          return LecturePaperTile(
            lecture: lecture,
            color: color,
            onTap: () {
              if (!lecture.canAccess) {
                return _lockedNotice(context, details, 'هذه المحاضرة');
              }
              context.push(
                Routes.lecture,
                extra: LectureViewerArgs(
                  lecture: lecture,
                  subjectTitle: details.subject.title,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ───────────────────────────── Exams ─────────────────────────────

class _ExamsSliver extends StatelessWidget {
  const _ExamsSliver({required this.details, required this.padding});

  final SubjectDetails details;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (details.exams.isEmpty) {
      return _emptySliver(
        Iconsax.message_question,
        'لا توجد اختبارات متاحة بعد',
      );
    }
    return SliverPadding(
      padding: padding,
      sliver: SliverList.builder(
        itemCount: details.exams.length,
        itemBuilder: (context, i) {
          final exam = details.exams[i];
          final open = exam.canAccess;
          return AccentTile(
            icon: open ? Iconsax.message_question : Iconsax.lock,
            color: ArchiveFolderPalette.of(i),
            enabled: open,
            title: exam.title.isEmpty ? 'اختبار ${i + 1}' : exam.title,
            subtitle: open
                ? '${exam.questionsCount} سؤال'
                : '${exam.questionsCount} سؤال · مقفل',
            onTap: () {
              if (!open) return _lockedNotice(context, details, 'هذا الاختبار');
              context.push(
                Routes.exam,
                extra: QuizArgs(
                  examId: exam.id,
                  title: exam.title,
                  subjectTitle: details.subject.title,
                  questionsCount: exam.questionsCount,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
