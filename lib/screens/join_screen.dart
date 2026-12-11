import 'package:flutter/material.dart';

import '../src/model.dart';
import '../src/widgets.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, this.initialCode});

  final String? initialCode;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  late final TextEditingController _code;
  final _name = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController(text: widget.initialCode ?? '');
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final model = AppScope.of(context);
    final result = await model.join(rawCode: _code.text, name: _name.text);
    if (!mounted) return;
    if (result.error.isNotEmpty) {
      setState(() => _error = result.error);
      return;
    }
    Navigator.of(context).pop(result.groupId);
  }

  @override
  Widget build(BuildContext context) {
    return PorovnuScaffold(
      showBack: true,
      title: 'Вход по коду',
      bottom: [
        FilledButton(onPressed: _submit, child: const Text('Войти')),
      ],
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabel('Код группы'),
          TextField(
            key: const Key('join-code'),
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            decoration: porovnuInput(hint: 'Код'),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Ваше имя'),
          TextField(
            key: const Key('join-name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: porovnuInput(hint: 'Маша'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Аккаунт не нужен. Достаточно кода группы и имени.',
            style: TextStyle(color: muted, height: 1.35),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: debtRed)),
          ],
        ],
      ),
    );
  }
}
