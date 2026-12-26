import 'dart:convert';
import 'dart:io';

import '../../../apps/mobile/lib/domain/workout.dart';

void main() {
  final input = jsonDecode(stdin.readLineSync()!) as List;
  stdout.writeln(
    jsonEncode([
      for (final row in input)
        steppedReps((row as List)[0] as String, row[1] as int),
    ]),
  );
}
