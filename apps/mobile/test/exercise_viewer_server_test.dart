import 'dart:io';

import 'package:daily_motion/features/exercise_viewer_server.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _ViewerBundle extends CachingAssetBundle {
  _ViewerBundle({this.failEntry = false});

  final bool failEntry;
  static const _files = {
    '$exerciseViewerAssets/index.html': [60, 98, 62],
    '$exerciseViewerAssets/clips/exercise-male.bin': [0, 128, 255],
    'assets/other.json': [123, 125],
  };

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage({
        for (final path in _files.keys)
          path: [
            {'asset': path},
          ],
      })!;
    }
    if (failEntry && key == '$exerciseViewerAssets/index.html') {
      throw StateError('Viewer asset read failed');
    }
    return ByteData.sublistView(Uint8List.fromList(_files[key]!));
  }
}

void main() {
  test(
    'an asset read failure returns an error and leaves the route available',
    () async {
      final server = await ExerciseViewerServer.start(
        _ViewerBundle(failEntry: true),
      );
      addTearDown(server.close);
      final client = HttpClient()..findProxy = (_) => 'DIRECT';
      addTearDown(() => client.close(force: true));

      final entry = await (await client.getUrl(server.entryPoint)).close();
      expect(entry.statusCode, HttpStatus.internalServerError);
      expect(await entry.expand((bytes) => bytes).toList(), isEmpty);

      final clip = await (await client.getUrl(
        server.entryPoint.resolve('clips/exercise-male.bin'),
      )).close();
      expect(clip.statusCode, HttpStatus.ok);
      expect(await clip.expand((bytes) => bytes).toList(), [0, 128, 255]);
    },
  );

  test(
    'serves original viewer files only under the private loopback path',
    () async {
      final server = await ExerciseViewerServer.start(_ViewerBundle());
      addTearDown(server.close);
      final client = HttpClient()..findProxy = (_) => 'DIRECT';
      addTearDown(() => client.close(force: true));

      Future<HttpClientResponse> request(
        Uri uri, {
        String method = 'GET',
      }) async => (await client.openUrl(method, uri)).close();

      final entry = server.entryPoint;
      expect(entry.host, '127.0.0.1');
      expect(
        server.containsEntryPoint(entry.replace(fragment: 'exercise/female')),
        true,
      );
      expect(server.containsEntryPoint(Uri.parse('file:///index.html')), false);
      expect(
        server.containsEntryPoint(Uri.https('example.test', entry.path)),
        false,
      );

      final page = await request(entry);
      expect(page.statusCode, HttpStatus.ok);
      expect(page.headers.contentType!.mimeType, 'text/html');
      expect(
        page.headers.value('Content-Security-Policy'),
        contains("connect-src 'self'"),
      );
      await page.drain<void>();

      final clip = await request(entry.resolve('clips/exercise-male.bin'));
      expect(clip.statusCode, HttpStatus.ok);
      expect(clip.headers.contentType!.mimeType, 'application/octet-stream');
      expect(await clip.expand((bytes) => bytes).toList(), [0, 128, 255]);

      for (final uri in [
        entry.resolve('/index.html'),
        entry.resolve('other.json'),
        entry.resolve('../assets/other.json'),
      ]) {
        final blocked = await request(uri);
        expect(blocked.statusCode, HttpStatus.notFound);
        await blocked.drain<void>();
      }
      final write = await request(entry, method: 'POST');
      expect(write.statusCode, HttpStatus.notFound);
      await write.drain<void>();
    },
  );
}
