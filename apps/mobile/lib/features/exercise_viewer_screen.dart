import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'exercise_viewer_server.dart';

class ExerciseViewerScreen extends StatefulWidget {
  const ExerciseViewerScreen({super.key});

  @override
  State<ExerciseViewerScreen> createState() => _ExerciseViewerScreenState();
}

class _ExerciseViewerScreenState extends State<ExerciseViewerScreen> {
  static bool _licensesRegistered = false;
  ExerciseViewerServer? _server;
  WebViewController? _controller;
  bool _loading = true;
  bool _failed = false;
  bool get _supported => Platform.isAndroid || Platform.isIOS;

  @override
  void initState() {
    super.initState();
    if (_supported) unawaited(_open());
  }

  Future<void> _open() async {
    try {
      final server = await ExerciseViewerServer.start(rootBundle);
      if (!mounted) {
        await server.close();
        return;
      }
      _server = server;
      final controller = WebViewController();
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            return uri != null && server.containsEntryPoint(uri)
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() => _failed = true);
            }
          },
        ),
      );
      if (!mounted) return;
      setState(() => _controller = controller);
      await controller.loadRequest(server.entryPoint);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    unawaited(_server?.close());
    super.dispose();
  }

  void _showLicenses() {
    if (!_licensesRegistered) {
      _licensesRegistered = true;
      LicenseRegistry.addLicense(() async* {
        const licenses = {
          'TalkToFit 3D Exercises': 'TALKTOFIT-LICENSE.txt',
          'gym3d': 'equipment/gym3d-LICENSE.txt',
          'three.js': 'THREE-LICENSE.txt',
          'Vite (module preload helper)': 'VITE-LICENSE.md',
        };
        for (final entry in licenses.entries) {
          yield LicenseEntryWithLineBreaks(
            [entry.key],
            await rootBundle.loadString('$exerciseViewerAssets/${entry.value}'),
          );
        }
      });
    }
    showLicensePage(context: context);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text('3D exercise library'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Viewer licenses',
            onPressed: _showLicenses,
          ),
        ],
      ),
      body: SafeArea(
        child: !_supported
            ? const Center(
                child: Text('The 3D viewer is available on Android and iOS.'),
              )
            : _failed
            ? const Center(
                child: Text('The 3D exercise library could not be opened.'),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  if (controller != null) WebViewWidget(controller: controller),
                  if (_loading)
                    const Center(child: CircularProgressIndicator()),
                ],
              ),
      ),
    );
  }
}
