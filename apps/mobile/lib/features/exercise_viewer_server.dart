import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

const exerciseViewerAssets = 'assets/talktofit';

/// Serves only the bundled viewer from a route-scoped loopback origin.
class ExerciseViewerServer {
  ExerciseViewerServer._(this._server, this._bundle, this._assets, this._token);

  final HttpServer _server;
  final AssetBundle _bundle;
  final Set<String> _assets;
  final String _token;

  Uri get entryPoint => Uri(
    scheme: 'http',
    host: '127.0.0.1',
    port: _server.port,
    path: '/$_token/index.html',
  );

  bool containsEntryPoint(Uri uri) =>
      uri.scheme == entryPoint.scheme &&
      uri.authority == entryPoint.authority &&
      uri.path == entryPoint.path;

  static Future<ExerciseViewerServer> start(AssetBundle bundle) async {
    final manifest = await AssetManifest.loadFromAssetBundle(bundle);
    final assets = manifest
        .listAssets()
        .where((asset) => asset.startsWith('$exerciseViewerAssets/'))
        .toSet();
    if (!assets.contains('$exerciseViewerAssets/index.html')) {
      throw StateError('The bundled exercise viewer is missing.');
    }
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final viewer = ExerciseViewerServer._(
      server,
      bundle,
      assets,
      const Uuid().v4(),
    );
    server.listen(viewer._serve);
    return viewer;
  }

  Future<void> close() async {
    await _server.close(force: true);
  }

  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    try {
      final parts = request.uri.pathSegments;
      final asset = parts.length < 2
          ? ''
          : '$exerciseViewerAssets/${parts.skip(1).join('/')}';
      if (request.method != 'GET' ||
          request.headers.value(HttpHeaders.hostHeader) !=
              entryPoint.authority ||
          parts.isEmpty ||
          parts.first != _token ||
          !_assets.contains(asset)) {
        response.statusCode = HttpStatus.notFound;
        return;
      }

      final ByteData bytes;
      try {
        bytes = await _bundle.load(asset);
      } on FlutterError {
        response.statusCode = HttpStatus.internalServerError;
        return;
      }
      response.headers
        ..contentType = _contentType(asset)
        ..set('X-Content-Type-Options', 'nosniff')
        ..set('Referrer-Policy', 'no-referrer')
        ..set(
          'Content-Security-Policy',
          "default-src 'none'; script-src 'self'; connect-src 'self'; "
              "style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; "
              "base-uri 'none'; frame-ancestors 'none'; form-action 'none'",
        );
      response.add(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
    } on SocketException {
      // The WebView can leave while an asset response is in flight.
    } finally {
      try {
        await response.close();
      } on SocketException {
        // Route disposal also closes pending sockets.
      } on HttpException {
        // The connection may already have closed.
      }
    }
  }

  static ContentType _contentType(String path) =>
      switch (path.split('.').last) {
        'html' => ContentType.html,
        'css' => ContentType('text', 'css', charset: 'utf-8'),
        'js' => ContentType('text', 'javascript', charset: 'utf-8'),
        'json' => ContentType.json,
        'jpg' || 'jpeg' => ContentType('image', 'jpeg'),
        'txt' => ContentType.text,
        _ => ContentType.binary,
      };
}
