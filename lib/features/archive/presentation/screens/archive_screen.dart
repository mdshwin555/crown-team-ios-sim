import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../subjects/data/subjects_repository.dart';
import '../cubit/archive_cubit.dart';
import '../widgets/archive_folder.dart';

/// "مواد الأرشيف": archive lectures of the subjects the student volunteers in.
class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ArchiveCubit(sl()),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مواد الأرشيف'),
          actions: [
            TextButton.icon(
              onPressed: () => context.push(Routes.myNotes),
              icon: const Icon(Iconsax.note_2),
              label: const Text('ملاحظاتي'),
            ),
          ],
        ),
        body: BlocBuilder<ArchiveCubit, ResourceState<List<ArchiveSubject>>>(
          builder: (context, state) {
            final cubit = context.read<ArchiveCubit>();
            if (!state.hasData) {
              return state.status == LoadStatus.failure
                  ? MessageView.error(message: state.error!, onRetry: cubit.load)
                  : const LoadingView();
            }
            final subjects = state.data!;
            if (subjects.isEmpty) {
              return RefreshIndicator(
                onRefresh: cubit.load,
                child: const MessageView(
                  icon: Iconsax.archive_book,
                  title: 'لا توجد مواد أرشيف لك',
                  subtitle: 'تظهر هنا محاضرات الأرشيف للمواد التي تتطوع فيها.',
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: cubit.load,
              child: ListView(
                padding: EdgeInsets.all(16.r),
                children: [
                  for (final (i, subject) in subjects.indexed)
                    Padding(
                      padding: EdgeInsets.only(bottom: 14.h),
                      child: ArchiveFolder(
                        subject: subject,
                        color: ArchiveFolderPalette.of(i),
                        onTap: () => context.push(
                          Routes.archiveSubject,
                          extra: ArchiveFolderArgs(subject: subject, colorIndex: i),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
