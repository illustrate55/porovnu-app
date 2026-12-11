import 'package:flutter/material.dart';

import '../src/widgets.dart';

class StatusScreen extends StatelessWidget {
  const StatusScreen({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
    this.detail,
  });

  final String title;
  final String message;
  final IconData icon;
  final Color color;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return PorovnuScaffold(
      bottom: [
        FilledButton(
          onPressed: () => closeToGroup(context),
          child: const Text('К группе'),
        ),
      ],
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 72),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 36),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: ink,
              height: 1.25,
            ),
          ),
          if (detail != null && detail!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 16),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, height: 1.35),
          ),
        ],
      ),
    );
  }
}
