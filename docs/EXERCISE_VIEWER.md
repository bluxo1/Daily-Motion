# 3D exercise library

From **Train**, open **Exercise library**, then use the **Open 3D
exercise library** button on Android or iOS. The same viewer remains
available from the exercise picker.
The viewer is a separate reference route. Its exercise IDs and selections
stay within the viewer. The workout picker, saved workout identities,
training records and synchronization envelopes continue to use Daily Motion's
existing catalog.

## Upstream and compatibility

The bundle pins the signed TalkToFit `v2.1.1` commit
`39726b02589a2a7ff136323a9f1ab55918089aee`. That release contains
680 exercises and 1,360 clips for its two original body models. It includes
the original rotation, playback, muscle highlighting, frame scrubbing and
form comparison controls. [Upstream release](https://github.com/cihataykas/talktofit-3d-exercises/releases/tag/v2.1.1)

The app embeds the upstream web viewer in the system WebView. Android API 29
and iOS 16 remain the app's minimum versions. The viewer uses the device's
WebGL2 support. Flutter opens a route-scoped loopback server that serves only
the prepared bundle. A random path isolates each viewer session, the page
loads resources from its local origin, and closing the route stops the
server. Android release and iOS allow viewer HTTP on the exact loopback
address. The app continues to require HTTPS for external services.

## Build and checks

From the repo root, with Node.js 24.20.0 and Python on PATH:

```sh
python tools/prepare_exercise_viewer.py --upstream-checks
```

The preparation step verifies the archive SHA-256, installs the locked upstream
Node dependencies and builds the original web source with a JavaScript target
compatible with Safari 16. It checks the complete exercise and clip roster and
compares every packaged catalog, clip, rig, skin and equipment file byte-for-byte
with the source archive. It does not invoke the upstream asset generators.
The unpacked bundle is about 301 MB and lives in the ignored
`apps/mobile/assets/talktofit/` directory. It ships with the app and needs no
network connection at runtime. CI prepares it before running tests or building
the app.

The viewer's **Viewer licenses** button opens the bundled TalkToFit, gym3d,
three.js and Vite notices. Vite supplies the generated module preload helper.
The Flutter package notices are available through the same app license page.
[Upstream provenance](https://github.com/cihataykas/talktofit-3d-exercises/blob/39726b02589a2a7ff136323a9f1ab55918089aee/PROVENANCE.md)

## Verification

All 11 upstream tests passed. A Chromium WebGL smoke test at a 393 px viewport
loaded both body models and exercised rotation, playback speed, frame scrubbing,
muscle highlighting and form comparison entirely over loopback.

The Flutter regression run passed 815 tests with 45 existing environment-gated
skips. The API regression run passed 777 tests with zero skips and ran 42 of
those Flutter cases separately against real FastAPI and PostgreSQL. The three
hosted-provider cases require a configured hosted environment. Interactive
WebView behavior on physical Android and iOS devices still needs verification.
