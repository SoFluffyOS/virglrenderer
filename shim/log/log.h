// Mesa's Android code expects the platform's header, which the NDK does not have.
#pragma once
#include <android/log.h>
#define LOG_PRI(priority, tag, ...) __android_log_print(priority, tag, __VA_ARGS__)
