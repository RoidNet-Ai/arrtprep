// Screenshot generator. Run with:
//   flutter test test/screenshot_test.dart --update-goldens
// Goldens land in test/screenshots/*.png and are uploaded by CI.
// NOT part of the default test run (goldens are generated, not compared).

import 'dart:convert';
import 'dart:io';

import 'package:arrtprep/core/l10n/strings.dart';
import 'package:arrtprep/features/exam/exam_page.dart';
import 'package:arrtprep/features/home/home_page.dart';
import 'package:arrtprep/features/quiz/quiz_page.dart';
import 'package:arrtprep/features/quiz/session.dart';
import 'package:arrtprep/features/stats/stats_page.dart';
import 'package:arrtprep/features/practice/practice_page.dart';
import 'package:arrtprep/features/search/search_page.dart';
import 'package:arrtprep/features/settings/settings_page.dart';
import 'package:arrtprep/core/models/question.dart';
import 'package:arrtprep/core/data/question_repository.dart';
import 'package:arrtprep/core/state/app_state.dart';
import 'package:arrtprep/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFonts() async {
  Future<ByteData> b(String path) =>
      Future.value(File(path).readAsBytesSync().buffer.asByteData());
  final roboto = FontLoader('Roboto')
    ..addFont(b('test/fonts/Roboto-Regular.ttf'))
    ..addFont(b('test/fonts/Roboto-Medium.ttf'))
    ..addFont(b('test/fonts/Roboto-Bold.ttf'));
  await roboto.load();
  final naskh = FontLoader('NotoNaskh')
    ..addFont(b('test/fonts/NotoNaskhArabic-Regular.ttf'))
    ..addFont(b('test/fonts/NotoNaskhArabic-Bold.ttf'));
  await naskh.load();
  final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l = FontLoader('MaterialIcons')
      ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
    await l.load();
  }
}

ThemeData _withArabic(ThemeData t) => t.copyWith(
    textTheme: t.textTheme.apply(fontFamilyFallback: const ['NotoNaskh']));

String _lang = 'en';
Brightness _bright = Brightness.light;

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs,
) async {
  // Phone logical size (390x844 dp) at 3x so store-frame text reads
  // like a real phone, not a tablet.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _withArabic(AppTheme.build(_bright)),
        locale: Locale(_lang),
        supportedLocales: const [Locale('en'), Locale('es'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: child,
      ),
    ),
  );
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 100));
}


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate store screenshots', (tester) async {
    await _loadFonts();
    // Seed realistic progress so the home screenshot shows a live app.
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final demoAttempts = <String, int>{'image-001': 1, 'patient-001': 1, 'procedures-001': 1, 'safety-001': 1, 'image-002': 1, 'patient-002': 1, 'procedures-002': 1, 'safety-002': 1, 'image-003': 1, 'patient-003': 1, 'procedures-003': 1, 'safety-003': 1, 'image-004': 1, 'patient-004': 1, 'procedures-004': 1, 'safety-004': 1, 'image-005': 1, 'patient-005': 1, 'procedures-005': 1, 'safety-005': 1, 'image-006': 1, 'patient-006': 1, 'procedures-006': 1, 'safety-006': 1, 'image-007': 1, 'patient-007': 1};
    final demoCorrect = <String, int>{'image-001': 1, 'patient-001': 1, 'procedures-001': 1, 'safety-001': 1, 'image-002': 1, 'patient-002': 1, 'procedures-002': 1, 'safety-002': 1, 'image-003': 1, 'patient-003': 1, 'procedures-003': 1, 'safety-003': 1, 'image-004': 1, 'patient-004': 1, 'procedures-004': 1, 'safety-004': 1, 'image-005': 1, 'patient-005': 1, 'procedures-005': 1};
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'attempts': demoAttempts,
        'correct': demoCorrect,
        'missedStreak': {'procedures-007': 0, 'safety-007': 0},
        'bookmarks': <String>[],
        'exams': <dynamic>[
          {
            'categoryId': 'mixed',
            'correct': 42,
            'total': 50,
            'passed': true,
            'secondsUsed': 1500,
            'dateIso': today,
          },
        ],
        'daily': {today: 14},
        'themeCode': 'system',
        'dailyGoal': 20,
        'onboarded': true,
        'targetClass': 'A',
        'endorsements': <String>[],
        'disclaimerAccepted': true,
        'lastCategory': 'safety',
      }),
    });
    final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;

    final repo = QuestionRepository();
    final general = (await tester.runAsync(() => repo.questionsFor('safety')))!;
    final hazmat = (await tester.runAsync(() => repo.questionsFor('image')))!;

    Future<void> shot(String name) => expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('screenshots/$_lang/$name.png'),
        );

    Future<void> answered(List<Question> qs, String cat, bool right) async {
      final q = qs.first;
      final pick = right ? q.answerIndex : (q.answerIndex + 1) % q.choices.length;
      await tester.tap(find.text(q.choices[pick]));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
    }

    // Warm the question cache so the first screen renders loaded data.
    await _pumpScreen(tester, const HomePage(), prefs);
    await _pumpScreen(tester, const HomePage(), prefs);

    for (final lang in ['en', 'ar', 'es']) {
      _lang = lang;
      _bright = Brightness.light;
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('01_home');

      final qs = general.take(5).toList();
      final quiz = QuizConfig(
        title: Strings.debugTable[lang]!['cat_safety']!,
        questions: qs,
        mode: QuizMode.practice,
        categoryId: 'airway',
      );
      await _pumpScreen(tester, QuizPage(config: quiz), prefs);
      await answered(qs, 'safety', false);
      await shot('02_quiz');
      await _pumpScreen(tester, const ExamPage(), prefs);
      await shot('04_exam');
      await _pumpScreen(tester, const StatsPage(), prefs);
      await shot('05_stats');
      await _pumpScreen(tester, const PracticePage(), prefs);
      await shot('06_practice');

      _bright = Brightness.dark;
      final hq = hazmat.take(5).toList();
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: Strings.debugTable[lang]!['cat_image']!,
                  questions: hq,
                  mode: QuizMode.practice,
                  categoryId: 'cardiology')),
          prefs);
      await answered(hq, 'image', true);
      await shot('07_dark_quiz');
      await _pumpScreen(tester, const HomePage(), prefs);
      await shot('08_dark_home');

      _bright = Brightness.light;
      await _pumpScreen(tester, const SearchPage(), prefs);
      await tester.enterText(find.byType(TextField), 'radiation');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pumpAndSettle();
      await shot('09_search');
      await _pumpScreen(tester, const SettingsPage(), prefs);
      await shot('10_settings');

      final dq = general.skip(7).take(5).toList();
      await _pumpScreen(
          tester,
          QuizPage(
              config: QuizConfig(
                  title: Strings.debugTable[lang]!['cat_safety']!,
                  questions: dq,
                  mode: QuizMode.practice,
                  categoryId: 'daily')),
          prefs);
      await answered(dq, 'daily', true);
      await shot('11_daily');
    }
  });
}
