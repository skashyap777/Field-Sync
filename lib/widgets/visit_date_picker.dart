import 'package:flutter/material.dart';

Future<DateTime?> pickVisitDate(BuildContext context, DateTime initialDate) {
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: DateTime(1),
    lastDate: DateTime(9999, 12, 31),
  );
}
