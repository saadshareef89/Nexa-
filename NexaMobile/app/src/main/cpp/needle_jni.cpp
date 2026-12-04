#include <jni.h>
#include <mutex>
#include <string>
#ifdef NEXA_HAS_CACTUS
#include "cactus.h"
#include <sys/mman.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#endif

namespace {
std::mutex engine_mutex;
#ifdef NEXA_HAS_CACTUS
void* mapped = nullptr;
size_t mapped_size = 0;
std::string tool_index;
std::string last_schema;
#endif
std::string utf(JNIEnv* env, jstring value) {
    if (!value) return {};
    const char* p = env->GetStringUTFChars(value, nullptr);
    std::string result = p ? p : "";
    if (p) env->ReleaseStringUTFChars(value, p);
    return result;
}
}
extern "C" JNIEXPORT jlong JNICALL
Java_com_nexa_mobile_ai_NeedleEngine_nativeInit(JNIEnv* env, jobject, jstring path, jint threads, jint) {
#ifdef NEXA_HAS_CACTUS
    std::lock_guard<std::mutex> lock(engine_mutex);
    if (mapped) return 1;
    const auto filename = utf(env, path);
    int fd = open(filename.c_str(), O_RDONLY);
    if (fd < 0) return 0;
    struct stat info{};
    if (fstat(fd, &info) != 0 || info.st_size <= 0) { close(fd); return 0; }
    void* data = mmap(nullptr, info.st_size, PROT_READ, MAP_PRIVATE, fd, 0);
    close(fd);
    if (data == MAP_FAILED) return 0;
    cactus_set_threads(threads);
    int result = cactus_load(static_cast<const unsigned char*>(data), info.st_size);
    if (result < 0 || !(cactus_models() & CACTUS_TEXT)) { munmap(data, info.st_size); return 0; }
    mapped = data; mapped_size = info.st_size;
    tool_index = filename + ".tools";
    return 1;
#else
    return 0;
#endif
}
extern "C" JNIEXPORT jbyteArray JNICALL
Java_com_nexa_mobile_ai_NeedleEngine_nativeGenerate(JNIEnv* env, jobject, jlong handle, jbyteArray query, jbyteArray tools, jint max_tokens) {
#ifdef NEXA_HAS_CACTUS
    std::lock_guard<std::mutex> lock(engine_mutex);
    if (!mapped || !handle) return nullptr;
    if (!query || !tools) return nullptr;
    std::string input(env->GetArrayLength(query), '\0');
    std::string schema(env->GetArrayLength(tools), '\0');
    env->GetByteArrayRegion(query, 0, input.size(), reinterpret_cast<jbyte*>(input.data()));
    env->GetByteArrayRegion(tools, 0, schema.size(), reinterpret_cast<jbyte*>(schema.data()));
    cactus_reset();
    if (last_schema != schema) {
        if (cactus_init("device: Android phone. assistant: Nexa. Only use details supplied by the user.", schema.c_str(), tool_index.c_str()) < 0) return nullptr;
        last_schema = schema;
    }
    char output[32768] = {};
    const int result = cactus_complete(input.c_str(), nullptr, 0, max_tokens, output, sizeof(output));
    if (result < 0) return nullptr;
    const auto count = static_cast<jsize>(std::char_traits<char>::length(output));
    auto resultBytes = env->NewByteArray(count);
    env->SetByteArrayRegion(resultBytes, 0, count, reinterpret_cast<const jbyte*>(output));
    return resultBytes;
#else
    return nullptr;
#endif
}
extern "C" JNIEXPORT void JNICALL
Java_com_nexa_mobile_ai_NeedleEngine_nativeRelease(JNIEnv*, jobject, jlong) {
    // Runtime owns global model state; retain the read-only mapping for process lifetime.
    // Reset caches between requests, avoiding repeated model loads on small devices.
}
