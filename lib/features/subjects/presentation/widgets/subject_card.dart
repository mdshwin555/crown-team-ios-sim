import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/assets/app_images.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../data/models/subject.dart';

/// Subject tile: image with a frosted info panel (title, lectures, exams).
/// A subscribed subject gets a green "مشترك" tab on its start edge.
class SubjectCard extends StatelessWidget {
  const SubjectCard({super.key, required this.subject, required this.onTap, this.showSubscribed = true});

  final Subject subject;
  final VoidCallback onTap;

  /// Off in "محاضراتي", where every subject is a subscribed one.
  final bool showSubscribed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22.r),
      clipBehavior: Clip.antiAlias,
      elevation: 6,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppNetworkImage(path: subject.image, placeholderImage: AppImages.subjectPlaceholder),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.center,
                  colors: [Colors.black38, Colors.transparent],
                ),
              ),
            ),
            if (showSubscribed && subject.isSubscribed) PositionedDirectional(top: 16.h, start: 0, child: const _SubscribedTab()),
            PositionedDirectional(
              start: 8.w,
              end: 8.w,
              bottom: 8.h,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16.r),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The whole name, on a second line if needed.
                        Text(
                          subject.title,
                          maxLines: 2,
                          style: TextStyle(fontSize: 13.5.sp, height: 1.3, fontWeight: FontWeight.w800, color: AppColors.primary),
                        ),
                        SizedBox(height: 4.h),
                        Row(
                          children: [
                            _Stat(icon: Iconsax.book_1, value: subject.lecturesCount),
                            SizedBox(width: 10.w),
                            _Stat(icon: Iconsax.message_question, value: subject.examsCount),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "مشترك" as a tab sticking out from the card's start edge.
class _SubscribedTab extends StatelessWidget {
  const _SubscribedTab();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(10.w, 4.h, 12.w, 4.h),
      decoration: BoxDecoration(
        color: AppColors.success,
        borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(14.r)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Text('مشترك', style: TextStyle(color: Colors.white, fontSize: 11.sp, fontWeight: FontWeight.w800)),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value});

  final IconData icon;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14.r, color: AppColors.primary.withValues(alpha: 0.8)),
        SizedBox(width: 3.w),
        Text('$value', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: AppColors.primary)),
      ],
    );
  }
}

/// Two-column grid with every second column lifted, as in the original design.
class SubjectsGrid extends StatelessWidget {
  const SubjectsGrid({super.key, required this.subjects, required this.onTap, this.showSubscribed = true});

  final List<Subject> subjects;
  final ValueChanged<Subject> onTap;
  final bool showSubscribed;

  @override
  Widget build(BuildContext context) {
    final lift = 40.h;
    return Padding(
      padding: EdgeInsets.only(top: lift),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: subjects.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14.w,
          mainAxisSpacing: 16.h,
          childAspectRatio: 0.86,
        ),
        itemBuilder: (_, i) => Transform.translate(
          offset: Offset(0, i.isOdd ? -lift : 0),
          child: SubjectCard(subject: subjects[i], onTap: () => onTap(subjects[i]), showSubscribed: showSubscribed),
        ),
      ),
    );
  }
}
