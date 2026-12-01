abstract final class AppRoutes {
  static const splash = '/';

  /// Girişten sonra hızlı yönlendirme (splash görünümü, bekleme yok).
  static const gate = '/gate';
  static const login = '/login';
  static const register = '/register';
  static const onboarding = '/onboarding';

  static const home = '/home';
  static const workouts = '/workouts';
  static const nutrition = '/nutrition';
  static const progress = '/progress';
  static const profile = '/profile';
  static const aiCoach = '/ai-coach';

  // Profil alt sayfaları (Profil sekmesi içinde)
  static const personalInfo = '$profile/personal';
  static const goals = '$profile/goals';
  static const notificationSettings = '$profile/notifications';
  static const appSettings = '$profile/settings';
  static const help = '$profile/help';

  // Antrenman
  static const exercisePicker = '/exercise-picker';
  static const programEditorPath = '/program-editor';

  /// Antrenman sekmesi içinde (alt menü görünür).
  static String programDetail(String id) => '$workouts/program/$id';

  /// Yeni program (id yok) ya da mevcut programı düzenleme.
  static String programEditor({String? id}) =>
      id == null ? programEditorPath : '$programEditorPath?id=$id';

  /// Tam ekran antrenman oturumu.
  static String session(String workoutLogId) => '/session/$workoutLogId';

  static String workoutSummary(String workoutLogId) =>
      '/workout-summary/$workoutLogId';

  /// Oturum gerektirmeyen rotalar.
  static const public = {splash, login, register};

  /// Oturum açıkken gösterilmemesi gereken rotalar.
  static const authOnly = {login, register};
}
