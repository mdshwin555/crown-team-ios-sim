import 'package:equatable/equatable.dart';

import '../../../core/utils/json_x.dart';

/// Kinds of change a volunteer reports (must match App\Enums\LectureNoteType).
enum NoteType {
  correction('correction', 'تصحيح خطأ'),
  addition('addition', 'إضافة'),
  deletion('deletion', 'حذف'),
  rewording('rewording', 'إعادة صياغة'),
  other('other', 'أخرى');

  const NoteType(this.value, this.label);

  final String value;
  final String label;

  static NoteType parse(String value) => NoteType.values.firstWhere((t) => t.value == value, orElse: () => NoteType.other);
}

enum NoteStatus {
  newNote('new', 'جديدة'),
  done('done', 'تم'),
  rejected('rejected', 'مرفوضة');

  const NoteStatus(this.value, this.label);

  final String value;
  final String label;

  static NoteStatus parse(String value) =>
      NoteStatus.values.firstWhere((s) => s.value == value, orElse: () => NoteStatus.newNote);
}

class VolunteerNote extends Equatable {
  const VolunteerNote({
    required this.id,
    required this.lectureId,
    required this.lectureTitle,
    required this.subjectTitle,
    required this.pageNumber,
    required this.type,
    required this.typeLabel,
    required this.body,
    required this.status,
    this.adminReply,
    this.createdAt,
  });

  final int id;
  final int lectureId;
  final String lectureTitle;
  final String subjectTitle;
  final int pageNumber;
  final NoteType type;
  final String typeLabel;
  final String body;
  final NoteStatus status;
  final String? adminReply;
  final DateTime? createdAt;

  factory VolunteerNote.fromJson(Map<String, dynamic> json) => VolunteerNote(
        id: json.integer('id'),
        lectureId: json.integer('lecture_id'),
        lectureTitle: json.string('lecture_title'),
        subjectTitle: json.string('subject_title'),
        pageNumber: json.integer('page_number'),
        type: NoteType.parse(json.string('type')),
        typeLabel: json.string('type_label'),
        body: json.string('body'),
        status: NoteStatus.parse(json.string('status')),
        adminReply: json.stringOrNull('admin_reply'),
        createdAt: json.date('created_at'),
      );

  @override
  List<Object?> get props => [id, lectureId, lectureTitle, subjectTitle, pageNumber, type, typeLabel, body, status, adminReply, createdAt];
}
