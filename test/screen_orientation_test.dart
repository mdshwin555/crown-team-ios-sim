import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/device/screen_orientation.dart';
import 'package:med_team2/features/lecture_viewer/data/lecture_file_repository.dart';
import 'package:med_team2/features/lecture_viewer/data/lecture_ink.dart';
import 'package:med_team2/features/lecture_viewer/presentation/cubit/lecture_viewer_cubit.dart';
import 'package:med_team2/features/subjects/data/models/lecture.dart';
import 'package:mocktail/mocktail.dart';

class _Files extends Mock implements LectureFileRepository {}

class _Ink extends Mock implements LectureInkStore {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<List<String>> requested;
  final lecture = Lecture.fromJson(const {
    'id': 72,
    'title': 'مقدمة',
    'page_num': 36,
  }, subjectId: 2);

  setUpAll(() => registerFallbackValue(lecture));

  setUp(() {
    requested = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            requested.add((call.arguments as List).cast<String>());
          }
          return null;
        });
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );

  test('the app is portrait only', () async {
    await ScreenOrientation.portraitOnly();
    expect(requested.single, ['DeviceOrientation.portraitUp']);
  });

  test('the lecture viewer allows landscape while open and restores portrait on close', () async {
    final files = _Files();
    final ink = _Ink();
    when(() => ink.load(1, lecture.id)).thenAnswer((_) async => []);
    when(() => ink.save(1, lecture.id, any())).thenAnswer((_) async {});
    when(
      () => files.open(
        userId: any(named: 'userId'),
        lecture: any(named: 'lecture'),
        onProgress: any(named: 'onProgress'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer(
      (_) async => LectureFile(bytes: Uint8List.fromList('%PDF-1.4'.codeUnits)),
    );

    final cubit = LectureViewerCubit(
      repository: files,
      ink: ink,
      userId: 1,
      lecture: lecture,
    );
    await Future<void>.delayed(Duration.zero);
    expect(
      requested.last,
      containsAll([
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]),
    );

    await cubit.close();
    expect(requested.last, ['DeviceOrientation.portraitUp']);
  });
}
