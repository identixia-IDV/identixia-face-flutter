cmake_minimum_required(VERSION 3.14)
project(identixia_facesdk LANGUAGES CXX)
# Dart FFI loads identixia_face.dll from the app folder. This plugin only satisfies the Flutter loader.
set(identixia_facesdk_bundled_libraries "" PARENT_SCOPE)
