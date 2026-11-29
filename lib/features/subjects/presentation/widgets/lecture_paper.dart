import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/accent_tile.dart';
import '../../../archive/presentation/widgets/paper_shape.dart';
import '../../data/models/lecture.dart';

/// A lecture drawn as a sheet of paper with a folded corner and a tag.
/// Shared by the subject page and the archive.
///
/// A locked lecture keeps its place but turns grey with a "مقفل" tag; an
/// archive copy gets an "أرشيف" tag.
class LecturePaper extends StatelessWidget {
  const LecturePaper({super.key, required this.lecture, required this.color, required this.onTap, this.markArchive = true});

  final Lecture lecture;

  /// The subject's colour: the tag and the folded corner.
  final Color color;
  final VoidCallback onTap;

  /// Off inside the archive, where every lecture is an archive copy.
  final bool markArchive;

  static const _ink = Color(0xFF1E1E1E);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final open = lecture.canAccess;
    final tint = open ? color : AppColors.muted.withValues(alpha: 0.45);
    final shape = DogEarBorder(
      fold: 30.r,
      radius: 16.r,
      foldColor: Color.lerp(tint, Colors.black, 0.12)!,
      outline: scheme.onSurface.withValues(alpha: 0.08),
    );

    final (tagIcon, tagLabel) = switch (lecture) {
      _ when !open => (Iconsax.lock, 'مقفل'),
      _ when markArchive && lecture.isArchive => (Iconsax.archive_book, 'أرشيف'),
      _ => (null, 'PDF'),
    };

    return Semantics(
      button: true,
      label: open ? lecture.title : '${lecture.title}، مقفلة',
      child: Material(
        color: scheme.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(14.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(8.r)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (tagIcon != null) ...[Icon(tagIcon, size: 12.r, color: _ink), SizedBox(width: 4.w)],
                      Text(
                        tagLabel,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: tagIcon == null ? 1 : 0,
                          color: _ink,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 14.h),
                // Faux text lines for the paper look.
                for (final f in const [0.9, 0.75, 0.55])
                  Padding(
                    padding: EdgeInsets.only(bottom: 7.h),
                    child: FractionallySizedBox(
                      widthFactor: f,
                      child: Container(
                        height: 6.h,
                        decoration: BoxDecoration(
                          color: scheme.onSurface.withValues(alpha: 0.07),
                          borderRadius: BorderRadius.circular(3.r),
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                Text(
                  lecture.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.sp,
                    height: 1.35,
                    fontWeight: FontWeight.w800,
                    color: open ? scheme.onSurface : scheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    Icon(Iconsax.document_text, size: 14.r, color: AppColors.textSecondary),
                    SizedBox(width: 4.w),
                    Text('${lecture.pageCount} صفحة', style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Two columns of [LecturePaper]s, as a sliver.
class SliverLecturePapers extends StatelessWidget {
  const SliverLecturePapers(
      {super.key, required this.lectures, required this.color, required this.onTap, this.markArchive = true});

  final List<Lecture> lectures;
  final Color color;
  final ValueChanged<Lecture> onTap;
  final bool markArchive;

  @override
  Widget build(BuildContext context) {
    return SliverGrid.builder(
      itemCount: lectures.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14.h,
        crossAxisSpacing: 14.w,
        mainAxisExtent: 200.h,
      ),
      itemBuilder: (context, i) => LecturePaper(
        lecture: lectures[i],
        color: color,
        markArchive: markArchive,
        onTap: () => onTap(lectures[i]),
      ),
    );
  }
}

/// A lecture as a list row: a small paper (folded corner, PDF or lock) with
/// the title and page count. The subject page uses it to save room; the
/// archive keeps the big [LecturePaper]s.
class LecturePaperTile extends StatelessWidget {
  const LecturePaperTile({super.key, required this.lecture, required this.color, required this.onTap});

  final Lecture lecture;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final open = lecture.canAccess;
    final tint = open ? color : AppColors.muted.withValues(alpha: 0.35);
    // Locked shows by the lock on the paper; no word needed.
    final status = open && lecture.isArchive ? ' · نسخة أرشيف' : '';

    return AccentTile(
      leading: Container(
        width: 46.r,
        height: 56.r,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: tint,
          shape: DogEarBorder(
            fold: 14.r,
            radius: 9.r,
            foldColor: Color.lerp(tint, Colors.black, 0.15)!,
            outline: Colors.transparent,
          ),
        ),
        child: open
            ? Text('PDF',
                style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.w900, letterSpacing: 0.5, color: LecturePaper._ink))
            : Icon(Iconsax.lock, size: 20.r, color: LecturePaper._ink.withValues(alpha: 0.5)),
      ),
      enabled: open,
      title: lecture.title,
      subtitle: '${lecture.pageCount} صفحة$status',
      onTap: onTap,
    );
  }
}
