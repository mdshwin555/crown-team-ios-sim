import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/theme/app_colors.dart';
import '../cubit/lecture_viewer_cubit.dart';

/// The edit-mode tools, floating at the bottom like Google's PDF viewer:
/// pen, highlighter and eraser (each under a bar of its colour), undo, redo,
/// and the eye that pauses drawing so the pages scroll again.
///
/// Tapping the tool already in hand opens its colours and sizes above the bar.
class InkToolbar extends StatefulWidget {
  const InkToolbar({super.key});

  @override
  State<InkToolbar> createState() => _InkToolbarState();
}

class _InkToolbarState extends State<InkToolbar> {
  /// The tool whose options panel is open, if any.
  InkTool? _options;

  void _tapTool(LectureViewerCubit cubit, InkTool tool) {
    HapticFeedback.selectionClick();
    if (cubit.state.tool == tool) {
      setState(() => _options = _options == tool ? null : tool);
    } else {
      setState(() => _options = null);
      cubit.selectTool(tool);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LectureViewerCubit>();

    return BlocConsumer<LectureViewerCubit, LectureViewerState>(
      // The panel gets out of the way as soon as the finger touches the page.
      listenWhen: (previous, current) =>
          (previous.pending == null && current.pending != null) ||
          (previous.eraser == null && current.eraser != null) ||
          previous.tool != current.tool ||
          previous.editing != current.editing,
      listener: (context, state) {
        if (_options != null) setState(() => _options = null);
      },
      buildWhen: (previous, current) => !previous.sameToolbarAs(current),
      builder: (context, state) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: Alignment.bottomCenter,
              child: _options == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: _OptionsPanel(tool: _options!, state: state, cubit: cubit),
                    ),
            ),
            _Surface(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _ToolButton(
                    tooltip: 'قلم',
                    icon: Iconsax.edit_2,
                    selected: state.tool == InkTool.pen,
                    color: Color(state.penColor),
                    onTap: () => _tapTool(cubit, InkTool.pen),
                  ),
                  _ToolButton(
                    tooltip: 'قلم تظليل',
                    icon: Iconsax.brush_1,
                    selected: state.tool == InkTool.highlighter,
                    color: Color(state.markerColor),
                    onTap: () => _tapTool(cubit, InkTool.highlighter),
                  ),
                  _ToolButton(
                    tooltip: 'ممحاة',
                    icon: Iconsax.eraser,
                    selected: state.tool == InkTool.eraser,
                    onTap: () => _tapTool(cubit, InkTool.eraser),
                  ),
                  const _Divider(),
                  _ToolButton(
                    tooltip: 'تراجع',
                    icon: Iconsax.undo,
                    enabled: state.canUndo,
                    onTap: cubit.undo,
                  ),
                  _ToolButton(
                    tooltip: 'إعادة',
                    icon: Iconsax.redo,
                    enabled: state.canRedo,
                    onTap: cubit.redo,
                  ),
                  const _Divider(),
                  // On: the finger scrolls and zooms, nothing is drawn.
                  _ToolButton(
                    tooltip: state.tool == InkTool.view ? 'متابعة الرسم' : 'تصفّح بدون رسم',
                    icon: state.tool == InkTool.view ? Iconsax.eye : Iconsax.eye_slash,
                    selected: state.tool == InkTool.view,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      cubit.toggleView();
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The white floating card both the bar and the options panel sit on.
class _Surface extends StatelessWidget {
  const _Surface({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
        boxShadow: const [
          BoxShadow(color: Color(0x29000000), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: child,
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.selected = false,
    this.enabled = true,
    this.color,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;
  final bool enabled;

  /// The ink colour shown as a bar under the icon (pen and highlighter).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final foreground = !enabled
        ? Colors.black26
        : selected
            ? AppColors.primary
            : Colors.black87;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 46,
          height: 48,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 23, color: foreground),
              if (color != null) ...[
                const SizedBox(height: 4),
                Container(
                  width: 20,
                  height: 4,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 28, color: Colors.black.withValues(alpha: 0.08));
}

/// Colours and sizes for the pen or the highlighter; "clear page" for the eraser.
class _OptionsPanel extends StatelessWidget {
  const _OptionsPanel({required this.tool, required this.state, required this.cubit});

  final InkTool tool;
  final LectureViewerState state;
  final LectureViewerCubit cubit;

  @override
  Widget build(BuildContext context) {
    if (tool == InkTool.eraser) {
      return _Surface(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 8.w, 12.h),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'مرّر الممحاة فوق الخط لمسحه',
                style: TextStyle(fontSize: 13.sp, color: Colors.black54, fontWeight: FontWeight.w600),
              ),
            ),
            TextButton.icon(
              onPressed: () {
                HapticFeedback.mediumImpact();
                cubit.clearPage();
              },
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              icon: const Icon(Iconsax.trash, size: 18),
              label: Text('مسح الصفحة', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );
    }

    final marker = tool == InkTool.highlighter;
    final colors = marker ? InkPalette.markers : InkPalette.pens;
    final widths = marker ? InkPalette.markerWidths : InkPalette.penWidths;
    final currentColor = marker ? state.markerColor : state.penColor;
    final currentWidth = marker ? state.markerWidth : state.penWidth;

    return _Surface(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      child: Row(
        children: [
          for (final color in colors)
            _Choice(
              selected: color == currentColor,
              onTap: () => marker ? cubit.setMarkerColor(color) : cubit.setPenColor(color),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Color(color),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black12),
                ),
              ),
            ),
          const Spacer(),
          const _Divider(),
          SizedBox(width: 6.w),
          for (var i = 0; i < widths.length; i++)
            _Choice(
              selected: widths[i] == currentWidth,
              onTap: () => marker ? cubit.setMarkerWidth(widths[i]) : cubit.setPenWidth(widths[i]),
              // Three dots growing in the ink's own colour.
              child: Container(
                width: 8.0 + i * 6,
                height: 8.0 + i * 6,
                decoration: BoxDecoration(
                  color: Color(currentColor),
                  shape: marker ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: marker ? BorderRadius.circular(2) : null,
                  border: Border.all(color: Colors.black12),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.selected, required this.onTap, required this.child});

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 2),
        ),
        child: child,
      ),
    );
  }
}
