# Source this file in a shell to use shared development libraries.
export PATH="/data/local/bin:$PATH"
export PKG_CONFIG_PATH="/data/local/lib/pkgconfig:/data/local/lib64/pkgconfig:/data/local/share/pkgconfig:${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="/data/local:${CMAKE_PREFIX_PATH:-}"
export CPATH="/data/local/include:${CPATH:-}"
export LIBRARY_PATH="/data/local/lib:/data/local/lib64:${LIBRARY_PATH:-}"
export LD_LIBRARY_PATH="/data/local/lib:/data/local/lib64:${LD_LIBRARY_PATH:-}"
