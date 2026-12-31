// Options come from the environment here, never from Android's system properties.
#pragma once
#define PROPERTY_KEY_MAX 32
#define PROPERTY_VALUE_MAX 92
static inline int property_get(const char *key, char *value, const char *fallback) { return 0; }
