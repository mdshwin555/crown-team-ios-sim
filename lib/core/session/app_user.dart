import 'package:equatable/equatable.dart';

import '../utils/json_x.dart';

class VolunteerSubject extends Equatable {
  const VolunteerSubject({required this.id, required this.title});

  final int id;
  final String title;

  factory VolunteerSubject.fromJson(Map<String, dynamic> json) =>
      VolunteerSubject(id: json.integer('id'), title: json.string('title'));

  Map<String, dynamic> toJson() => {'id': id, 'title': title};

  @override
  List<Object?> get props => [id, title];
}

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    this.university,
    this.dob,
    this.volunteerSubjects = const [],
  });

  final int id;
  final String name;
  final String phone;
  final String? university;
  final String? dob;

  /// Subjects this student volunteers in. Empty for a regular student.
  final List<VolunteerSubject> volunteerSubjects;

  bool get isVolunteer => volunteerSubjects.isNotEmpty;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json.integer('id', fallbackKey: 'user_id'),
        name: json.string('name'),
        phone: json.string('phone'),
        university: json.stringOrNull('university'),
        dob: json.stringOrNull('dob'),
        volunteerSubjects: json
            .list('volunteer_subjects')
            .map((e) => VolunteerSubject.fromJson(e))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'university': university,
        'dob': dob,
        'volunteer_subjects': volunteerSubjects.map((s) => s.toJson()).toList(),
      };

  @override
  List<Object?> get props => [id, name, phone, university, dob, volunteerSubjects];
}
