"""Apply native product/version resources to an isolated export-template copy."""
import ctypes
from pathlib import Path
import struct

PRODUCT = "SPŠSOL Academy – Angličtina"


def block(key, value=b'', children=(), text=False, length=None):
    data = bytearray(struct.pack('<HHH', 0, len(value)//2 if text else len(value) if length is None else length, int(text)))
    data += (key+'\0').encode('utf-16-le')
    data += b'\0'*(-len(data) % 4)
    data += value
    for child in children:
        data += b'\0'*(-len(data) % 4)
        data += child
    struct.pack_into('<H', data, 0, len(data))
    return bytes(data)


def apply(template: Path, version: str):
    # This runs before export, while the copy has no embedded game pack.
    # Updating resources on an already exported PE could discard its overlay.
    numbers = [int(n) for n in version.split('.')]
    numbers = (numbers+[0]*4)[:4]
    high, low = numbers[0]<<16 | numbers[1], numbers[2]<<16 | numbers[3]
    fixed = struct.pack('<13I', 0xFEEF04BD, 0x10000, high, low, high, low,
                        0x3f, 0, 0x40004, 1, 0, 0, 0)
    strings = {'ProductName':PRODUCT, 'FileDescription':PRODUCT,
               'FileVersion':version, 'ProductVersion':version,
               'InternalName':PRODUCT, 'OriginalFilename':'SPSSOL-Academy-Anglictina.exe',
               'LegalCopyright':'SPŠSOL Academy – Angličtina, Vít Kellner; Godot Engine contributors (MIT)'}
    table = block('040904b0', children=[block(k, (v+'\0').encode('utf-16-le'), text=True) for k,v in strings.items()], text=True)
    payload = block('VS_VERSION_INFO', fixed, children=[
        block('StringFileInfo', children=[table], text=True),
        block('VarFileInfo', children=[block('Translation', struct.pack('<HH', 0x409, 1200))], text=True)])
    kernel = ctypes.WinDLL('kernel32', use_last_error=True)
    kernel.BeginUpdateResourceW.argtypes = [ctypes.c_wchar_p, ctypes.c_bool]
    kernel.BeginUpdateResourceW.restype = ctypes.c_void_p
    kernel.UpdateResourceW.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_ushort, ctypes.c_void_p, ctypes.c_uint]
    kernel.UpdateResourceW.restype = ctypes.c_bool
    kernel.EndUpdateResourceW.argtypes = [ctypes.c_void_p, ctypes.c_bool]
    kernel.EndUpdateResourceW.restype = ctypes.c_bool
    handle = kernel.BeginUpdateResourceW(str(template), False)
    if not handle: raise ctypes.WinError(ctypes.get_last_error())
    buffer = ctypes.create_string_buffer(payload)
    if not kernel.UpdateResourceW(handle, 16, 1, 0x409, buffer, len(payload)):
        error = ctypes.get_last_error()
        kernel.EndUpdateResourceW(handle, True)
        raise ctypes.WinError(error)
    if not kernel.EndUpdateResourceW(handle, False): raise ctypes.WinError(ctypes.get_last_error())


def read(executable: Path):
    api = ctypes.WinDLL('version', use_last_error=True)
    api.GetFileVersionInfoSizeW.argtypes = [ctypes.c_wchar_p, ctypes.c_void_p]
    api.GetFileVersionInfoSizeW.restype = ctypes.c_uint
    api.GetFileVersionInfoW.argtypes = [ctypes.c_wchar_p, ctypes.c_uint, ctypes.c_uint, ctypes.c_void_p]
    api.VerQueryValueW.argtypes = [ctypes.c_void_p, ctypes.c_wchar_p, ctypes.POINTER(ctypes.c_void_p), ctypes.POINTER(ctypes.c_uint)]
    size = api.GetFileVersionInfoSizeW(str(executable), None)
    if not size: raise ctypes.WinError(ctypes.get_last_error())
    data = ctypes.create_string_buffer(size)
    if not api.GetFileVersionInfoW(str(executable), 0, size, data): raise ctypes.WinError(ctypes.get_last_error())
    result = {}
    for key in ['ProductName', 'FileDescription', 'FileVersion', 'ProductVersion']:
        pointer, length = ctypes.c_void_p(), ctypes.c_uint()
        if not api.VerQueryValueW(data, '\\StringFileInfo\\040904b0\\'+key, ctypes.byref(pointer), ctypes.byref(length)):
            raise ValueError('Missing product resource: '+key)
        result[key] = ctypes.wstring_at(pointer, length.value-1)
    return result
