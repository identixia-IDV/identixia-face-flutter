cmake_minimum_required(VERSION 3.10)
project(identixia_facesdk LANGUAGES CXX)
# Dart FFI loads libidentixia_face.so from the app folder. This plugin only satisfies the Flutter loader.
set(identixia_facesdk_bundled_libraries "" PARENT_SCOPE)
