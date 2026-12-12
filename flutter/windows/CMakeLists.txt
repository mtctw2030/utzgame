# Windows 版建置設定（CMake）：定義專案名稱、執行檔名稱與 Flutter 函式庫連結
cmake_minimum_required(VERSION 3.14)
project(utz_gomoku LANGUAGES CXX)

# 執行檔名稱（.exe 檔名）
set(BINARY_NAME "utz_gomoku")

cmake_policy(VERSION 3.14...3.25)

# Flutter 引擎與外掛的建置設定
add_subdirectory(flutter)

# 應用程式本體（runner 資料夾內的 C++ 程式）
add_subdirectory(runner)
