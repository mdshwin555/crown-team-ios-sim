import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/network/api_endpoints.dart';

/// The paths the repositories used to write by hand, byte for byte. Moving
/// them into ApiEndpoints must not change a single one.
void main() {
  test('every endpoint resolves to the path the backend routes expect', () {
    final expected = {
      ApiEndpoints.login: '/login',
      ApiEndpoints.register: '/register',
      ApiEndpoints.verifyOtp: '/verify-otp',
      ApiEndpoints.logout: '/logout',
      ApiEndpoints.profile: '/profile',
      ApiEndpoints.deleteAccount: '/profile/delete',
      ApiEndpoints.subjects: '/subjects',
      ApiEndpoints.subject(7): '/subjects/7',
      ApiEndpoints.subscribe(7): '/subjects/7/subscribe',
      ApiEndpoints.archive: '/archive',
      ApiEndpoints.paymentStatus: '/payment/status',
      ApiEndpoints.lectureFile(110): '/lectures/110/file',
      ApiEndpoints.myLectureNotes: '/lecture-notes',
      ApiEndpoints.lectureNotes(110): '/lectures/110/notes',
      ApiEndpoints.exam(32): '/exams/32',
      ApiEndpoints.answerQuestion(5): '/exams/questions/5/answer',
      ApiEndpoints.favoriteQuestions: '/favorites/questions',
      ApiEndpoints.toggleFavorite(5): '/favorites/questions/5/toggle',
      ApiEndpoints.reviews: '/page-reviews',
      ApiEndpoints.storeReview: '/page-reviews/store',
      ApiEndpoints.updateReview(3): '/page-reviews/3/update',
      ApiEndpoints.deleteReview(3): '/page-reviews/3/delete',
      ApiEndpoints.tasks: '/tasks',
      ApiEndpoints.updateTask(4): '/tasks/4/update',
      ApiEndpoints.toggleTask(4): '/tasks/4/toggle',
      ApiEndpoints.deleteTask(4): '/tasks/4/delete',
      ApiEndpoints.messages: '/message',
      ApiEndpoints.sendMessage: '/message/send',
    };
    expected.forEach((actual, path) => expect(actual, path));
  });

  test('only the sign-in calls and the payment flag are public', () {
    expect(ApiEndpoints.public, {'/login', '/register', '/verify-otp', '/payment/status'});
  });
}
