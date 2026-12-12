import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:porovnu/screens/group_screen.dart';
import 'package:porovnu/src/model.dart';
import 'package:porovnu/src/repository.dart';

void main() {
  testWidgets('одинаковые траты складываются в категорию и раскрываются',
      (tester) async {
    final model = await AppModel.open(MemoryRepository());
    final group = await model.createGroup(
      title: 'Квартира 12',
      yourName: 'Аня',
      neighborsRaw: 'Иван, Маша',
    );
    final ivan = group.members.firstWhere((member) => member.name == 'Иван');
    final ids = group.members.map((member) => member.id).toSet();
    for (final expense in [
      ('1200', 'Продукты'),
      ('3000', 'Продукты'),
      ('1200', 'Кафе'),
    ]) {
      expect(
        await model.addExpense(
          groupId: group.id,
          amountRaw: expense.$1,
          note: expense.$2,
          payerId: ivan.id,
          memberIds: ids,
        ),
        isEmpty,
      );
    }

    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      AppScope(
        model: model,
        child: MaterialApp(home: GroupScreen(groupId: group.id)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Продукты'), findsOneWidget);
    expect(find.text('Кафе'), findsOneWidget);
    expect(find.text('2 траты'), findsOneWidget);
    expect(find.text('1 трата'), findsOneWidget);
    expect(find.text('Иван · сегодня'), findsNothing);

    final products = find.byKey(const Key('category-Продукты'));
    await tester.ensureVisible(products);
    await tester.tap(products);
    await tester.pumpAndSettle();
    expect(find.text('Иван · сегодня'), findsNWidgets(2));

    await tester.ensureVisible(products);
    await tester.tap(products);
    await tester.pumpAndSettle();
    expect(find.text('Иван · сегодня'), findsNothing);
  });
}
