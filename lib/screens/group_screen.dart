import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../src/data.dart';
import '../src/model.dart';
import '../src/widgets.dart';
import 'balance_screen.dart';
import 'expense_screen.dart';
import 'join_screen.dart';
import 'status_screen.dart';

class GroupScreen extends StatelessWidget {
  const GroupScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final group = model.group(groupId);
    if (group == null) {
      return const Scaffold(body: Center(child: Text('Группа не найдена.')));
    }
    final youId = model.youId(group.id);
    final you = youId == null ? null : group.member(youId);
    final debts = debtsOf(group);
    final total = debts.fold<int>(0, (sum, debt) => sum + debt.amount);
    final incoming = [
      for (final item in group.settlements)
        if (item.isPending && item.toId == youId) item,
    ];
    final outgoing = [
      for (final item in group.settlements)
        if (item.isPending && item.fromId == youId) item,
    ];

    if (incoming.isNotEmpty) {
      final item = incoming.first;
      final person = group.nameOf(item.fromId);
      return PorovnuScaffold(
        showBack: true,
        bottom: [
          FilledButton(
            onPressed: () => _confirm(context, model, group, item, person),
            child: const Text('Деньги пришли'),
          ),
          TextButton(
            onPressed: () => _reject(context, model, group, item),
            child: const Text('Деньги не пришли'),
          ),
        ],
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 36),
            Text(
              markedTransfer(person),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              formatRub(item.amount),
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w700,
                color: teal,
              ),
            ),
          ],
        ),
      );
    }

    return PorovnuScaffold(
      showBack: true,
      title: group.title,
      bottom: [
        FilledButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ExpenseScreen(groupId: group.id),
              ),
            );
          },
          child: const Text('+ Трата'),
        ),
        OutlinedButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BalanceScreen(groupId: group.id),
              ),
            );
          },
          child: const Text('Баланс группы'),
        ),
      ],
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            you == null ? 'Имя не выбрано' : 'Вы вошли как ${you.name}',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                alignment: Alignment.centerLeft,
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<String>(
                    builder: (_) => JoinScreen(initialCode: group.id),
                  ),
                );
              },
              child: const Text('Войти под другим именем'),
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('rename-group'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                alignment: Alignment.centerLeft,
              ),
              onPressed: () => renameGroupTitle(
                context,
                groupId: group.id,
                title: group.title,
              ),
              child: const Text('Изменить название'),
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('delete-group'),
              style: TextButton.styleFrom(
                foregroundColor: debtRed,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                alignment: Alignment.centerLeft,
              ),
              onPressed: () => _deleteGroup(context, model, group),
              child: const Text('Удалить группу'),
            ),
          ),
          if (you != null) ...[
            const SizedBox(height: 28),
            _OwnDetails(
              groupId: group.id,
              memberId: you.id,
              phone: you.phone,
              bank: you.bank,
            ),
          ],
          const SizedBox(height: 32),
          if (group.expenses.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Text(
                'Трат пока нет',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: muted),
              ),
            )
          else ...[
            Text(
              formatRub(total),
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w700,
                color: teal,
                height: 1,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              groupDebtCaption(group, youId, debts),
              style: const TextStyle(color: muted, fontSize: 15),
            ),
            const SizedBox(height: 28),
            _ExpenseCategories(group: group),
          ],
          for (final item in outgoing)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                waitingTitle(group.nameOf(item.toId)),
                style:
                    const TextStyle(color: teal, fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 24),
          const Text(
            'Участники',
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w700, color: ink),
          ),
          const SizedBox(height: 4),
          for (final member in group.members)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  PersonAvatar(name: member.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (_contactLine(member).isNotEmpty)
                          Text(
                            _contactLine(member),
                            style: const TextStyle(color: muted, fontSize: 13),
                          ),
                      ],
                    ),
                  ),
                  RoleChip(you: member.id == youId),
                  if (member.id != youId)
                    IconButton(
                      key: Key('remove-${member.name}'),
                      tooltip: 'Удалить',
                      onPressed: () =>
                          _removeMember(context, model, group, member),
                      icon: const Icon(Icons.close, color: muted, size: 20),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'Код группы',
            style: TextStyle(fontWeight: FontWeight.w700, color: ink),
          ),
          Row(
            children: [
              SelectableText(
                group.id,
                key: const Key('group-code'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              IconButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: group.id));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Код скопирован')),
                  );
                },
                icon: const Icon(Icons.copy, color: teal),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _deleteGroup(
    BuildContext context,
    AppModel model,
    Group group,
  ) async {
    final accepted = await askToDeleteGroup(context);
    if (!accepted || !context.mounted) return;
    final error = await model.deleteGroup(group.id);
    if (!context.mounted) return;
    if (error.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _removeMember(
    BuildContext context,
    AppModel model,
    Group group,
    Member member,
  ) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Удалить ${member.name}?',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Долги этого человека и его участие в тратах исчезнут.',
                  style: TextStyle(color: muted, height: 1.35),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Удалить'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Отмена'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (accepted != true || !context.mounted) return;
    await model.removeMember(group.id, member.id);
  }

  Future<void> _confirm(
    BuildContext context,
    AppModel model,
    Group group,
    Settlement item,
    String person,
  ) async {
    await model.confirmTransfer(group.id, item.id);
    if (!context.mounted) return;
    final updated = model.group(group.id);
    final rest = updated == null
        ? ''
        : groupDebtCaption(updated, model.youId(group.id), debtsOf(updated));
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StatusScreen(
          title: confirmedTitle(person),
          message: 'Долг между вами закрыт.',
          detail: rest,
          icon: Icons.check,
          color: const Color(0xFF1F8A4C),
        ),
      ),
    );
  }

  Future<void> _reject(
    BuildContext context,
    AppModel model,
    Group group,
    Settlement item,
  ) async {
    await model.rejectTransfer(group.id, item.id);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const StatusScreen(
          title: 'Деньги не пришли',
          message: 'Отметка снята. Долг снова виден в балансе.',
          icon: Icons.close,
          color: debtRed,
        ),
      ),
    );
  }
}

Future<void> renameGroupTitle(
  BuildContext context, {
  required String groupId,
  required String title,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _RenameDialog(groupId: groupId, initial: title),
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.groupId, required this.initial});

  final String groupId;
  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller;
  var _error = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Название группы',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('rename-title'),
              controller: _controller,
              textCapitalization: TextCapitalization.sentences,
              decoration: porovnuInput(
                hint: 'Квартира 12',
                error: _error.isEmpty ? null : _error,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                final message = await AppScope.of(context).renameGroup(
                  widget.groupId,
                  _controller.text,
                );
                if (!mounted) return;
                if (message.isEmpty) {
                  Navigator.pop(context);
                  return;
                }
                setState(() => _error = message);
              },
              child: const Text('Сохранить'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
          ],
        ),
      ),
    );
  }
}

String _contactLine(Member member) {
  final phone = member.phone.trim();
  final bank = member.bank.trim();
  if (phone.isEmpty) return bank;
  if (bank.isEmpty) return phone;
  return '$phone · $bank';
}

class _OwnDetails extends StatefulWidget {
  const _OwnDetails({
    required this.groupId,
    required this.memberId,
    required this.phone,
    required this.bank,
  });

  final String groupId;
  final String memberId;
  final String phone;
  final String bank;

  @override
  State<_OwnDetails> createState() => _OwnDetailsState();
}

class _OwnDetailsState extends State<_OwnDetails> {
  late final TextEditingController _phone;
  late final TextEditingController _bank;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController(text: widget.phone);
    _bank = TextEditingController(text: widget.bank);
  }

  @override
  void didUpdateWidget(_OwnDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    final switched = oldWidget.memberId != widget.memberId;
    if (switched) {
      final phoneDraft = _phone.text.trim();
      final bankDraft = _bank.text.trim();
      final phoneChanged = phoneDraft != oldWidget.phone.trim();
      final bankChanged = bankDraft != oldWidget.bank.trim();
      if (phoneChanged || bankChanged) {
        final groupId = oldWidget.groupId;
        final memberId = oldWidget.memberId;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final model = AppScope.of(context);
          if (phoneChanged) {
            await model.setPhone(groupId, memberId, phoneDraft);
          }
          if (!mounted) return;
          if (bankChanged) {
            await model.setBank(groupId, memberId, bankDraft);
          }
        });
      }
      _phone.text = widget.phone;
      _bank.text = widget.bank;
      return;
    }
    final phoneSavedElsewhere = oldWidget.phone != widget.phone &&
        _phone.text == oldWidget.phone;
    if (phoneSavedElsewhere) _phone.text = widget.phone;
    final bankSavedElsewhere =
        oldWidget.bank != widget.bank && _bank.text == oldWidget.bank;
    if (bankSavedElsewhere) _bank.text = widget.bank;
  }

  @override
  void dispose() {
    _phone.dispose();
    _bank.dispose();
    super.dispose();
  }

  Future<void> _savePhone() async {
    final next = _phone.text.trim();
    if (next == widget.phone.trim()) return;
    await AppScope.of(context)
        .setPhone(widget.groupId, widget.memberId, next);
  }

  Future<void> _saveBank() async {
    final next = _bank.text.trim();
    if (next == widget.bank.trim()) return;
    await AppScope.of(context).setBank(widget.groupId, widget.memberId, next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel('Ваш номер для переводов'),
        TextField(
          key: const Key('my-phone'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: porovnuInput(hint: '+7 900 123-45-67'),
          onChanged: (_) => _savePhone(),
          onSubmitted: (_) => _savePhone(),
          onTapOutside: (_) => _savePhone(),
        ),
        const SizedBox(height: 16),
        const FieldLabel('Ваш банк'),
        TextField(
          key: const Key('my-bank'),
          controller: _bank,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: porovnuInput(hint: 'Сбербанк'),
          onChanged: (_) => _saveBank(),
          onSubmitted: (_) => _saveBank(),
          onTapOutside: (_) => _saveBank(),
        ),
        const SizedBox(height: 8),
        const Text(
          'Номер и банк видны тому, кто переводит деньги вам.',
          style: TextStyle(color: muted, height: 1.35),
        ),
      ],
    );
  }
}

class _ExpenseCategory {
  _ExpenseCategory({required this.title, required this.expenses});

  final String title;
  final List<Expense> expenses;

  int get total => expenses.fold(0, (sum, expense) => sum + expense.amount);
}

List<_ExpenseCategory> _categoriesOf(Group group) {
  final order = <String>[];
  final buckets = <String, List<Expense>>{};
  final titles = <String, String>{};
  for (final expense in group.expenses.reversed) {
    final raw = expense.note.trim();
    final title = raw.isEmpty ? 'Трата' : raw;
    final key = title.toLowerCase();
    buckets.putIfAbsent(key, () {
      order.add(key);
      titles[key] = title;
      return <Expense>[];
    }).add(expense);
  }
  return [
    for (final key in order)
      _ExpenseCategory(title: titles[key]!, expenses: buckets[key]!),
  ];
}

String _expenseCount(int count) {
  final mod10 = count % 10;
  final mod100 = count % 100;
  final word = mod10 == 1 && mod100 != 11
      ? 'трата'
      : mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)
          ? 'траты'
          : 'трат';
  return '$count $word';
}

class _ExpenseCategories extends StatefulWidget {
  const _ExpenseCategories({required this.group});

  final Group group;

  @override
  State<_ExpenseCategories> createState() => _ExpenseCategoriesState();
}

class _ExpenseCategoriesState extends State<_ExpenseCategories> {
  final _open = <String>{};

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final category in _categoriesOf(group))
          _CategoryCard(
            category: category,
            open: _open.contains(category.title.toLowerCase()),
            payerName: (id) => group.nameOf(id),
            onTap: () {
              final key = category.title.toLowerCase();
              setState(() {
                if (!_open.add(key)) _open.remove(key);
              });
            },
            onOpen: (expense) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ExpenseScreen(
                    groupId: group.id,
                    expenseId: expense.id,
                  ),
                ),
              );
            },
            onDelete: (expense) => _deleteListedExpense(
              context,
              group.id,
              expense.id,
            ),
          ),
      ],
    );
  }
}

Future<void> _deleteListedExpense(
  BuildContext context,
  String groupId,
  String expenseId,
) async {
  final accepted = await confirmDeleteExpense(context);
  if (!accepted || !context.mounted) return;
  await AppScope.of(context).deleteExpense(groupId, expenseId);
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.open,
    required this.payerName,
    required this.onTap,
    required this.onOpen,
    required this.onDelete,
  });

  final _ExpenseCategory category;
  final bool open;
  final String Function(String id) payerName;
  final VoidCallback onTap;
  final ValueChanged<Expense> onOpen;
  final ValueChanged<Expense> onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              key: Key('category-${category.title}'),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _expenseCount(category.expenses.length),
                            style: const TextStyle(color: muted, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatRub(category.total),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Icon(
                      open ? Icons.expand_less : Icons.expand_more,
                      color: muted,
                    ),
                  ],
                ),
              ),
            ),
            if (open)
              for (final expense in category.expenses)
                InkWell(
                  key: Key('expense-${expense.id}'),
                  onTap: () => onOpen(expense),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 4, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${payerName(expense.payerId)} · сегодня',
                            style: const TextStyle(color: muted, fontSize: 13),
                          ),
                        ),
                        Text(
                          formatRub(expense.amount),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        IconButton(
                          key: Key('delete-expense-${expense.id}'),
                          tooltip: 'Удалить трату',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => onDelete(expense),
                          icon: const Icon(Icons.close, color: muted, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
