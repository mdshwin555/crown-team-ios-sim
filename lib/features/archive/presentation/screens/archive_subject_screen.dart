import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../lecture_viewer/presentation/lecture_viewer_screen.dart';
import '../../../subjects/presentation/widgets/lecture_paper.dart';
import '../widgets/archive_folder.dart';

/// Archive lectures of one subject, opened from its folder, shown as a grid
/// of paper files.
class ArchiveSubjectScreen extends StatelessWidget {
  const ArchiveSubjectScreen({super.key, required this.args});

  final ArchiveFolderArgs args;

  @override
  Widget build(BuildContext context) {
    final subject = args.subject;
    final color = ArchiveFolderPalette.of(args.colorIndex);

    return Scaffold(
      appBar: AppBar(title: const Text('محاضرات المادة')),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 20.h),
            sliver: SliverToBoxAdapter(child: ArchiveFolder(subject: subject, color: color)),
          ),
          if (subject.lectures.isEmpty)
            // Centred in the space left under the folder.
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.only(bottom: 60.h),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Iconsax.folder_open, size: 48.r, color: AppColors.muted),
                    SizedBox(height: 12.h),
                    Text(
                      'لا توجد محاضرات أرشيف في هذه المادة بعد.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
              sliver: SliverLecturePapers(
                lectures: subject.lectures,
                color: color,
                markArchive: false,
                onTap: (lecture) => context.push(
                  Routes.lecture,
                  extra: LectureViewerArgs(lecture: lecture, subjectTitle: subject.title),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
