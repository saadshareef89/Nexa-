# Nexa Mobile 2.0 build report

Build date: 30 November 2026 (Asia/Calcutta).

## Completed checks

- Gradle 8.10.2, JDK 21, Android SDK 34: debug APK build completed for ARM64, ARMv7, x86 and x86_64, plus a universal package.
- Eight unit tests passed: Edge token v2 reference vectors and local command parsing/validation (timers, AM/PM, percentages, unmute and ambiguous/negated requests).
- Android lint completed with zero errors. Remaining warnings are recorded in app/build/reports/lint-results-debug.html; they include compatibility/dependency notices. The API 26-33 Quick Settings fallback has a narrowly scoped deprecation suppression because those versions lack the newer overload.
- Official Edge TTS host smoke test returned 11,232 audio bytes for a public sample phrase. This tests provider access from this computer; it does not test Android speaker playback.
- Official Needle 4.2.2 host runner and the bundled Needle 3 weights routed “Could you brighten the display to 40 percent?” to set_brightness(level=40), confidence 0.9558, with no ungrounded values. The runner reported 80.4 MB peak RAM on this computer; that is not an Android memory measurement. No phone action was executed by the host test.
- The quantized Sherpa model initialized successfully with the generated Hey Nexa / Hey Nexta keyword file.
- ARM64 APK signature was checked using Android apksigner; APK v2 signing verified. Package identity is com.nexa.mobile, version 2 / 2.0.0, min SDK 26, target SDK 34.
- Packaging checks confirmed the model archive, wake assets, native libraries and license/source notices. Unused Sherpa C/C++ API libraries were excluded after inspecting the JNI library's dependencies.

## Device verification still needed

No physical phone was connected. A software emulator could not become usable without hardware acceleration and was stopped. Therefore actual Oppo/ColorOS microphone behavior, lock-screen listening, wake phrase recognition accuracy, adaptive keyboard positioning, audio playback, battery use, Clock intent behavior and payment app compatibility remain unverified on hardware. A successful build is not proof of those outcomes.

Nexa's accessibility integration is optional. Payment apps may require disabling the actual service in Android settings. Default assistant selection does not grant unrestricted control, hardware hotword support, or operation after force-stop. Core alarms/timers use Clock intents and report a request rather than verified alarm creation.

## Installable files

- artifacts/Nexa-Mobile-2.0-arm64-v8a.apk: 83.7 MiB; SHA-256 da826dbb21b492e393b4b11ad1e2151bf451c6dd8c5d0a61687114e2c921acd9
- artifacts/Nexa-Mobile-2.0-armeabi-v7a.apk: 74.9 MiB; SHA-256 788b03acd99328c032d042f6ffec90f4a89a35da78b0e1fab775d4686df24fe1
- artifacts/Nexa-Mobile-2.0-universal.apk: 165.4 MiB; SHA-256 7f23378cef78864eac08bb9678b600af435da3c3adf5eb66c3b7b97d4d448aea

These APKs use debug signing for personal testing. See README.md for setup, build commands, supported modes and limitations. Source and license notices remain in the project.
