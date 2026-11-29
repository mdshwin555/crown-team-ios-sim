import 'package:equatable/equatable.dart';

import 'app_user.dart';

enum SessionStatus { unknown, onboarding, unauthenticated, guest, authenticated }

class SessionState extends Equatable {
  const SessionState._(this.status, {this.user, this.notice});

  const SessionState.unknown() : this._(SessionStatus.unknown);

  const SessionState.onboarding() : this._(SessionStatus.onboarding);

  /// [notice] explains a forced sign-out (session expired, account blocked).
  const SessionState.unauthenticated({String? notice}) : this._(SessionStatus.unauthenticated, notice: notice);

  const SessionState.guest() : this._(SessionStatus.guest);

  const SessionState.authenticated(AppUser user) : this._(SessionStatus.authenticated, user: user);

  final SessionStatus status;
  final AppUser? user;
  final String? notice;

  bool get isAuthenticated => status == SessionStatus.authenticated;
  bool get isGuest => status == SessionStatus.guest;
  bool get canBrowse => isAuthenticated || isGuest;

  @override
  List<Object?> get props => [status, user, notice];
}
