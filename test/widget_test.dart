import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitgrid/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('streak counts consecutive days ending today', () {
    final t = today();
    final h = Habit(id: '1', name: 'x', colorIndex: 0, iconIndex: 0);
    for (var i = 0; i < 4; i++) {
      h.toggle(DateTime(t.year, t.month, t.day - i));
    }
    h.toggle(DateTime(t.year, t.month, t.day - 6));
    expect(h.currentStreak, 4);
    expect(h.bestStreak, 4);
  });

  testWidgets('create habit and mark today', (tester) async {
    await tester.pumpWidget(const HabitGridApp(skipSplash: true));
    await tester.pumpAndSettle();
    expect(find.text('No habits yet'), findsOneWidget);

    await tester.tap(find.text('New habit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('habitName')), 'Read');
    await tester.tap(find.text('Create habit'));
    await tester.pumpAndSettle();
    expect(find.text('0 of 1 habits done'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Read day ${today().day}'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 1 habits done'), findsOneWidget);
    expect((await Store.load()).single.isDone(today()), isTrue);
  });
}
