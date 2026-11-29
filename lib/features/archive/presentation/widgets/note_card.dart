import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/volunteer_note.dart';
import 'paper_shape.dart';

/// Colour and icon of each note status, shared by the note card and the stats.
extension NoteStatusStyle on NoteStatus {
  Color get color => switch (this) {
        NoteStatus.newNote => const Color(0xFFF2A12E),
        NoteStatus.done => const Color(0xFF3FAE5B),
        NoteStatus.rejected => const Color(0xFFE5534B),
      };

  IconData get icon => switch (this) {
        NoteStatus.newNote => Iconsax.clock,
        NoteStatus.done => Iconsax.tick_circle,
        NoteStatus.rejected => Iconsax.close_circle,
      };
}

extension NoteTypeStyle on NoteType {
  IconData get icon => switch (this) {
        NoteType.correction => Iconsax.edit,
        NoteType.addition => Iconsax.add_square,
        NoteType.deletion => Iconsax.trash,
        NoteType.rewording => Iconsax.refresh,
        NoteType.other => Iconsax.more_square,
      };
}

/// A volunteer note as one compact row: the page as a tiny folded sheet,
/// the note with lecture and change-type badges (and the admin's reply as a
/// quote), and the status as a tag floating over the top corner.
class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.note, this.showLecture = true, this.onTap});

  final VolunteerNote note;
  final bool showLecture;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = note.status.color;
    final radius = BorderRadius.circular(12.r);

    return Padding(
      // Room above for the floating status tag.
      padding: EdgeInsets.only(top: 10.h, bottom: 6.h),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: scheme.surface,
            shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.08))),
            // Clips the reply strip to the card's rounded bottom corners.
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(8.w, 14.h, 12.w, 10.h),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The page as a tiny sheet with a folded corner, like the archive's lecture files.
                        Container(
                          width: 40.r,
                          height: 46.r,
                          decoration: ShapeDecoration(
                            color: color.withValues(alpha: 0.14),
                            shape: DogEarBorder(
                              fold: 11.r,
                              radius: 9.r,
                              foldColor: color.withValues(alpha: 0.4),
                              outline: Colors.transparent,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('ص', style: TextStyle(fontSize: 11.sp, height: 1.1, color: color)),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('${note.pageNumber}',
                                    style: TextStyle(fontSize: 15.sp, height: 1.1, fontWeight: FontWeight.w800, color: color)),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Context first (which lecture, what kind of change), then
                              // the note, then the admin's answer right under it. The end
                              // padding keeps the badges clear of the floating status tag.
                              Padding(
                                padding: EdgeInsetsDirectional.only(end: 64.w),
                                child: Wrap(
                                  spacing: 6.w,
                                  runSpacing: 6.h,
                                  children: [
                                    if (showLecture)
                                      _Badge(
                                        icon: Iconsax.book_1,
                                        label: note.lectureTitle,
                                        foreground: AppColors.primary,
                                        background: AppColors.primary.withValues(alpha: 0.1),
                                      ),
                                    _Badge(
                                      icon: note.type.icon,
                                      label: note.typeLabel,
                                      foreground: AppColors.textSecondary,
                                      border: scheme.onSurface.withValues(alpha: 0.15),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Text(note.body, style: TextStyle(fontSize: 13.sp, height: 1.5, color: scheme.onSurface)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (note.adminReply != null) _ReplyStrip(reply: note.adminReply!, color: color),
                ],
              ),
            ),
          ),
          PositionedDirectional(top: -10.h, end: 12.w, child: _StatusTag(status: note.status)),
        ],
      ),
    );
  }
}

/// The admin's answer as a tinted strip across the bottom of the card.
class _ReplyStrip extends StatelessWidget {
  const _ReplyStrip({required this.reply, required this.color});

  final String reply;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color.withValues(alpha: 0.14),
      padding: EdgeInsetsDirectional.fromSTEB(12.w, 7.h, 12.w, 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.reply_rounded, size: 16.r, color: color),
          SizedBox(width: 6.w),
          Expanded(
            child: Text(reply, style: TextStyle(fontSize: 12.sp, height: 1.5, fontWeight: FontWeight.w600, color: color)),
          ),
        ],
      ),
    );
  }
}

/// The status as a small solid tag that floats over the card's top edge.
class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.status});

  final NoteStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: status.color,
        borderRadius: BorderRadius.circular(6.r),
        boxShadow: [BoxShadow(color: status.color.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 12.r, color: Colors.white),
          SizedBox(width: 4.w),
          Text(status.label, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w800, color: Colors.white)),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.foreground, this.background, this.border});

  final IconData icon;
  final String label;
  final Color foreground;
  final Color? background;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxWidth: 200.w),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: background,
        border: border == null ? null : Border.all(color: border!),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.r, color: foreground),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w700, color: foreground)),
          ),
        ],
      ),
    );
  }
}
