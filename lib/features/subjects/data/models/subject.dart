import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_x.dart';
import '../../../../core/config/platform_features.dart';

class Professor extends Equatable {
  const Professor({required this.id, required this.name, this.image, this.description});

  final int id;
  final String name;
  final String? image;
  final String? description;

  factory Professor.fromJson(Map<String, dynamic> json) => Professor(
    id: json.integer('id'),
    name: json.string('name'),
    image: json.stringOrNull('image') ?? json.stringOrNull('image_path'),
    description: json.stringOrNull('description') ?? json.stringOrNull('desc'),
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'image': image, 'description': description};

  @override
  List<Object?> get props => [id, name, image, description];
}

class Subject extends Equatable {
  const Subject({
    required this.id,
    required this.title,
    this.description,
    this.image,
    this.lecturesCount = 0,
    this.examsCount = 0,
    this.isSubscribed = false,
    this.professors = const [],
  });

  final int id;
  final String title;
  final String? description;
  final String? image;
  final int lecturesCount;
  final int examsCount;
  final bool isSubscribed;
  final List<Professor> professors;

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
    id: json.integer('id'),
    title: json.string('title'),
    description: json.stringOrNull('description') ?? json.stringOrNull('desc'),
    image: json.stringOrNull('image') ?? json.stringOrNull('image_path'),
    lecturesCount: json.integer('lectures_count'),
    examsCount: json.integer('exams_count'),
    isSubscribed: !PlatformFeatures.freeContentOnly && json.boolean('is_subscribed'),
    professors: json.list('professors').map(Professor.fromJson).toList(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'image': image,
    'lectures_count': lecturesCount,
    'exams_count': examsCount,
    'is_subscribed': isSubscribed,
    'professors': professors.map((p) => p.toJson()).toList(),
  };

  Subject copyWith({bool? isSubscribed}) => Subject(
    id: id,
    title: title,
    description: description,
    image: image,
    lecturesCount: lecturesCount,
    examsCount: examsCount,
    isSubscribed: isSubscribed ?? this.isSubscribed,
    professors: professors,
  );

  @override
  List<Object?> get props => [id, title, description, image, lecturesCount, examsCount, isSubscribed, professors];
}
