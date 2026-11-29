import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/di/injection.dart';
import '../../../core/lifecycle/connection_status.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/state_views.dart';
import '../data/notifications_repository.dart';

/// Notifications from the administration, newest first. Opening the list
/// marks them read (the unread ones keep their highlight until you leave).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _repository = sl<NotificationsRepository>();
  List<AppNotification>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _items = _repository.cached();
    ConnectionStatus.offline.addListener(_onConnection);
    _load();
  }

  @override
  void dispose() {
    ConnectionStatus.offline.removeListener(_onConnection);
    super.dispose();
  }

  void _onConnection() {
    if (!ConnectionStatus.offline.value) _load();
  }

  /// Offline with a saved copy: keep showing it, no error; retried when the
  /// network comes back.
  Future<void> _load() async {
    try {
      final items = await _repository.fetch();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
      if (items.any((n) => !n.isRead)) _repository.markAllRead();
    } on ApiException catch (e) {
      // No connection is not an error: the skeleton stays until it returns.
      if (mounted && _items == null && !e.isNetwork) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات')),
      body: items == null
          ? (_error != null ? MessageView.error(message: _error!, onRetry: _load) : const _NotificationsSkeleton())
          : RefreshIndicator(
              onRefresh: _load,
              child: items.isEmpty
                  ? const MessageView(
                      icon: Iconsax.notification,
                      title: 'لا توجد إشعارات',
                      subtitle: 'تظهر هنا الإشعارات التي ترسلها الإدارة.',
                    )
                  : ListView.builder(
                      padding: EdgeInsets.all(16.r),
                      itemCount: items.length,
                      itemBuilder: (_, i) => _NotificationTile(notification: items[i]),
                    ),
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  String _when(DateTime at) =>
      DateUtils.isSameDay(at, DateTime.now()) ? Formatters.time(at) : '${Formatters.date(at)} • ${Formatters.time(at)}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unread = !notification.isRead;
    final sentAt = notification.sentAt;

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: unread ? AppColors.primary.withValues(alpha: 0.07) : scheme.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: unread ? AppColors.primary.withValues(alpha: 0.25) : scheme.onSurface.withValues(alpha: 0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38.r,
            height: 38.r,
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(Iconsax.notification, size: 19.r, color: AppColors.primary),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(notification.title,
                          style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w800, color: scheme.onSurface)),
                    ),
                    if (unread)
                      Container(
                        width: 8.r,
                        height: 8.r,
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      ),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(notification.body, style: TextStyle(fontSize: 13.sp, height: 1.55, color: scheme.onSurface.withValues(alpha: 0.85))),
                if (sentAt != null) ...[
                  SizedBox(height: 6.h),
                  Text(_when(sentAt), style: TextStyle(fontSize: 11.sp, color: AppColors.muted)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shimmering tiles while the list loads.
class _NotificationsSkeleton extends StatelessWidget {
  const _NotificationsSkeleton();

  static final _placeholders = [
    for (var i = 0; i < 6; i++)
      AppNotification(
        id: i,
        title: 'عنوان الإشعار هنا',
        body: i.isEven ? 'نص الإشعار يظهر هنا بسطرين تقريباً حتى يأخذ شكله الحقيقي' : 'نص أقصر للإشعار',
        isRead: true,
        sentAt: DateTime(2026),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.all(16.r),
        children: [for (final n in _placeholders) _NotificationTile(notification: n)],
      ),
    );
  }
}
