import 'package:flutter/widgets.dart';

import 'data.dart';
import 'repository.dart';

int _seq = 0;

String nextId(String prefix) =>
    '$prefix${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_seq++}';

class AppModel extends ChangeNotifier {
  AppModel(this._repo, this.snapshot);

  final Repository _repo;
  Snapshot snapshot;

  static Future<AppModel> open(Repository repo) async {
    return AppModel(repo, await repo.load());
  }

  Group? group(String id) => snapshot.find(id);

  String? youId(String groupId) => snapshot.you[groupId.toUpperCase()];

  Future<void> _persist() async {
    await _repo.save(snapshot);
    notifyListeners();
  }

  Future<Group> createGroup({
    required String title,
    required String yourName,
    required String neighborsRaw,
  }) async {
    final you = Member(id: nextId('m'), name: yourName.trim());
    final neighbors = [
      for (final name in parseNeighborNames(neighborsRaw, you.name))
        Member(id: nextId('m'), name: name),
    ];
    final group = Group(
      id: newGroupCode(snapshot.groups.map((item) => item.id)),
      title: title.trim().isEmpty ? 'Группа' : title.trim(),
      members: [you, ...neighbors],
    );
    snapshot.groups.add(group);
    snapshot.you[group.id] = you.id;
    await _persist();
    return group;
  }

  /// `error` пустой, если вход выполнен. Тогда `groupId` — код открытой группы.
  Future<({String? groupId, String error})> join(
      {required String rawCode, required String name}) async {
    final code = extractCode(rawCode);
    if (code == null) return (groupId: null, error: 'Укажите код приглашения.');
    final group = snapshot.find(code);
    if (group == null) {
      return (
        groupId: null,
        error:
            'Группа с таким кодом не найдена. Код открывает группу на том устройстве, где её создали.',
      );
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) return (groupId: null, error: 'Укажите имя.');
    if (trimmed.length > 40)
      return (groupId: null, error: 'Имя не длиннее 40 символов.');

    Member? member;
    for (final item in group.members) {
      if (item.name.toLowerCase() == trimmed.toLowerCase()) {
        member = item;
        break;
      }
    }
    if (member == null) {
      member = Member(id: nextId('m'), name: trimmed);
      group.members.add(member);
    }
    snapshot.you[group.id] = member.id;
    await _persist();
    return (groupId: group.id, error: '');
  }

  Future<String> addExpense({
    required String groupId,
    required String amountRaw,
    required String note,
    required String payerId,
    required Set<String> memberIds,
  }) async {
    final group = snapshot.find(groupId);
    if (group == null) return 'Группа не найдена.';
    final draft = _expenseDraft(
      group: group,
      id: nextId('e'),
      amountRaw: amountRaw,
      note: note,
      payerId: payerId,
      memberIds: memberIds,
    );
    if (draft.expense == null) return draft.error;
    group.expenses.add(draft.expense!);
    await _persist();
    return '';
  }

  /// Пустая строка — трата заменена, баланс пересчитан.
  Future<String> updateExpense({
    required String groupId,
    required String expenseId,
    required String amountRaw,
    required String note,
    required String payerId,
    required Set<String> memberIds,
  }) async {
    final group = snapshot.find(groupId);
    if (group == null) return 'Группа не найдена.';
    final index = group.expenses.indexWhere((item) => item.id == expenseId);
    if (index < 0) return 'Трата не найдена.';
    final draft = _expenseDraft(
      group: group,
      id: expenseId,
      amountRaw: amountRaw,
      note: note,
      payerId: payerId,
      memberIds: memberIds,
    );
    if (draft.expense == null) return draft.error;
    group.expenses[index] = draft.expense!;
    _dropStalePending(group);
    await _persist();
    return '';
  }

  /// Пустая строка — трата удалена, баланс пересчитан.
  Future<String> deleteExpense(String groupId, String expenseId) async {
    final group = snapshot.find(groupId);
    if (group == null) return 'Группа не найдена.';
    final before = group.expenses.length;
    group.expenses.removeWhere((item) => item.id == expenseId);
    if (group.expenses.length == before) return 'Трата не найдена.';
    _dropStalePending(group);
    await _persist();
    return '';
  }

  ({String error, Expense? expense}) _expenseDraft({
    required Group group,
    required String id,
    required String amountRaw,
    required String note,
    required String payerId,
    required Set<String> memberIds,
  }) {
    final amount = int.tryParse(amountRaw.trim());
    if (amount == null || amount <= 0) {
      return (error: 'Укажите сумму больше нуля.', expense: null);
    }
    if (amount > 10000000) {
      return (error: 'Сумма слишком большая.', expense: null);
    }
    if (group.member(payerId) == null) {
      return (error: 'Плательщик не найден.', expense: null);
    }
    if (!splitMakesSense(memberIds, payerId)) {
      return (
        error:
            'Отметьте человека, с которым делится сумма. Одна только отметка плательщика долг не создаёт.',
        expense: null,
      );
    }
    return (
      error: '',
      expense: Expense(
        id: id,
        amount: amount,
        note: note.trim(),
        payerId: payerId,
        memberIds: [
          for (final member in group.members)
            if (memberIds.contains(member.id)) member.id,
        ],
      ),
    );
  }

  /// Отметка «я перевёл» держится, только если долг той же пары и той же суммы ещё есть.
  void _dropStalePending(Group group) {
    final debts = debtsOf(group);
    group.settlements.removeWhere((item) {
      if (!item.isPending) return false;
      for (final debt in debts) {
        if (debt.fromId == item.fromId &&
            debt.toId == item.toId &&
            debt.amount == item.amount) {
          return false;
        }
      }
      return true;
    });
  }

  Future<String> markTransfer(String groupId, Debt debt) async {
    final group = snapshot.find(groupId);
    if (group == null || debt.amount <= 0) return '';
    final already = group.settlements.any(
      (item) =>
          item.isPending &&
          item.fromId == debt.fromId &&
          item.toId == debt.toId,
    );
    if (already) {
      return group.settlements
          .firstWhere(
            (item) =>
                item.isPending &&
                item.fromId == debt.fromId &&
                item.toId == debt.toId,
          )
          .id;
    }
    final id = nextId('s');
    group.settlements.add(
      Settlement(
        id: id,
        fromId: debt.fromId,
        toId: debt.toId,
        amount: debt.amount,
        status: 'pending',
      ),
    );
    await _persist();
    return id;
  }

  Future<void> confirmTransfer(String groupId, String settlementId) async {
    final group = snapshot.find(groupId);
    if (group == null) return;
    final index =
        group.settlements.indexWhere((item) => item.id == settlementId);
    if (index < 0) return;
    final old = group.settlements[index];
    group.settlements[index] = Settlement(
      id: old.id,
      fromId: old.fromId,
      toId: old.toId,
      amount: old.amount,
      status: 'confirmed',
    );
    await _persist();
  }

  Future<void> rejectTransfer(String groupId, String settlementId) async {
    final group = snapshot.find(groupId);
    if (group == null) return;
    group.settlements.removeWhere((item) => item.id == settlementId);
    await _persist();
  }

  /// Пустая строка — участник удалён. Себя удалить нельзя.
  Future<String> removeMember(String groupId, String memberId) async {
    final group = snapshot.find(groupId);
    if (group == null) return 'Группа не найдена.';
    if (snapshot.you[group.id] == memberId) {
      return 'Себя удалить нельзя.';
    }
    if (group.member(memberId) == null) return 'Участник не найден.';
    if (group.members.length <= 1) {
      return 'В группе должен остаться хотя бы один человек.';
    }
    group.members.removeWhere((item) => item.id == memberId);
    group.settlements.removeWhere(
      (item) => item.fromId == memberId || item.toId == memberId,
    );
    final kept = <Expense>[];
    for (final expense in group.expenses) {
      if (expense.payerId == memberId) continue;
      final ids = [
        for (final id in expense.memberIds)
          if (id != memberId) id,
      ];
      if (!splitMakesSense(ids, expense.payerId)) continue;
      kept.add(
        Expense(
          id: expense.id,
          amount: expense.amount,
          note: expense.note,
          payerId: expense.payerId,
          memberIds: ids,
        ),
      );
    }
    group.expenses
      ..clear()
      ..addAll(kept);
    await _persist();
    return '';
  }

  /// Пустая строка — название записано.
  Future<String> renameGroup(String groupId, String title) async {
    final group = snapshot.find(groupId);
    if (group == null) return 'Группа не найдена.';
    final next = title.trim();
    if (next.isEmpty) return 'Укажите название.';
    if (next.length > 60) return 'Название не длиннее 60 символов.';
    group.title = next;
    await _persist();
    return '';
  }

  /// Пустая строка — группа удалена с этого устройства.
  Future<String> deleteGroup(String groupId) async {
    final code = groupId.toUpperCase();
    final before = snapshot.groups.length;
    snapshot.groups.removeWhere((item) => item.id == code);
    if (snapshot.groups.length == before) return 'Группа не найдена.';
    snapshot.you.remove(code);
    await _persist();
    return '';
  }

  Future<void> setPhone(String groupId, String memberId, String phone) {
    return _setContact(groupId, memberId, phone: phone);
  }

  Future<void> setBank(String groupId, String memberId, String bank) {
    return _setContact(groupId, memberId, bank: bank);
  }

  Future<void> _setContact(
    String groupId,
    String memberId, {
    String? phone,
    String? bank,
  }) async {
    final group = snapshot.find(groupId);
    final member = group?.member(memberId);
    if (group == null || member == null) return;
    final index = group.members.indexWhere((item) => item.id == memberId);
    if (index < 0) return;
    group.members[index] = Member(
      id: member.id,
      name: member.name,
      phone: phone?.trim() ?? member.phone,
      bank: bank?.trim() ?? member.bank,
    );
    await _persist();
  }
}

class AppScope extends InheritedNotifier<AppModel> {
  const AppScope({required AppModel model, required super.child, super.key})
      : super(notifier: model);

  static AppModel of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope не найден');
    return scope!.notifier!;
  }
}
