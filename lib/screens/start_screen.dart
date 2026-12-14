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
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: PorovnuLogo()),
              const SizedBox(height: 12),
              const Text(
                'Поровну',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Общие траты соседей без регистрации',
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 15),
              ),
              const SizedBox(height: 24),
              const Text(
                'Группы',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: groups.isEmpty
                    ? const Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          'Пока нет групп',
                          style: TextStyle(color: muted, height: 1.35),
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          for (final group in groups.reversed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                child: ListTile(
                                  key: Key('room-${group.id}'),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: const BorderSide(color: line),
                                  ),
                                  title: Text(
                                    group.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: ink,
                                    ),
                                  ),
                                  subtitle: Text(
                                    _subtitle(model, group.id),
                                    style: const TextStyle(color: muted),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        key: Key('rename-room-${group.id}'),
                                        tooltip: 'Изменить название',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => renameGroupTitle(
                                          context,
                                          groupId: group.id,
                                          title: group.title,
                                        ),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: muted,
                                          size: 20,
                                        ),
                                      ),
                                      IconButton(
                                        key: Key('delete-room-${group.id}'),
                                        tooltip: 'Удалить группу',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _deleteRoom(
                                          context,
                                          model,
                                          group.id,
                                        ),
                                        icon: const Icon(
                                          Icons.close,
                                          color: muted,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      openGroup(
                                        group.id,
                                        GroupScreen(groupId: group.id),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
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

  Future<void> _deleteRoom(
    BuildContext context,
    AppModel model,
    String groupId,
  ) async {
    final accepted = await askToDeleteGroup(context);
    if (!accepted || !context.mounted) return;
    await model.deleteGroup(groupId);
  }

  String _subtitle(AppModel model, String groupId) {
    final group = model.group(groupId);
    final you = group?.member(model.youId(groupId) ?? '');
    if (you == null) return groupId;
    return 'Вы: ${you.name}  ·  $groupId';
  }
}
