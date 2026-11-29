/// Every backend path the app calls, in one place. Paths are relative to
/// `AppConfig.apiBaseUrl`; repositories never write a path by hand.
abstract final class ApiEndpoints {
  // Auth and account
  static const login = '/login';
  static const register = '/register';
  static const verifyOtp = '/verify-otp';
  static const logout = '/logout';
  static const profile = '/profile';
  static const deleteAccount = '/profile/delete';
  static const pushToken = '/push-token';
  static const pushTokenRemove = '/push-token/remove';
  static const notifications = '/notifications';
  static const notificationsUnread = '/notifications/unread-count';
  static const notificationsRead = '/notifications/read';

  // Subjects and lectures
  static const subjects = '/subjects';
  static String subject(int subjectId) => '/subjects/$subjectId';
  static String subscribe(int subjectId) => '/subjects/$subjectId/subscribe';
  static const archive = '/archive';
  static const paymentStatus = '/payment/status';

  /// The lecture PDF. The server re-checks access on every download.
  static String lectureFile(int lectureId) => '/lectures/$lectureId/file';

  // Volunteer notes
  static const myLectureNotes = '/lecture-notes';
  static String lectureNotes(int lectureId) => '/lectures/$lectureId/notes';

  // Exams and favourite questions
  static String exam(int examId) => '/exams/$examId';
  static String answerQuestion(int questionId) => '/exams/questions/$questionId/answer';
  static const favoriteQuestions = '/favorites/questions';
  static String toggleFavorite(int questionId) => '/favorites/questions/$questionId/toggle';

  // Review sheets
  static const reviews = '/page-reviews';
  static const storeReview = '/page-reviews/store';
  static String updateReview(int id) => '/page-reviews/$id/update';
  static String deleteReview(int id) => '/page-reviews/$id/delete';

  // Daily tasks
  static const tasks = '/tasks';
  static String updateTask(int id) => '/tasks/$id/update';
  static String toggleTask(int id) => '/tasks/$id/toggle';
  static String deleteTask(int id) => '/tasks/$id/delete';

  // Chat with the admins
  static const messages = '/message';
  static const sendMessage = '/message/send';

  /// Calls made without a session. A 401 from these is a wrong code or
  /// number, not an expired session, so it must not sign the user out.
  static const public = {login, register, verifyOtp, paymentStatus};
}
