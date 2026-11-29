import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/session/app_user.dart';
import 'package:med_team2/features/archive/data/volunteer_note.dart';
import 'package:med_team2/features/exams/data/exam_models.dart';
import 'package:med_team2/features/subjects/data/models/subject_details.dart';
import 'package:med_team2/features/subjects/data/subjects_repository.dart';
import 'package:med_team2/features/tasks/data/task.dart';

/// Payloads copied from real responses of the local backend.
void main() {
  test('profile carries volunteer subjects', () {
    final user = AppUser.fromJson({
      'id': 304,
      'name': 'متطوع تجريبي',
      'phone': '+963900000001',
      'is_volunteer': true,
      'volunteer_subjects': [
        {'id': 2, 'title': 'مداواة الأسنان الترميمية 1'},
      ],
    });
    expect(user.isVolunteer, isTrue);
    expect(user.volunteerSubjects.single.id, 2);
    expect(AppUser.fromJson(user.toJson()), user, reason: 'round-trips through the local cache');
  });

  test('subject details parse lectures, exams and the archive flag', () {
    final details = SubjectDetails.fromJson({
      'subject': {'id': 2, 'title': 'مادة', 'image': 'images/subjects/a.png', 'is_subscribed': false},
      'is_subscribed': false,
      'statistics': {'total_pages': 36},
      'sections': {
        'about': {'description': 'وصف', 'professors': []},
        'lectures': [
          {'id': 72, 'subject_id': 2, 'title': 'م1', 'page_num': 36, 'publish_status': 'free', 'is_archive': false, 'is_locked': false, 'can_access': true, 'file_url': null, 'updated_at': '2026-10-06T00:00:00+00:00'},
        ],
        'exams': [
          {'id': 1, 'title': 'اختبار', 'questions_count': 10, 'can_access': false},
        ],
      },
    });
    expect(details.lectures.single.canAccess, isTrue);
    expect(details.lectures.single.isArchive, isFalse);
    expect(details.lectures.single.version, '2026-10-06T00:00:00+00:00');
    expect(details.exams.single.canAccess, isFalse);
    expect(SubjectDetails.fromJson(details.toJson()), details);
  });

  test('archive lectures are recognised from publish_status too', () {
    final archive = ArchiveSubject.fromJson({
      'id': 2,
      'title': 'مادة',
      'lectures': [
        {'id': 110, 'title': 'نسخة أرشيف', 'page_num': 36, 'publish_status': 'volunteers', 'can_access': true},
      ],
    });
    expect(archive.lectures.single.isArchive, isTrue);
    expect(archive.lectures.single.subjectId, 2);
  });

  test('volunteer note status and reply', () {
    final note = VolunteerNote.fromJson({
      'id': 1,
      'lecture_id': 110,
      'lecture_title': 'نسخة أرشيف',
      'subject_title': 'مادة',
      'page_number': 3,
      'type': 'correction',
      'type_label': 'تصحيح خطأ',
      'body': 'نص',
      'status': 'done',
      'admin_reply': 'تم',
      'created_at': '2026-10-06T01:17:00+00:00',
    });
    expect(note.status, NoteStatus.done);
    expect(note.adminReply, 'تم');
  });

  test('a question knows when it was answered correctly', () {
    final q = Question.fromJson({
      'id': 5,
      'content': 'س',
      'choices': [
        {'id': 1, 'content': 'أ', 'is_correct': false},
        {'id': 2, 'content': 'ب', 'is_correct': true},
      ],
      'user_answer': {'selected_choice_id': 2},
      'is_favorite': true,
    });
    expect(q.isAnsweredCorrectly, isTrue);
    expect(q.isFavorite, isTrue);
    expect(q.copyWith(clearAnswer: true).isAnswered, isFalse);
  });

  test('task reminder minutes come from the gap before the task', () {
    final task = StudyTask.fromJson({
      'id': 1,
      'title': 'مهمة',
      'description': 'شرح',
      'scheduled_at': '2026-10-07T10:00:00Z',
      'remind_at': '2026-10-07T09:30:00Z',
      'is_completed': false,
    });
    expect(task.reminderMinutes, 30);
  });
}
