import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await resetAllProgress();
  runApp(const MindMoveApp());
}

// ========== МОДЕЛИ ДАННЫХ ==========

class UserProfile {
  final int pushUpsMax;
  final int pullUpsMax;
  final int squatsMax;
  final bool hasPullUpBar;
  final int level;
  final int totalScore;

  UserProfile({
    required this.pushUpsMax,
    required this.pullUpsMax,
    required this.squatsMax,
    required this.hasPullUpBar,
    required this.level,
    required this.totalScore,
  });

  // ========== МЕНЕДЖЕР ИМЕНИ ПОЛЬЗОВАТЕЛЯ ==========

  Map<String, dynamic> toJson() => {
        'pushUpsMax': pushUpsMax,
        'pullUpsMax': pullUpsMax,
        'squatsMax': squatsMax,
        'hasPullUpBar': hasPullUpBar,
        'level': level,
        'totalScore': totalScore,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        pushUpsMax: json['pushUpsMax'] ?? 0,
        pullUpsMax: json['pullUpsMax'] ?? 0,
        squatsMax: json['squatsMax'] ?? 0,
        hasPullUpBar: json['hasPullUpBar'] ?? false,
        level: json['level'] ?? 1,
        totalScore: json['totalScore'] ?? 0,
      );
}

class UserNameManager {
  static const String _userNameKey = 'user_name';

  static Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
  }

  static Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey) ?? 'Aidos'; // По умолчанию Aidos
  }
}

// ========== МЕНЕДЖЕР ПОЛЬЗОВАТЕЛЯ ==========

class UserManager {
  static const String _pushUpsKey = 'pushUps_max';
  static const String _pullUpsKey = 'pullUps_max';
  static const String _squatsKey = 'squats_max';
  static const String _hasPullUpBarKey = 'has_pullup_bar';
  static const String _userLevelKey = 'user_level';
  static const String _isFirstLaunchKey = 'is_first_launch';

  static const String _errorStreakKey = 'error_streak';
  static const String _sessionPushUpsKey = 'session_pushups';
  static const String _sessionPullUpsKey = 'session_pullups';
  static const String _sessionSquatsKey = 'session_squats';

  // Проверка первого запуска
  static Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isFirstLaunchKey) ?? true;
  }

  // Сохранение данных анкеты
  static Future<void> saveQuestionnaireData({
    required int pushUps,
    required int pullUps,
    required int squats,
    required bool hasBar,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt(_pushUpsKey, pushUps);
    await prefs.setInt(_pullUpsKey, pullUps);
    await prefs.setInt(_squatsKey, squats);
    await prefs.setBool(_hasPullUpBarKey, hasBar);

    // Рассчитываем и сохраняем уровень
    int level = LevelCalculator.calculateLevel(
      pushUps: pushUps,
      pullUps: pullUps,
      squats: squats,
      hasPullUpBar: hasBar,
    );
    await prefs.setInt(_userLevelKey, level);

    // Отмечаем, что первый запуск пройден
    await prefs.setBool(_isFirstLaunchKey, false);
  }

  // Получение максимумов
  static Future<Map<String, int>> getUserMaxes() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'pushUps': prefs.getInt(_pushUpsKey) ?? 0,
      'pullUps': prefs.getInt(_pullUpsKey) ?? 0,
      'squats': prefs.getInt(_squatsKey) ?? 0,
    };
  }

  // Получение уровня
  static Future<int> getUserLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userLevelKey) ?? 1;
  }

  // Получение наличия турника
  static Future<bool> getHasPullUpBar() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasPullUpBarKey) ?? false;
  }

  // Сброс ошибок (новая сессия)
  static Future<void> resetErrorStreak() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_errorStreakKey, 0);
  }

  // Увеличение счетчика ошибок
  static Future<int> incrementErrorStreak() async {
    final prefs = await SharedPreferences.getInstance();
    int current = prefs.getInt(_errorStreakKey) ?? 0;
    current = current + 1;
    await prefs.setInt(_errorStreakKey, current);
    return current;
  }

  // Получение множителя за ошибки
  static Future<double> getErrorMultiplier() async {
    final prefs = await SharedPreferences.getInstance();
    int streak = prefs.getInt(_errorStreakKey) ?? 0;
    return LevelCalculator.getErrorMultiplier(streak);
  }

  // Добавление выполненных повторений в сессию
  static Future<void> addSessionReps(String exercise, int reps) async {
    final prefs = await SharedPreferences.getInstance();
    String key;
    if (exercise == 'Отжимания')
      key = _sessionPushUpsKey;
    else if (exercise == 'Подтягивания')
      key = _sessionPullUpsKey;
    else if (exercise == 'Приседания')
      key = _sessionSquatsKey;
    else
      return;

    int current = prefs.getInt(key) ?? 0;
    await prefs.setInt(key, current + reps);
  }

  // Получение выполненных повторений в сессии
  static Future<int> getSessionReps(String exercise) async {
    final prefs = await SharedPreferences.getInstance();
    String key;
    if (exercise == 'Отжимания')
      key = _sessionPushUpsKey;
    else if (exercise == 'Подтягивания')
      key = _sessionPullUpsKey;
    else if (exercise == 'Приседания')
      key = _sessionSquatsKey;
    else
      return 0;

    return prefs.getInt(key) ?? 0;
  }

  // Сброс сессии
  static Future<void> resetSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionPushUpsKey, 0);
    await prefs.setInt(_sessionPullUpsKey, 0);
    await prefs.setInt(_sessionSquatsKey, 0);
    await prefs.setInt(_errorStreakKey, 0);
  }

  // Проверка лимита на упражнение
  static Future<bool> canAddExercise(String exercise, int repsToAdd) async {
    final maxes = await getUserMaxes();
    int max = 0;
    if (exercise == 'Отжимания')
      max = maxes['pushUps'] ?? 0;
    else if (exercise == 'Подтягивания')
      max = maxes['pullUps'] ?? 0;
    else if (exercise == 'Приседания') max = maxes['squats'] ?? 0;

    int sessionDone = await getSessionReps(exercise);
    int limit = (max * 0.6).round();

    return (sessionDone + repsToAdd) <= limit;
  }
}

// ========== КАЛЬКУЛЯТОР УРОВНЯ И НАГРУЗКИ ==========

class LevelCalculator {
  // Коэффициенты для уровней
  static const List<double> levelCoefficients = [
    0.25, // Уровень 1
    0.30, // Уровень 2
    0.35, // Уровень 3
    0.40, // Уровень 4
    0.45, // Уровень 5а
    0.50, // Уровень 6
  ];

  // Множители за ошибки
  static const List<double> errorMultipliers = [
    1.0, // 1 ошибка
    1.2, // 2 подряд
    1.4, // 3 подряд
    1.5, // 4+ подряд
  ];

  // Получение баллов за отжимания
  static int _getPushUpsScore(int pushUps) {
    if (pushUps >= 50) return 6;
    if (pushUps >= 36) return 5;
    if (pushUps >= 21) return 4;
    if (pushUps >= 11) return 3;
    if (pushUps >= 6) return 2;
    if (pushUps >= 1) return 1;
    return 0;
  }

  // Получение баллов за подтягивания
  static int _getPullUpsScore(int pullUps) {
    if (pullUps >= 20) return 6;
    if (pullUps >= 13) return 5;
    if (pullUps >= 8) return 4;
    if (pullUps >= 4) return 3;
    if (pullUps >= 1) return 2;
    return 0;
  }

  // Получение баллов за приседания
  static int _getSquatsScore(int squats) {
    if (squats >= 80) return 6;
    if (squats >= 61) return 5;
    if (squats >= 36) return 4;
    if (squats >= 21) return 3;
    if (squats >= 11) return 2;
    if (squats >= 1) return 1;
    return 0;
  }

  // Расчёт уровня
  static int calculateLevel({
    required int pushUps,
    required int pullUps,
    required int squats,
    required bool hasPullUpBar,
  }) {
    int pushScore = _getPushUpsScore(pushUps);
    int squatScore = _getSquatsScore(squats);

    if (hasPullUpBar) {
      int pullScore = _getPullUpsScore(pullUps);
      int total = pushScore + squatScore + pullScore;

      if (total >= 17) return 6;
      if (total >= 15) return 5;
      if (total >= 12) return 4;
      if (total >= 9) return 3;
      if (total >= 6) return 2;
      return 1;
    } else {
      int total = pushScore + squatScore;

      if (total >= 12) return 6;
      if (total >= 10) return 5;
      if (total >= 8) return 4;
      if (total >= 6) return 3;
      if (total >= 4) return 2;
      return 1;
    }
  }

  // Получение коэффициента уровня
  static double getLevelCoefficient(int level) {
    if (level < 1 || level > 6) return 0.25;
    return levelCoefficients[level - 1];
  }

  // Получение множителя за ошибки
  static double getErrorMultiplier(int errorStreak) {
    if (errorStreak >= 4) return errorMultipliers[3];
    if (errorStreak == 3) return errorMultipliers[2];
    if (errorStreak == 2) return errorMultipliers[1];
    return errorMultipliers[0];
  }

  // Расчёт базовых повторений
  static Future<int> calculateBaseReps(String exercise) async {
    final maxes = await UserManager.getUserMaxes();
    final level = await UserManager.getUserLevel();

    int max = 0;
    if (exercise == 'Отжимания')
      max = maxes['pushUps'] ?? 0;
    else if (exercise == 'Подтягивания')
      max = maxes['pullUps'] ?? 0;
    else if (exercise == 'Приседания') max = maxes['squats'] ?? 0;

    if (max == 0) return 5; // Если нет данных

    double coefficient = getLevelCoefficient(level);
    int reps = (max * coefficient).round();

    // Ограничения
    if (reps < 5) return 5;
    if (reps > 15) return 15;
    return reps;
  }

  // Расчёт повторений с учётом ошибок
  static Future<int> calculateRepsWithError(String exercise) async {
    int base = await calculateBaseReps(exercise);
    double multiplier = await UserManager.getErrorMultiplier();
    int calculated = (base * multiplier).round();

    // Минимум 5 повторений, максимум 15
    if (calculated < 5) return 5;
    if (calculated > 15) return 15;
    return calculated;
  }

  // Разбивка на подходы
  static List<int> splitIntoSets(int totalReps) {
    // Всегда один подход
    return [totalReps];
  }
}

// ========== МЕНЕДЖЕР ПРОГРЕССА ==========

class ProgressManager {
  static const String _streakKey = 'day_streak';
  static const String _exercisesKey = 'exercises_done';
  static const String _totalExercisesKey = 'total_exercises';

  static Future<int> getDayStreak() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_streakKey) ?? 0;
  }

  static Future<void> setDayStreak(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_streakKey, value);
  }

  static Future<int> getExercisesDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_exercisesKey) ?? 0;
  }

  static Future<void> setExercisesDone(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_exercisesKey, value);
  }

  static Future<int> getTotalExercises() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_totalExercisesKey) ?? 0;
  }

  static Future<void> setTotalExercises(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_totalExercisesKey, value);
  }

  static Future<void> incrementExercisesDone() async {
    final current = await getExercisesDone();
    await setExercisesDone(current + 1);
  }

  static Future<void> incrementTotalExercises() async {
    final current = await getTotalExercises();
    await setTotalExercises(current + 1);
  }
}

// ========== МЕНЕДЖЕР СТРИКОВ ==========

class StreakManager {
  static const String _lastSessionDate = 'last_session_date';
  static const String _streakKey = 'day_streak';
  static const String _exercisesKey = 'exercises_done';
  static const String _todayExercisesKey = 'today_exercises';

  static Future<void> checkAndUpdateStreak() async {
    final prefs = await SharedPreferences.getInstance();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    print('=== ПРОВЕРКА STREAK ===');
    print('Сегодня: $today');

    final lastSessionStr = prefs.getString(_lastSessionDate);
    print('Последняя сессия (строка): $lastSessionStr');

    if (lastSessionStr == null || lastSessionStr.isEmpty) {
      // Первая сессия
      await prefs.setString(_lastSessionDate, today.toIso8601String());
      await prefs.setInt(_streakKey, 1);
      print('ПЕРВАЯ СЕССИЯ: streak = 1');
    } else {
      final lastSession = DateTime.parse(lastSessionStr);
      final lastSessionDay =
          DateTime(lastSession.year, lastSession.month, lastSession.day);

      print('Последняя сессия (день): $lastSessionDay');

      final difference = today.difference(lastSessionDay).inDays;
      print('Разница в днях: $difference');

      if (difference == 1) {
        final currentStreak = prefs.getInt(_streakKey) ?? 1;
        await prefs.setInt(_streakKey, currentStreak + 1);
        await prefs.setString(_lastSessionDate, today.toIso8601String());
        print('СТРЕЙК УВЕЛИЧЕН: $currentStreak → ${currentStreak + 1}');
      } else if (difference > 1) {
        await prefs.setInt(_streakKey, 1);
        await prefs.setString(_lastSessionDate, today.toIso8601String());
        print('ПРОПУСК ДНЕЙ: streak сброшен до 1');
      } else if (difference == 0) {
        print('СЕГОДНЯ УЖЕ БЫЛА СЕССИЯ: streak не меняется');
      }
    }
    print('Текущий streak: ${await getCurrentStreak()}');
    print('======================');
  }

  static Future<void> addExercises(int count) async {
    final prefs = await SharedPreferences.getInstance();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayStr = today.toIso8601String();

    final total = prefs.getInt(_exercisesKey) ?? 0;
    await prefs.setInt(_exercisesKey, total + count);

    final todayExercises = prefs.getString(_todayExercisesKey) ?? '';
    final exercisesToday = _parseTodayExercises(todayExercises);

    exercisesToday[todayStr] = (exercisesToday[todayStr] ?? 0) + count;
    await prefs.setString(
        _todayExercisesKey, _encodeTodayExercises(exercisesToday));
  }

  static Future<int> getCurrentStreak() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_streakKey) ?? 0;
  }

  static Future<int> getTotalExercises() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_exercisesKey) ?? 0;
  }

  static Future<int> getTodayExercises() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayStr = today.toIso8601String();

    final todayExercises = prefs.getString(_todayExercisesKey) ?? '';
    final exercisesToday = _parseTodayExercises(todayExercises);

    return exercisesToday[todayStr] ?? 0;
  }

  static Future<bool> isTodayCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastSessionStr = prefs.getString(_lastSessionDate);

    if (lastSessionStr == null || lastSessionStr.isEmpty) return false;

    final lastSession = DateTime.parse(lastSessionStr);
    final lastSessionDay =
        DateTime(lastSession.year, lastSession.month, lastSession.day);

    return lastSessionDay.isAtSameMomentAs(today);
  }

  static Map<String, int> _parseTodayExercises(String data) {
    if (data.isEmpty) return {};

    final Map<String, int> result = {};
    final pairs = data.split(';');

    for (var pair in pairs) {
      if (pair.isEmpty) continue;
      final parts = pair.split(':');
      if (parts.length == 2) {
        result[parts[0]] = int.tryParse(parts[1]) ?? 0;
      }
    }

    return result;
  }

  static String _encodeTodayExercises(Map<String, int> data) {
    final List<String> pairs = [];
    data.forEach((key, value) {
      pairs.add('$key:$value');
    });
    return pairs.join(';');
  }
}

// ========== СЕССИЯ ИГРЫ ==========

class GameSession {
  int totalPoints = 0;
  int correctAnswers = 0;
  int exercisesCompleted = 0;

  void addCorrectAnswer() {
    correctAnswers++;
    totalPoints += 50;
  }

  void addExerciseCompleted() {
    exercisesCompleted++;
  }

  void reset() {
    totalPoints = 0;
    correctAnswers = 0;
    exercisesCompleted = 0;
  }
}

final GameSession gameSession = GameSession();

Future<void> resetAllProgress() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();
  print('Весь прогресс сброшен!');
  gameSession.reset();
}

// ========== МОДЕЛИ ВОПРОСОВ И УПРАЖНЕНИЙ ==========

class Question {
  final int id;
  final String text;
  final List<String> options;
  final int correctAnswerIndex;
  final String category;

  Question({
    required this.id,
    required this.text,
    required this.options,
    required this.correctAnswerIndex,
    required this.category,
  });
}

class Exercise {
  final String name;
  final String description;
  final int reps;
  final int timeSeconds;
  final String icon;
  final Color color;
  final List<int> sets;

  Exercise({
    required this.name,
    required this.description,
    required this.reps,
    required this.timeSeconds,
    required this.icon,
    required this.color,
    required this.sets,
  });
}

// ========== ЭКРАН ВВОДА ИМЕНИ ==========
class NameInputScreen extends StatefulWidget {
  const NameInputScreen({super.key});

  @override
  State<NameInputScreen> createState() => _NameInputScreenState();
}

class _NameInputScreenState extends State<NameInputScreen> {
  final TextEditingController _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          'Знакомство',
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.purple, Color(0xFF8A2BE2)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 60,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              Text(
                'Как к вам обращаться?',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Введите ваше имя, чтобы персонализировать тренировки',
                style: TextStyle(
                  fontSize: 16,
                  color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 30),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Ваше имя',
                  hintText: 'Например: Айдос',
                  prefixIcon: Icon(Icons.person_outline,
                      color: theme.colorScheme.primary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        BorderSide(color: theme.colorScheme.primary, width: 2),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Пожалуйста, введите имя';
                  }
                  if (value.length < 2) {
                    return 'Имя должно быть не короче 2 символов';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Вы сможете изменить имя позже в настройках',
                style: TextStyle(
                  fontSize: 14,
                  color: theme.textTheme.bodyMedium?.color?.withOpacity(0.5),
                  fontStyle: FontStyle.italic,
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () async {
                  if (_formKey.currentState!.validate()) {
                    String name = _nameController.text.trim();
                    name =
                        name[0].toUpperCase() + name.substring(1).toLowerCase();
                    await UserNameManager.saveUserName(name);

                    if (!mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const QuestionnaireScreen(),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Продолжить',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
// ========== ЭКРАН АНКЕТЫ ==========

class QuestionnaireScreen extends StatefulWidget {
  const QuestionnaireScreen({super.key});

  @override
  State<QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<QuestionnaireScreen> {
  int _selectedPushUps = 10;
  int _selectedPullUps = 5;
  int _selectedSquats = 15;
  bool _hasPullUpBar = true;
  int _currentStep = 0;

  final List<String> pushUpsOptions = [
    '0–5',
    '6–10',
    '11–20',
    '21–35',
    '36–50',
    '50+'
  ];

  final List<int> pushUpsValues = [5, 10, 20, 35, 50, 60];

  final List<String> pullUpsOptions = [
    '0',
    '1–3',
    '4–7',
    '8–12',
    '13–20',
    '20+'
  ];

  final List<int> pullUpsValues = [0, 3, 7, 12, 20, 25];

  final List<String> squatsOptions = [
    '0–10',
    '11–20',
    '21–35',
    '36–60',
    '61–80',
    '80+'
  ];

  final List<int> squatsValues = [10, 20, 35, 60, 80, 100];

  void _nextStep() {
    if (_currentStep < 3) {
      setState(() {
        _currentStep++;
      });
    } else {
      _saveAndContinue();
    }
  }

  void _saveAndContinue() async {
    await UserManager.saveQuestionnaireData(
      pushUps: pushUpsValues[_selectedPushUps],
      pullUps: pullUpsValues[_selectedPullUps],
      squats: squatsValues[_selectedSquats],
      hasBar: _hasPullUpBar,
    );

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          'О себе',
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_currentStep + 1) / 4,
              backgroundColor:
                  theme.textTheme.bodyMedium?.color?.withOpacity(0.1),
              valueColor:
                  AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 30),
            Expanded(
              child: IndexedStack(
                index: _currentStep,
                children: [
                  _buildPushUpsStep(theme),
                  _buildPullUpsStep(theme),
                  _buildSquatsStep(theme),
                  _buildEquipmentStep(theme),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.scaffoldBackgroundColor,
                foregroundColor: theme.colorScheme.primary,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: theme.colorScheme.primary, width: 2),
                ),
              ),
              child: Text(
                _currentStep == 3 ? 'Завершить' : 'Далее',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPushUpsStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.fitness_center,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Отжимания',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Text(
                      'Сколько максимум за раз?',
                      style: TextStyle(
                        fontSize: 16,
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Expanded(
          child: ListView.builder(
            itemCount: pushUpsOptions.length,
            itemBuilder: (context, index) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _selectedPushUps == index
                        ? theme.colorScheme.primary
                        : theme.textTheme.bodyMedium?.color?.withOpacity(0.2) ??
                            Colors.grey[300]!,
                    width: 2,
                  ),
                ),
                child: RadioListTile<int>(
                  title: Text(
                    pushUpsOptions[index],
                    style: TextStyle(
                      fontSize: 18,
                      color: theme.textTheme.bodyLarge?.color,
                      fontWeight: _selectedPushUps == index
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  value: index,
                  groupValue: _selectedPushUps,
                  activeColor: theme.colorScheme.primary,
                  onChanged: (value) {
                    setState(() {
                      _selectedPushUps = value!;
                    });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPullUpsStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sports_gymnastics,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Подтягивания',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Text(
                      'Сколько максимум за раз?',
                      style: TextStyle(
                        fontSize: 16,
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Expanded(
          child: ListView.builder(
            itemCount: pullUpsOptions.length,
            itemBuilder: (context, index) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _selectedPullUps == index
                        ? theme.colorScheme.primary
                        : theme.textTheme.bodyMedium?.color?.withOpacity(0.2) ??
                            Colors.grey[300]!,
                    width: 2,
                  ),
                ),
                child: RadioListTile<int>(
                  title: Text(
                    pullUpsOptions[index],
                    style: TextStyle(
                      fontSize: 18,
                      color: theme.textTheme.bodyLarge?.color,
                      fontWeight: _selectedPullUps == index
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  value: index,
                  groupValue: _selectedPullUps,
                  activeColor: theme.colorScheme.primary,
                  onChanged: (value) {
                    setState(() {
                      _selectedPullUps = value!;
                    });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSquatsStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.directions_run,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Приседания',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Text(
                      'Сколько максимум за раз?',
                      style: TextStyle(
                        fontSize: 16,
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Expanded(
          child: ListView.builder(
            itemCount: squatsOptions.length,
            itemBuilder: (context, index) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _selectedSquats == index
                        ? theme.colorScheme.primary
                        : theme.textTheme.bodyMedium?.color?.withOpacity(0.2) ??
                            Colors.grey[300]!,
                    width: 2,
                  ),
                ),
                child: RadioListTile<int>(
                  title: Text(
                    squatsOptions[index],
                    style: TextStyle(
                      fontSize: 18,
                      color: theme.textTheme.bodyLarge?.color,
                      fontWeight: _selectedSquats == index
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  value: index,
                  groupValue: _selectedSquats,
                  activeColor: theme.colorScheme.primary,
                  onChanged: (value) {
                    setState(() {
                      _selectedSquats = value!;
                    });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEquipmentStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.home_repair_service,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Оборудование',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Text(
                      'Есть ли турник рядом?',
                      style: TextStyle(
                        fontSize: 16,
                        color:
                            theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: _hasPullUpBar
                  ? theme.colorScheme.primary
                  : theme.textTheme.bodyMedium?.color?.withOpacity(0.2) ??
                      Colors.grey[300]!,
              width: 2,
            ),
          ),
          child: RadioListTile<bool>(
            title: Text(
              'Да, есть',
              style: TextStyle(
                color: theme.textTheme.bodyLarge?.color,
                fontSize: 18,
              ),
            ),
            value: true,
            groupValue: _hasPullUpBar,
            activeColor: theme.colorScheme.primary,
            onChanged: (value) {
              setState(() {
                _hasPullUpBar = value!;
              });
            },
          ),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: !_hasPullUpBar
                  ? theme.colorScheme.primary
                  : theme.textTheme.bodyMedium?.color?.withOpacity(0.2) ??
                      Colors.grey[300]!,
              width: 2,
            ),
          ),
          child: RadioListTile<bool>(
            title: Text(
              'Нет',
              style: TextStyle(
                color: theme.textTheme.bodyLarge?.color,
                fontSize: 18,
              ),
            ),
            value: false,
            groupValue: _hasPullUpBar,
            activeColor: theme.colorScheme.primary,
            onChanged: (value) {
              setState(() {
                _hasPullUpBar = value!;
              });
            },
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment
                .start, // ← добавить для выравнивания по верхнему краю
            children: [
              Icon(Icons.info, color: theme.colorScheme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                // ← ВОТ ЭТО ВАЖНО!
                child: Text(
                  'Ваш уровень будет определён на основе ваших ответов',
                  style: TextStyle(color: theme.colorScheme.primary),
                  softWrap: true, // ← разрешить перенос
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ========== ГЛАВНЫЙ ЭКРАН ==========

// ========== ГЛАВНЫЙ ЭКРАН ==========

// ========== ГЛАВНЫЙ ЭКРАН ==========
// ========== ГЛАВНЫЙ ЭКРАН ==========
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int dayStreak = 0;
  int exercisesDone = 0;
  int todayExercises = 0;
  bool isTodayCompleted = false;
  int userLevel = 1;
  Map<String, int> userMaxes = {};
  String userName = 'Aidos';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkFirstLaunch();
    });
    _loadProgress();
  }

  Future<void> _checkFirstLaunch() async {
    bool isFirst = await UserManager.isFirstLaunch();
    print('Первый запуск? $isFirst');

    if (isFirst && mounted) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const NameInputScreen()),
        );
      }
    }
  }

  Future<void> _loadProgress() async {
    try {
      final streak = await StreakManager.getCurrentStreak();
      final exercises = await StreakManager.getTotalExercises();
      final todayEx = await StreakManager.getTodayExercises();
      final completed = await StreakManager.isTodayCompleted();
      final level = await UserManager.getUserLevel();
      final maxes = await UserManager.getUserMaxes();
      final name = await UserNameManager.getUserName();

      setState(() {
        dayStreak = streak;
        exercisesDone = exercises;
        todayExercises = todayEx;
        isTodayCompleted = completed;
        userLevel = level;
        userMaxes = maxes;
        userName = name;
      });
    } catch (e) {
      print('Ошибка загрузки: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 18),
                if (isTodayCompleted)
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.green[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle,
                            color: Colors.green[600], size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Сегодняшняя тренировка выполнена!',
                            style: TextStyle(
                              color: Colors.green[700],
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Первый ряд: логотип и имя с аватаром
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Левая часть - логотип и название
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.purple[100],
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.psychology,
                            color: Colors.purple[600],
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mind & Move',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.grey[800],
                              ),
                            ),
                            Text(
                              'Teen Edition',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    // Правая часть - имя и аватар (без кнопки)
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              userName,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[800],
                              ),
                            ),
                            Text(
                              'Level $userLevel',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        // Аватар (оранжевый)
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xffff6619).withOpacity(0.9),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xffff6619).withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Небольшой отступ между аватаром и кнопкой (чтобы кнопка была под аватаром)
                const SizedBox(height: 12),
                // Второй ряд: кнопка настроек справа
                // Второй ряд: кнопка настроек справа
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const SettingsScreen()),
                        );
                        if (result == true) {
                          _loadProgress();
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.purple[100],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          Icons.settings,
                          color: Colors.purple[600],
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
                // Отрицательный отступ - поднимаем ВСЁ содержимое вверх
                Transform.translate(
                  offset: const Offset(0, -30), // Поднимаем на 30 пикселей
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ready to train,',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            '$userName?',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '🚀',
                            style: TextStyle(fontSize: 24),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Карточка Daily Session
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF8A2BE2), Color(0xFF9C4DFF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.purple.withOpacity(0.25),
                              blurRadius: 12,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.flash_on,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'DAILY SESSION',
                                  style: TextStyle(
                                    fontSize: 17,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '15 min of brain teasers\nand quick exercises',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white,
                                height: 1.4,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                            const SizedBox(height: 18),
                            ElevatedButton(
                              onPressed: () async {
                                await UserManager.resetErrorStreak();
                                await UserManager.resetSession();
                                if (!mounted) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const QuestionScreen(questionIndex: 1),
                                  ),
                                ).then((_) => _loadProgress());
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF8A2BE2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                minimumSize: const Size(double.infinity, 52),
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: const Text(
                                'START SESSION',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'YOUR PROGRESS',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Карточки прогресса
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 160,
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: Colors.grey[200]!, width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.1),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.purple[400]!,
                                          Colors.purple[600]!
                                        ],
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.local_fire_department,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '$dayStreak',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'DAY STREAK',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  if (isTodayCompleted)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        '✓ сегодня',
                                        style: TextStyle(
                                          fontSize: 7,
                                          color: Colors.green[600],
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              height: 160,
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: Colors.grey[200]!, width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.1),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.purple[400]!,
                                          Colors.purple[600]!
                                        ],
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.fitness_center,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '$exercisesDone',
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'EXERCISES DONE',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.5,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  Text(
                                    '($todayExercises сегодня)',
                                    style: TextStyle(
                                      fontSize: 7,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ========== ЭКРАН ВОПРОСОВ ==========

class QuestionScreen extends StatefulWidget {
  final int questionIndex;
  final List<Question>? usedQuestions;

  const QuestionScreen({
    super.key,
    required this.questionIndex,
    this.usedQuestions,
  });

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  late Timer _timer;
  int _secondsRemaining = 20;
  bool _answered = false;
  int? _selectedAnswer;
  List<int> _usedQuestionIds = [];
  List<Question> _availableQuestions = [];

  // Здесь ваш список вопросов (вставьте сюда ваши 600+ вопросов)
  final List<Question> _allQuestions = [
    // ВАШИ ВОПРОСЫ (вставьте сюда)
    Question(
      id: 1,
      text:
          "Если все А — это В, а все В — это С, то верно ли, что все А — это С?",
      options: ["Нет", "Да", "Иногда", "Нельзя определить"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 2,
      text: "Какое число должно быть следующим?\n3, 6, 12, 24, ?",
      options: ["36", "42", "48", "54"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 3,
      text: "Какое число пропущено?\n5, 10, 20, __, 80",
      options: ["30", "35", "40", "45"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 4,
      text:
          "У отца Ольги есть 3 дочери: Весна, Лето, Осень. Как зовут четвёртую дочь?",
      options: ["Зима", "Ольга", "Весна", "Осень"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 5,
      text: "Если сегодня среда, какой день будет через 10 дней?",
      options: ["Пятница", "Суббота", "Воскресенье", "Понедельник"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 6,
      text: "Какое утверждение верно?",
      options: [
        "Все прямоугольники — квадраты",
        "Все квадраты — прямоугольники",
        "Все треугольники — равносторонние",
        "Все окружности — сферы"
      ],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 7,
      text: "Какое число идёт следующим?\n1, 1, 2, 3, 5, ?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 8,
      text:
          "Если все кошки — животные, а некоторые животные — чёрные, верно ли, что некоторые кошки — чёрные?",
      options: ["Да", "Нет", "Иногда", "Нельзя определить"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 9,
      text:
          "У бабушки два внука: Коля и Петя. Она испекла 10 пирожков и дала Коле 3, а Пете 4. Сколько пирожков осталось?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 10,
      text: "Продолжи ряд:\n1, 4, 9, 16, ?",
      options: ["20", "24", "25", "30"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 11,
      text: "Что идёт следующим?\nК, М, Н, П, ?",
      options: ["Р", "С", "Т", "У"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 12,
      text:
          "В комнате горело 7 свечей. 2 свечи погасли. Сколько свечей осталось?",
      options: ["2", "5", "7", "9"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 13,
      text: "Если 5 машин едут 5 часов, сколько часов едет 1 машина?",
      options: ["1", "5", "10", "25"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 14,
      text: "У Вити есть брат Дима, а у Димы брата Вити нет. Как это возможно?",
      options: [
        "Они не братья",
        "Витя — девочка",
        "Дима — папа Вити",
        "Это ошибка"
      ],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 15,
      text: "Какое число следующее?\n2, 4, 8, 16, ?",
      options: ["18", "24", "32", "36"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 16,
      text: "Если сегодня пятница, какой день будет через 15 дней?",
      options: ["Суббота", "Воскресенье", "Понедельник", "Вторник"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 17,
      text: "У мамы есть дочь, но она не сестра Пете. Кто она?",
      options: ["Тётя", "Сама Петя", "Сестра", "Мама"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 18,
      text: "Что тяжелее: 1 кг ваты или 1 кг железа?",
      options: ["Вата", "Железо", "Одинаково", "Нельзя сравнить"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 19,
      text:
          "У отца Мэри есть 5 дочерей: Чача, Чичи, Чече, Чочо. Как зовут пятую?",
      options: ["Чучу", "Мэри", "Чача", "Чичи"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 20,
      text: "Какое число пропущено?\n10, 20, __, 40, 50",
      options: ["25", "30", "35", "45"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 21,
      text: "Петя выше Коли, но ниже Васи. Кто самый высокий?",
      options: ["Петя", "Коля", "Вася", "Нельзя определить"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 22,
      text:
          "Если в 12 часов ночи идёт дождь, можно ли ожидать солнечную погоду через 72 часа?",
      options: ["Да", "Нет", "Возможно", "Зависит от сезона"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 23,
      text: "Какое число должно быть следующим?\n7, 14, 21, 28, ?",
      options: ["30", "32", "35", "42"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 24,
      text: "У трёх братьев по одной сестре. Сколько детей в семье?",
      options: ["3", "4", "5", "6"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 25,
      text: "Что можно приготовить, но нельзя съесть?",
      options: ["Суп", "Уроки", "Компот", "Кашу"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 26,
      text: "У человека одно, у ворона два, у медведя ни одного. Что это?",
      options: ["Глаза", "Уши", "Буква О", "Лапы"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 27,
      text: "Что становится больше, если его поставить вверх ногами?",
      options: ["Стул", "Число 6", "Число 9", "Стол"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 28,
      text:
          "В семье двое детей. Один мальчик. Какова вероятность, что второй тоже мальчик?",
      options: ["25%", "50%", "75%", "100%"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 29,
      text: "Что можно увидеть с закрытыми глазами?",
      options: ["Фильм", "Книгу", "Сон", "Картину"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 30,
      text: "Какой рукой лучше размешивать чай?",
      options: ["Правой", "Левой", "Ложкой", "Обеими"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 31,
      text: "Что имеет голову, но не имеет мозгов?",
      options: ["Человек", "Кукла", "Капуста", "Сыр"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 32,
      text: "Что можно сломать, даже не прикасаясь?",
      options: ["Стекло", "Обещание", "Палец", "Стул"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 33,
      text: "Что все хотят иметь, но не хотят терять?",
      options: ["Деньги", "Друзей", "Здоровье", "Время"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 34,
      text: "Что становится мокрым, пока сушит?",
      options: ["Зонт", "Одежда", "Полотенце", "Волосы"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 35,
      text: "Что принадлежит вам, но другие пользуются этим чаще?",
      options: ["Имя", "Машина", "Дом", "Телефон"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 36,
      text: "Что можно поймать, но нельзя бросить?",
      options: ["Мяч", "Рыбу", "Насморк", "Взгляд"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 37,
      text: "Что не задают вопрос, но требует ответа?",
      options: ["Учитель", "Звонок", "Телефон", "Дверь"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 38,
      text: "Что может путешествовать по миру, оставаясь в углу?",
      options: ["Карта", "Пыль", "Почтовая марка", "Интернет"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 39,
      text: "У чего есть начало, но нет конца?",
      options: ["Дорога", "Круг", "Время", "Жизнь"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 40,
      text: "Что можно держать, не прикасаясь?",
      options: ["Воздух", "Мысли", "Секрет", "Воду"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 41,
      text: "Что падает, но не разбивается?",
      options: ["Стекло", "Лист", "Снег", "Тень"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 42,
      text: "Что можно увидеть ночью, но не днём?",
      options: ["Солнце", "Звёзды", "Луну", "Сны"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 43,
      text: "Что становится легче, когда его больше?",
      options: ["Воздух", "Дыра", "Вода", "Облако"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 44,
      text: "Что может быть сломано, но никогда не чинится?",
      options: ["Стекло", "Сердце", "Слово", "Рекорд"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 45,
      text: "Что утки едят, а люди нет?",
      options: ["Хлеб", "Водоросли", "Ничего", "Рыбу"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 46,
      text: "Что может говорить на всех языках?",
      options: ["Человек", "Эхо", "Переводчик", "Книга"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 47,
      text: "Что можно поймать только один раз в жизни?",
      options: ["Рыбу", "Мяч", "День рождения", "Счастье"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 48,
      text: "Что всегда перед вами, но вы не можете это увидеть?",
      options: ["Будущее", "Нос", "Воздух", "Стекло"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 49,
      text: "Что имеет города, но не имеет домов?",
      options: ["Карта", "Страна", "Пазл", "Книга"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 50,
      text: "Что может быть вчера, сегодня и завтра, но никогда не наступает?",
      options: ["Время", "День", "Сегодня", "Завтра"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),

    // Логические последовательности (51-100)
    Question(
      id: 51,
      text: "Какое число следующее?\n1, 3, 6, 10, ?",
      options: ["12", "14", "15", "16"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 52,
      text: "Какое число пропущено?\n2, 5, 10, 17, ?, 37",
      options: ["24", "25", "26", "27"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 53,
      text: "Продолжи ряд:\n3, 9, 27, 81, ?",
      options: ["162", "243", "324", "405"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 54,
      text: "Какое число следующее?\n64, 32, 16, 8, ?",
      options: ["2", "4", "6", "0"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 55,
      text: "Какое число лишнее?\n2, 3, 5, 7, 11, 13, 17, 19, 21",
      options: ["11", "17", "19", "21"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 56,
      text: "Что идёт следующим?\nП, В, С, Ч, П, ?",
      options: ["С", "В", "П", "Ш"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 57,
      text: "Какое число следующее?\n0, 1, 1, 2, 4, 7, 13, ?",
      options: ["20", "21", "22", "24"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 58,
      text: "Продолжи ряд:\n1, 2, 3, 5, 8, 13, ?",
      options: ["18", "20", "21", "22"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 59,
      text: "Какое число следующее?\n100, 90, 81, 73, 66, ?",
      options: ["58", "59", "60", "61"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 60,
      text: "Какое число пропущено?\n7, 14, 12, 24, 22, 44, ?",
      options: ["40", "42", "44", "46"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 61,
      text: "Что идёт следующим?\nЯнварь, Март, Май, Июль, ?",
      options: ["Август", "Сентябрь", "Октябрь", "Ноябрь"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 62,
      text: "Какое число следующее?\n1, 8, 27, 64, ?",
      options: ["100", "121", "125", "216"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 63,
      text: "Продолжи ряд:\n2, 6, 12, 20, 30, ?",
      options: ["40", "41", "42", "44"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 64,
      text: "Какое число следующее?\n11, 22, 33, 44, ?",
      options: ["45", "54", "55", "66"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 65,
      text: "Что идёт следующим?\nОдин, Два, Три, Четыре, ?",
      options: ["Пять", "Шесть", "Семь", "Восемь"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 66,
      text: "Какое число пропущено?\n3, 6, 18, 72, ?",
      options: ["144", "216", "288", "360"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 67,
      text: "Продолжи ряд:\n5, 7, 11, 13, 17, ?",
      options: ["18", "19", "20", "21"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 68,
      text: "Какое число следующее?\n1, 2, 6, 24, 120, ?",
      options: ["240", "360", "480", "720"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 69,
      text: "Что идёт следующим?\nВесна, Лето, Осень, ?",
      options: ["Зима", "Сентябрь", "Октябрь", "Ноябрь"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 70,
      text: "Какое число следующее?\n9, 16, 25, 36, 49, ?",
      options: ["56", "64", "72", "81"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 71,
      text: "Продолжи ряд:\n2, 3, 5, 9, 17, ?",
      options: ["31", "32", "33", "34"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 72,
      text: "Какое число следующее?\n1, 4, 13, 40, 121, ?",
      options: ["242", "243", "364", "365"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 73,
      text: "Что идёт следующим?\nПонедельник, Среда, Пятница, ?",
      options: ["Суббота", "Воскресенье", "Вторник", "Четверг"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 74,
      text: "Какое число пропущено?\n12, 13, 15, 18, 22, ?",
      options: ["25", "26", "27", "28"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 75,
      text: "Продолжи ряд:\n18, 20, 24, 32, 48, ?",
      options: ["64", "72", "80", "96"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 76,
      text: "Какое число следующее?\n2, 3, 7, 16, 32, ?",
      options: ["57", "58", "59", "60"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 77,
      text: "Что идёт следующим?\nА, В, Д, Ё, ?",
      options: ["Ж", "З", "И", "Й"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 78,
      text: "Какое число следующее?\n1, 3, 4, 7, 11, 18, ?",
      options: ["26", "27", "28", "29"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 79,
      text: "Продолжи ряд:\n5, 6, 10, 19, 35, ?",
      options: ["50", "55", "60", "65"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 80,
      text: "Какое число пропущено?\n21, 20, 18, 15, 11, ?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),

    // Средние логические задачи (81-140)
    Question(
      id: 81,
      text: "Если Аня выше Бори, а Боря выше Вити, то кто самый низкий?",
      options: ["Аня", "Боря", "Витя", "Нельзя определить"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 82,
      text:
          "Три подруги: Аня, Катя и Маша. Аня старше Кати, а Маша младше Ани. Кто самая младшая?",
      options: ["Аня", "Катя", "Маша", "Нельзя определить"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 83,
      text:
          "В коробке 5 красных и 3 синих шара. Сколько шаров нужно достать, чтобы гарантированно иметь 2 одного цвета?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 84,
      text:
          "У Пети было 5 яблок. Он отдал 2 яблока Маше и 1 яблоко Коле. Сколько яблок осталось у Пети?",
      options: ["1", "2", "3", "4"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 85,
      text: "Если сегодня четверг, какой день был позавчера?",
      options: ["Вторник", "Среда", "Понедельник", "Пятница"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 86,
      text: "Сколько месяцев в году имеют 30 дней?",
      options: ["4", "5", "6", "7"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 87,
      text: "Что легче: 1 кг пуха или 1 кг гвоздей?",
      options: ["Пух", "Гвозди", "Одинаково", "Зависит от влажности"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 88,
      text: "У трёх сестёр по одному брату. Сколько всего детей?",
      options: ["3", "4", "5", "6"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 89,
      text: "Что можно приготовить, но нельзя съесть?",
      options: ["Суп", "Уроки", "Компот", "Кашу"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 90,
      text: "У человека одна, у коровы две, у медведя ни одной. Что это?",
      options: ["Голова", "Нога", "Буква О", "Буква У"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 91,
      text: "Что не имеет веса, но может быть тяжелым?",
      options: ["Камень", "Металл", "Характер", "Слово"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 92,
      text: "Что можно сломать, даже не прикасаясь?",
      options: ["Стекло", "Обещание", "Палец", "Стул"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 93,
      text: "Что может летать без крыльев?",
      options: ["Птица", "Самолёт", "Время", "Бабочка"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 94,
      text: "Что всегда увеличивается и никогда не уменьшается?",
      options: ["Вес", "Рост", "Возраст", "Деньги"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 95,
      text: "Что можно найти в конце радуги?",
      options: ["Золото", "Клад", "Букву Й", "Краску"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 96,
      text: "Что может быть больше, чем Бог, и хуже, чем дьявол?",
      options: ["Ничто", "Любовь", "Ненависть", "Время"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 97,
      text: "Что принадлежит вам, но другие используют это чаще?",
      options: ["Имя", "Машина", "Дом", "Телефон"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 98,
      text: "Что имеет ключ, но не имеет замка?",
      options: ["Дверь", "Сейф", "Нота", "Компьютер"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 99,
      text: "Что можно поймать, но нельзя бросить?",
      options: ["Мяч", "Рыбу", "Насморк", "Взгляд"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 100,
      text: "Что не задаёт вопрос, но требует ответа?",
      options: ["Учитель", "Звонок", "Телефон", "Дверь"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 101,
      text: "Что может путешествовать по миру, оставаясь в углу?",
      options: ["Карта", "Пыль", "Почтовая марка", "Интернет"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 102,
      text: "У чего есть начало, но нет конца?",
      options: ["Дорога", "Круг", "Время", "Жизнь"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 103,
      text: "Что можно держать, не прикасаясь?",
      options: ["Воздух", "Мысли", "Секрет", "Воду"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 104,
      text: "Что падает, но не разбивается?",
      options: ["Стекло", "Лист", "Снег", "Тень"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 105,
      text: "Что можно увидеть ночью, но не днём?",
      options: ["Солнце", "Звёзды", "Луну", "Сны"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 106,
      text: "Что становится легче, когда его больше?",
      options: ["Воздух", "Дыра", "Вода", "Облако"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 107,
      text: "Что может быть сломано, но никогда не чинится?",
      options: ["Стекло", "Сердце", "Слово", "Рекорд"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 108,
      text: "Что утки едят, а люди нет?",
      options: ["Хлеб", "Водоросли", "Ничего", "Рыбу"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 109,
      text: "Что может говорить на всех языках?",
      options: ["Человек", "Эхо", "Переводчик", "Книга"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 110,
      text: "Что можно поймать только один раз в жизни?",
      options: ["Рыбу", "Мяч", "День рождения", "Счастье"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 111,
      text: "Что всегда перед вами, но вы не можете это увидеть?",
      options: ["Будущее", "Нос", "Воздух", "Стекло"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 112,
      text: "Что имеет города, но не имеет домов?",
      options: ["Карта", "Страна", "Пазл", "Книга"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 113,
      text: "Что может быть вчера, сегодня и завтра, но никогда не наступает?",
      options: ["Время", "День", "Сегодня", "Завтра"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 114,
      text: "Что можно сломать одним словом?",
      options: ["Стекло", "Тишину", "Стул", "Рекорд"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 115,
      text: "Что имеет зубы, но не может есть?",
      options: ["Человек", "Собака", "Расчёска", "Пила"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 116,
      text:
          "Что можно найти один раз в минуте, два раза в моменте, но ни разу в году?",
      options: ["Букву М", "Букву О", "Букву Н", "Букву Т"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 117,
      text: "Что становится больше, если его поставить вверх ногами?",
      options: ["Стул", "Число 6", "Число 9", "Стол"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 118,
      text: "Что можно увидеть с закрытыми глазами?",
      options: ["Фильм", "Книгу", "Сон", "Картину"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 119,
      text: "Что можно приготовить, но нельзя съесть?",
      options: ["Суп", "Уроки", "Компот", "Кашу"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 120,
      text: "Какой рукой лучше размешивать чай?",
      options: ["Правой", "Левой", "Ложкой", "Обеими"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),

    // Сложные логические задачи (121-180)
    Question(
      id: 121,
      text:
          "В гараже стоят машины и мотоциклы. Всего 20 транспортных средств и 50 колёс. Сколько машин?",
      options: ["5", "10", "15", "20"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 122,
      text: "Если перемножить все цифры от 0 до 10, какой будет результат?",
      options: ["0", "10", "100", "3628800"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 123,
      text: "Что больше: сумма всех чисел от 1 до 10 или их произведение?",
      options: ["Сумма", "Произведение", "Равны", "Нельзя сравнить"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 124,
      text: "Сколько раз встречается цифра 4 в числах от 1 до 50?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 125,
      text:
          "У Пети и Васи было поровну денег. Петя потратил половину, а Вася — треть. У кого осталось больше?",
      options: ["У Пети", "У Васи", "Одинаково", "Нельзя определить"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 126,
      text:
          "Если 3 кошки ловят 3 мышек за 3 минуты, сколько нужно кошек, чтобы поймать 100 мышек за 100 минут?",
      options: ["1", "3", "33", "100"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 127,
      text: "Что тяжелее: тонна пуха или тонна железа?",
      options: ["Пух", "Железо", "Одинаково", "Зависит от влажности"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 128,
      text: "Сколько месяцев в году имеют 28 дней?",
      options: ["1", "2", "12", "0"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 129,
      text: "Что можно сломать, даже не прикасаясь?",
      options: ["Стекло", "Обещание", "Палец", "Стул"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 130,
      text: "У трёх братьев по одной сестре. Сколько детей в семье?",
      options: ["3", "4", "5", "6"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 131,
      text: "Что можно приготовить, но нельзя съесть?",
      options: ["Суп", "Уроки", "Компот", "Кашу"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 132,
      text: "У человека одна, у коровы две, у медведя ни одной. Что это?",
      options: ["Голова", "Нога", "Буква О", "Буква У"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 133,
      text: "Что не имеет веса, но может быть тяжелым?",
      options: ["Камень", "Металл", "Характер", "Слово"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 134,
      text: "Что может летать без крыльев?",
      options: ["Птица", "Самолёт", "Время", "Бабочка"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 135,
      text: "Что всегда увеличивается и никогда не уменьшается?",
      options: ["Вес", "Рост", "Возраст", "Деньги"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 136,
      text: "Что можно найти в конце радуги?",
      options: ["Золото", "Клад", "Букву Й", "Краску"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 137,
      text: "Что может быть больше, чем Бог, и хуже, чем дьявол?",
      options: ["Ничто", "Любовь", "Ненависть", "Время"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 138,
      text: "Что имеет ключ, но не имеет замка?",
      options: ["Дверь", "Сейф", "Нота", "Компьютер"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 139,
      text: "Что можно поймать, но нельзя бросить?",
      options: ["Мяч", "Рыбу", "Насморк", "Взгляд"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 140,
      text: "Что не задаёт вопрос, но требует ответа?",
      options: ["Учитель", "Звонок", "Телефон", "Дверь"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),

    // Логика на соответствие (141-180)
    Question(
      id: 141,
      text: "Какое слово лишнее: река, озеро, море, океан, пруд?",
      options: ["Река", "Озеро", "Море", "Пруд"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 142,
      text: "Что общего у чисел 2, 3, 5, 7, 11?",
      options: ["Чётные", "Нечётные", "Простые", "Составные"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 143,
      text:
          "Какое слово лишнее: круг, квадрат, треугольник, шар, прямоугольник?",
      options: ["Круг", "Квадрат", "Шар", "Треугольник"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 144,
      text: "Что общего у часов, компаса и весов?",
      options: ["Круглые", "Металлические", "Измерительные приборы", "Старые"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 145,
      text:
          "Какое слово лишнее: храбрый, смелый, отважный, трусливый, мужественный?",
      options: ["Храбрый", "Смелый", "Отважный", "Трусливый"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 146,
      text: "Что общего у чисел 9, 25, 49, 81?",
      options: ["Чётные", "Нечётные", "Квадраты", "Кубы"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 147,
      text: "Какое слово лишнее: кошка, собака, корова, волк, коза?",
      options: ["Кошка", "Собака", "Волк", "Корова"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 148,
      text: "Что общего у розы, ромашки, тюльпана и берёзы?",
      options: ["Цветы", "Растения", "Деревья", "Кусты"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 149,
      text: "Какое слово лишнее: молоко, хлеб, сыр, масло, творог?",
      options: ["Молоко", "Хлеб", "Сыр", "Масло"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 150,
      text: "Что общего у января, марта, мая, июля?",
      options: ["Летние", "Зимние", "По 31 дню", "По 30 дней"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 151,
      text: "Какое слово лишнее: бежать, лететь, плыть, идти, сидеть?",
      options: ["Бежать", "Лететь", "Плыть", "Сидеть"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 152,
      text: "Что общего у стола, стула, шкафа и дивана?",
      options: ["Мебель", "Деревянные", "Мягкие", "Твёрдые"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 153,
      text: "Какое слово лишнее: красный, синий, зелёный, круглый, жёлтый?",
      options: ["Красный", "Синий", "Зелёный", "Круглый"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 154,
      text: "Что общего у пилы, ножа, топора и молотка?",
      options: ["Инструменты", "Острые", "Тяжёлые", "Металлические"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 155,
      text: "Какое слово лишнее: заяц, волк, лиса, медведь, корова?",
      options: ["Заяц", "Волк", "Лиса", "Корова"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 156,
      text: "Что общего у дождя, снега, града и тумана?",
      options: ["Осадки", "Вода", "Погода", "Небо"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 157,
      text: "Какое слово лишнее: день, ночь, утро, вечер, час?",
      options: ["День", "Ночь", "Утро", "Час"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 158,
      text: "Что общего у лыж, коньков, санок и велосипеда?",
      options: ["Зимние", "Спорт", "Транспорт", "Летние"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 159,
      text: "Какое слово лишнее: врач, учитель, инженер, книга, строитель?",
      options: ["Врач", "Учитель", "Инженер", "Книга"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 160,
      text: "Что общего у золота, серебра, меди и железа?",
      options: ["Драгоценные", "Металлы", "Твёрдые", "Дорогие"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),

    // Логика на аналогии (161-180)
    Question(
      id: 161,
      text: "Птица относится к полёту, как рыба к ...?",
      options: ["Воде", "Плаванию", "Аквариуму", "Речке"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 162,
      text: "День относится к ночи, как лето к ...?",
      options: ["Весне", "Осени", "Зиме", "Году"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 163,
      text: "Собака относится к щенку, как кошка к ...?",
      options: ["Котёнку", "Коту", "Кошке", "Мышке"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 164,
      text: "Холодно относится к горячо, как мокро к ...?",
      options: ["Влажно", "Сыро", "Сухо", "Жарко"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 165,
      text: "Колесо относится к машине, как руль к ...?",
      options: ["Вел о сипеду", "Управлению", "Водителю", "Дороге"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 166,
      text: "Глаз относится к зрению, как ухо к ...?",
      options: ["Слуху", "Шуму", "Звуку", "Музыке"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 167,
      text: "Нож относится к резать, как топор к ...?",
      options: ["Рубить", "Колоть", "Пилить", "Строгать"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 168,
      text: "Ложка относится к супу, как вилка к ...?",
      options: ["Каше", "Пюре", "Мясу", "Компоту"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 169,
      text: "Писатель относится к книге, как художник к ...?",
      options: ["Краске", "Картине", "Кисти", "Мольберту"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 170,
      text: "Школа относится к ученику, как больница к ...?",
      options: ["Врачу", "Медсестре", "Пациенту", "Лекарству"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 171,
      text: "Палец относится к кольцу, как нога к ...?",
      options: ["Носку", "Обуви", "Туфле", "Сапогу"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 172,
      text: "Самолёт относится к пилоту, как корабль к ...?",
      options: ["Матросу", "Капитану", "Штурману", "Боцману"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 173,
      text: "Лето относится к жаре, как зима к ...?",
      options: ["Снегу", "Холоду", "Морозу", "Льду"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 174,
      text: "Быстро относится к медленно, как высоко к ...?",
      options: ["Низко", "Далеко", "Глубоко", "Широко"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 175,
      text: "Утро относится к завтраку, как вечер к ...?",
      options: ["Обеду", "Ужину", "Полднику", "Чаю"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 176,
      text: "Волк относится к лесу, как рыба к ...?",
      options: ["Морю", "Речке", "Воде", "Аквариуму"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 177,
      text: "Бумага относится к писать, как ножницы к ...?",
      options: ["Резать", "Стричь", "Кромсать", "Рвать"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 178,
      text: "Дом относится к комнате, как книга к ...?",
      options: ["Странице", "Главе", "Тексту", "Букве"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 179,
      text: "Час относится к минуте, как год к ...?",
      options: ["Месяцу", "Дню", "Сезону", "Времени"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 180,
      text: "Зима относится к декабрю, как весна к ...?",
      options: ["Февралю", "Марту", "Апрелю", "Маю"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),

    // Логика на соответствие (181-200)
    Question(
      id: 181,
      text: "Какое число лишнее: 2, 4, 6, 7, 8, 10?",
      options: ["2", "4", "6", "7"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 182,
      text:
          "Какое слово лишнее: автомобиль, автобус, трамвай, поезд, велосипед?",
      options: ["Автомобиль", "Автобус", "Поезд", "Велосипед"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 183,
      text: "Что общего у огурца, помидора, капусты и яблока?",
      options: ["Овощи", "Фрукты", "Растения", "Съедобное"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 184,
      text: "Какое слово лишнее: добрый, злой, весёлый, грустный, быстрый?",
      options: ["Добрый", "Злой", "Весёлый", "Быстрый"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 185,
      text: "Что общего у лисы, волка, медведя и зайца?",
      options: ["Хищники", "Травоядные", "Дикие животные", "Лесные"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 186,
      text: "Какое слово лишнее: баскетбол, футбол, волейбол, шахматы, хоккей?",
      options: ["Баскетбол", "Футбол", "Шахматы", "Хоккей"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 187,
      text: "Что общего у понедельника, среды, пятницы?",
      options: ["Выходные", "Будни", "Чётные", "Нечётные дни"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 188,
      text: "Какое слово лишнее: ручка, карандаш, фломастер, кисть, бумага?",
      options: ["Ручка", "Карандаш", "Кисть", "Бумага"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 189,
      text: "Что общего у сковороды, кастрюли, чайника и тарелки?",
      options: ["Кухонная утварь", "Металлические", "Посуда", "Для готовки"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 190,
      text: "Какое слово лишнее: орёл, сокол, ястреб, воробей, коршун?",
      options: ["Орёл", "Сокол", "Ястреб", "Воробей"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 191,
      text: "Что общего у 1, 3, 5, 7, 9?",
      options: ["Чётные", "Нечётные", "Простые", "Составные"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 192,
      text:
          "Какое слово лишнее: треугольник, квадрат, прямоугольник, ромб, круг?",
      options: ["Треугольник", "Квадрат", "Ромб", "Круг"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 193,
      text: "Что общего у лета, осени, зимы и весны?",
      options: ["Месяцы", "Времена года", "Погода", "Сезоны"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 194,
      text: "Какое слово лишнее: корабль, лодка, катер, плот, машина?",
      options: ["Корабль", "Лодка", "Плот", "Машина"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 195,
      text: "Что общего у носа, глаз, ушей и рта?",
      options: ["Органы чувств", "Части лица", "Органы", "Части тела"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 196,
      text: "Какое слово лишнее: молния, гром, дождь, снег, град?",
      options: ["Молния", "Гром", "Дождь", "Снег"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 197,
      text: "Что общего у врача, учителя, инженера и строителя?",
      options: ["Люди", "Профессии", "Работа", "Специальности"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 198,
      text: "Какое слово лишнее: шкаф, диван, кровать, стул, лампа?",
      options: ["Шкаф", "Диван", "Кровать", "Лампа"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 199,
      text: "Что общего у рубля, доллара, евро и тенге?",
      options: ["Деньги", "Валюта", "Банкноты", "Монеты"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 200,
      text: "Какое слово лишнее: пальто, куртка, шуба, платье, шапка?",
      options: ["Пальто", "Куртка", "Платье", "Шапка"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),

    // Логика на причинно-следственные связи (201-220)
    Question(
      id: 201,
      text: "Если идёт дождь, то ...?",
      options: ["Мокро", "Солнечно", "Жарко", "Ветрено"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 202,
      text: "Если нагревать лёд, он ...?",
      options: ["Тает", "Замерзает", "Испаряется", "Твердеет"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 203,
      text: "Если не есть, то ...?",
      options: ["Хочется спать", "Хочется пить", "Хочется есть", "Весело"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 204,
      text: "Если долго бежать, то ...?",
      options: ["Холодно", "Жарко", "Устанешь", "Весело"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 205,
      text: "Если наступила ночь, то ...?",
      options: ["Светло", "Темно", "Жарко", "Холодно"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 206,
      text: "Если ударить по мячу, он ...?",
      options: ["Лопнет", "Полетит", "Остановится", "Упадёт"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 207,
      text: "Если положить книгу на стол, она ...?",
      options: ["Упадёт", "Будет лежать", "Исчезнет", "Откроется"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 208,
      text: "Если смешать красный и синий, получится ...?",
      options: ["Зелёный", "Фиолетовый", "Оранжевый", "Коричневый"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 209,
      text: "Если долго смотреть телевизор, ...?",
      options: [
        "Устанут глаза",
        "Устанут уши",
        "Заболит голова",
        "Станет весело"
      ],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 210,
      text: "Если наступила зима, то ...?",
      options: ["Жарко", "Холодно", "Тепло", "Дождливо"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 211,
      text: "Если не спать всю ночь, то ...?",
      options: ["Бодрость", "Усталость", "Веселье", "Голод"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 212,
      text: "Если бросить камень в воду, он ...?",
      options: ["Поплывёт", "Утонет", "Останется на поверхности", "Испарится"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 213,
      text: "Если включить свет в тёмной комнате, станет ...?",
      options: ["Темнее", "Светлее", "Холоднее", "Теплее"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 214,
      text: "Если съесть много сладкого, может ...?",
      options: [
        "Заболеть живот",
        "Заболеть голова",
        "Стать весело",
        "Стать грустно"
      ],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 215,
      text: "Если наступила весна, снег ...?",
      options: ["Идёт", "Тает", "Лежит", "Падает"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 216,
      text: "Если поливать цветы, они ...?",
      options: ["Засохнут", "Вырастут", "Исчезнут", "Завянут"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 217,
      text: "Если дует сильный ветер, деревья ...?",
      options: ["Цветут", "Качаются", "Падают", "Растут"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 218,
      text: "Если смешать жёлтый и синий, получится ...?",
      options: ["Зелёный", "Фиолетовый", "Оранжевый", "Красный"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 219,
      text: "Если заниматься спортом, станешь ...?",
      options: ["Слабее", "Сильнее", "Толще", "Медленнее"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 220,
      text: "Если учиться хорошо, получишь ...?",
      options: ["Двойку", "Пятёрку", "Тройку", "Кол"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),

    // ========== МАТЕМАТИКА (180 вопросов) ==========
    // Простая арифметика (221-280)
    Question(
      id: 221,
      text: "Сколько будет 5 + 3?",
      options: ["7", "8", "9", "10"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 222,
      text: "Сколько будет 10 - 4?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 223,
      text: "Сколько будет 7 × 6?",
      options: ["36", "42", "48", "56"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 224,
      text: "Сколько будет 24 ÷ 3?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 225,
      text: "Сколько будет 15 + 15?",
      options: ["25", "30", "35", "40"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 226,
      text: "Сколько будет 9 × 9?",
      options: ["72", "81", "90", "99"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 227,
      text: "Сколько будет 100 ÷ 4?",
      options: ["20", "25", "30", "35"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 228,
      text: "Сколько будет 13 + 17?",
      options: ["30", "31", "32", "33"],
      correctAnswerIndex: 0,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 229,
      text: "Сколько будет 45 - 23?",
      options: ["21", "22", "23", "24"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 230,
      text: "Сколько будет 8 × 7?",
      options: ["54", "56", "58", "60"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 231,
      text: "Сколько будет 36 ÷ 6?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 232,
      text: "Сколько будет 12 + 34?",
      options: ["44", "45", "46", "47"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 233,
      text: "Сколько будет 50 - 18?",
      options: ["30", "31", "32", "33"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 234,
      text: "Сколько будет 6 × 9?",
      options: ["45", "54", "56", "63"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 235,
      text: "Сколько будет 81 ÷ 9?",
      options: ["7", "8", "9", "10"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 236,
      text: "Сколько будет 17 + 25?",
      options: ["40", "41", "42", "43"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 237,
      text: "Сколько будет 63 - 28?",
      options: ["34", "35", "36", "37"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 238,
      text: "Сколько будет 4 × 12?",
      options: ["44", "46", "48", "50"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 239,
      text: "Сколько будет 144 ÷ 12?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 240,
      text: "Сколько будет 19 + 37?",
      options: ["54", "55", "56", "57"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 241,
      text: "Сколько будет 88 - 39?",
      options: ["47", "48", "49", "50"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 242,
      text: "Сколько будет 7 × 11?",
      options: ["70", "71", "77", "81"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 243,
      text: "Сколько будет 99 ÷ 11?",
      options: ["7", "8", "9", "10"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 244,
      text: "Сколько будет 23 + 58?",
      options: ["79", "80", "81", "82"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 245,
      text: "Сколько будет 74 - 36?",
      options: ["36", "37", "38", "39"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 246,
      text: "Сколько будет 5 × 13?",
      options: ["60", "65", "70", "75"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 247,
      text: "Сколько будет 84 ÷ 7?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 248,
      text: "Сколько будет 31 + 49?",
      options: ["78", "79", "80", "81"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 249,
      text: "Сколько будет 92 - 47?",
      options: ["43", "44", "45", "46"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 250,
      text: "Сколько будет 6 × 15?",
      options: ["80", "85", "90", "95"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 251,
      text: "Сколько будет 72 ÷ 8?",
      options: ["7", "8", "9", "10"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 252,
      text: "Сколько будет 27 + 38?",
      options: ["63", "64", "65", "66"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 253,
      text: "Сколько будет 53 - 27?",
      options: ["24", "25", "26", "27"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 254,
      text: "Сколько будет 4 × 16?",
      options: ["60", "62", "64", "66"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 255,
      text: "Сколько будет 96 ÷ 8?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 256,
      text: "Сколько будет 34 + 47?",
      options: ["79", "80", "81", "82"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 257,
      text: "Сколько будет 81 - 36?",
      options: ["43", "44", "45", "46"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 258,
      text: "Сколько будет 9 × 12?",
      options: ["98", "99", "108", "110"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 259,
      text: "Сколько будет 56 ÷ 7?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 260,
      text: "Сколько будет 45 + 37?",
      options: ["80", "81", "82", "83"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),

    // Проценты и дроби (261-290)
    Question(
      id: 261,
      text: "Сколько процентов от 200 составляет 50?",
      options: ["20%", "25%", "30%", "40%"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 262,
      text: "Чему равна половина от 0,8?",
      options: ["0,2", "0,3", "0,4", "0,5"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 263,
      text: "Что больше: 3/4 или 0,75?",
      options: ["3/4", "0,75", "Они равны", "Нельзя сравнить"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 264,
      text: "Сколько будет 25% от 200?",
      options: ["25", "40", "50", "75"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 265,
      text: "Чему равна 1/4 от 100?",
      options: ["20", "25", "30", "40"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 266,
      text: "Сколько будет 10% от 500?",
      options: ["5", "10", "50", "100"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 267,
      text: "Что больше: 1/2 или 1/3?",
      options: ["1/2", "1/3", "Равны", "Зависит от числа"],
      correctAnswerIndex: 0,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 268,
      text: "Сколько будет 3/4 от 80?",
      options: ["40", "50", "60", "70"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 269,
      text: "Как записать 0,5 в виде дроби?",
      options: ["1/5", "1/4", "1/3", "1/2"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 270,
      text: "Сколько будет 20% от 150?",
      options: ["20", "25", "30", "35"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 271,
      text: "Чему равно 2/3 от 60?",
      options: ["30", "40", "50", "60"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 272,
      text: "Что больше: 0,25 или 1/4?",
      options: ["0,25", "1/4", "Они равны", "Нельзя сравнить"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 273,
      text: "Сколько процентов составляет 30 от 150?",
      options: ["15%", "20%", "25%", "30%"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 274,
      text: "Чему равна 1/5 от 200?",
      options: ["20", "30", "40", "50"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 275,
      text: "Сколько будет 75% от 400?",
      options: ["200", "250", "300", "350"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 276,
      text: "Что больше: 0,6 или 3/5?",
      options: ["0,6", "3/5", "Равны", "Нельзя сравнить"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 277,
      text: "Сколько будет 2/5 от 150?",
      options: ["40", "50", "60", "70"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 278,
      text: "Как записать 0,75 в виде дроби?",
      options: ["1/2", "2/3", "3/4", "4/5"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 279,
      text: "Сколько процентов составляет 25 от 125?",
      options: ["15%", "20%", "25%", "30%"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 280,
      text: "Чему равно 3/8 от 160?",
      options: ["40", "50", "60", "70"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 281,
      text: "Что больше: 0,8 или 4/5?",
      options: ["0,8", "4/5", "Равны", "Нельзя сравнить"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 282,
      text: "Сколько будет 30% от 250?",
      options: ["65", "70", "75", "80"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 283,
      text: "Чему равна 1/3 от 90?",
      options: ["20", "25", "30", "35"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 284,
      text: "Как записать 0,2 в виде дроби?",
      options: ["1/2", "1/3", "1/4", "1/5"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 285,
      text: "Сколько процентов составляет 40 от 200?",
      options: ["15%", "20%", "25%", "30%"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 286,
      text: "Чему равно 5/6 от 180?",
      options: ["120", "130", "140", "150"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 287,
      text: "Что больше: 0,125 или 1/8?",
      options: ["0,125", "1/8", "Равны", "Нельзя сравнить"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 288,
      text: "Сколько будет 15% от 300?",
      options: ["35", "40", "45", "50"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 289,
      text: "Чему равно 2/5 от 75?",
      options: ["25", "30", "35", "40"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 290,
      text: "Как записать 0,6 в виде дроби?",
      options: ["1/2", "2/3", "3/5", "4/5"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),

    // Степени и корни (291-310)
    Question(
      id: 291,
      text: "Чему равно 2³?",
      options: ["4", "6", "8", "10"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 292,
      text: "Чему равно 3³?",
      options: ["6", "9", "18", "27"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 293,
      text: "Чему равен квадрат числа 12?",
      options: ["120", "124", "144", "156"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 294,
      text: "Чему равен корень из 49?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 295,
      text: "Чему равно 5²?",
      options: ["10", "15", "20", "25"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 296,
      text: "Чему равен корень из 64?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 297,
      text: "Чему равно 4³?",
      options: ["16", "32", "48", "64"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 298,
      text: "Чему равен корень из 81?",
      options: ["7", "8", "9", "10"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 299,
      text: "Чему равно 6²?",
      options: ["30", "36", "42", "48"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 300,
      text: "Чему равен корень из 100?",
      options: ["8", "9", "10", "11"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 301,
      text: "Чему равно 7²?",
      options: ["42", "47", "49", "56"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 302,
      text: "Чему равен корень из 121?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 303,
      text: "Чему равно 8²?",
      options: ["56", "60", "64", "68"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 304,
      text: "Чему равен корень из 144?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 305,
      text: "Чему равно 10³?",
      options: ["100", "1000", "10000", "100000"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 306,
      text: "Чему равен корень из 169?",
      options: ["11", "12", "13", "14"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 307,
      text: "Чему равно 1⁵?",
      options: ["0", "1", "5", "10"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 308,
      text: "Чему равен корень из 225?",
      options: ["13", "14", "15", "16"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 309,
      text: "Чему равно 9²?",
      options: ["72", "81", "90", "99"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 310,
      text: "Чему равен корень из 400?",
      options: ["15", "18", "20", "25"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),

    // Уравнения и задачи (311-350)
    Question(
      id: 311,
      text: "Если 2x = 18, чему равен x?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 312,
      text:
          "Если увеличить число на 20%, оно станет 120. Чему равно исходное число?",
      options: ["80", "90", "100", "110"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 313,
      text: "Если a = 3 и b = 4, чему равно a² + b²?",
      options: ["12", "18", "25", "49"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 314,
      text: "Чему равно 15 × 4 − 20?",
      options: ["20", "30", "40", "50"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 315,
      text: "Сколько минут в 2,5 часах?",
      options: ["120", "130", "140", "150"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 316,
      text: "Чему равен периметр квадрата со стороной 5 см?",
      options: ["10 см", "15 см", "20 см", "25 см"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 317,
      text: "Сколько граммов в 1/4 килограмма?",
      options: ["150", "200", "250", "300"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 318,
      text: "Чему равно 99 + 99?",
      options: ["188", "198", "199", "208"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 319,
      text: "Если 3x = 21, чему равен x?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 320,
      text: "Сколько сантиметров в 3 метрах?",
      options: ["30", "300", "3000", "30000"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 321,
      text: "Чему равна площадь квадрата со стороной 6 см?",
      options: ["24 см²", "36 см²", "42 см²", "48 см²"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 322,
      text: "Сколько секунд в 5 минутах?",
      options: ["60", "120", "240", "300"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 323,
      text: "Если x + 7 = 15, чему равен x?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 324,
      text: "Сколько миллиметров в 2 сантиметрах?",
      options: ["2", "10", "20", "200"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 325,
      text: "Чему равен объём куба со стороной 3 см?",
      options: ["9 см³", "18 см³", "27 см³", "36 см³"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 326,
      text: "Сколько будет 48 ÷ 2 × 4?",
      options: ["24", "48", "96", "192"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 327,
      text: "Если 5y = 45, чему равен y?",
      options: ["5", "7", "8", "9"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 328,
      text: "Сколько килограммов в 5 центнерах?",
      options: ["50", "500", "5000", "5"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 329,
      text: "Чему равна сумма углов треугольника?",
      options: ["90°", "180°", "270°", "360°"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 330,
      text: "Сколько будет 12 + 8 × 2?",
      options: ["20", "28", "32", "40"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 331,
      text: "Если 4x = 32, чему равен x?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 332,
      text: "Сколько миллилитров в 2 литрах?",
      options: ["20", "200", "2000", "20000"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 333,
      text: "Чему равна длина окружности с радиусом 5 см (π≈3)?",
      options: ["15 см", "30 см", "45 см", "60 см"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 334,
      text: "Сколько будет 36 ÷ 6 × 3?",
      options: ["2", "6", "12", "18"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 335,
      text: "Если 2y + 5 = 15, чему равен y?",
      options: ["4", "5", "6", "7"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 336,
      text: "Сколько месяцев в 3 годах?",
      options: ["24", "30", "36", "48"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 337,
      text: "Чему равна площадь прямоугольника со сторонами 4 и 7 см?",
      options: ["11 см²", "22 см²", "28 см²", "32 см²"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 338,
      text: "Сколько будет 50 − 5 × 3?",
      options: ["25", "35", "45", "135"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 339,
      text: "Если 3z − 7 = 8, чему равен z?",
      options: ["3", "4", "5", "6"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 340,
      text: "Сколько дециметров в 3 метрах?",
      options: ["3", "10", "30", "300"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),

    // Числовые ряды (341-360)
    Question(
      id: 341,
      text: "Какое число пропущено в ряду: 2, 4, 6, ?, 10",
      options: ["5", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 342,
      text: "Какое число следующее: 5, 10, 15, 20, ?",
      options: ["21", "22", "23", "25"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 343,
      text: "Какое число пропущено: 1, 3, 5, ?, 9",
      options: ["4", "6", "7", "8"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 344,
      text: "Какое число следующее: 10, 20, 30, 40, ?",
      options: ["45", "50", "55", "60"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 345,
      text: "Какое число пропущено: 3, 6, 9, ?, 15",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 346,
      text: "Какое число следующее: 2, 4, 8, 16, ?",
      options: ["18", "24", "32", "36"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 347,
      text: "Какое число пропущено: 5, 8, 11, ?, 17",
      options: ["12", "13", "14", "15"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 348,
      text: "Какое число следующее: 1, 4, 9, 16, ?",
      options: ["20", "21", "22", "25"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 349,
      text: "Какое число пропущено: 7, 14, 21, ?, 35",
      options: ["24", "25", "26", "28"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 350,
      text: "Какое число следующее: 3, 6, 12, 24, ?",
      options: ["36", "42", "48", "54"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 351,
      text: "Какое число пропущено: 10, 13, 16, ?, 22",
      options: ["17", "18", "19", "20"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 352,
      text: "Какое число следующее: 81, 27, 9, 3, ?",
      options: ["0", "1", "2", "3"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 353,
      text: "Какое число пропущено: 2, 5, 8, 11, ?",
      options: ["12", "13", "14", "15"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 354,
      text: "Какое число следующее: 1, 1, 2, 3, 5, 8, ?",
      options: ["11", "12", "13", "14"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 355,
      text: "Какое число пропущено: 20, 18, 16, ?, 12",
      options: ["13", "14", "15", "17"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 356,
      text: "Какое число следующее: 64, 32, 16, 8, ?",
      options: ["2", "4", "6", "0"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 357,
      text: "Какое число пропущено: 4, 7, 10, ?, 16",
      options: ["11", "12", "13", "14"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 358,
      text: "Какое число следующее: 2, 6, 18, 54, ?",
      options: ["106", "108", "162", "216"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 359,
      text: "Какое число пропущено: 11, 15, 19, ?, 27",
      options: ["20", "21", "22", "23"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 360,
      text: "Какое число следующее: 0, 1, 1, 2, 4, 7, 13, ?",
      options: ["20", "22", "24", "26"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),

    // Задачи на логику с числами (361-400)
    Question(
      id: 361,
      text: "Какое число является простым?",
      options: ["15", "21", "23", "25"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 362,
      text: "Какое число кратно 5?",
      options: ["12", "18", "22", "25"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 363,
      text: "Какое число является чётным?",
      options: ["13", "17", "19", "22"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 364,
      text: "Какое число НЕ кратно 3?",
      options: ["12", "15", "18", "20"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 365,
      text: "Какое число является квадратом другого числа?",
      options: ["15", "20", "24", "25"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 366,
      text: "Какое число лишнее: 2, 4, 6, 7, 8?",
      options: ["2", "4", "6", "7"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 367,
      text: "Какое число НЕ является простым?",
      options: ["2", "3", "5", "9"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 368,
      text: "Какое число кратно 4?",
      options: ["14", "15", "16", "17"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 369,
      text: "Какое число является нечётным?",
      options: ["12", "14", "16", "17"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 370,
      text: "Какое число лишнее: 5, 10, 15, 20, 24?",
      options: ["5", "10", "15", "24"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 371,
      text: "Какое число является кубом другого числа?",
      options: ["16", "25", "27", "36"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 372,
      text: "Какое число НЕ кратно 6?",
      options: ["12", "18", "24", "28"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 373,
      text: "Какое число лишнее: 3, 6, 9, 12, 14?",
      options: ["3", "6", "9", "14"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 374,
      text: "Какое число является делителем 36?",
      options: ["5", "7", "8", "9"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 375,
      text: "Какое число НЕ является делителем 48?",
      options: ["4", "6", "8", "9"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 376,
      text: "Какое число лишнее: 1, 4, 9, 16, 20?",
      options: ["1", "4", "9", "20"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 377,
      text: "Какое число является степенью 2?",
      options: ["6", "8", "10", "12"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 378,
      text: "Какое число НЕ является степенью 2?",
      options: ["2", "4", "8", "10"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 379,
      text: "Какое число лишнее: 2, 3, 5, 7, 8?",
      options: ["2", "3", "5", "8"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 380,
      text: "Какое число является произведением 7 и 8?",
      options: ["48", "54", "56", "64"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 381,
      text: "Какое число НЕ является произведением 6 и 4?",
      options: ["12", "18", "20", "24"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 382,
      text: "Какое число лишнее: 11, 13, 17, 19, 21?",
      options: ["11", "13", "17", "21"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 383,
      text: "Какое число является квадратом 11?",
      options: ["111", "121", "131", "141"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 384,
      text: "Какое число НЕ является квадратом?",
      options: ["25", "36", "49", "50"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 385,
      text: "Какое число лишнее: 20, 25, 30, 35, 39?",
      options: ["20", "25", "30", "39"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 386,
      text: "Какое число кратно 8?",
      options: ["12", "16", "18", "20"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 387,
      text: "Какое число НЕ кратно 9?",
      options: ["18", "27", "36", "42"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 388,
      text: "Какое число лишнее: 4, 8, 12, 16, 19?",
      options: ["4", "8", "12", "19"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 389,
      text: "Какое число является кубом 5?",
      options: ["15", "25", "75", "125"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 390,
      text: "Какое число НЕ является кубом?",
      options: ["8", "27", "64", "100"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 391,
      text: "Какое число лишнее: 2, 4, 8, 16, 24?",
      options: ["2", "4", "8", "24"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 392,
      text: "Какое число является произведением 9 и 7?",
      options: ["56", "63", "72", "81"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 393,
      text: "Какое число НЕ является произведением 5 и 6?",
      options: ["15", "20", "25", "30"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 394,
      text: "Какое число лишнее: 3, 6, 9, 12, 14?",
      options: ["3", "6", "9", "14"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 395,
      text: "Какое число является квадратом 13?",
      options: ["139", "149", "159", "169"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 396,
      text: "Какое число НЕ является квадратом?",
      options: ["64", "81", "100", "110"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 397,
      text: "Какое число лишнее: 5, 10, 15, 20, 22?",
      options: ["5", "10", "15", "22"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 398,
      text: "Какое число является делителем 72?",
      options: ["5", "7", "8", "10"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 399,
      text: "Какое число НЕ является делителем 60?",
      options: ["2", "3", "4", "7"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 400,
      text: "Какое число лишнее: 8, 27, 64, 100, 125?",
      options: ["8", "27", "64", "100"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),

    // ========== ВНИМАНИЕ (160 вопросов) ==========
    // Орфография (401-440)
    Question(
      id: 401,
      text: "Какое слово написано с ошибкой?",
      options: ["Аккуратно", "Интересный", "Привилегия", "Параллельный"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 402,
      text: "Какое слово написано с ошибкой?",
      options: ["Коридор", "Терраса", "Колонка", "Кароче"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 403,
      text: "Какое слово написано с ошибкой?",
      options: ["Абонемент", "Абонент", "Абстракция", "Абсалютный"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 404,
      text: "Какое слово написано с ошибкой?",
      options: ["Аппетит", "Аппарат", "Аплодисменты", "Аптекарь"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 405,
      text: "Какое слово написано с ошибкой?",
      options: ["Бессмертный", "Бессмысленный", "Бесшумный", "Бесценный"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 406,
      text: "Какое слово написано с ошибкой?",
      options: ["Грамматика", "Граммофон", "Грамота", "Грамотей"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 407,
      text: "Какое слово написано с ошибкой?",
      options: ["Драма", "Драматический", "Драмматург", "Драматизм"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 408,
      text: "Какое слово написано с ошибкой?",
      options: ["Жужжать", "Жжение", "Жжоный", "Жжёт"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 409,
      text: "Какое слово написано с ошибкой?",
      options: ["Искусство", "Искусный", "Искуственный", "Искусствовед"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 410,
      text: "Какое слово написано с ошибкой?",
      options: ["Коллекция", "Коллектив", "Колледж", "Колекция"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 411,
      text: "Какое слово написано с ошибкой?",
      options: ["Металл", "Металлический", "Металург", "Металлургия"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 412,
      text: "Какое слово написано с ошибкой?",
      options: ["Одиннадцать", "Двенадцать", "Тринадцать", "Петнадцать"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    // ========== НОВЫЕ ВОПРОСЫ ЛОГИКА (60) ==========
    Question(
      id: 413,
      text: "Что можно сломать, даже не прикасаясь?",
      options: ["Стекло", "Обещание", "Палец", "Стул"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 414,
      text: "Что имеет голову, но не имеет мозгов?",
      options: ["Человек", "Кукла", "Капуста", "Сыр"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 415,
      text: "Что можно поймать, но нельзя бросить?",
      options: ["Мяч", "Рыбу", "Насморк", "Взгляд"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 416,
      text: "Что не задаёт вопрос, но требует ответа?",
      options: ["Учитель", "Звонок", "Телефон", "Дверь"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 417,
      text: "Что может путешествовать по миру, оставаясь в углу?",
      options: ["Карта", "Пыль", "Почтовая марка", "Интернет"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 418,
      text: "У чего есть начало, но нет конца?",
      options: ["Дорога", "Круг", "Время", "Жизнь"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 419,
      text: "Что можно держать, не прикасаясь?",
      options: ["Воздух", "Мысли", "Секрет", "Воду"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 420,
      text: "Что падает, но не разбивается?",
      options: ["Стекло", "Лист", "Снег", "Тень"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 421,
      text: "Что можно увидеть ночью, но не днём?",
      options: ["Солнце", "Звёзды", "Луну", "Сны"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 422,
      text: "Что становится легче, когда его больше?",
      options: ["Воздух", "Дыра", "Вода", "Облако"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 423,
      text: "Что может быть сломано, но никогда не чинится?",
      options: ["Стекло", "Сердце", "Слово", "Рекорд"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 424,
      text: "Что утки едят, а люди нет?",
      options: ["Хлеб", "Водоросли", "Ничего", "Рыбу"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 425,
      text: "Что может говорить на всех языках?",
      options: ["Человек", "Эхо", "Переводчик", "Книга"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 426,
      text: "Что можно поймать только один раз в жизни?",
      options: ["Рыбу", "Мяч", "День рождения", "Счастье"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 427,
      text: "Что всегда перед вами, но вы не можете это увидеть?",
      options: ["Будущее", "Нос", "Воздух", "Стекло"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 428,
      text: "Что имеет города, но не имеет домов?",
      options: ["Карта", "Страна", "Пазл", "Книга"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 429,
      text: "Что может быть вчера, сегодня и завтра, но никогда не наступает?",
      options: ["Время", "День", "Сегодня", "Завтра"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 430,
      text: "Что можно сломать одним словом?",
      options: ["Стекло", "Тишину", "Стул", "Рекорд"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 431,
      text: "Что имеет зубы, но не может есть?",
      options: ["Человек", "Собака", "Расчёска", "Пила"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 432,
      text:
          "Что можно найти один раз в минуте, два раза в моменте, но ни разу в году?",
      options: ["Букву М", "Букву О", "Букву Н", "Букву Т"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 433,
      text: "Что становится больше, если его поставить вверх ногами?",
      options: ["Стул", "Число 6", "Число 9", "Стол"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 434,
      text: "Что можно увидеть с закрытыми глазами?",
      options: ["Фильм", "Книгу", "Сон", "Картину"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 435,
      text: "Что можно приготовить, но нельзя съесть?",
      options: ["Суп", "Уроки", "Компот", "Кашу"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 436,
      text: "Какой рукой лучше размешивать чай?",
      options: ["Правой", "Левой", "Ложкой", "Обеими"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 437,
      text: "Что все хотят иметь, но не хотят терять?",
      options: ["Деньги", "Друзей", "Здоровье", "Время"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 438,
      text: "Что становится мокрым, пока сушит?",
      options: ["Зонт", "Одежда", "Полотенце", "Волосы"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 439,
      text: "Что принадлежит вам, но другие пользуются этим чаще?",
      options: ["Имя", "Машина", "Дом", "Телефон"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 440,
      text: "Какое число следующее?\n1, 8, 27, 64, ?",
      options: ["100", "121", "125", "216"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 441,
      text: "Какое число следующее?\n2, 3, 5, 7, 11, ?",
      options: ["12", "13", "14", "15"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 442,
      text: "Какое число следующее?\n1, 1, 2, 6, 24, ?",
      options: ["60", "100", "120", "240"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 443,
      text: "Какое число следующее?\n3, 5, 9, 15, 23, ?",
      options: ["31", "32", "33", "34"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 444,
      text: "Какое число следующее?\n1, 2, 2, 4, 8, 32, ?",
      options: ["64", "128", "256", "512"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 445,
      text: "Какое число следующее?\n2, 5, 10, 17, 26, ?",
      options: ["35", "36", "37", "38"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 446,
      text: "Какое число следующее?\n7, 10, 8, 11, 9, 12, ?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 447,
      text: "Какое число следующее?\n3, 4, 7, 16, 43, ?",
      options: ["100", "106", "114", "124"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 448,
      text: "Какое число следующее?\n2, 20, 10, 100, 50, ?",
      options: ["250", "500", "750", "1000"],
      correctAnswerIndex: 1,
      category: "ЛОГИКА",
    ),
    Question(
      id: 449,
      text: "Какое число следующее?\n5, 7, 11, 19, 35, ?",
      options: ["55", "57", "59", "67"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 450,
      text: "Какое число следующее?\n4, 5, 7, 11, 19, ?",
      options: ["25", "27", "31", "35"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 451,
      text: "Какое число следующее?\n6, 13, 28, 59, ?",
      options: ["100", "110", "120", "122"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 452,
      text: "Какое число следующее?\n1, 3, 7, 15, 31, ?",
      options: ["55", "57", "63", "65"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 453,
      text: "Какое число следующее?\n2, 3, 6, 18, 108, ?",
      options: ["1944", "1950", "1960", "1970"],
      correctAnswerIndex: 0,
      category: "ЛОГИКА",
    ),
    Question(
      id: 454,
      text: "Какое число следующее?\n1, 4, 10, 22, 46, ?",
      options: ["80", "86", "92", "94"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 455,
      text: "Какое число следующее?\n3, 8, 18, 38, 78, ?",
      options: ["148", "150", "152", "158"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 456,
      text: "Какое число следующее?\n1, 2, 5, 14, 41, ?",
      options: ["112", "114", "116", "122"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 457,
      text: "Какое число следующее?\n4, 7, 13, 25, 49, ?",
      options: ["95", "96", "97", "98"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 458,
      text: "Какое число следующее?\n5, 9, 17, 33, 65, ?",
      options: ["125", "127", "129", "131"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 459,
      text: "Какое число следующее?\n2, 6, 14, 30, 62, ?",
      options: ["120", "122", "124", "126"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 460,
      text: "Какое число следующее?\n3, 9, 27, 81, 243, ?",
      options: ["486", "580", "629", "729"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 461,
      text: "Какое число следующее?\n1, 3, 4, 8, 15, 27, ?",
      options: ["40", "45", "50", "55"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 462,
      text: "Какое число следующее?\n2, 4, 12, 48, 240, ?",
      options: ["960", "1200", "1440", "1680"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 463,
      text: "Какое число следующее?\n1, 5, 13, 29, 61, ?",
      options: ["115", "120", "125", "130"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 464,
      text: "Какое число следующее?\n3, 4, 6, 10, 18, ?",
      options: ["30", "32", "34", "36"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 465,
      text: "Какое число следующее?\n2, 3, 8, 27, 112, ?",
      options: ["500", "525", "545", "565"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 466,
      text: "Какое число следующее?\n1, 2, 6, 24, 120, ?",
      options: ["240", "360", "480", "720"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 467,
      text: "Какое число следующее?\n4, 5, 9, 18, 34, ?",
      options: ["55", "56", "57", "59"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 468,
      text: "Какое число следующее?\n7, 14, 28, 56, 112, ?",
      options: ["214", "216", "218", "224"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 469,
      text: "Какое число следующее?\n1, 8, 9, 64, 25, ?",
      options: ["36", "48", "64", "216"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 470,
      text: "Какое число следующее?\n2, 10, 30, 68, 130, ?",
      options: ["200", "210", "220", "222"],
      correctAnswerIndex: 3,
      category: "ЛОГИКА",
    ),
    Question(
      id: 471,
      text: "Какое число следующее?\n3, 12, 27, 48, 75, ?",
      options: ["98", "100", "108", "112"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    Question(
      id: 472,
      text: "Какое число следующее?\n5, 6, 10, 19, 35, ?",
      options: ["50", "55", "60", "65"],
      correctAnswerIndex: 2,
      category: "ЛОГИКА",
    ),
    // ========== НОВЫЕ ВОПРОСЫ МАТЕМАТИКА (50) ==========
    Question(
      id: 473,
      text: "Сколько будет 123 + 456?",
      options: ["569", "579", "589", "599"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 474,
      text: "Сколько будет 789 - 345?",
      options: ["444", "445", "446", "447"],
      correctAnswerIndex: 0,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 475,
      text: "Сколько будет 25 × 25?",
      options: ["525", "575", "600", "625"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 476,
      text: "Сколько будет 144 ÷ 12?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 477,
      text: "Сколько будет 15% от 300?",
      options: ["35", "40", "45", "50"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 478,
      text: "Чему равен квадрат числа 15?",
      options: ["200", "215", "220", "225"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 479,
      text: "Чему равен куб числа 6?",
      options: ["180", "196", "200", "216"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 480,
      text: "Сколько будет 7 × 12?",
      options: ["74", "78", "82", "84"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 481,
      text: "Сколько будет 9 × 13?",
      options: ["107", "112", "117", "122"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 482,
      text: "Сколько будет 8 × 15?",
      options: ["110", "115", "120", "125"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 483,
      text: "Сколько будет 11 × 11?",
      options: ["111", "121", "131", "141"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 484,
      text: "Сколько будет 12 × 12?",
      options: ["124", "134", "144", "154"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 485,
      text: "Сколько будет 13 × 13?",
      options: ["149", "159", "169", "179"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 486,
      text: "Сколько будет 14 × 14?",
      options: ["176", "186", "196", "206"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 487,
      text: "Сколько будет 16 × 16?",
      options: ["246", "256", "266", "276"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 488,
      text: "Сколько будет 17 × 17?",
      options: ["269", "279", "289", "299"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 489,
      text: "Сколько будет 18 × 18?",
      options: ["314", "324", "334", "344"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 490,
      text: "Сколько будет 19 × 19?",
      options: ["341", "351", "361", "371"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 491,
      text: "Сколько будет 20 × 20?",
      options: ["200", "300", "400", "500"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 492,
      text: "Сколько будет 21 × 21?",
      options: ["421", "431", "441", "451"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 493,
      text: "Сколько будет 22 × 22?",
      options: ["464", "474", "484", "494"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 494,
      text: "Сколько будет 23 × 23?",
      options: ["489", "499", "509", "529"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 495,
      text: "Сколько будет 24 × 24?",
      options: ["556", "566", "576", "586"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 496,
      text: "Сколько будет 25 × 25?",
      options: ["575", "600", "615", "625"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 497,
      text: "Чему равен корень из 169?",
      options: ["11", "12", "13", "14"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 498,
      text: "Чему равен корень из 196?",
      options: ["12", "13", "14", "15"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 499,
      text: "Чему равен корень из 225?",
      options: ["13", "14", "15", "16"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 500,
      text: "Чему равен корень из 256?",
      options: ["14", "15", "16", "17"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 501,
      text: "Чему равен корень из 289?",
      options: ["15", "16", "17", "18"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 502,
      text: "Чему равен корень из 324?",
      options: ["16", "17", "18", "19"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 503,
      text: "Чему равен корень из 361?",
      options: ["17", "18", "19", "20"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 504,
      text: "Чему равен корень из 400?",
      options: ["18", "19", "20", "21"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 505,
      text: "Сколько будет 2 в 10 степени?",
      options: ["512", "724", "848", "1024"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 506,
      text: "Сколько будет 3 в 5 степени?",
      options: ["225", "235", "243", "253"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 507,
      text: "Сколько будет 5 в 4 степени?",
      options: ["575", "600", "615", "625"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 508,
      text: "Сколько будет 6 в 3 степени?",
      options: ["196", "206", "210", "216"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 509,
      text: "Сколько будет 7 в 3 степени?",
      options: ["323", "333", "343", "353"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 510,
      text: "Сколько будет 8 в 3 степени?",
      options: ["492", "502", "512", "522"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 511,
      text: "Сколько будет 9 в 3 степени?",
      options: ["719", "721", "729", "739"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 512,
      text: "Сколько будет 10 в 4 степени?",
      options: ["1000", "10000", "100000", "1000000"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 513,
      text: "Чему равен периметр прямоугольника со сторонами 5 и 7 см?",
      options: ["20 см", "24 см", "26 см", "30 см"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 514,
      text: "Чему равна площадь прямоугольника со сторонами 6 и 8 см?",
      options: ["42 см²", "44 см²", "46 см²", "48 см²"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 515,
      text: "Чему равен периметр треугольника со сторонами 3, 4 и 5 см?",
      options: ["10 см", "11 см", "12 см", "13 см"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 516,
      text: "Сколько минут в 3 часах?",
      options: ["120", "150", "160", "180"],
      correctAnswerIndex: 3,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 517,
      text: "Сколько секунд в 5 минутах?",
      options: ["200", "250", "300", "350"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 518,
      text: "Сколько часов в 3 сутках?",
      options: ["48", "60", "72", "84"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 519,
      text: "Сколько дней в 5 неделях?",
      options: ["30", "35", "40", "45"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 520,
      text: "Сколько месяцев в 5 годах?",
      options: ["50", "55", "60", "65"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 521,
      text: "Сколько граммов в 3 килограммах?",
      options: ["300", "3000", "30000", "300000"],
      correctAnswerIndex: 1,
      category: "МАТЕМАТИКА",
    ),
    Question(
      id: 522,
      text: "Сколько миллиметров в 5 сантиметрах?",
      options: ["5", "10", "50", "500"],
      correctAnswerIndex: 2,
      category: "МАТЕМАТИКА",
    ),
    // ========== НОВЫЕ ВОПРОСЫ ВНИМАНИЕ (40) ==========
    Question(
      id: 523,
      text: "Какое слово написано с ошибкой?",
      options: ["Ровесник", "Сверстник", "Яростник", "Чувство"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 524,
      text: "Какое слово написано с ошибкой?",
      options: ["Счастливый", "Счастье", "Сщет", "Счет"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 525,
      text: "Какое слово написано с ошибкой?",
      options: ["Терраса", "Территория", "Террор", "Тераса"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 526,
      text: "Какое слово написано с ошибкой?",
      options: ["Футбол", "Волейбол", "Баскетбол", "Тенис"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 527,
      text: "Какое слово написано с ошибкой?",
      options: ["Хоккей", "Хоккеист", "Хокей", "Хоккейный"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 528,
      text: "Какое слово написано с ошибкой?",
      options: ["Цыган", "Циган", "Цыпленок", "Цифра"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 529,
      text: "Какое слово написано с ошибкой?",
      options: ["Чересчур", "Чересчурный", "Чересчурно", "Чересчурно"],
      correctAnswerIndex: 0,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 530,
      text: "Какое слово написано с ошибкой?",
      options: ["Шоссе", "Шоссейный", "Шосе", "Шоссейка"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 531,
      text: "Какое слово написано с ошибкой?",
      options: ["Экспресс", "Экспрессивный", "Экспрес", "Экспрессо"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 532,
      text: "Какое слово написано с ошибкой?",
      options: ["Юный", "Юннат", "Юность", "Юннатка"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 533,
      text: "Сколько букв 'о' в слове 'обороноспособность'?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 534,
      text: "Сколько букв 'а' в слове 'параллелограмм'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 535,
      text: "Сколько букв 'л' в слове 'аллюминиевый'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 536,
      text: "Сколько букв 'п' в слове 'аппаратура'?",
      options: ["1", "2", "3", "4"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 537,
      text: "Сколько букв 'р' в слове 'корреспондент'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 538,
      text: "Сколько букв 'с' в слове 'искусство'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 539,
      text: "Сколько букв 'т' в слове 'аттестат'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 540,
      text: "Сколько согласных букв в слове 'взгляд'?",
      options: ["4", "5", "6", "7"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 541,
      text: "Сколько гласных букв в слове 'аэроплан'?",
      options: ["3", "4", "5", "6"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 542,
      text: "Сколько звуков в слове 'ель'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 543,
      text: "Сколько звуков в слове 'юла'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 544,
      text: "Сколько звуков в слове 'маяк'?",
      options: ["3", "4", "5", "6"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 545,
      text: "Сколько звуков в слове 'поезд'?",
      options: ["4", "5", "6", "7"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 546,
      text: "Сколько звуков в слове 'съезд'?",
      options: ["4", "5", "6", "7"],
      correctAnswerIndex: 1,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 547,
      text: "Какое число пропущено: 2, 4, 8, 16, ?, 64?",
      options: ["24", "28", "30", "32"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 548,
      text: "Какое число пропущено: 3, 6, 9, ?, 15, 18?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 549,
      text: "Какое число пропущено: 5, 10, 20, 40, ?, 160?",
      options: ["60", "70", "80", "90"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 550,
      text: "Какое число пропущено: 1, 4, 9, 16, ?, 36?",
      options: ["20", "22", "23", "25"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 551,
      text: "Какое число пропущено: 2, 5, 10, 17, ?, 37?",
      options: ["20", "22", "24", "26"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 552,
      text: "Какое число пропущено: 7, 14, 21, 28, ?, 42?",
      options: ["32", "33", "34", "35"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 553,
      text: "Какое число пропущено: 11, 22, 33, 44, ?, 66?",
      options: ["45", "50", "55", "60"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 554,
      text: "Какое число пропущено: 1, 3, 6, 10, 15, ?, 28?",
      options: ["18", "19", "20", "21"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 555,
      text: "Какое число пропущено: 2, 6, 12, 20, 30, ?, 56?",
      options: ["40", "41", "42", "43"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 556,
      text: "Какое число пропущено: 3, 8, 15, 24, 35, ?, 63?",
      options: ["44", "45", "46", "48"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 557,
      text: "Какое число пропущено: 4, 9, 16, 25, 36, ?, 64?",
      options: ["45", "47", "48", "49"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 558,
      text: "Какое число пропущено: 5, 8, 13, 21, 34, ?, 89?",
      options: ["45", "47", "50", "55"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 559,
      text: "Какое число пропущено: 1, 2, 3, 5, 8, 13, ?, 34?",
      options: ["15", "18", "21", "24"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 560,
      text: "Какое число пропущено: 2, 3, 5, 7, 11, 13, ?, 19?",
      options: ["14", "15", "16", "17"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 561,
      text: "Какое число пропущено: 10, 20, 30, 50, 80, 130, ?",
      options: ["160", "180", "190", "210"],
      correctAnswerIndex: 3,
      category: "ВНИМАНИЕ",
    ),
    Question(
      id: 562,
      text: "Какое число пропущено: 1, 8, 27, 64, 125, ?",
      options: ["196", "206", "216", "226"],
      correctAnswerIndex: 2,
      category: "ВНИМАНИЕ",
    ),
    // ========== НОВЫЕ ВОПРОСЫ РЕАКЦИЯ (38) ==========
    Question(
      id: 563,
      text: "Какой цвет получится при смешивании красного и синего?",
      options: ["Зелёный", "Фиолетовый", "Оранжевый", "Коричневый"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 564,
      text: "Какой цвет получится при смешивании жёлтого и синего?",
      options: ["Зелёный", "Фиолетовый", "Оранжевый", "Коричневый"],
      correctAnswerIndex: 0,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 565,
      text: "Какой цвет получится при смешивании красного и жёлтого?",
      options: ["Зелёный", "Фиолетовый", "Оранжевый", "Коричневый"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 566,
      text: "Какой цвет получится при смешивании белого и чёрного?",
      options: ["Серый", "Коричневый", "Бежевый", "Синий"],
      correctAnswerIndex: 0,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 567,
      text: "Сколько пальцев на двух руках?",
      options: ["5", "8", "10", "12"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 568,
      text: "Сколько месяцев в году?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 569,
      text: "Сколько дней в неделе?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 570,
      text: "Сколько времён года?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 571,
      text: "Сколько сторон у квадрата?",
      options: ["3", "4", "5", "6"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 572,
      text: "Сколько углов у треугольника?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 573,
      text: "Сколько нулей в числе сто?",
      options: ["1", "2", "3", "4"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 574,
      text: "Сколько нулей в числе тысяча?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 575,
      text: "Какая цифра стоит после 5?",
      options: ["4", "5", "6", "7"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 576,
      text: "Какая цифра стоит перед 3?",
      options: ["1", "2", "3", "4"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 577,
      text: "Сколько будет 2 + 2?",
      options: ["3", "4", "5", "6"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 578,
      text: "Сколько будет 3 + 3?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 579,
      text: "Сколько будет 4 + 4?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 580,
      text: "Сколько будет 5 + 5?",
      options: ["9", "10", "11", "12"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 581,
      text: "Сколько будет 6 + 6?",
      options: ["10", "11", "12", "13"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 582,
      text: "Сколько будет 7 + 7?",
      options: ["12", "13", "14", "15"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 583,
      text: "Сколько будет 8 + 8?",
      options: ["14", "15", "16", "17"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 584,
      text: "Сколько будет 9 + 9?",
      options: ["16", "17", "18", "19"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 585,
      text: "Сколько будет 10 + 10?",
      options: ["15", "18", "20", "22"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 586,
      text: "Какой день следует за субботой?",
      options: ["Пятница", "Воскресенье", "Понедельник", "Вторник"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 587,
      text: "Какой месяц следует за январем?",
      options: ["Декабрь", "Февраль", "Март", "Апрель"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 588,
      text: "Какой месяц перед мартом?",
      options: ["Январь", "Февраль", "Апрель", "Май"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 589,
      text: "Какое время года после осени?",
      options: ["Весна", "Лето", "Зима", "Осень"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 590,
      text: "Сколько букв в слове 'кот'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 591,
      text: "Сколько букв в слове 'собака'?",
      options: ["4", "5", "6", "7"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 592,
      text: "Сколько букв в слове 'корова'?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 593,
      text: "Сколько букв в слове 'молоко'?",
      options: ["5", "6", "7", "8"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 594,
      text: "Сколько слогов в слове 'машина'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 595,
      text: "Сколько слогов в слове 'телефон'?",
      options: ["2", "3", "4", "5"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 596,
      text: "Что больше: 5 или 8?",
      options: ["5", "8", "Одинаково", "Нельзя сравнить"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 597,
      text: "Что меньше: 3 или 7?",
      options: ["3", "7", "Одинаково", "Нельзя сравнить"],
      correctAnswerIndex: 0,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 598,
      text: "Сколько будет 10 - 3?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 1,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 599,
      text: "Сколько будет 15 - 7?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
    Question(
      id: 600,
      text: "Сколько будет 20 - 12?",
      options: ["6", "7", "8", "9"],
      correctAnswerIndex: 2,
      category: "РЕАКЦИЯ",
    ),
  ];

  late Question _currentQuestion;

  @override
  void initState() {
    super.initState();

    _usedQuestionIds = widget.usedQuestions?.map((q) => q.id).toList() ?? [];

    _availableQuestions =
        _allQuestions.where((q) => !_usedQuestionIds.contains(q.id)).toList();

    if (_availableQuestions.isNotEmpty) {
      _currentQuestion =
          _availableQuestions[Random().nextInt(_availableQuestions.length)];
      _usedQuestionIds.add(_currentQuestion.id);
    } else {
      _currentQuestion = _allQuestions[Random().nextInt(_allQuestions.length)];
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
        if (!_answered) {
          _handleAnswer(-1);
        }
      }
    });
  }

  void _handleAnswer(int answerIndex) async {
    if (_answered) return;

    _timer.cancel();
    _answered = true;
    _selectedAnswer = answerIndex;

    final bool isCorrect = answerIndex == _currentQuestion.correctAnswerIndex;

    if (isCorrect) {
      gameSession.addCorrectAnswer();
      await UserManager
          .resetErrorStreak(); // Сбрасываем ошибки при правильном ответе
    } else {
      await UserManager.incrementErrorStreak(); // Увеличиваем счетчик ошибок
    }

    Future.delayed(const Duration(seconds: 1), () {
      if (isCorrect) {
        if (widget.questionIndex < 10) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => QuestionScreen(
                questionIndex: widget.questionIndex + 1,
                usedQuestions: _allQuestions
                    .where((q) => _usedQuestionIds.contains(q.id))
                    .toList(),
              ),
            ),
          );
        } else {
          StreakManager.checkAndUpdateStreak();
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const ResultScreen()),
          );
        }
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ExerciseScreen(
              nextQuestionIndex: widget.questionIndex + 1,
              isLastQuestion: widget.questionIndex == 10,
              usedQuestions: _allQuestions
                  .where((q) => _usedQuestionIds.contains(q.id))
                  .toList(),
            ),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () {
                      Navigator.pop(context);
                    },
                  ),
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.purple, Color(0xFF8A2BE2)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Q${widget.questionIndex}/10',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: _secondsRemaining <= 5
                              ? Colors.red
                              : Colors.purple,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _secondsRemaining <= 5
                                ? Colors.red
                                : Colors.purple,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          '$_secondsRemaining',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.purple, Color(0xFF8A2BE2)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withAlpha(100),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      '${gameSession.totalPoints}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: _getCategoryColor(_currentQuestion.category),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _getCategoryColor(_currentQuestion.category),
                    width: 2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.category, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      _currentQuestion.category,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentQuestion.text,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ..._currentQuestion.options.asMap().entries.map((entry) {
                        final int index = entry.key;
                        final String option = entry.value;
                        final bool isSelected = _selectedAnswer == index;
                        final bool isCorrect =
                            index == _currentQuestion.correctAnswerIndex;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 15),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _handleAnswer(index),
                              borderRadius: BorderRadius.circular(20),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  gradient: _answered
                                      ? (isCorrect
                                          ? const LinearGradient(
                                              colors: [
                                                Colors.green,
                                                Colors.lightGreen
                                              ],
                                            )
                                          : (isSelected
                                              ? const LinearGradient(
                                                  colors: [
                                                    Colors.red,
                                                    Colors.orange
                                                  ],
                                                )
                                              : const LinearGradient(
                                                  colors: [
                                                    Colors.white,
                                                    Colors.white
                                                  ],
                                                )))
                                      : const LinearGradient(
                                          colors: [Colors.white, Colors.white],
                                        ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: _answered
                                        ? (isCorrect
                                            ? Colors.green
                                            : (isSelected
                                                ? Colors.red
                                                : Colors.purple))
                                        : Colors.purple,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.grey.withOpacity(0.2),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 45,
                                      height: 45,
                                      decoration: BoxDecoration(
                                        gradient: _answered
                                            ? (isCorrect
                                                ? const LinearGradient(
                                                    colors: [
                                                      Colors.green,
                                                      Colors.lightGreen
                                                    ],
                                                  )
                                                : (isSelected
                                                    ? const LinearGradient(
                                                        colors: [
                                                          Colors.red,
                                                          Colors.orange
                                                        ],
                                                      )
                                                    : const LinearGradient(
                                                        colors: [
                                                          Colors.purple,
                                                          Color(0xFF8A2BE2)
                                                        ],
                                                      )))
                                            : const LinearGradient(
                                                colors: [
                                                  Colors.purple,
                                                  Color(0xFF8A2BE2)
                                                ],
                                              ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Center(
                                        child: Text(
                                          String.fromCharCode(65 + index),
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 15),
                                    Expanded(
                                      child: Text(
                                        option,
                                        style: TextStyle(
                                          fontSize: 17,
                                          color: _answered && isCorrect
                                              ? Colors.green
                                              : Colors.black,
                                          fontWeight: _answered && isCorrect
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ),
                                    if (_answered && isCorrect)
                                      const Icon(Icons.check_circle,
                                          color: Colors.green, size: 28),
                                    if (_answered && isSelected && !isCorrect)
                                      const Icon(Icons.cancel,
                                          color: Colors.red, size: 28),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    if (category.contains('ЛОГИКА')) return Colors.purple;
    if (category.contains('МАТЕМАТИКА')) return Colors.blue;
    if (category.contains('ВНИМАНИЕ')) return Colors.orange;
    if (category.contains('ОБЩИЕ ЗНАНИЯ')) return Colors.green;
    return Colors.purple;
  }
}

// ========== ЭКРАН УПРАЖНЕНИЙ ==========

class ExerciseScreen extends StatefulWidget {
  final int nextQuestionIndex;
  final bool isLastQuestion;
  final List<Question>? usedQuestions;

  const ExerciseScreen({
    super.key,
    required this.nextQuestionIndex,
    required this.isLastQuestion,
    this.usedQuestions,
  });

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  late Timer _timer;
  int _secondsRemaining = 30;
  int _currentSet = 0;
  int _repsInCurrentSet = 0;
  bool _isActive = false;
  int _currentExerciseIndex = 0;
  int _totalReps = 0;
  List<int> _sets = [];
  late Exercise _currentExercise;

  List<Exercise> _exercises = [];

  @override
  void initState() {
    super.initState();
    _loadExercises();
  }

  Future<void> _loadExercises() async {
    bool hasBar = await UserManager.getHasPullUpBar();
    List<Exercise> availableExercises = [];

    // Отжимания всегда доступны
    int pushUpsReps = await LevelCalculator.calculateRepsWithError('Отжимания');
    bool canAddPushUps =
        await UserManager.canAddExercise('Отжимания', pushUpsReps);
    if (canAddPushUps) {
      List<int> pushUpsSets = LevelCalculator.splitIntoSets(pushUpsReps);
      availableExercises.add(Exercise(
        name: "ОТЖИМАНИЯ",
        description: "Держите спину ровно, локти под 45°",
        reps: pushUpsReps,
        timeSeconds: 30,
        icon: "💪",
        color: Colors.purple,
        sets: pushUpsSets,
      ));
    }

    // Приседания всегда доступны
    int squatsReps = await LevelCalculator.calculateRepsWithError('Приседания');
    bool canAddSquats =
        await UserManager.canAddExercise('Приседания', squatsReps);
    if (canAddSquats) {
      List<int> squatsSets = LevelCalculator.splitIntoSets(squatsReps);
      availableExercises.add(Exercise(
        name: "ПРИСЕДАНИЯ",
        description: "Держите спину ровно, вес на пятках",
        reps: squatsReps,
        timeSeconds: 30,
        icon: "🏋️",
        color: const Color(0xFF8A2BE2),
        sets: squatsSets,
      ));
    }

    // Подтягивания только если есть турник
    if (hasBar) {
      int pullUpsReps =
          await LevelCalculator.calculateRepsWithError('Подтягивания');
      bool canAddPullUps =
          await UserManager.canAddExercise('Подтягивания', pullUpsReps);
      if (canAddPullUps) {
        List<int> pullUpsSets = LevelCalculator.splitIntoSets(pullUpsReps);
        availableExercises.add(Exercise(
          name: "ПОДТЯГИВАНИЯ",
          description: "Хват сверху, подбородок выше перекладины",
          reps: pullUpsReps,
          timeSeconds: 30,
          icon: "🤸",
          color: Colors.orange,
          sets: pullUpsSets,
        ));
      }
    }

    if (availableExercises.isEmpty) {
      // Если ничего нельзя добавить, показываем сообщение
      if (!mounted) return;
      Navigator.pop(context);
      return;
    }

    setState(() {
      _exercises = availableExercises;
      _currentExerciseIndex = Random().nextInt(_exercises.length);
      _currentExercise = _exercises[_currentExerciseIndex];
      _sets = _currentExercise.sets;
      _totalReps = _sets.isNotEmpty ? _sets[0] : 0;
      _secondsRemaining = _currentExercise.timeSeconds;
    });

    _startTimer();
  }

  void _startTimer() {
    _isActive = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
        _completeExercise();
      }
    });
  }

  void _stopTimer() {
    _timer.cancel();
    _isActive = false;
  }

  void _incrementRep() async {
    if (_repsInCurrentSet < _totalReps) {
      setState(() {
        _repsInCurrentSet++;
      });

      if (_repsInCurrentSet >= _totalReps) {
        // Текущий подход завершён
        await UserManager.addSessionReps(
            _currentExercise.name, _repsInCurrentSet);

        if (_currentSet < _sets.length - 1) {
          // Переход к следующему подходу
          setState(() {
            _currentSet++;
            _repsInCurrentSet = 0;
            _totalReps = _sets[_currentSet];
          });
        } else {
          // Все подходы завершены
          _stopTimer();
          _completeExercise();
        }
      }
    }
  }

  void _completeExercise() {
    _stopTimer();
    gameSession.addExerciseCompleted();
    StreakManager.addExercises(1);

    Future.delayed(const Duration(seconds: 1), () {
      if (widget.isLastQuestion) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const ResultScreen()),
          (route) => false,
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => QuestionScreen(
              questionIndex: widget.nextQuestionIndex,
              usedQuestions: widget.usedQuestions,
            ),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    if (_isActive) {
      _timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_exercises.isEmpty) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: Colors.black, size: 28),
                      onPressed: () {
                        _completeExercise();
                      },
                    ),
                    Expanded(
                      child: Center(
                        child: Column(
                          children: [
                            const Text(
                              'EXERCISE TIME!',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              'Подход ${_currentSet + 1}/${_sets.length}',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.purple[600],
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _currentExercise.color,
                        Color.lerp(_currentExercise.color, Colors.white, 0.3)!,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: _currentExercise.color, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: _currentExercise.color.withAlpha(100),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        _currentExercise.icon,
                        style: const TextStyle(fontSize: 70),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _currentExercise.name,
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        _currentExercise.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        const Text(
                          'REPS',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 140,
                              height: 140,
                              child: CircularProgressIndicator(
                                value: _repsInCurrentSet / _totalReps,
                                strokeWidth: 12,
                                backgroundColor: Colors.grey[200],
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    _currentExercise.color),
                              ),
                            ),
                            Column(
                              children: [
                                Text(
                                  '$_repsInCurrentSet/$_totalReps',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'reps',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        const Text(
                          'TIMER',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.purple, Color(0xFF8A2BE2)],
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.purple.withAlpha(100),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$_secondsRemaining',
                                  style: const TextStyle(
                                    fontSize: 42,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  'seconds',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _incrementRep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentExercise.color,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    minimumSize: const Size(200, 60),
                    elevation: 10,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add, size: 28),
                      const SizedBox(width: 10),
                      Text(
                        _repsInCurrentSet < _totalReps
                            ? 'ADD REP'
                            : (_currentSet < _sets.length - 1
                                ? 'NEXT SET'
                                : 'COMPLETE'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ========== ЭКРАН РЕЗУЛЬТАТОВ ==========

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final int correctAnswers = gameSession.correctAnswers;
    final int exercisesCompleted = gameSession.exercisesCompleted;
    final int totalPoints = gameSession.totalPoints;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple, Color(0xFF8A2BE2)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple,
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.emoji_events,
                    color: Colors.white,
                    size: 80,
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  'SESSION COMPLETE!',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    letterSpacing: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                const Text(
                  'You did a great job combining\nbrain exercises with physical activity!',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 50),
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: Colors.purple,
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withAlpha(30),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Questions answered:',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            '$correctAnswers/10',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: correctAnswers == 10
                                  ? Colors.green
                                  : Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Exercises completed:',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            '$exercisesCompleted',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: exercisesCompleted > 0
                                  ? Colors.orange
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 15),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total points:',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            '$totalPoints',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.purple,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () {
                    gameSession.reset();
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const HomeScreen()),
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    minimumSize: const Size(double.infinity, 60),
                    elevation: 10,
                  ),
                  child: const Text(
                    'BACK TO HOME',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ========== ЭКРАН НАСТРОЕК ==========
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _userName = '';
  bool _isDarkMode = false;
  int _pushUps = 10;
  int _pullUps = 5;
  int _squats = 15;
  bool _hasPullUpBar = true;
  bool _isLoading = true;

  final List<String> pushUpsOptions = [
    '0–5',
    '6–10',
    '11–20',
    '21–35',
    '36–50',
    '50+'
  ];

  final List<int> pushUpsValues = [5, 10, 20, 35, 50, 60];

  final List<String> pullUpsOptions = [
    '0',
    '1–3',
    '4–7',
    '8–12',
    '13–20',
    '20+'
  ];

  final List<int> pullUpsValues = [0, 3, 7, 12, 20, 25];

  final List<String> squatsOptions = [
    '0–10',
    '11–20',
    '21–35',
    '36–60',
    '61–80',
    '80+'
  ];

  final List<int> squatsValues = [10, 20, 35, 60, 80, 100];

  int _selectedPushUps = 2; // По умолчанию 11-20
  int _selectedPullUps = 2; // По умолчанию 4-7
  int _selectedSquats = 2; // По умолчанию 21-35

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final name = await UserNameManager.getUserName();
    final hasBar = await UserManager.getHasPullUpBar();
    final maxes = await UserManager.getUserMaxes();

    // Конвертируем значения в индексы
    int pushIndex = 2; // По умолчанию
    for (int i = 0; i < pushUpsValues.length; i++) {
      if (maxes['pushUps']! <= pushUpsValues[i]) {
        pushIndex = i;
        break;
      }
    }

    int pullIndex = 2;
    for (int i = 0; i < pullUpsValues.length; i++) {
      if (maxes['pullUps']! <= pullUpsValues[i]) {
        pullIndex = i;
        break;
      }
    }

    int squatIndex = 2;
    for (int i = 0; i < squatsValues.length; i++) {
      if (maxes['squats']! <= squatsValues[i]) {
        squatIndex = i;
        break;
      }
    }

    setState(() {
      _userName = name;

      _hasPullUpBar = hasBar;
      _selectedPushUps = pushIndex;
      _selectedPullUps = pullIndex;
      _selectedSquats = squatIndex;
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    // Сохраняем имя
    await UserNameManager.saveUserName(_userName);

    // Сохраняем данные анкеты
    await UserManager.saveQuestionnaireData(
      pushUps: pushUpsValues[_selectedPushUps],
      pullUps: pullUpsValues[_selectedPullUps],
      squats: squatsValues[_selectedSquats],
      hasBar: _hasPullUpBar,
    );

    if (!mounted) return;

    // Возвращаем результат с указанием, что тема изменена
    Navigator.pop(context, true);
  }

  Future<void> _resetProgress() async {
    // Показываем диалог подтверждения
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Сбросить прогресс?'),
          content:
              const Text('Это действие удалит всю историю тренировок и streak. '
                  'Данные анкеты останутся.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () async {
                await resetAllProgress();
                if (!mounted) return;
                Navigator.pop(context); // Закрыть диалог
                Navigator.pop(context, true); // Закрыть настройки

                // Показываем сообщение
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Прогресс сброшен'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Сбросить'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _saveSettings,
            child: const Text(
              'Сохранить',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Раздел: Профиль
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.person, color: Colors.purple),
                      const SizedBox(width: 8),
                      const Text(
                        'Профиль',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(),
                  TextFormField(
                    initialValue: _userName,
                    decoration: const InputDecoration(
                      labelText: 'Имя',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    onChanged: (value) {
                      _userName = value;
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          const SizedBox(height: 16),

          // Раздел: Физическая форма
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.fitness_center, color: Colors.purple),
                      const SizedBox(width: 8),
                      const Text(
                        'Физическая форма',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(),

                  // Отжимания
                  const Text(
                    'Отжимания (макс)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: _selectedPushUps,
                    items: List.generate(pushUpsOptions.length, (index) {
                      return DropdownMenuItem(
                        value: index,
                        child: Text(pushUpsOptions[index]),
                      );
                    }),
                    onChanged: (value) {
                      setState(() {
                        _selectedPushUps = value!;
                      });
                    },
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Подтягивания
                  const Text(
                    'Подтягивания (макс)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: _selectedPullUps,
                    items: List.generate(pullUpsOptions.length, (index) {
                      return DropdownMenuItem(
                        value: index,
                        child: Text(pullUpsOptions[index]),
                      );
                    }),
                    onChanged: (value) {
                      setState(() {
                        _selectedPullUps = value!;
                      });
                    },
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Приседания
                  const Text(
                    'Приседания (макс)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    value: _selectedSquats,
                    items: List.generate(squatsOptions.length, (index) {
                      return DropdownMenuItem(
                        value: index,
                        child: Text(squatsOptions[index]),
                      );
                    }),
                    onChanged: (value) {
                      setState(() {
                        _selectedSquats = value!;
                      });
                    },
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Наличие турника
                  SwitchListTile(
                    title: const Text('Есть турник'),
                    subtitle: const Text('Доступны подтягивания'),
                    value: _hasPullUpBar,
                    activeColor: Colors.purple,
                    onChanged: (value) {
                      setState(() {
                        _hasPullUpBar = value;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Раздел: Данные
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.data_usage, color: Colors.purple),
                      const SizedBox(width: 8),
                      const Text(
                        'Управление данными',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(),
                  ListTile(
                    leading:
                        const Icon(Icons.delete_forever, color: Colors.red),
                    title: const Text(
                      'Сбросить прогресс',
                      style: TextStyle(color: Colors.red),
                    ),
                    subtitle: const Text(
                      'Удалить историю тренировок и streak',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: _resetProgress,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Версия приложения
          const Center(
            child: Text(
              'Mind & Move v1.0.0',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ========== ОСНОВНОЕ ПРИЛОЖЕНИЕ ==========
// ========== ОСНОВНОЕ ПРИЛОЖЕНИЕ ==========
// ========== ОСНОВНОЕ ПРИЛОЖЕНИЕ ==========
class MindMoveApp extends StatelessWidget {
  const MindMoveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mind & Move',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
