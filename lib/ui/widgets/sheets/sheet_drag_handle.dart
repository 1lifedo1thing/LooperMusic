import 'package:flutter/material.dart';

/// The sheets' drag handle (Figma Frame 68014): an 85 x 7 tab in #4D4D4D,
/// nearly square on top and rounded below, 15 below the sheet's top edge
/// (callers keep that gap).
class SheetDragHandle extends StatelessWidget {
  const SheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: SizedBox(
      width: 85,
      height: 7,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFF4D4D4D),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(1.17),
            bottom: Radius.circular(5.83),
          ),
        ),
      ),
    ),
  );
}
