import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:porovnu/main.dart';
import 'package:porovnu/src/data.dart';
import 'package:porovnu/src/model.dart';
import 'package:porovnu/src/repository.dart';

Future<void> pumpApp(WidgetTester tester) async {
  final model = await AppModel.open(MemoryRepository());
  await tester.pumpWidget(PorovnuApp(model: model));
}

Future<void> createDemo(WidgetTester tester) async {
  await tester.tap(find.text('Создать группу'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('group-title')), 'Квартира 12');
  await tester.enterText(find.byKey(const Key('your-name')), 'Аня');
  await tester.enterText(find.byKey(const Key('neighbors')), 'Иван, Маша');
  await tester.tap(find.text('Создать'));
  await tester.pumpAndSettle();
}

Future<void> addFood(WidgetTester tester) async {
  await tester.tap(find.text('+ Трата'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('expense-amount')), '1200');
  await tester.enterText(find.byKey(const Key('expense-note')), 'Продукты');
  await tester.tap(find.byKey(const Key('payer')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('payer-Иван')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Сохранить'));
  await tester.tap(find.text('Сохранить'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('На старте есть создание группы и вход по ссылке',
      (tester) async {
    await pumpApp(tester);

    expect(find.text('Поровну'), findsOneWidget);
    expect(find.text('Создать группу'), findsOneWidget);
    expect(find.text('Войти по коду'), findsOneWidget);
    expect(find.text('Группы'), findsOneWidget);
    expect(find.text('Пока нет групп'), findsOneWidget);
  });

  testWidgets('комната остаётся в списке после повторного открытия',
      (tester) async {
    final repo = MemoryRepository();
    final model = await AppModel.open(repo);
    await tester.pumpWidget(PorovnuApp(model: model));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Создать группу'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('group-title')), 'Квартира 12');
    await tester.enterText(find.byKey(const Key('your-name')), 'Аня');
    await tester.enterText(find.byKey(const Key('neighbors')), 'Иван, Маша');
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Квартира 12'), findsOneWidget);
    expect(find.textContaining('Вы: Аня'), findsOneWidget);

    final again = await AppModel.open(
      MemoryRepository(Snapshot.decode(jsonEncode(repo.snapshot.toJson()))),
    );
    await tester.pumpWidget(PorovnuApp(model: again));
    await tester.pumpAndSettle();
    expect(find.text('Квартира 12'), findsOneWidget);
    expect(find.text('Создать группу'), findsOneWidget);
    expect(find.text('Войти по коду'), findsOneWidget);
    expect(find.text('Пока нет групп'), findsNothing);
  });

  testWidgets('пустое имя не создаёт группу', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Создать группу'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();

    expect(find.text('Укажите ваше имя.'), findsOneWidget);
    expect(find.text('Новая группа'), findsOneWidget);
  });

  testWidgets('Иван вносит 1 200 ₽, Аня видит 400 ₽ и отмечает расчёт',
      (tester) async {
    await pumpApp(tester);
    await createDemo(tester);
    expect(find.text('Квартира 12'), findsWidgets);
    expect(find.text('Вы вошли как Аня'), findsOneWidget);

    await addFood(tester);
    expect(find.text('Продукты'), findsOneWidget);

    await tester.ensureVisible(find.text('Баланс группы'));
    await tester.tap(find.text('Баланс группы'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Вы должны Ивану 400\u00A0₽'), findsOneWidget);
    expect(find.textContaining('Маша должна Ивану 400\u00A0₽'), findsWidgets);
    expect(find.textContaining('/ 3 = '), findsOneWidget);

    await tester.tap(find.text('Вы → Иван'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Я перевёл(а)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Да, перевёл(а)'));
    await tester.pumpAndSettle();

    expect(find.text('Ждём подтверждения Ивана'), findsOneWidget);
    await tester.tap(find.text('К группе'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Войти под другим именем'));
    await tester.tap(find.text('Войти под другим именем'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('join-name')), 'Иван');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(find.text('Аня отметила перевод'), findsOneWidget);
    await tester.tap(find.text('Деньги пришли'));
    await tester.pumpAndSettle();
    expect(find.text('Расчёт с Аней подтверждён'), findsOneWidget);
    await tester.tap(find.text('К группе'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Баланс группы'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Маша должна Ивану 400\u00A0₽'), findsWidgets);
    expect(find.textContaining('Аня должна'), findsNothing);
  });

  testWidgets('сосед открывает группу по коду под своим именем',
      (tester) async {
    await pumpApp(tester);
    await createDemo(tester);
    await addFood(tester);
    await tester.ensureVisible(find.byKey(const Key('group-code')));
    final code = tester
        .widget<SelectableText>(find.byKey(const Key('group-code')))
        .data!;

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Войти по коду'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('join-code')), code);
    await tester.enterText(find.byKey(const Key('join-name')), 'Маша');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(find.text('Вы вошли как Маша'), findsOneWidget);
    await tester.tap(find.text('Баланс группы'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Вы должны Ивану 400\u00A0₽'), findsOneWidget);
    expect(find.textContaining('Аня должна Ивану 400\u00A0₽'), findsWidgets);
  });

  testWidgets('номер сохраняется при смене имени и виден при переводе',
      (tester) async {
    final model = await AppModel.open(MemoryRepository());
    await tester.pumpWidget(PorovnuApp(model: model));
    await tester.pumpAndSettle();
    await createDemo(tester);

    const phone = '+7 900 111-22-33';
    const bank = 'Сбербанк';
    await tester.ensureVisible(find.byKey(const Key('my-phone')));
    await tester.enterText(find.byKey(const Key('my-phone')), phone);
    await tester.ensureVisible(find.byKey(const Key('my-bank')));
    await tester.enterText(find.byKey(const Key('my-bank')), bank);
    await tester.pumpAndSettle();

    final group = model.snapshot.groups.single;
    final anya = group.members.firstWhere((member) => member.name == 'Аня');
    expect(anya.phone, phone);
    expect(anya.bank, bank);

    for (final state
        in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
      state.position.jumpTo(0);
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('Войти под другим именем'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('join-name')), 'Иван');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(model.group(group.id)!.member(anya.id)!.phone, phone);
    expect(model.group(group.id)!.member(anya.id)!.bank, bank);

    await model.addExpense(
      groupId: group.id,
      amountRaw: '1200',
      note: 'Продукты',
      payerId: anya.id,
      memberIds: group.members.map((member) => member.id).toSet(),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Баланс группы'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Вы → Аня'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('phone')), findsOneWidget);
    expect(find.text(phone), findsWidgets);
    expect(find.byKey(const Key('bank')), findsOneWidget);
    expect(find.text(bank), findsWidgets);
    expect(find.text('Банк Аня'), findsOneWidget);
  });

  testWidgets('название группы меняется', (tester) async {
    final model = await AppModel.open(MemoryRepository());
    await tester.pumpWidget(PorovnuApp(model: model));
    await tester.pumpAndSettle();
    await createDemo(tester);
    await tester.ensureVisible(find.byKey(const Key('rename-group')));
    await tester.tap(find.byKey(const Key('rename-group')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('rename-title')), 'Дом');
    await tester.tap(find.widgetWithText(FilledButton, 'Сохранить'));
    await tester.pumpAndSettle();
    expect(model.snapshot.groups.single.title, 'Дом');
    for (final state
        in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
      state.position.jumpTo(0);
    }
    await tester.pumpAndSettle();
    expect(find.text('Дом'), findsWidgets);
    expect(find.text('Квартира 12'), findsNothing);
  });

  testWidgets('ошибочную трату можно исправить и удалить', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpApp(tester);
    await createDemo(tester);
    await addFood(tester);

    await tester.ensureVisible(find.byKey(const Key('category-Продукты')));
    await tester.tap(find.byKey(const Key('category-Продукты')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Иван · сегодня'));
    await tester.pumpAndSettle();
    expect(find.text('Изменить трату'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('expense-amount')), '600');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Баланс группы'));
    await tester.tap(find.text('Баланс группы'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Вы должны Ивану 200'), findsOneWidget);
    await tester.tap(find.text('К группе'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Удалить трату'));
    await tester.tap(find.byTooltip('Удалить трату'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(find.text('Трат пока нет'), findsOneWidget);
  });

  testWidgets('карандаш на карточке меняет название', (tester) async {
    await pumpApp(tester);
    await createDemo(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('rename-title')), 'Дом');
    await tester.tap(find.widgetWithText(FilledButton, 'Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Дом'), findsWidgets);
    expect(find.text('Квартира 12'), findsNothing);
  });

  testWidgets('группу можно удалить', (tester) async {
    await pumpApp(tester);
    await createDemo(tester);
    await tester.ensureVisible(find.byKey(const Key('delete-group')));
    await tester.tap(find.byKey(const Key('delete-group')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(find.text('Пока нет групп'), findsOneWidget);
    expect(find.text('Квартира 12'), findsNothing);
    expect(find.text('Создать группу'), findsOneWidget);
  });
}
