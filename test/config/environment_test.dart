import 'dart:io';

import 'package:echurch_desktop/config/environment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a versão mostrada em Configurações > Geral é a do pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();
    final version = pubspec.firstWhere((line) => line.startsWith('version:')).substring('version:'.length).trim().split('+').first;
    expect(Environment.appVersion, version, reason: 'mudou o version do pubspec.yaml: atualize Environment.appVersion');
  });
}
