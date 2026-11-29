import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/session/app_user.dart';
import '../../../../core/session/session_cubit.dart';
import '../../../../core/session/session_state.dart';
import '../../../../core/state/simple_cubits.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_feedback.dart';
import '../../../../core/widgets/arc_header.dart';
import '../../../../core/widgets/count_badge.dart';
import '../../../archive/presentation/widgets/archive_folder.dart';
import '../../../chat/data/chat_unread.dart';
import '../../../notifications/data/notifications_repository.dart';
import '../../../tasks/presentation/cubit/reminders_cubit.dart';

const _ink = Color(0xFF1E1E1E);

/// "حسابي": the same arc header as the other tabs, then a student card (name,
/// number) below it, colourful shortcut tiles, the
/// two switches, small links about the app and signing out at the bottom.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, session) {
        final user = session.user;
        return Scaffold(
          body: Column(
            children: [
              const ArcHeader(title: 'حسابي'),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 110.h),
                  children: [
                    if (user == null)
                      const _GuestCard()
                    else
                      _StudentCard(user: user),
                    if (user != null) ...[
                      SizedBox(height: 20.h),
                      _Shortcuts(user: user),
                    ],
                    SizedBox(height: 20.h),
                    _Switches(signedIn: user != null),
                    SizedBox(height: 20.h),
                    const _AboutLinks(),
                    if (user != null) ...[
                      SizedBox(height: 2.h),
                      Center(
                        child: TextButton.icon(
                          onPressed: () async {
                            final ok = await AppFeedback.confirm(
                              context,
                              title: 'تسجيل الخروج',
                              message:
                                  'سيتم حذف المحاضرات المحمّلة والبيانات المحفوظة على هذا الجهاز لهذا الحساب.',
                              confirmLabel: 'خروج',
                              destructive: true,
                            );
                            if (ok) await sl<SessionCubit>().signOut();
                          },
                          icon: Icon(Iconsax.logout,
                              size: 18.r, color: AppColors.danger),
                          label: Text('تسجيل الخروج',
                              style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.danger)),
                        ),
                      ),
                      const Center(child: _DeleteAccountButton()),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DeleteAccountButton extends StatefulWidget {
  const _DeleteAccountButton();

  @override
  State<_DeleteAccountButton> createState() => _DeleteAccountButtonState();
}

class _DeleteAccountButtonState extends State<_DeleteAccountButton> {
  bool _busy = false;

  Future<void> _delete() async {
    final session = context.read<SessionCubit>();
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'حذف الحساب نهائياً',
      message:
          'سيتم حذف حسابك وبياناتك واشتراكاتك نهائياً، ومسح المحاضرات المحمّلة والملاحظات من هذا الجهاز. لا يمكن التراجع عن الحذف.',
      confirmLabel: 'حذف الحساب',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await session.deleteAccount();
    } on ApiException catch (e) {
      AppFeedback.error(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: _busy ? null : _delete,
        icon: _busy
            ? SizedBox(
                width: 18.r,
                height: 18.r,
                child: const CircularProgressIndicator(strokeWidth: 2))
            : Icon(Iconsax.trash, size: 18.r, color: AppColors.danger),
        label: Text('حذف الحساب',
            style: TextStyle(fontSize: 14.sp, color: AppColors.danger)),
      );
}

/// The student's card: teal, an initial in a mint circle, name and number.
/// A faded crown sits in the corner.
class _StudentCard extends StatelessWidget {
  const _StudentCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final name = user.name.trim();
    final initial = name.isEmpty ? '؟' : name.characters.first;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6))
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -18.w,
            bottom: -26.h,
            child: Transform.rotate(
              angle: -0.2,
              child: Icon(Iconsax.crown_1,
                  size: 120.r, color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(14.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 54.r,
                      height: 54.r,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                          color: Color(0xFFE1F5EE), shape: BoxShape.circle),
                      child: Text(initial,
                          style: TextStyle(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark)),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w800,
                                color: Colors.white),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            user.phone,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.75)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
          color: AppColors.primary, borderRadius: BorderRadius.circular(22.r)),
      child: Row(
        children: [
          Icon(Iconsax.user_octagon,
              size: 40.r, color: Colors.white.withValues(alpha: 0.9)),
          SizedBox(width: 12.w),
          Expanded(
            child: Text('أنت تتصفح كزائر',
                style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
          FilledButton(
            onPressed: () => context.read<SessionCubit>().leaveGuest(),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r)),
            ),
            child: const Text('تسجيل الدخول'),
          ),
        ],
      ),
    );
  }
}

/// Colourful 2-column tiles: the volunteer's two places first (if any), then
/// the chat and the notifications, each with its unread count.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final chat = sl<ChatUnread>();
    final notifications = sl<NotificationsRepository>();
    final tiles = <Widget>[
      if (user.isVolunteer) ...[
        _Tile(
          icon: Iconsax.archive_book,
          label: 'مواد الأرشيف',
          color: ArchiveFolderPalette.of(0),
          onTap: () => context.push(Routes.archive),
        ),
        _Tile(
          icon: Iconsax.note_2,
          label: 'ملاحظاتي',
          color: ArchiveFolderPalette.of(3),
          onTap: () => context.push(Routes.myNotes),
        ),
      ],
      _Tile(
        icon: Iconsax.message_text,
        label: 'تواصل مع الإدارة',
        color: ArchiveFolderPalette.of(1),
        count: chat.count,
        onTap: () async {
          await context.push(Routes.chat);
          chat.check(user.id);
        },
      ),
      _Tile(
        icon: Iconsax.notification,
        label: 'الإشعارات',
        color: ArchiveFolderPalette.of(4),
        count: notifications.unread,
        onTap: () async {
          await context.push(Routes.notifications);
          notifications.checkUnread();
        },
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      // Without this the grid adds the status bar height above itself.
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12.h,
      crossAxisSpacing: 12.w,
      childAspectRatio: 1.9,
      children: tiles,
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap,
      this.count});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final ValueListenable<int>? count;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18.r);
    final tile = Material(
      color: color,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(12.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 32.r,
                height: 32.r,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10.r)),
                child: Icon(icon, size: 18.r, color: _ink),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(label,
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w800,
                        color: _ink)),
              ),
            ],
          ),
        ),
      ),
    );

    final counter = count;
    if (counter == null) return tile;
    return BadgedIcon(
        count: counter, offset: -4, child: SizedBox.expand(child: tile));
  }
}

/// Night mode and task reminders on one white card.
class _Switches extends StatelessWidget {
  const _Switches({required this.signedIn});

  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18.r),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, mode) => _SwitchRow(
              icon: Iconsax.moon,
              color: ArchiveFolderPalette.of(0),
              title: 'الوضع الليلي',
              value: mode == ThemeMode.dark,
              onChanged: (on) => context
                  .read<ThemeCubit>()
                  .setMode(on ? ThemeMode.dark : ThemeMode.light),
            ),
          ),
          if (signedIn) ...[
            Divider(
                height: 1,
                indent: 60.w,
                endIndent: 16.w,
                color: AppColors.border),
            BlocProvider(
              create: (_) => RemindersCubit(sl(), sl(), sl()),
              child: BlocBuilder<RemindersCubit, bool>(
                builder: (context, enabled) => _SwitchRow(
                  icon: Iconsax.alarm,
                  color: ArchiveFolderPalette.of(2),
                  title: 'تذكيرات المهام',
                  value: enabled,
                  onChanged: (on) async {
                    final warning =
                        await context.read<RemindersCubit>().setEnabled(on);
                    if (warning != null) AppFeedback.error(warning);
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow(
      {required this.icon,
      required this.color,
      required this.title,
      required this.value,
      required this.onChanged});

  final IconData icon;
  final Color color;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(14.w, 6.h, 8.w, 6.h),
      child: Row(
        children: [
          Container(
            width: 34.r,
            height: 34.r,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(10.r)),
            child: Icon(icon, size: 18.r, color: _ink.withValues(alpha: 0.8)),
          ),
          SizedBox(width: 12.w),
          Expanded(
              child: Text(title,
                  style:
                      TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700))),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// Privacy, terms and about as small links in one row.
class _AboutLinks extends StatelessWidget {
  const _AboutLinks();

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
        fontSize: 12.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary);
    Widget link(String label, String route) => TextButton(
          onPressed: () => context.push(route),
          style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              minimumSize: Size.zero),
          child: Text(label, style: style),
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        link('سياسة الخصوصية', Routes.privacy),
        Text('·', style: style),
        link('الشروط', Routes.terms),
        Text('·', style: style),
        link('حول التطبيق', Routes.about),
      ],
    );
  }
}
