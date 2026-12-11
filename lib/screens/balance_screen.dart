import 'package:flutter/material.dart';

import '../src/data.dart';
import '../src/model.dart';
import '../src/widgets.dart';
import 'settle_screen.dart';
import 'status_screen.dart';

class BalanceScreen extends StatelessWidget {
  const BalanceScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final group = model.group(groupId);
    if (group == null) {
      return const Scaffold(body: Center(child: Text('Группа не найдена.')));
    }
    final youId = model.youId(group.id);
    final debts = debtsOf(group);
    final yours = [
      for (final debt in debts)
        if (debt.fromId == youId) debt,
    ];
    final others = [
      for (final debt in debts)
        if (debt.fromId != youId) debt,
    ];

    return PorovnuScaffold(
      showBack: true,
      title: 'Баланс группы',
      bottom: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('К группе'),
        ),
      ],
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (debts.isEmpty)
            const Text('Долгов нет.', style: TextStyle(color: muted))
          else ...[
            for (final debt in yours)
              _Row(
                title: 'Вы → ${group.nameOf(debt.toId)}',
                subtitle: [
                  yourDebtLine(group.nameOf(debt.toId), debt.amount),
                  ...debt.notes,
                ].join('\n'),
                amount: debt.amount,
                color: debtRed,
                onTap: () => _openYours(context, group, debt),
              ),
            for (final debt in others)
              _Row(
                title:
                    '${group.nameOf(debt.fromId)} → ${group.nameOf(debt.toId)}',
                subtitle:
                    '${otherDebtLine(group.nameOf(debt.fromId), group.nameOf(debt.toId), debt.amount)}\nДолг другого участника',
                amount: debt.amount,
                color: muted,
              ),
          ],
        ],
      ),
    );
  }

  void _openYours(BuildContext context, Group group, Debt debt) {
    final pending = group.settlements.where(
      (item) =>
          item.isPending &&
          item.fromId == debt.fromId &&
          item.toId == debt.toId,
    );
    if (pending.isNotEmpty) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StatusScreen(
            title: waitingTitle(group.nameOf(debt.toId)),
            message:
                'Деньги переводятся в приложении банка. Долг закроется после подтверждения.',
            icon: Icons.schedule,
            color: teal,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettleScreen(
          groupId: group.id,
          fromId: debt.fromId,
          toId: debt.toId,
          amount: debt.amount,
          notes: debt.notes,
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.color,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final int amount;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: muted, height: 1.3),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              formatRub(amount),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
