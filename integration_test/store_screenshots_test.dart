// Store screenshots: stages the app's saved state and walks through four screens.
//
// Run by ninja_material's shared capture script (shim store_screenshots.yml) in a
// PROFILE build, on an emulator in SystemUI demo mode. Profile, not debug: no
// debug banner and no layout-overflow stripes.
//
// The test cannot capture the system bars itself (a Flutter-side screenshot
// holds only the app), so at each screen it prints one marker line,
//
//   E2E_METRIC store_shot=<name>
//
// and holds the screen still; the runner sees the line in logcat and takes the
// picture with `adb exec-out screencap -p`, which includes the demo-mode
// status bar. The hold is a fixed time, not a handshake.
//
// State is staged through SharedPreferences before `app.main()`, with the keys
// the app reads on start: `binaryMode`, `diceType` and `numberOfDice` (the
// ChoiceModeNotifier) and `optionList` (the Ninja page). Tabs are found by icon,
// never by label (the labels are localised). The Settings tab is never tapped.
//
// The results are random and the pages' Random instances are private, so each
// screen re-taps, up to a bounded number of attempts, until the on-screen result
// reads well. Every attempt prints a metric, so a run shows how many it took.
import 'dart:convert';

import 'package:decisioninja/config/animation_config.dart';
import 'package:decisioninja/config/choice_mode_notifier.dart';
import 'package:decisioninja/l10n/app_localizations.dart';
import 'package:decisioninja/main.dart' as app;
import 'package:decisioninja/pages/ninja_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

import 'support/boot.dart';

/// Upper bound on re-taps per screen. A run that needs more fails, with the
/// per-attempt metrics showing why.
const _maxAttempts = 40;

const _diceCount = 3;

/// How far from straight down (half a turn) the pointer may rest, in turns.
const _pointerTolerance = 0.06;

const _optionNames = ['Pizza', 'Sushi', 'Tacos', 'Ramen', 'Burgers', 'Salad'];

/// Pumps frames for [duration] of real time. `pumpAndSettle` is avoided: the
/// app may never settle.
Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final sw = Stopwatch()..start();
  while (sw.elapsed < duration) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// True when [done] held before [timeout].
Future<bool> _pumpUntilOrTimeout(
  WidgetTester tester,
  bool Function() done, {
  required Duration timeout,
}) async {
  final sw = Stopwatch()..start();
  while (!done()) {
    if (sw.elapsed > timeout) return false;
    await tester.pump(const Duration(milliseconds: 100));
  }
  return true;
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() done, {
  required Duration timeout,
  required String what,
}) async {
  if (!await _pumpUntilOrTimeout(tester, done, timeout: timeout)) {
    fail('Timed out after ${timeout.inSeconds} s waiting for: $what');
  }
}

/// Settles, announces the screen to the runner, and holds it still while the
/// runner takes the picture.
Future<void> _shot(
  WidgetTester tester,
  String name, {
  Duration settle = const Duration(milliseconds: 1500),
  Duration hold = const Duration(seconds: 6),
}) async {
  await _pumpFor(tester, settle);
  metric('store_shot', name);
  await _pumpFor(tester, hold);
}

Future<void> _stage() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.clear();

  // Dark theme with the app's own seed (not the emulator's wallpaper colours).
  // No customAccentColor, so the seed is what colours the app.
  await prefs.setString('themeMode', 'dark');
  await prefs.setBool('useMaterialYou', false);

  // The ChoiceModeNotifier's own keys (lib/config/choice_mode_notifier.dart).
  await prefs.setString('binaryMode', BinaryMode.leftRight.name);
  await prefs.setString('diceType', DiceType.d6.name);
  await prefs.setInt('numberOfDice', _diceCount);

  // The Ninja page's options (jsonEncode of Option.toJson, one per entry).
  await prefs.setStringList('optionList', [
    for (final n in _optionNames)
      jsonEncode(Option(n, Icons.label_outline).toJson()),
  ]);
}

/// A tab of the bottom navigation bar, found by either of its icons.
Finder _tab(IconData selected, IconData unselected) => find
    .descendant(
      of: find.byType(NavigationBar),
      matching: find.byWidgetPredicate(
        (w) => w is Icon && (w.icon == selected || w.icon == unselected),
      ),
    )
    .first;

AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(Scaffold).first))!;

/// The Opacity wrapped around [text], or null when the text is not on screen.
double? _opacityOf(WidgetTester tester, Finder text) {
  if (text.evaluate().isEmpty) return null;
  final ancestor = find.ancestor(of: text, matching: find.byType(Opacity));
  if (ancestor.evaluate().isEmpty) return null;
  return tester.widget<Opacity>(ancestor.first).opacity;
}

/// Taps [button] and waits for the spin to be over (the button reads [idle]
/// again and is enabled).
Future<void> _tapAndWait(
  WidgetTester tester,
  String idle, {
  Duration extra = Duration.zero,
}) async {
  await tester.tap(find.text(idle).first);
  // The spin takes ~1 s (15 frames of 70 ms); the first run measures the rest.
  await _pumpFor(tester, const Duration(milliseconds: 500));
  await _pumpUntil(tester, () => find.text(idle).evaluate().isNotEmpty,
      timeout: const Duration(seconds: 20), what: 'the "$idle" button back');
  await _pumpFor(tester, extra + const Duration(milliseconds: 800));
}

/// 01_choice: left/right, any result shown.
Future<void> _rollChoice(WidgetTester tester) async {
  final l10n = _l10n(tester);
  final results = [l10n.theResultIs(l10n.left), l10n.theResultIs(l10n.right)];
  for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
    await _tapAndWait(tester, l10n.chooseLeftRight);
    String? shown;
    for (final r in results) {
      if (_opacityOf(tester, find.text(r)) == 1) shown = r;
    }
    metric('choice_attempt', '$attempt result=${shown ?? 'none'}');
    if (shown != null) return;
  }
  fail('the choice screen never showed a result in $_maxAttempts attempts');
}

/// 02_dice: the total shown, and not the minimum possible.
Future<void> _rollDice(WidgetTester tester) async {
  final l10n = _l10n(tester);
  final totalText = find.byWidgetPredicate(
      (w) => w is Text && (w.data ?? '').startsWith(l10n.totalScore));
  for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
    await _tapAndWait(tester, l10n.throwDice);
    final text = totalText.evaluate().isEmpty
        ? ''
        : tester.widget<Text>(totalText.first).data!;
    final total = int.tryParse(
            text.substring(l10n.totalScore.length.clamp(0, text.length))) ??
        0;
    final visible = _opacityOf(tester, totalText.first) == 1;
    metric('dice_attempt', '$attempt total=$total visible=$visible');
    if (visible && total > _diceCount) return;
  }
  fail('the dice never rolled above the minimum in $_maxAttempts attempts');
}

/// 03_pointer: the arrow pointing (almost) straight down, result shown.
Future<void> _spinPointer(WidgetTester tester) async {
  final l10n = _l10n(tester);
  final result = find.text(l10n.arrowResult);
  for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
    // The result line fades in 400 ms after the spin, over 200 ms.
    await _tapAndWait(tester, l10n.pointArrow,
        extra: const Duration(milliseconds: 1000));
    final turns = tester
        .widget<AnimatedRotation>(find.byType(AnimatedRotation).first)
        .turns;
    final frac = turns - turns.floorToDouble();
    final shown = result.evaluate().isNotEmpty &&
        tester
                .widget<AnimatedOpacity>(find
                    .ancestor(
                        of: result, matching: find.byType(AnimatedOpacity))
                    .first)
                .opacity ==
            1.0;
    final down = (frac - 0.5).abs() <= _pointerTolerance;
    metric('pointer_attempt',
        '$attempt turns=${frac.toStringAsFixed(3)} shown=$shown down=$down');
    if (shown && down) return;
  }
  fail('the pointer never rested straight down in $_maxAttempts attempts');
}

/// 04_ninja: a non-blank chosen option shown in the result line.
Future<String> _pickNinja(WidgetTester tester) async {
  final l10n = _l10n(tester);
  for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
    await _tapAndWait(tester, l10n.chooseNinja);
    String? winner;
    for (final n in _optionNames) {
      if (_opacityOf(tester, find.text(l10n.theResultIs(n))) == 1) winner = n;
    }
    metric('ninja_attempt', '$attempt winner=${winner ?? 'none'}');
    if (winner != null && winner.isNotEmpty) return winner;
  }
  fail('the Ninja page never showed a chosen option in $_maxAttempts attempts');
}

Future<void> _shots(WidgetTester tester) async {
  await _stage();

  // Cold launch, as a user would see it.
  app.main();
  await _pumpUntil(
      tester, () => find.byType(NavigationBar).evaluate().isNotEmpty,
      timeout: const Duration(seconds: 60), what: 'the navigation bar');

  // Enforcement 2 of 3: the app's own palette, not the wallpaper's. The seed is
  // a call argument inside lib/main.dart and cannot be imported, so it is
  // repeated here; the shim's seed-assert fails the job if the app's moves. The
  // resolved primary is printed BEFORE the assertion, so a mismatch still
  // reports what it got, and the first run measures the colour that the shim's
  // theme-probe is filled in from.
  final context = tester.element(find.byType(Scaffold).first);
  final primary = Theme.of(context).colorScheme.primary;
  final expected = ColorScheme.fromSeed(
    seedColor: Colors.pink.shade400,
    brightness: Brightness.dark,
  ).primary;
  metric('theme_primary', primary.toARGB32().toRadixString(16).padLeft(8, '0'));
  expect(primary, expected,
      reason: 'the app is not showing its own seed palette');

  // The staged modes must have been read by the app, or the pictures would show
  // the defaults and still pass a shot-count check.
  final modes = choiceModeNotifier.value;
  metric('staged_modes',
      '${modes.binaryMode.name}/${modes.diceType.name}/${modes.numberOfDice}');
  expect(modes.binaryMode, BinaryMode.leftRight);
  expect(modes.diceType, DiceType.d6);
  expect(modes.numberOfDice, _diceCount);

  // 1. Left/right choice. The binary tab's icon follows the mode.
  await tester.tap(_tab(Icons.compare_arrows, Icons.compare_arrows_outlined));
  await _pumpUntil(tester,
      () => find.text(_l10n(tester).chooseLeftRight).evaluate().isNotEmpty,
      timeout: const Duration(seconds: 15), what: 'the left/right page');
  await _rollChoice(tester);
  await _shot(tester, '01_choice');

  // 2. Dice: the staged three D6 must be on screen before rolling.
  await tester.tap(_tab(Icons.casino, Icons.casino_outlined));
  await _pumpUntil(
      tester, () => find.text(_l10n(tester).throwDice).evaluate().isNotEmpty,
      timeout: const Duration(seconds: 15),
      what:
          'the dice page with the staged $_diceCount dice (button reads "throw dice")');
  expect(find.byType(AnimatingOpacity), findsNWidgets(_diceCount),
      reason: 'the staged number of dice is not on screen');
  await _rollDice(tester);
  await _shot(tester, '02_dice');

  // 3. Pointer.
  await tester
      .tap(_tab(Icons.arrow_circle_left, Icons.arrow_circle_left_outlined));
  await _pumpUntil(
      tester, () => find.text(_l10n(tester).pointArrow).evaluate().isNotEmpty,
      timeout: const Duration(seconds: 15), what: 'the pointer page');
  await _spinPointer(tester);
  await _shot(tester, '03_pointer');

  // 4. Ninja: every staged option must be a chip before choosing.
  await tester.tap(_tab(Icons.question_answer, Icons.question_answer_outlined));
  await _pumpUntil(tester,
      () => _optionNames.every((n) => find.text(n).evaluate().isNotEmpty),
      timeout: const Duration(seconds: 15),
      what: 'the staged options $_optionNames as chips');
  final winner = await _pickNinja(tester);
  metric('ninja_winner', winner);
  await _shot(tester, '04_ninja');
}

void main() {
  initE2eBinding();

  testWidgets('store screenshots', timeout: const Timeout(Duration(minutes: 8)),
      (tester) async {
    await _shots(tester);
  });
}
