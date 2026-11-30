import 'package:flutter/material.dart';

/// A block of a long settings page: its title on the left, an optional [action] (an add
/// button) on the right, then its [children], with room below before the next block.
class TitledSection extends StatelessWidget {
  const TitledSection({
    required this.title,
    required this.children,
    this.action,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            ?action,
          ],
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    ),
  );
}
