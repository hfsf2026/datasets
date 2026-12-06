# HFSF2026 shared environment: pre-load the environment's libstdc++.
# pip wheels such as torch and the NVIDIA CUDA libraries otherwise resolve libstdc++.so.6 to the older
# system /lib64 copy, so importing torch before matplotlib, ROOT, ... fails with "CXXABI/GLIBCXX not found".
import ctypes as _ctypes
import os as _os
import sys as _sys

_lib = _os.path.join(_sys.prefix, "lib", "libstdc++.so.6")
if _os.path.exists(_lib):
    try:
        _ctypes.CDLL(_lib, mode=_ctypes.RTLD_GLOBAL)
    except OSError:
        pass
del _ctypes, _os, _sys, _lib
