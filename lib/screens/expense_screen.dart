import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../src/data.dart';
import '../src/model.dart';
import '../src/widgets.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key, required this.groupId, this.expenseId});

  final String groupId;
  final String? expenseId;

  bool get editing => expenseId != null;

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _selected = <String>{};
  String? _payerId;
  String? _error;
  var _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final model = AppScope.of(context);
    final group = model.group(widget.groupId);
    if (group == null || group.members.isEmpty) return;
    Expense? existing;
    if (widget.expenseId != null) {
      for (final item in group.expenses) {
        if (item.id == widget.expenseId) {
          existing = item;
          break;
        }
      }
      if (existing == null) return;
    }
    _ready = true;
    if (existing != null) {
      _amount.text = '${existing.amount}';
      _note.text = existing.note;
      _payerId = existing.payerId;
      _selected.addAll(existing.memberIds);
      return;
    }
    final you = model.youId(group.id);
    _payerId = group.member(you ?? '')?.id ?? group.members.first.id;
    _selected.addAll(group.members.map((member) => member.id));
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final payerId = _payerId;
    if (payerId == null) return;
    final model = AppScope.of(context);
    final error = widget.editing
        ? await model.updateExpense(
            groupId: widget.groupId,
            expenseId: widget.expenseId!,
            amountRaw: _amount.text,
            note: _note.text,
            payerId: payerId,
            memberIds: _selected,
          )
        : await model.addExpense(
            groupId: widget.groupId,
            amountRaw: _amount.text,
            note: _note.text,
            payerId: payerId,
            memberIds: _selected,
          );
    if (!mounted) return;
    if (error.isNotEmpty) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final id = widget.expenseId;
    if (id == null) return;
    final accepted = await confirmDeleteExpense(context);
    if (!accepted || !mounted) return;
    final error = await AppScope.of(context).deleteExpense(widget.groupId, id);
    if (!mounted) return;
    if (error.isNotEmpty) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _pickPayer(Group group) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              for (final member in group.members)
                ListTile(
                  key: Key('payer-${member.name}'),
                  leading: PersonAvatar(name: member.name, size: 36),
                  title: Text(member.name),
                  onTap: () => Navigator.pop(context, member.id),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null) return;
    setState(() => _payerId = picked);
  }

  @override
  Widget build(BuildContext context) {
    final group = AppScope.of(context).group(widget.groupId);
    if (group == null) {
      return const Scaffold(body: Center(child: Text('Группа не найдена.')));
    }
    final payerId = _payerId ?? group.members.first.id;
    final payer = group.member(payerId);
    final amount = int.tryParse(_amount.text.trim());
    final preview = splitPreview(
      amount,
      _selected.length,
      splitMakesSense(_selected, payerId),
    );
    final amountError = _error != null && (amount == null || amount <= 0);

    return PorovnuScaffold(
      showBack: true,
      title: widget.editing ? 'Изменить трату' : 'Новая трата',
      bottom: [
        FilledButton(onPressed: _save, child: const Text('Сохранить')),
        if (widget.editing)
          TextButton(
            key: const Key('delete-expense'),
            style: TextButton.styleFrom(foregroundColor: debtRed),
            onPressed: _delete,
            child: const Text('Удалить трату'),
          ),
      ],
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabel('Сумма, ₽'),
          TextField(
            key: const Key('expense-amount'),
            controller: _amount,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: porovnuInput(
              hint: '1200',
              error: amountError ? 'Укажите сумму' : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Описание'),
          TextField(
            key: const Key('expense-note'),
            controller: _note,
            textCapitalization: TextCapitalization.sentences,
            decoration: porovnuInput(hint: 'Продукты'),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Кто заплатил'),
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: line),
            ),
            child: InkWell(
              key: const Key('payer'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => _pickPayer(group),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        payer?.name ?? '',
                        style: const TextStyle(fontSize: 16, color: ink),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down, color: muted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'На кого делить поровну',
            style: TextStyle(fontWeight: FontWeight.w700, color: ink),
          ),
          const SizedBox(height: 4),
          for (final member in group.members)
            InkWell(
              onTap: () {
                setState(() {
                  if (_selected.contains(member.id)) {
                    _selected.remove(member.id);
                  } else {
                    _selected.add(member.id);
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Checkbox(
                      value: _selected.contains(member.id),
                      activeColor: teal,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      onChanged: (checked) {
                        setState(() {
                          if (checked ?? false) {
                            _selected.add(member.id);
                          } else {
                            _selected.remove(member.id);
                          }
                        });
                      },
                    ),
                    PersonAvatar(name: member.name, size: 32),
                    const SizedBox(width: 12),
                    Text(member.name, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ),
          if (preview != null) ...[
            const SizedBox(height: 8),
            Text(
              preview,
              style: TextStyle(
                color: _error != null && !amountError ? debtRed : muted,
              ),
            ),
          ],
          if (_error != null && !amountError) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: debtRed)),
          ],
        ],
      ),
    );
  }
}

Future<bool> confirmDeleteExpense(BuildContext context) async {
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) {
      return Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Удалить трату?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Сумма пропадёт из баланса.',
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
  return accepted == true;
}
