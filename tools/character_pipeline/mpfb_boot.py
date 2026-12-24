"""Boot MPFB2 inside headless bpy (used by the character pipeline)."""
import importlib, sys
import bpy, addon_utils

PKG = "bl_ext.user_default.mpfb"


def boot():
    addon_utils.enable(PKG, default_set=True, persistent=True)
    return PKG


def mod(name, key):
    m = importlib.import_module(PKG + "." + name)
    return getattr(m, key)
