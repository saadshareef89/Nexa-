# Nexa Mobile 2.0

Android 8.0+ companion. ARM64 and ARMv7 builds include real Cactus Needle 3 and Sherpa keyword spotting. Other bundled Android ABIs retain the conservative local command router; native Needle is not available on x86.

## First launch

1. Allow microphone access and notifications. Enable the floating companion permission if you want the slime outside the app.
2. In Settings, save an NVIDIA API key and model identifier, then use **Test key**. The test performs a small real inference and consumes a request.
3. Select Adaptive, NVIDIA only, or Needle/local only. Adaptive executes explicit local commands immediately; other requests use NVIDIA and fall back locally when appropriate. Actions are not repeated after partial cloud execution.
4. Test the microphone and voice separately. STT uses Android's speech service (on-device where supported). TTS tries Edge twice with a bounded wait, then Android TTS. Online STT/offline language availability depends on the installed system speech provider.
5. Enable Hey Nexa if wanted. It uses a bundled offline keyword model, microphone foreground service and a visible notification. Software wake listening uses battery; low power animations do not remove that cost.
6. Optionally choose Nexa as the default Android assistant and add the Talk to Nexa Quick Settings tile. Lock-screen/hardware shortcuts vary by phone.

Drag the slime to either edge, tap to chat, double tap to talk, and hold to hide. A detected wake phrase makes a hidden slime visible again when the display can show overlays. Pause Nexa hides the companion, stops wake listening and disables Nexa's optional accessibility service. Voice can be enabled again in Nexa; screen automation requires re-enabling its service in Android settings.

Accessibility is optional and off in Nexa's settings by default. Alarms, timers and core voice tools do not need it. For a payment app that rejects an enabled accessibility service, disable that service in Android's accessibility settings; hiding or pausing the overlay alone does not disable the service. Nexa does not conceal permissions or bypass app protections.

## Commands and limits

Try “set a five minute timer”, “set alarm for seven AM”, “set volume to 40 percent”, “turn flashlight off”, “open YouTube”, or “device status”. Ambiguous alarm times prompt for AM/PM. Clock intents request an alarm/timer with skip-UI enabled; your Clock app and Android determine whether UI or confirmation is required. Sending the intent does not verify the Clock app's saved alarm.

Allow Camera for flashlight, Contacts for contact lookup, and Bluetooth access on recent Android. Settings exposes these permissions. SMS and WhatsApp messages open drafts for review; calls use the dialer or supported app. Restricted Wi-Fi/Bluetooth operations open Android settings instead of claiming a silent change. Sensitive actions require unlocking. Full chat, settings and the floating chat panel stay behind the lock screen; locked-screen AI requests do not include previous chat history. Arbitrary UI tapping requires the optional accessibility service.

Needle is a tool-routing model, not a general offline chat model. It is loaded lazily, uses one thread in low power mode, filters the tool list, and checks confidence/grounding. Clear local routes avoid loading it. First native initialization/inference can be slower on older phones. The model archive is about 35 MB and a private installed copy is created on first native use.

On Oppo/ColorOS, review background activity and auto-launch settings if the manufacturer stops voice listening. Android force-stop requires reopening Nexa. Neither the assistant role nor user permission guarantees privileged hardware hotword support, continuous operation after force-stop, or compatibility with every payment app.

## Build

Use JDK 17 or 21, Android SDK/platform 34, Build Tools 34.0.0, NDK 28.2.13676358 and CMake 3.22.1. Set `sdk.dir` in local.properties for your machine. The official Sherpa AAR, Cactus ARM libraries and models are included. A Gradle 8.10.2 wrapper is provided.

On Windows with JAVA_HOME configured:

```powershell
.\gradlew.bat :app:assembleDebug :app:testDebugUnitTest :app:lintDebug
```

APKs are in `app/build/outputs/apk/debug/`: use `app-arm64-v8a-debug.apk` for most modern ARM phones, `app-armeabi-v7a-debug.apk` for 32-bit ARM devices, or `app-universal-debug.apk` when unsure. Final named copies are in `artifacts/`. Debug signing is suitable for personal testing. An existing install signed with a different key cannot be updated in place; preserve any needed settings before replacing it. Publishing requires your own release signing and distribution review.

## Verification and research

See BUILD_REPORT.md for the final checks and remaining device tests. No real phone was connected during development. Automated checks do not establish microphone accuracy, measured battery life, or all-device compatibility.

Primary references:

- Android microphone FGS restrictions: https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start
- Android speech service discovery/lifecycle: https://developer.android.com/reference/android/speech/SpeechRecognizer
- VoiceInteractionService: https://developer.android.com/reference/android/service/voice/VoiceInteractionService
- Clock alarm/timer intents: https://developer.android.com/reference/android/provider/AlarmClock
- Edge protocol and token implementation: https://github.com/rany2/edge-tts
- Sherpa Android keyword spotting: https://k2-fsa.github.io/sherpa/onnx/kws/index.html
- Cactus runtime/model: https://github.com/cactus-compute/cactus and https://huggingface.co/Cactus-Compute/needle3

Licenses and source attribution are in THIRD_PARTY_NOTICES.md and app assets/licenses.

The PC server was not changed in this mobile upgrade. The original project.md review still applies to its authentication issue; a mobile pairing token alone does not repair the server command authorization path.
