
//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#if __has_include(<url_launcher_linux/url_launcher_plugin.h>)
#include <url_launcher_linux/url_launcher_plugin.h>
#define HAS_URL_LAUNCHER_LINUX
#endif

void fl_register_plugins(FlPluginRegistry* registry) {
#ifdef HAS_URL_LAUNCHER_LINUX
  g_autoptr(FlPluginRegistrar) url_launcher_linux_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "UrlLauncherPlugin");
  url_launcher_plugin_register_with_registrar(url_launcher_linux_registrar);
#endif
}
