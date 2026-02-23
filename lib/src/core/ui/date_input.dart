import 'package:flutter/material.dart';

Future<void> pickDateIntoController(
  BuildContext context,
  TextEditingController controller, {
  DateTime? firstDate,
  DateTime? lastDate,
}) async {
  final currentText = controller.text.trim();
  DateTime initial = DateTime.now();
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(currentText)) {
    final parsed = DateTime.tryParse(currentText);
    if (parsed != null) initial = parsed;
  }

  final picked = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: firstDate ?? DateTime(2000, 1, 1),
    lastDate: lastDate ?? DateTime(2100, 12, 31),
  );
  if (picked != null) {
    controller.text = picked.toIso8601String().substring(0, 10);
  }
}

InputDecoration dateInputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    suffixIcon: const Icon(Icons.calendar_today_outlined),
  );
}
