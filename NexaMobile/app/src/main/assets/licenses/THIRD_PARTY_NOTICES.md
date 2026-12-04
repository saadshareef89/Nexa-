# Third party notices

- Sherpa ONNX 2.0.3: https://github.com/k2-fsa/sherpa-onnx, Apache-2.0. The official Android AAR is bundled in app/libs. Its dependencies retain their upstream notices.
- English GigaSpeech 3.3M keyword model: https://www.modelscope.cn/models/pkufool/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01, Apache-2.0. Quantized encoder, decoder, joiner and tokens are bundled; Nexa keywords were generated using its BPE model. Original model README is in app assets/licenses.
- Cactus runtime 4.2.2: https://huggingface.co/Cactus-Compute/cactus/tree/main/releases/4.2.2, Apache-2.0. Official ARM64 and ARMv7 static libraries are linked by the JNI bridge.
- Needle 3 weights: https://huggingface.co/Cactus-Compute/needle3, Apache-2.0. The bundled archive is 35,335,380 bytes. It runs locally; the Android JNI bridge does not use Cactus's Python telemetry.
- EdgeToken.kt is a Kotlin adaptation of the token v2 calculation in rany2/edge-tts 7.3.1, copyright rany and contributors: https://github.com/rany2/edge-tts. It is distributed under LGPLv3. The original license and the modified token source are bundled under app assets/licenses. Source for the application and its build configuration is included in this project so the adapted component can be modified and rebuilt.
- AndroidX, Compose, Kotlin, OkHttp, coroutines and Coil retain their respective upstream licenses.

See app/src/main/assets/licenses for the bundled license texts. This file describes bundled dependencies; it does not promise service availability or grant rights to a provider's online service.
