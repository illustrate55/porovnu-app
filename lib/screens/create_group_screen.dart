import 'package:flutter/material.dart';

import '../src/model.dart';
import '../src/widgets.dart';
import 'group_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _title = TextEditingController();
  final _name = TextEditingController();
  final _neighbors = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _name.dispose();
    _neighbors.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Укажите ваше имя.');
      return;
    }
    if (name.length > 40) {
      setState(() => _error = 'Имя не длиннее 40 символов.');
      return;
    }
    final model = AppScope.of(context);
    final group = await model.createGroup(
      title: _title.text,
      yourName: name,
      neighborsRaw: _neighbors.text,
    );
    if (!mounted) return;
    await Navigator.of(context).pushAndRemoveUntil(
      openGroup(group.id, GroupScreen(groupId: group.id)),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PorovnuScaffold(
      showBack: true,
      title: 'Новая группа',
      bottom: [
        FilledButton(onPressed: _submit, child: const Text('Создать')),
      ],
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabel('Название группы'),
          TextField(
            key: const Key('group-title'),
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: porovnuInput(hint: 'Квартира 12'),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Ваше имя'),
          TextField(
            key: const Key('your-name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: porovnuInput(hint: 'Аня'),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Соседи через запятую'),
          TextField(
            key: const Key('neighbors'),
            controller: _neighbors,
            textCapitalization: TextCapitalization.words,
            decoration: porovnuInput(hint: 'Иван, Маша'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Соседи потом входят по коду и указывают только своё имя.',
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
