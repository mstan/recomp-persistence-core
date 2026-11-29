# Static zlib 1.3.1 built from the source carried in third_party/zlib.
# The carried files are byte-identical to the upstream release tarball
# (zlib-1.3.1.tar.gz, SHA-256 9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23);
# SHA256SUMS pins each file and is checked at configure time.
# Symbols are built with Z_PREFIX (z_compress2, ...) so this private copy never
# collides with another zlib linked into the same program.
include_guard(GLOBAL)
include(CheckIncludeFile)
include(CheckTypeSize)

set(_rpc_zlib_dir "${CMAKE_CURRENT_LIST_DIR}/../third_party/zlib")
get_filename_component(_rpc_zlib_dir "${_rpc_zlib_dir}" ABSOLUTE)

file(STRINGS "${_rpc_zlib_dir}/SHA256SUMS" _rpc_zlib_manifest)
set(_rpc_zlib_sources)
foreach(_line IN LISTS _rpc_zlib_manifest)
  if(NOT _line MATCHES "^([0-9a-f]+)  ([A-Za-z0-9_.]+)$")
    message(FATAL_ERROR "recomp-persistence-core: malformed zlib manifest line: ${_line}")
  endif()
  set(_want "${CMAKE_MATCH_1}")
  set(_name "${CMAKE_MATCH_2}")
  if(NOT EXISTS "${_rpc_zlib_dir}/${_name}")
    message(FATAL_ERROR "recomp-persistence-core: carried zlib file missing: ${_name}")
  endif()
  file(SHA256 "${_rpc_zlib_dir}/${_name}" _have)
  if(NOT _have STREQUAL _want)
    message(FATAL_ERROR "recomp-persistence-core: carried zlib file ${_name} does not match its pinned SHA-256")
  endif()
  if(_name MATCHES "\\.c$")
    list(APPEND _rpc_zlib_sources "${_rpc_zlib_dir}/${_name}")
  endif()
endforeach()

add_library(recomp_persistence_zlib STATIC ${_rpc_zlib_sources})
set_target_properties(recomp_persistence_zlib PROPERTIES
  C_STANDARD 99 C_EXTENSIONS ON POSITION_INDEPENDENT_CODE ON)
target_include_directories(recomp_persistence_zlib SYSTEM PUBLIC "${_rpc_zlib_dir}")
target_compile_definitions(recomp_persistence_zlib PUBLIC Z_PREFIX)

# Same host checks as upstream's CMake/configure, which bake these into zconf.h.
check_include_file(unistd.h RPC_ZLIB_HAVE_UNISTD_H)
if(RPC_ZLIB_HAVE_UNISTD_H)
  target_compile_definitions(recomp_persistence_zlib PUBLIC HAVE_UNISTD_H)
endif()
set(_rpc_saved_required_definitions "${CMAKE_REQUIRED_DEFINITIONS}")
list(APPEND CMAKE_REQUIRED_DEFINITIONS -D_LARGEFILE64_SOURCE=1)
check_type_size(off64_t RPC_ZLIB_OFF64_T)
set(CMAKE_REQUIRED_DEFINITIONS "${_rpc_saved_required_definitions}")
if(HAVE_RPC_ZLIB_OFF64_T)
  target_compile_definitions(recomp_persistence_zlib PUBLIC _LARGEFILE64_SOURCE=1)
endif()
if(MSVC)
  target_compile_definitions(recomp_persistence_zlib PRIVATE
    _CRT_SECURE_NO_DEPRECATE _CRT_NONSTDC_NO_DEPRECATE)
endif()
