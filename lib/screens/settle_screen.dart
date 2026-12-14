import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../src/data.dart';
import '../src/model.dart';
import '../src/widgets.dart';
import 'status_screen.dart';

class SettleScreen extends StatefulWidget {
  const SettleScreen({
    super.key,
    required this.groupId,
    required this.fromId,
    required this.toId,
    required this.amount,
    required this.notes,
  });

  final String groupId;
  final String fromId;
  final String toId;
  final int amount;
  final List<String> notes;

  @override
  State<SettleScreen> createState() => _SettleScreenState();
}

class _SettleScreenState extends State<SettleScreen> {
  Future<void> _copy(String value, String notice) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(notice)));
  }

  Future<void> _mark(String creditor) async {
    final model = AppScope.of(context);
    final accepted = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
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
                const Text(
                  'Отметить расчёт?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Да, перевёл(а)'),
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
    if (accepted != true || !mounted) return;
    await model.markTransfer(
      widget.groupId,
      Debt(
        fromId: widget.fromId,
        toId: widget.toId,
        amount: widget.amount,
        notes: widget.notes,
      ),
    );
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => StatusScreen(
          title: waitingTitle(creditor),
          message: 'Деньги переводятся в приложении банка.',
          icon: Icons.schedule,
          color: teal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = AppScope.of(context).group(widget.groupId);
    final creditor = group?.nameOf(widget.toId) ?? 'участнику';
    final member = group?.member(widget.toId);
    final phone = member?.phone.trim() ?? '';
    final bank = member?.bank.trim() ?? '';
    return PorovnuScaffold(
      showBack: true,
      title: settlementTitle(creditor),
      bottom: [
        FilledButton(
          onPressed: () => _mark(creditor),
          child: const Text('Я перевёл(а)'),
        ),
      ],
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Text(
            formatRub(widget.amount),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w700,
              color: teal,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Номер $creditor',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 8),
          if (phone.isEmpty)
            Text(
              'У $creditor номер не указан. Пусть этот человек откроет группу под своим именем и впишет свой номер.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, height: 1.4),
            )
          else
            _CopyValue(
              valueKey: const Key('phone'),
              value: phone,
              onCopy: () => _copy(phone, 'Телефон скопирован'),
            ),
          const SizedBox(height: 20),
          Text(
            'Банк $creditor',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 8),
          if (bank.isEmpty)
            Text(
              'У $creditor банк не указан. Пусть этот человек откроет группу под своим именем и впишет свой банк.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, height: 1.4),
            )
          else
            _CopyValue(
              valueKey: const Key('bank'),
              value: bank,
              onCopy: () => _copy(bank, 'Банк скопирован'),
            ),
          TextButton(
            onPressed: () => _copy('${widget.amount}', 'Сумма скопирована'),
            child: const Text('Скопировать сумму'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Скопируйте сумму, номер и банк и переведите деньги в приложении этого банка. Здесь отмечается только факт перевода.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _CopyValue extends StatelessWidget {
  const _CopyValue({
    required this.valueKey,
    required this.value,
    required this.onCopy,
  });

  final Key valueKey;
  final String value;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: line),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                key: valueKey,
                style: const TextStyle(fontSize: 18, color: ink),
              ),
            ),
            IconButton(
              onPressed: onCopy,
              icon: const Icon(Icons.copy, color: teal),
            ),
          ],
        ),
      ),
    );
  }
}
