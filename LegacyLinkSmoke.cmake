cmake_minimum_required(VERSION 3.16)
project(legacy_links CXX)
add_executable(legacy-smoke legacy-link-smoke.cc)
target_link_libraries(legacy-smoke PRIVATE hpdf zip jsoncpp_lib)
