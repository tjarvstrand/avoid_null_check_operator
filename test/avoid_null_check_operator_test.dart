import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('dart analyze flags only the postfix null assertion', () async {
    final project = await Directory.systemTemp.createTemp('null_check_test_');
    addTearDown(() => project.delete(recursive: true));

    await File.fromUri(project.uri.resolve('pubspec.yaml')).writeAsString('''
name: sample
environment:
  sdk: ^3.10.0
''');
    await File.fromUri(project.uri.resolve('analysis_options.yaml')).writeAsString('''
plugins:
  avoid_null_check_operator:
    path: ${jsonEncode(Directory.current.path)}
''');
    await File.fromUri(project.uri.resolve('sample.dart')).writeAsString('''
int length(String? value) => value!.length;
bool invert(bool value) => !value;
int increment(int value) => value++;
''');

    final result = await Process.run(Platform.resolvedExecutable, [
      'analyze',
      '--format=machine',
    ], workingDirectory: project.path);
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    // Dart 3.10 can print the same plugin diagnostic more than once.
    final diagnostics = const LineSplitter().convert(result.stdout as String).toSet();
    expect(diagnostics, hasLength(1));
    expect(diagnostics.single, startsWith('INFO|STATIC_WARNING|AVOID_NULL_CHECK_OPERATOR|'));
    expect(diagnostics.single, contains('sample.dart|1|30|6|Avoid using the null check operator (!).'));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
