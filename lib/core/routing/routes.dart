abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const otp = '/otp';
  static const signedIn = '/signed-in';

  // Tabs
  static const settings = '/settings';
  static const myLectures = '/my-lectures';
  static const favorites = '/favorites';
  static const tasks = '/tasks';
  static const home = '/home';

  static const subject = '/subject';
  static const lecture = '/lecture';
  static const archive = '/archive';
  static const archiveSubject = '/archive/subject';
  static const myNotes = '/archive/notes';
  static const exam = '/exam';
  static const favoriteQuestion = '/favorite-question';
  static const taskForm = '/task-form';
  static const chat = '/chat';
  static const notifications = '/notifications';
  static const review = '/review';
  static const scan = '/scan';
  static const privacy = '/legal/privacy';
  static const terms = '/legal/terms';
  static const about = '/about';

  static const authFlow = {welcome, login, register, otp};
  static const public = {...authFlow, privacy, terms};
}
