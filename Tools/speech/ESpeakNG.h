/* Used by configure and the server so that a runtime-only install works. */
#include <dlfcn.h>

static void *
openESpeakNG(void)
{
#ifdef __APPLE__
  void *handle = dlopen("libespeak-ng.1.dylib", RTLD_NOW | RTLD_LOCAL);
  return handle ? handle : dlopen("libespeak-ng.dylib", RTLD_NOW | RTLD_LOCAL);
#else
  void *handle = dlopen("libespeak-ng.so.1", RTLD_NOW | RTLD_LOCAL);
  return handle ? handle : dlopen("libespeak-ng.so", RTLD_NOW | RTLD_LOCAL);
#endif
}
