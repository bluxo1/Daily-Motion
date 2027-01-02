import 'package:daily_motion/auth/configuration.dart';
import 'package:daily_motion/build_features.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('showcase enables the full feature set only outside release', () {
    const defaults = BuildFeatures(release: false, showcase: false);
    const showcase = BuildFeatures(release: false, showcase: true);
    const release = BuildFeatures(
      release: true,
      showcase: true,
      routinesRequested: true,
      structuralRequested: true,
      measurementsRequested: true,
      supersetsRequested: true,
      measuredRoutinesRequested: true,
      routineDeletionRequested: true,
    );
    for (final features in [defaults, showcase, release]) {
      final transport = features.connect(
        Uri.https('api.example.test'),
        () async => null,
        allowLoopbackHttp: false,
      );
      addTearDown(transport.close);
      expect(transport.routineSyncEnabled, features == showcase);
      expect(transport.structuralWorkoutSyncEnabled, features == showcase);
      expect(transport.measuredWorkoutSyncEnabled, features == showcase);
      expect(transport.supersetSyncEnabled, features == showcase);
      expect(transport.measuredRoutineSyncEnabled, false);
      expect(transport.routineDeletionEnabled, false);
    }
  });

  test('showcase can select contract 7, 8, or 9 for compatibility checks', () {
    const versions = [
      BuildFeatures(release: false, showcase: true),
      BuildFeatures(
        release: false,
        showcase: true,
        measuredRoutinesRequested: true,
      ),
      BuildFeatures(
        release: false,
        showcase: true,
        routineDeletionRequested: true,
      ),
    ];
    for (final (index, features) in versions.indexed) {
      final transport = features.connect(
        Uri.https('api.example.test'),
        () async => null,
        allowLoopbackHttp: false,
      );
      addTearDown(transport.close);
      expect(transport.planningContract, 7 + index);
    }
  });

  test('showcase requires HTTPS real-account configuration and a separate namespace', () {
    AuthConfiguration configure({
      String environment = 'showcase',
      bool release = false,
      bool fixture = false,
      String token = '',
      String api = 'https://api.example.test',
      String supabase = 'https://id.example.test',
    }) => AuthConfiguration(
      apiUrl: api,
      supabaseUrl: supabase,
      publishableKey: 'sb_publishable_client_key',
      environment: environment,
      release: release,
      syntheticFixture: fixture,
      syntheticToken: token,
    );

    final config = configure();
    expect(config.development, false);
    expect(
      config.namespace,
      isNot(configure(environment: 'production').namespace),
    );
    final invalid = throwsA(isA<AuthFailure>());
    expect(() => configure(release: true), invalid);
    expect(() => configure(fixture: true), invalid);
    expect(() => configure(token: 'synthetic'), invalid);
    expect(() => configure(api: 'http://127.0.0.1'), invalid);
    expect(() => configure(supabase: 'http://127.0.0.1'), invalid);
  });
}
