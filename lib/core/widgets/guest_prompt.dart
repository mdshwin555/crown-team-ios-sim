import 'package:material_ui/material_ui.dart';
import 'package:iconsax/iconsax.dart';

import '../di/injection.dart';
import '../session/session_cubit.dart';
import 'state_views.dart';

/// Shown instead of account-only content while browsing as a guest.
class GuestPrompt extends StatelessWidget {
  const GuestPrompt({super.key, this.message = 'سجّل الدخول لتصل إلى موادك ومحاضراتك', this.scrollable = true});

  final String message;

  /// See [MessageView.scrollable].
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return MessageView(
      icon: Iconsax.user_octagon,
      title: message,
      actionLabel: 'تسجيل الدخول',
      onAction: sl<SessionCubit>().leaveGuest,
      scrollable: scrollable,
    );
  }
}
