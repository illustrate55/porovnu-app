import 'package:flutter/material.dart';

const teal = Color(0xFF149688);
const debtRed = Color(0xFFE14D5A);
const ink = Color(0xFF1C2424);
const muted = Color(0xFF8A9393);
const line = Color(0xFFE3E7E7);
const page = Color(0xFFF7F8F8);
const orange = Color(0xFFF0A04B);
const canvas = Color(0xFFDDE4E4);

class PorovnuLogo extends StatelessWidget {
  const PorovnuLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 78,
      height: 58,
      child: Stack(
        children: [
          Positioned(left: 0, top: 14, child: _Dot(color: orange, size: 34)),
          Positioned(left: 26, top: 0, child: _Dot(color: teal, size: 40)),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({super.key, required this.name, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter =
        name.trim().isEmpty ? '?' : name.trim().substring(0, 1).toUpperCase();
    final colors = [
      teal,
      orange,
      const Color(0xFF7AA2D6),
      const Color(0xFFE58AB0),
    ];
    final color = colors[name.hashCode.abs() % colors.length];
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: color.withValues(alpha: 0.18),
      child: Text(
        letter,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.4,
        ),
      ),
    );
  }
}

class RoleChip extends StatelessWidget {
  const RoleChip({super.key, required this.you});

  final bool you;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: you ? teal : const Color(0xFFEEF1F1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        you ? 'ВЫ' : 'УЧАСТНИК',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: you ? Colors.white : muted,
        ),
      ),
    );
  }
}

class PorovnuScaffold extends StatelessWidget {
  const PorovnuScaffold({
    super.key,
    required this.body,
    this.title,
    this.showBack = false,
    this.bottom = const [],
  });

  final Widget body;
  final String? title;
  final bool showBack;
  final List<Widget> bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: page,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showBack)
              const Align(
                alignment: Alignment.centerLeft,
                child: BackButton(color: ink),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: ink,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                  body,
                ],
              ),
            ),
            if (bottom.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < bottom.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      bottom[i],
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
    );
  }
}

InputDecoration porovnuInput({String? hint, String? error}) {
  return InputDecoration(
    hintText: hint,
    errorText: error,
    hintStyle: const TextStyle(color: Color(0xFFB0B8B8)),
  );
}

void closeToGroup(BuildContext context) {
  Navigator.of(context).popUntil(
    (route) => route.settings.name == '/group' || route.isFirst,
  );
}

Route<void> openGroup(String groupId, Widget screen) {
  return MaterialPageRoute<void>(
    settings: const RouteSettings(name: '/group'),
    builder: (_) => screen,
  );
}

Future<bool> askToDeleteGroup(BuildContext context) async {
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
                'Удалить группу?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Группа, траты и долги пропадут с этого устройства.',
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
