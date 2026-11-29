import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_x.dart';
import '../../../../core/config/platform_features.dart';

class Lecture extends Equatable {
  const Lecture({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.pageCount,
    required this.canAccess,
    this.isArchive = false,
    this.updatedAt,
    this.isFree = false,
  });

  final int id;
  final int subjectId;
  final String title;
  final int pageCount;

  /// The server decided the student may open it (subscribed, free, or a
  /// volunteer for an archive lecture).
  final bool canAccess;

  /// Explicit publishing status, independent of an account's paid access.
  final bool isFree;

  /// An archive copy ("نسخة أرشيف") shown to volunteers only.
  final bool isArchive;

  /// Server version; a new value means the PDF was replaced.
  final String? updatedAt;

  String get version => updatedAt ?? 'v0';

  factory Lecture.fromJson(Map<String, dynamic> json, {int? subjectId}) => Lecture(
    id: json.integer('id'),
    subjectId: json.integerOrNull('subject_id') ?? subjectId ?? 0,
    title: json.string('title'),
    pageCount: json.integer('page_num', fallbackKey: 'page_number'),
    canAccess:
        json.boolean('can_access') && (!PlatformFeatures.freeContentOnly || json.string('publish_status') == 'free'),
    isFree: json.string('publish_status') == 'free',
    isArchive: json.boolean('is_archive') || json.string('publish_status') == 'volunteers',
    updatedAt: json.stringOrNull('updated_at'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'subject_id': subjectId,
    'title': title,
    'page_num': pageCount,
    'can_access': canAccess,
    'publish_status': isFree ? 'free' : (isArchive ? 'volunteers' : 'paid'),
    'is_archive': isArchive,
    'updated_at': updatedAt,
  };

  @override
  List<Object?> get props => [id, subjectId, title, pageCount, canAccess, isArchive, updatedAt, isFree];
}
