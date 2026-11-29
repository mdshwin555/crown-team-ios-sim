import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/volunteer_note.dart';
import '../cubit/my_notes_cubit.dart';
import 'note_card.dart';

/// The volunteer's notes on the lecture being read; tapping one jumps to its page.
Future<void> showLectureNotesSheet(BuildContext context, {required int lectureId, required void Function(int page) onGoToPage}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => BlocProvider(
      create: (_) => MyNotesCubit(sl(), lectureId: lectureId),
      child: SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.7,
        child: Column(
          children: [
            Text('ملاحظاتي على هذه المحاضرة', style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800)),
            SizedBox(height: 8.h),
            Expanded(
              child: BlocBuilder<MyNotesCubit, ResourceState<List<VolunteerNote>>>(
                builder: (context, state) {
                  if (!state.hasData) {
                    return state.status == LoadStatus.failure
                        ? MessageView.error(message: state.error!, onRetry: context.read<MyNotesCubit>().load)
                        : const LoadingView();
                  }
                  final notes = state.data!;
                  if (notes.isEmpty) {
                    return const MessageView(icon: Iconsax.note_2, title: 'لم ترسل ملاحظات على هذه المحاضرة بعد');
                  }
                  return ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    itemCount: notes.length,
                    itemBuilder: (_, i) => NoteCard(
                      note: notes[i],
                      showLecture: false,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        onGoToPage(notes[i].pageNumber);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
