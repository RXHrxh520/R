cmake_minimum_required(VERSION 3.22)
project(r LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_library(r SHARED native-lib.cpp)

target_compile_options(r PRIVATE
    -fvisibility=hidden
    -ffunction-sections
    -fdata-sections
    -Wall
    -Wextra
)

# 16 KB page 对齐：Android 15+ 的 16 KB 内核硬性要求
target_link_options(r PRIVATE
    -Wl,-z,max-page-size=16384
    -Wl,--gc-sections
    -Wl,--build-id=sha1
)

target_link_libraries(r log)
