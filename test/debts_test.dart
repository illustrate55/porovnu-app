import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:porovnu/src/data.dart';
import 'package:porovnu/src/model.dart';
import 'package:porovnu/src/platform_repository.dart';
import 'package:porovnu/src/repository.dart';

Group demo() {
  return Group(
    id: 'ABC123',
    title: 'Квартира 12',
    members: const [
      Member(id: 'a', name: 'Аня'),
      Member(id: 'i', name: 'Иван'),
      Member(id: 'm', name: 'Маша'),
    ],
  );
}

void main() {
  test('трата 1 200 ₽ на троих даёт два долга по 400 ₽', () {
    final group = demo()
      ..expenses.add(
        const Expense(
          id: 'e',
          amount: 1200,
          note: 'Продукты',
          payerId: 'i',
          memberIds: ['a', 'i', 'm'],
        ),
      );

    final debts = debtsOf(group);

    expect(debts.map((debt) => '${debt.fromId}:${debt.amount}').toList(),
        ['a:400', 'm:400']);
    expect(
      debts.first.notes.single,
      'Продукты: 1\u00A0200\u00A0₽ / 3 = 400\u00A0₽, по 400\u00A0₽ с каждого.',
    );
    expect(yourDebtLine('Иван', 400), 'Вы должны Ивану 400\u00A0₽');
    expect(otherDebtLine('Маша', 'Иван', 400), 'Маша должна Ивану 400\u00A0₽');
  });

  test('отметка расчёта обнуляет только долг того, кто её поставил', () {
    final group = demo()
      ..expenses.add(
        const Expense(
            id: 'e',
            amount: 1200,
            note: 'Продукты',
            payerId: 'i',
            memberIds: ['a', 'i', 'm']),
      )
      ..settlements
          .add(const Settlement(id: 's', fromId: 'a', toId: 'i', amount: 400));

    final debts = debtsOf(group);

    expect(debts.map((debt) => debt.fromId).toList(), ['m']);
    expect(debts.single.amount, 400);
  });

  test('человека можно не включать в деление', () {
    final group = demo()
      ..expenses.add(const Expense(
          id: 'e',
          amount: 900,
          note: 'Мясо',
          payerId: 'i',
          memberIds: ['a', 'i']));

    final debts = debtsOf(group);

    expect(debts.single.fromId, 'a');
    expect(debts.single.amount, 450);
  });

  test('встречные траты сворачиваются в один остаток', () {
    final group = demo()
      ..expenses.add(const Expense(
          id: 'e1',
          amount: 300,
          note: 'Хлеб',
          payerId: 'a',
          memberIds: ['a', 'i']))
      ..expenses.add(const Expense(
          id: 'e2',
          amount: 100,
          note: 'Молоко',
          payerId: 'i',
          memberIds: ['a', 'i']));

    final debts = debtsOf(group);

    expect(debts.single.fromId, 'i');
    expect(debts.single.toId, 'a');
    expect(debts.single.amount, 100);
    expect(debts.single.notes, ['Хлеб: к переводу 100\u00A0₽.']);
  });

  test('в пояснении остаётся трата, по которой ещё нужно перевести', () {
    final group = demo()
      ..expenses.add(const Expense(
          id: 'e1',
          amount: 800,
          note: 'Продукты',
          payerId: 'i',
          memberIds: ['a', 'i']))
      ..expenses.add(const Expense(
          id: 'e2',
          amount: 400,
          note: 'Кафе',
          payerId: 'i',
          memberIds: ['a', 'i']))
      ..expenses.add(const Expense(
          id: 'e3',
          amount: 800,
          note: 'Такси',
          payerId: 'a',
          memberIds: ['a', 'i']));

    final debts = debtsOf(group);

    expect(debts.single.fromId, 'a');
    expect(debts.single.toId, 'i');
    expect(debts.single.amount, 200);
    expect(
      debts.single.notes.single,
      'Кафе: 400\u00A0₽ / 2 = 200\u00A0₽, по 200\u00A0₽ с каждого.',
    );
  });

  test('остаток от деления в 1 ₽ получает первый участник', () {
    final group = demo()
      ..expenses.add(const Expense(
          id: 'e',
          amount: 1000,
          note: 'Связь',
          payerId: 'i',
          memberIds: ['a', 'i', 'm']));

    final debts = debtsOf(group);

    expect(debts.map((debt) => '${debt.fromId}:${debt.amount}').toList(),
        ['a:334', 'm:333']);
  });

  test('код читается из ссылки, снимок переживает запись', () {
    expect(extractCode('ab12cd'), 'AB12CD');
    expect(extractCode('https://example.com/g/ZX33QQ'), 'ZX33QQ');
    expect(extractCode('код zx33qq'), 'ZX33QQ');
    expect(extractCode(''), isNull);
    expect(parseNeighborNames('Иван, Маша, иван', 'Аня'), ['Иван', 'Маша']);
    expect(parseNeighborNames('Аня, Иван', 'аня'), ['Иван']);

    final group = demo();
    final raw = Snapshot(groups: [group], you: {'ABC123': 'a'});
    final restored = Snapshot.decode(
      '{"groups":[{"id":"ABC123","title":"Квартира 12","members":[{"id":"a","name":"Аня"},{"id":"i","name":"Иван"},{"id":"m","name":"Маша"}],"expenses":[],"settlements":[]}],"you":{"ABC123":"a"}}',
    );
    expect(restored.find('abc123')?.title, group.title);
    expect(restored.you['ABC123'], raw.you['ABC123']);
    expect(Snapshot.decode('не json').groups, isEmpty);

    final stored = jsonEncode(raw.toJson());
    final fromLegacy = readStored(null, jsonEncode(stored));
    expect(fromLegacy.find('abc123')?.title, 'Квартира 12');
    expect(fromLegacy.you['ABC123'], 'a');
    expect(readStored(stored).groups, hasLength(1));
    expect(readStored(null, 'не json').groups, isEmpty);
  });

  test('удаление соседа убирает его из группы и из деления', () async {
    final model = await AppModel.open(MemoryRepository());
    final group = await model.createGroup(
      title: 'Квартира 12',
      yourName: 'Аня',
      neighborsRaw: 'Иван, Маша',
    );
    final ivan = group.members.firstWhere((member) => member.name == 'Иван');
    final masha = group.members.firstWhere((member) => member.name == 'Маша');
    final anya = group.members.firstWhere((member) => member.name == 'Аня');
    await model.addExpense(
      groupId: group.id,
      amountRaw: '1200',
      note: 'Продукты',
      payerId: ivan.id,
      memberIds: group.members.map((member) => member.id).toSet(),
    );

    expect(await model.removeMember(group.id, anya.id), 'Себя удалить нельзя.');
    expect(model.group(group.id)!.members, hasLength(3));

    expect(await model.removeMember(group.id, masha.id), isEmpty);
    final left = model.group(group.id)!;
    expect(left.members.map((member) => member.name), ['Аня', 'Иван']);
    expect(debtsOf(left).single.amount, 600);
    expect(debtsOf(left).single.fromId, anya.id);
    expect(debtsOf(left).single.toId, ivan.id);
  });

  test('ошибочная трата меняется и удаляется, баланс пересчитывается', () async {
    final model = await AppModel.open(MemoryRepository());
    final group = await model.createGroup(
      title: 'Квартира 12',
      yourName: 'Аня',
      neighborsRaw: 'Иван, Маша',
    );
    final ivan = group.members.firstWhere((member) => member.name == 'Иван');
    final anya = group.members.firstWhere((member) => member.name == 'Аня');
    final ids = group.members.map((member) => member.id).toSet();
    expect(
      await model.addExpense(
        groupId: group.id,
        amountRaw: '1200',
        note: 'Продукты',
        payerId: ivan.id,
        memberIds: ids,
      ),
      isEmpty,
    );
    expect(
      debtsOf(model.group(group.id)!).map((debt) => debt.amount),
      [400, 400],
    );

    final expenseId = model.group(group.id)!.expenses.single.id;
    expect(
      await model.updateExpense(
        groupId: group.id,
        expenseId: expenseId,
        amountRaw: '600',
        note: 'Продукты',
        payerId: ivan.id,
        memberIds: ids,
      ),
      isEmpty,
    );
    expect(
      debtsOf(model.group(group.id)!).map((debt) => debt.amount),
      [200, 200],
    );

    final anyaDebt = debtsOf(model.group(group.id)!)
        .firstWhere((debt) => debt.fromId == anya.id);
    await model.markTransfer(group.id, anyaDebt);
    expect(model.group(group.id)!.settlements.single.isPending, isTrue);
    expect(await model.deleteExpense(group.id, expenseId), isEmpty);
    expect(model.group(group.id)!.expenses, isEmpty);
    expect(model.group(group.id)!.settlements, isEmpty);
    expect(debtsOf(model.group(group.id)!), isEmpty);
  });

  test('номер и банк пишутся по отдельности и переживают сохранение', () async {
    final model = await AppModel.open(MemoryRepository());
    final group = await model.createGroup(
      title: 'Квартира 12',
      yourName: 'Аня',
      neighborsRaw: 'Иван',
    );
    final anya = group.members.firstWhere((member) => member.name == 'Аня');
    await model.setPhone(group.id, anya.id, '+7 900 111-22-33');
    await model.setBank(group.id, anya.id, 'Сбербанк');
    await model.setPhone(group.id, anya.id, '+7 900 000-00-01');
    final member = model.group(group.id)!.member(anya.id)!;
    expect(member.phone, '+7 900 000-00-01');
    expect(member.bank, 'Сбербанк');

    final restored = Snapshot.decode(jsonEncode(model.snapshot.toJson()));
    expect(restored.find(group.id)!.member(anya.id)!.bank, 'Сбербанк');
    expect(restored.find(group.id)!.member(anya.id)!.phone, '+7 900 000-00-01');
  });

  test('группу можно переименовать и удалить', () async {
    final model = await AppModel.open(MemoryRepository());
    final group = await model.createGroup(
      title: 'Квартира 12',
      yourName: 'Аня',
      neighborsRaw: 'Иван',
    );
    expect(await model.renameGroup(group.id, '   '), 'Укажите название.');
    expect(model.group(group.id)!.title, 'Квартира 12');
    expect(await model.renameGroup(group.id, 'Дом'), isEmpty);
    expect(model.group(group.id)!.title, 'Дом');
    expect(await model.deleteGroup(group.id), isEmpty);
    expect(model.group(group.id), isNull);
    expect(model.snapshot.groups, isEmpty);
    expect(model.youId(group.id), isNull);
  });

  test('файл хранит группу после нового открытия', () async {
    final dir = Directory.systemTemp.createTempSync('porovnu');
    addTearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final file = File('${dir.path}${Platform.pathSeparator}store.json');
    final model = await AppModel.open(FileRepository(file));
    final group = await model.createGroup(
      title: 'Квартира 12',
      yourName: 'Аня',
      neighborsRaw: 'Иван',
    );
    final again = await AppModel.open(FileRepository(file));
    expect(again.group(group.id)?.title, 'Квартира 12');
    expect(again.snapshot.groups, hasLength(1));
  });
}
