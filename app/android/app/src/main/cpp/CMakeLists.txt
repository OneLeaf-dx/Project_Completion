cmake_minimum_required(VERSION 3.22.1)
project(oneleaf_llama CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# llama.h 取自 llama_flutter_android 內附的 llama.cpp 原始碼（路徑由 app/build.gradle.kts 傳入），
# 與它編出的 libllama.so 是同一版；函式在執行時以 dlopen 取得，連結時不依賴 libllama.so
if(NOT LLAMA_CPP_DIR)
    message(FATAL_ERROR "LLAMA_CPP_DIR 未設定")
endif()

add_library(oneleaf_llama SHARED oneleaf_llama.cpp)
target_include_directories(oneleaf_llama PRIVATE
    ${LLAMA_CPP_DIR}/include
    ${LLAMA_CPP_DIR}/ggml/include
)
target_link_libraries(oneleaf_llama log dl)
# Android 15 起支援 16 KB 分頁，與 llama_flutter_android 相同
target_link_options(oneleaf_llama PRIVATE "-Wl,-z,max-page-size=16384")
