import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/config/platform_features.dart';
import 'package:med_team2/features/subjects/data/models/subject_details.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iOS has the same course access and catalog entries as Android', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final details = SubjectDetails.fromJson(<String, dynamic>{
      'subject': {'id': 7, 'title': 'Dentistry', 'is_subscribed': true},
      'is_subscribed': true,
      'statistics': {'total_pages': 42},
      'sections': {
        'about': <String, dynamic>{},
        'lectures': [
          {'id': 1, 'title': 'Free', 'can_access': true, 'publish_status': 'free'},
          {'id': 2, 'title': 'Paid', 'can_access': true, 'publish_status': 'locked'},
        ],
        'exams': [
          {'id': 1, 'title': 'Paid practice', 'can_access': true},
        ],
      },
    });
    expect(PlatformFeatures.courseActivation, isTrue);
    expect(details.isSubscribed, isTrue);
    expect(details.lectures, hasLength(2));
    expect(details.lectures.every((l) => l.canAccess), isTrue);
    expect(details.exams.single.canAccess, isTrue);
    expect(details.totalPages, 42);
  });
}
