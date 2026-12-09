#
# Generated file, do not edit.
#

list(APPEND FLUTTER_PLUGIN_LIST
  app_links_linux
  better_player_linux
  desktop_drop
  device_screen_brightness
  dynamic_color
  ffmpeg_kit_extended_flutter
  file_selector_linux
  flutter_acrylic
  flutter_media_session
  flutter_secure_storage_linux
  heic_native
  media_core_audio
  media_core_native
  mpv_audio_kit
  multiview_desktop
  open_file_linux
  refresh_rate
  restart_app
  system_theme
  url_launcher_linux
  volume_controller
  media_kit_video
  webview_all_linux
)

list(APPEND FLUTTER_FFI_PLUGIN_LIST
  fjs
  jni
)

set(PLUGIN_BUNDLED_LIBRARIES)

foreach(plugin ${FLUTTER_PLUGIN_LIST})
  add_subdirectory(flutter/ephemeral/.plugin_symlinks/${plugin}/linux plugins/${plugin})
  target_link_libraries(${BINARY_NAME} PRIVATE ${plugin}_plugin)
  list(APPEND PLUGIN_BUNDLED_LIBRARIES $<TARGET_FILE:${plugin}_plugin>)
  list(APPEND PLUGIN_BUNDLED_LIBRARIES ${${plugin}_bundled_libraries})
endforeach(plugin)

foreach(ffi_plugin ${FLUTTER_FFI_PLUGIN_LIST})
  add_subdirectory(flutter/ephemeral/.plugin_symlinks/${ffi_plugin}/linux plugins/${ffi_plugin})
  list(APPEND PLUGIN_BUNDLED_LIBRARIES ${${ffi_plugin}_bundled_libraries})
endforeach(ffi_plugin)
