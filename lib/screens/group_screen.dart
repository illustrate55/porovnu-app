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
          const SizedBox(height: 12),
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
          if (you != null) ...[
            const SizedBox(height: 28),
            _OwnPhone(
              groupId: group.id,
              memberId: you.id,
              phone: you.phone,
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
            for (final expense in group.expenses.reversed)
              _ExpenseCard(
                title:
                    expense.note.trim().isEmpty ? 'Трата' : expense.note.trim(),
                subtitle: '${group.nameOf(expense.payerId)} · сегодня',
                amount: formatRub(expense.amount),
              ),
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
                        if (member.phone.trim().isNotEmpty)
                          Text(
                            member.phone.trim(),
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

class _OwnPhone extends StatefulWidget {
  const _OwnPhone({
    required this.groupId,
    required this.memberId,
    required this.phone,
  });

  final String groupId;
  final String memberId;
  final String phone;

  @override
  State<_OwnPhone> createState() => _OwnPhoneState();
}

class _OwnPhoneState extends State<_OwnPhone> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.phone);
  }

  @override
  void didUpdateWidget(_OwnPhone oldWidget) {
    super.didUpdateWidget(oldWidget);
    final switched = oldWidget.memberId != widget.memberId;
    final savedElsewhere =
        oldWidget.phone != widget.phone && _controller.text == oldWidget.phone;
    if (switched || savedElsewhere) {
      _controller.text = widget.phone;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final next = _controller.text.trim();
    if (next == widget.phone.trim()) return;
    await AppScope.of(context).setPhone(widget.groupId, widget.memberId, next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const FieldLabel('Ваш номер для переводов'),
        TextField(
          key: const Key('my-phone'),
          controller: _controller,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          decoration: porovnuInput(hint: '+7 900 123-45-67'),
          onSubmitted: (_) => _save(),
          onTapOutside: (_) => _save(),
        ),
        const SizedBox(height: 8),
        const Text(
          'Номер виден только тому, кто переводит деньги вам.',
          style: TextStyle(color: muted, height: 1.35),
        ),
      ],
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  const _ExpenseCard({
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final String title;
  final String subtitle;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(color: muted, fontSize: 13)),
              ],
            ),
          ),
          Text(amount, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
