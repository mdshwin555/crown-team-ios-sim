import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/session/app_user.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/session/session_state.dart';
import '../../../../core/theme/app_colors.dart';
import 'archive_folder.dart';

/// "مواد الأرشيف" entry, visible only to students who volunteer in at least
/// one subject (the list comes from the profile, refreshed in the background).
///
/// A card that slides through the volunteer's subjects like an ads banner,
/// taking each subject's folder colour, with page dots sitting in a notch
/// cut into the middle of its bottom edge. Tapping opens the archive's folders.
class ArchiveEntryCard extends StatelessWidget {
  const ArchiveEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      buildWhen: (a, b) => a.user?.volunteerSubjects != b.user?.volunteerSubjects,
      builder: (context, session) {
        final subjects = session.user?.volunteerSubjects ?? const [];
        if (subjects.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: 18.h),
          child: _ArchiveCarousel(subjects: subjects),
        );
      },
    );
  }
}

class _ArchiveCarousel extends StatefulWidget {
  const _ArchiveCarousel({required this.subjects});

  final List<VolunteerSubject> subjects;

  @override
  State<_ArchiveCarousel> createState() => _ArchiveCarouselState();
}

class _ArchiveCarouselState extends State<_ArchiveCarousel> {
  static const _ink = Color(0xFF1E1E1E);
  static const _interval = Duration(seconds: 4);

  // Starts far from 0 so the banner can loop in both directions.
  static const _loopStart = 1000;

  late final PageController _controller;
  Timer? _timer;
  int _page = _loopStart;

  int get _count => widget.subjects.length;
  int get _index => _page % _count;

  @override
  void initState() {
    super.initState();
    _page = _loopStart * _count;
    _controller = PageController(initialPage: _page);
    _restartTimer();
  }

  @override
  void didUpdateWidget(_ArchiveCarousel old) {
    super.didUpdateWidget(old);
    if (old.subjects.length != _count) _restartTimer();
  }

  void _restartTimer() {
    _timer?.cancel();
    if (_count < 2) return;
    _timer = Timer.periodic(_interval, (_) {
      if (_controller.hasClients) {
        _controller.nextPage(duration: const Duration(milliseconds: 500), curve: Curves.easeInOutCubic);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notchWidth = (_count * 14.w + 26.w).clamp(48.w, 160.w);
    final notchDepth = 16.h;
    final shape = _NotchedCardBorder(radius: 22.r, notchWidth: notchWidth, notchDepth: notchDepth, notchRadius: notchDepth * 0.42);
    final color = ArchiveFolderPalette.of(_index);

    return SizedBox(
      height: 112.h,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeInOut,
              decoration: ShapeDecoration(color: color, shape: shape),
            ),
          ),
          Positioned.fill(
            child: ClipPath(
              clipper: ShapeBorderClipper(shape: shape, textDirection: Directionality.of(context)),
              child: Material(
                type: MaterialType.transparency,
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (page) {
                    setState(() => _page = page);
                    _restartTimer(); // a swipe restarts the countdown
                  },
                  itemBuilder: (context, page) {
                    final index = page % _count;
                    return InkWell(
                      onTap: () => context.push(Routes.archive),
                      child: _Slide(subject: widget.subjects[index], index: index, bottomPadding: notchDepth + 8.h),
                    );
                  },
                ),
              ),
            ),
          ),
          // Stays put while the subjects slide underneath.
          PositionedDirectional(
            start: 18.w,
            top: 14.h,
            child: IgnorePointer(
              child: Row(
                children: [
                  Icon(Iconsax.archive_book, size: 14.r, color: _ink.withValues(alpha: 0.7)),
                  SizedBox(width: 5.w),
                  Text('مواد الأرشيف',
                      style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: _ink.withValues(alpha: 0.7))),
                ],
              ),
            ),
          ),
          // Page dots, inside the notch.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: notchDepth,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _count; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: 2.5.w),
                    width: i == _index ? 16.w : 6.w,
                    height: 6.w,
                    decoration: BoxDecoration(
                      color: i == _index ? Color.lerp(color, Colors.black, 0.25) : AppColors.muted.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(3.w),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.subject, required this.index, required this.bottomPadding});

  final VolunteerSubject subject;
  final int index;
  final double bottomPadding;

  static const _ink = _ArchiveCarouselState._ink;

  /// One faded emblem per subject, cycling like the colours.
  static const _icons = [
    Iconsax.archive_book,
    Iconsax.book_1,
    Iconsax.note_2,
    Iconsax.teacher,
    Iconsax.clipboard_text,
    Iconsax.document_text,
    Iconsax.health,
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PositionedDirectional(
          end: -14.w,
          bottom: -16.h,
          child: Transform.rotate(
            angle: -0.25,
            child: Icon(_icons[index % _icons.length], size: 96.r, color: Colors.white.withValues(alpha: 0.35)),
          ),
        ),
        Padding(
          // Room at the top for the fixed "مواد الأرشيف" label.
          padding: EdgeInsetsDirectional.fromSTEB(18.w, 34.h, 70.w, bottomPadding),
          child: Align(
            alignment: AlignmentDirectional.bottomStart,
            // One line, shrinking for long names rather than cutting them.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(subject.title,
                  maxLines: 1, style: TextStyle(fontSize: 21.sp, fontWeight: FontWeight.w800, color: _ink)),
            ),
          ),
        ),
      ],
    );
  }
}

/// A rounded card with a notch cut into the middle of its bottom edge (where
/// the page dots sit). All four corners of the notch get the same gentle
/// rounding: the two inside it and the two where it meets the card's edge.
class _NotchedCardBorder extends ShapeBorder {
  const _NotchedCardBorder({required this.radius, required this.notchWidth, required this.notchDepth, required this.notchRadius});

  final double radius;
  final double notchWidth;
  final double notchDepth;
  final double notchRadius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final l = rect.left, t = rect.top, r = rect.right, b = rect.bottom;
    final big = Radius.circular(radius);
    final small = Radius.circular(notchRadius);
    final f = notchRadius;
    final right = rect.center.dx + notchWidth / 2;
    final left = rect.center.dx - notchWidth / 2;
    final top = b - notchDepth;

    // Clockwise from the top-left corner. Corners where the outline turns
    // clockwise are convex, the two inside the notch are concave.
    return Path()
      ..moveTo(l + radius, t)
      ..lineTo(r - radius, t)
      ..arcToPoint(Offset(r, t + radius), radius: big)
      ..lineTo(r, b - radius)
      ..arcToPoint(Offset(r - radius, b), radius: big)
      ..lineTo(right + f, b)
      ..arcToPoint(Offset(right, b - f), radius: small)
      ..lineTo(right, top + f)
      ..arcToPoint(Offset(right - f, top), radius: small, clockwise: false)
      ..lineTo(left + f, top)
      ..arcToPoint(Offset(left, top + f), radius: small, clockwise: false)
      ..lineTo(left, b - f)
      ..arcToPoint(Offset(left - f, b), radius: small)
      ..lineTo(l + radius, b)
      ..arcToPoint(Offset(l, b - radius), radius: big)
      ..lineTo(l, t + radius)
      ..arcToPoint(Offset(l + radius, t), radius: big)
      ..close();
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => _NotchedCardBorder(
        radius: radius * t,
        notchWidth: notchWidth * t,
        notchDepth: notchDepth * t,
        notchRadius: notchRadius * t,
      );
}
