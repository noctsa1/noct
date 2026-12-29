import 'package:flutter_test/flutter_test.dart';

import 'package:noct/app_version.dart';

void main() {
  test(
    'Aplikasi hanya cocok dengan versi dan build terbaru yang sama persis',
    () {
      expect(
        AppVersion.matchesRemote(latestVersion: '2.4.0', latestBuildNumber: 40),
        isTrue,
      );
      expect(
        AppVersion.matchesRemote(latestVersion: '2.4.0', latestBuildNumber: 39),
        isFalse,
      );
      expect(
        AppVersion.matchesRemote(latestVersion: '2.4.0', latestBuildNumber: 38),
        isFalse,
      );
      expect(
        AppVersion.matchesRemote(latestVersion: '2.4.0', latestBuildNumber: 37),
        isFalse,
      );
      expect(
        AppVersion.matchesRemote(latestVersion: '2.4.1', latestBuildNumber: 39),
        isFalse,
      );
    },
  );
}
