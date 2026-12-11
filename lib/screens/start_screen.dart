import 'package:flutter/material.dart';

import '../src/model.dart';
import '../src/widgets.dart';
import 'create_group_screen.dart';
import 'group_screen.dart';
import 'join_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = AppScope.of(context);
    final groups = model.snapshot.groups;
    return Scaffold(
      backgroundColor: page,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              const Center(child: PorovnuLogo()),
              const SizedBox(height: 20),
              const Text(
                'Поровну',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Общие траты соседей без регистрации',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 15),
              ),
              if (groups.isNotEmpty) ...[
                const SizedBox(height: 28),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Группы на этом устройстве',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                for (final group in groups)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(group.title),
                    subtitle: Text(_subtitle(model, group.id)),
                    trailing: const Icon(Icons.chevron_right, color: muted),
                    onTap: () {
                      Navigator.of(context).push(
                        openGroup(group.id, GroupScreen(groupId: group.id)),
                      );
                    },
                  ),
              ],
              const Spacer(flex: 3),
              FilledButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CreateGroupScreen(),
                    ),
                  );
                },
                child: const Text('Создать группу'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () async {
                  final id = await Navigator.of(context).push<String>(
                    MaterialPageRoute<String>(
                      builder: (_) => const JoinScreen(),
                    ),
                  );
                  if (id == null || !context.mounted) return;
                  await Navigator.of(context)
                      .push(openGroup(id, GroupScreen(groupId: id)));
                },
                child: const Text('Войти по коду'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle(AppModel model, String groupId) {
    final group = model.group(groupId);
    final you = group?.member(model.youId(groupId) ?? '');
    if (you == null) return groupId;
    return 'Вы: ${you.name}  ·  $groupId';
  }
}
