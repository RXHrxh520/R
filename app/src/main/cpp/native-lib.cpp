#include <jni.h>

#include <string>

extern "C" JNIEXPORT jstring JNICALL
Java_dev_r_app_Native_info(JNIEnv* env, jobject /* this */) {
    std::string s =
        "C++ " + std::to_string(__cplusplus) + " / clang " + __clang_version__;
    return env->NewStringUTF(s.c_str());
}
