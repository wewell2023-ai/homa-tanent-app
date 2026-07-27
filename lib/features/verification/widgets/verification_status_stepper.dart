import 'package:flutter/cupertino.dart';

class VerificationStatusStepper extends StatelessWidget {
  final List<String> steps;
  final int currentIndex;

  const VerificationStatusStepper({
    super.key,
    required this.steps,
    this.currentIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: steps.asMap().entries.map((e) {
        final idx = e.key;
        final label = e.value;
        final active = idx <= currentIndex;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            children: [
              Icon(
                active
                    ? CupertinoIcons.check_mark_circled
                    : CupertinoIcons.circle,
                color: active
                    ? CupertinoColors.activeGreen
                    : CupertinoColors.inactiveGray,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(label)),
            ],
          ),
        );
      }).toList(),
    );
  }
}
