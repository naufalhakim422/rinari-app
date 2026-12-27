import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  Directory resolveProjectRoot() {
    var dir = Directory.current;
    if (File(p.join(dir.path, 'pubspec.yaml')).existsSync()) {
      return dir;
    }
    final sub = Directory(p.join(dir.path, 'rinari_app'));
    if (File(p.join(sub.path, 'pubspec.yaml')).existsSync()) {
      return sub;
    }
    throw StateError('Unable to locate rinari_app root from ${dir.path}');
  }

  group('Stage C P0 — Android Backup Protection & Release Signing Guard', () {
    late Directory rootDir;

    setUpAll(() {
      rootDir = resolveProjectRoot();
    });

    test('SEC-H-01: AndroidManifest disables allowBackup and binds fullBackupContent & dataExtractionRules', () {
      final manifestFile = File(
        p.join(rootDir.path, 'android', 'app', 'src', 'main', 'AndroidManifest.xml'),
      );
      expect(manifestFile.existsSync(), isTrue);
      final manifest = manifestFile.readAsStringSync();

      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
      expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));

      final backupRulesFile = File(
        p.join(rootDir.path, 'android', 'app', 'src', 'main', 'res', 'xml', 'backup_rules.xml'),
      );
      final extractionRulesFile = File(
        p.join(rootDir.path, 'android', 'app', 'src', 'main', 'res', 'xml', 'data_extraction_rules.xml'),
      );
      expect(backupRulesFile.existsSync(), isTrue);
      expect(extractionRulesFile.existsSync(), isTrue);

      final backupRules = backupRulesFile.readAsStringSync();
      final extractionRules = extractionRulesFile.readAsStringSync();
      for (final domain in const ['root', 'file', 'database', 'sharedpref', 'external']) {
        expect(backupRules, contains('<exclude domain="$domain" path="."'));
        expect(extractionRules, contains('<exclude domain="$domain" path="."'));
      }
      expect(extractionRules, contains('<cloud-backup>'));
      expect(extractionRules, contains('<device-transfer>'));
    });

    test('SEC-H-02: Release buildType prohibits debug signing fallback and guards placeholder applicationId', () {
      final gradleFile = File(
        p.join(rootDir.path, 'android', 'app', 'build.gradle.kts'),
      );
      expect(gradleFile.existsSync(), isTrue);
      final gradle = gradleFile.readAsStringSync();

      // Ensure debug keystore fallback is completely removed from release buildType
      expect(
        gradle.contains('signingConfigs.getByName("debug")'),
        isFalse,
      );
      expect(
        gradle.contains('signingConfig = signingConfigs.findByName("release")'),
        isTrue,
      );
      expect(gradle, contains('SECURITY_BLOCKER [SEC-H-02]'));
      expect(gradle, contains('startsWith("com.example.")'));
      expect(gradle, contains('hasValidReleaseSigning'));
      expect(gradle, contains('isMinifyEnabled = true'));
      expect(gradle, contains('isShrinkResources = true'));
    });
  });
}
