# Flutter 引擎連結設定：由官方模板產生，一般不需修改
cmake_minimum_required(VERSION 3.14)
set(EPHEMERAL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/ephemeral")
include(CheckCXXSourceCompiles)
add_library(flutter INTERFACE)
target_link_libraries(flutter INTERFACE flutter_wrapper_app flutter_wrapper_plugin)
add_library(flutter_wrapper_app STATIC
  "ephemeral/cpp_client_wrapper/core_implementations.cc"
  "ephemeral/cpp_client_wrapper/flutter_engine.cc"
  "ephemeral/cpp_client_wrapper/flutter_view_controller.cc"
  "ephemeral/cpp_client_wrapper/plugin_registrar.cc"
  "ephemeral/cpp_client_wrapper/standard_codec.cc"
)
apply_standard_settings(flutter_wrapper_app)
target_include_directories(flutter_wrapper_app PUBLIC "${EPHEMERAL_DIR}")
target_link_libraries(flutter_wrapper_app PUBLIC flutter)
add_library(flutter_wrapper_plugin STATIC
  "ephemeral/cpp_client_wrapper/plugin_registrar.cc"
)
apply_standard_settings(flutter_wrapper_plugin)
target_include_directories(flutter_wrapper_plugin PUBLIC "${EPHEMERAL_DIR}")
target_link_libraries(flutter_wrapper_plugin PUBLIC flutter)
include(generated_plugins.cmake)
