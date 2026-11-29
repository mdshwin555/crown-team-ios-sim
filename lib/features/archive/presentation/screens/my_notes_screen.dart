import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/state/resource_cubit.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/volunteer_note.dart';
import '../cubit/my_notes_cubit.dart';
import '../widgets/hexagon.dart';
import '../widgets/note_card.dart';

/// "ملاحظاتي": a hexagon per status with its count on top, then every note
/// the volunteer sent, newest first.
class MyNotesScreen extends StatelessWidget {
  const MyNotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MyNotesCubit(sl()),
      child: Scaffold(
        appBar: AppBar(title: const Text('ملاحظاتي')),
        body: BlocBuilder<MyNotesCubit, ResourceState<List<VolunteerNote>>>(
          builder: (context, state) {
            final cubit = context.read<MyNotesCubit>();
            if (!state.hasData) {
              return state.status == LoadStatus.failure
                  ? MessageView.error(message: state.error!, onRetry: cubit.load)
                  : const _NotesSkeleton();
            }
            final notes = state.data!;
            return RefreshIndicator(
              onRefresh: cubit.load,
              child: notes.isEmpty
                  ? const MessageView(
                      icon: Iconsax.note_2,
                      title: 'لم ترسل أي ملاحظة بعد',
                      subtitle: 'افتح محاضرة من مواد الأرشيف واضغط "+" لإضافة ملاحظة.',
                    )
                  : _NotesList(notes: notes),
            );
          },
        ),
      ),
    );
  }
}

/// The status hexagons, then the notes. Also drawn, with placeholder notes,
/// as the loading skeleton.
class _NotesList extends StatelessWidget {
  const _NotesList({required this.notes, this.loading = false});

  final List<VolunteerNote> notes;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: loading ? const NeverScrollableScrollPhysics() : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final status in NoteStatus.values) _StatusHexagon(status: status, count: notes.where((n) => n.status == status).length),
          ],
        ),
        SizedBox(height: 20.h),
        for (final (i, note) in notes.indexed) loading ? NoteCard(note: note) : _Appear(index: i, child: NoteCard(note: note)),
      ],
    );
  }
}

/// Shimmering outline of the screen while the notes load.
class _NotesSkeleton extends StatelessWidget {
  const _NotesSkeleton();

  static final _placeholders = [
    for (final (i, body) in const [
      'نص الملاحظة يظهر هنا بسطرين تقريباً حتى يأخذ شكله الحقيقي',
      'ملاحظة أقصر من السابقة',
      'نص الملاحظة يظهر هنا بسطرين تقريباً حتى يأخذ شكله',
      'ملاحظة قصيرة هنا',
      'نص الملاحظة يظهر هنا بسطرين تقريباً حتى يأخذ',
    ].indexed)
      VolunteerNote(
        id: i,
        lectureId: 0,
        lectureTitle: 'المحاضرة الأولى',
        subjectTitle: '',
        pageNumber: 12,
        type: NoteType.correction,
        typeLabel: 'تصحيح خطأ',
        body: body,
        status: NoteStatus.newNote,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(child: _NotesList(notes: _placeholders, loading: true));
  }
}

/// Status hexagon with its count in a badge on the top corner.
class _StatusHexagon extends StatelessWidget {
  const _StatusHexagon({required this.status, required this.count});

  final NoteStatus status;
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = status.color;
    final badge = 24.r;

    // Custom paint isn't turned into bones by Skeletonizer, so shade it whole.
    return Skeleton.shade(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          HexagonTile(
            width: 76.w,
            color: color,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(status.icon, size: 24.r, color: color),
                SizedBox(height: 4.h),
                Text(status.label, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600, color: color)),
              ],
            ),
          ),
          PositionedDirectional(
            top: -2.h,
            end: 0,
            child: Container(
              constraints: BoxConstraints(minWidth: badge),
              height: badge,
              padding: EdgeInsets.symmetric(horizontal: 6.w),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(badge / 2),
                border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
              ),
              child: Text('$count', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w800, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fades and slides a card up into place, one after another down the list.
class _Appear extends StatefulWidget {
  const _Appear({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Appear> createState() => _AppearState();
}

class _AppearState extends State<_Appear> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
  late final _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    // Stagger the first eight; the rest come in together with the eighth.
    Future.delayed(Duration(milliseconds: 60 * widget.index.clamp(0, 8)), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.15), end: Offset.zero).animate(_curve),
        child: widget.child,
      ),
    );
  }
}
