"""Apply native product/version resources and the game icon to an isolated export-template copy."""
import ctypes
from pathlib import Path
import struct

PRODUCT = "SPŠSOL Academy – Angličtina"
ROOT = Path(__file__).resolve().parents[1]
# tools/build_app_icon.gd; the AI edition gets the same file through Godot's own resource editing.
ICON = ROOT / "assets/icons/launcher/anglictina.ico"
RT_ICON, RT_GROUP_ICON = 3, 14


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


def apply(template: Path, version: str, icon: Path = ICON):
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
    existing = icon_resources(template) if icon else {}
    keep = []

    def update(kind, name, language, data):
        # name: an integer ID or a resource name; data None deletes the resource.
        label = ctypes.create_unicode_buffer(name) if isinstance(name, str) else None
        keep.append(label)
        buffer = ctypes.create_string_buffer(data) if data is not None else None
        keep.append(buffer)
        if not kernel.UpdateResourceW(handle, kind, ctypes.addressof(label) if label else name, language,
                                      buffer, len(data) if data is not None else 0):
            error = ctypes.get_last_error()
            kernel.EndUpdateResourceW(handle, True)
            raise ctypes.WinError(error)

    update(16, 1, 0x409, payload)
    if icon:
        # Replace Godot's icon group (GODOT_ICON: the EXE file and the window class) with the game icon.
        groups = sorted(existing.get(RT_GROUP_ICON, []), key=lambda item: (isinstance(item[0], int), str(item[0])))
        name, language = groups[0] if groups else ("GODOT_ICON", 0x409)
        for kind in (RT_ICON, RT_GROUP_ICON):
            for old_name, old_language in existing.get(kind, []):
                update(kind, old_name, old_language, None)
        data = Path(icon).read_bytes()
        reserved, kind, count = struct.unpack_from('<HHH', data)
        assert reserved == 0 and kind == 1 and count > 0, 'Not an ICO file: ' + str(icon)
        group = bytearray(struct.pack('<HHH', 0, 1, count))
        for index in range(count):
            width, height, colors, zero, planes, bits, size, offset = struct.unpack_from('<BBBBHHII', data, 6 + 16 * index)
            update(RT_ICON, index + 1, language, data[offset:offset + size])
            group += struct.pack('<BBBBHHIH', width, height, colors, zero, planes, bits, size, index + 1)
        update(RT_GROUP_ICON, name, language, bytes(group))
    if not kernel.EndUpdateResourceW(handle, False): raise ctypes.WinError(ctypes.get_last_error())


def icon_resources(executable: Path):
    """{RT_ICON|RT_GROUP_ICON: [(name or ID, language), ...]} of a PE file."""
    kernel = ctypes.WinDLL('kernel32', use_last_error=True)
    kernel.LoadLibraryExW.argtypes = [ctypes.c_wchar_p, ctypes.c_void_p, ctypes.c_uint]
    kernel.LoadLibraryExW.restype = ctypes.c_void_p
    kernel.FreeLibrary.argtypes = [ctypes.c_void_p]
    names_proc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p)
    languages_proc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_ushort, ctypes.c_void_p)
    kernel.EnumResourceNamesW.argtypes = [ctypes.c_void_p, ctypes.c_void_p, names_proc, ctypes.c_void_p]
    kernel.EnumResourceLanguagesW.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, languages_proc, ctypes.c_void_p]
    # LOAD_LIBRARY_AS_DATAFILE | LOAD_LIBRARY_AS_IMAGE_RESOURCE: resources only, no code runs.
    module = kernel.LoadLibraryExW(str(executable), None, 0x2 | 0x20)
    if not module: raise ctypes.WinError(ctypes.get_last_error())
    found = {}
    try:
        for kind in (RT_ICON, RT_GROUP_ICON):
            names = []
            kernel.EnumResourceNamesW(module, kind, names_proc(lambda m, t, name, p: names.append(name) or True), None)
            for name in names:
                languages = []
                kernel.EnumResourceLanguagesW(module, kind, name, languages_proc(lambda m, t, n, language, p: languages.append(language) or True), None)
                label = name if name < 0x10000 else ctypes.wstring_at(name)
                found.setdefault(kind, []).extend((label, language) for language in languages)
    finally:
        kernel.FreeLibrary(module)
    return found


def icon_sizes(executable: Path):
    """Sizes in the first icon group of a PE file (the icon Explorer shows), e.g. [16, 24, ..., 256]."""
    kernel = ctypes.WinDLL('kernel32', use_last_error=True)
    kernel.LoadLibraryExW.argtypes = [ctypes.c_wchar_p, ctypes.c_void_p, ctypes.c_uint]
    kernel.LoadLibraryExW.restype = ctypes.c_void_p
    kernel.FindResourceW.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p]
    kernel.FindResourceW.restype = ctypes.c_void_p
    kernel.LoadResource.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
    kernel.LoadResource.restype = ctypes.c_void_p
    kernel.LockResource.argtypes = [ctypes.c_void_p]
    kernel.LockResource.restype = ctypes.c_void_p
    kernel.SizeofResource.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
    kernel.SizeofResource.restype = ctypes.c_uint
    kernel.FreeLibrary.argtypes = [ctypes.c_void_p]
    groups = sorted(icon_resources(executable).get(RT_GROUP_ICON, []), key=lambda item: (isinstance(item[0], int), str(item[0])))
    if not groups: return []
    name = groups[0][0]
    module = kernel.LoadLibraryExW(str(executable), None, 0x2 | 0x20)
    if not module: raise ctypes.WinError(ctypes.get_last_error())
    try:
        label = ctypes.create_unicode_buffer(name) if isinstance(name, str) else None
        found = kernel.FindResourceW(module, ctypes.addressof(label) if label else name, RT_GROUP_ICON)
        data = ctypes.string_at(kernel.LockResource(kernel.LoadResource(module, found)), kernel.SizeofResource(module, found))
    finally:
        kernel.FreeLibrary(module)
    count = struct.unpack_from('<H', data, 4)[0]
    return [struct.unpack_from('<B', data, 6 + 14 * i)[0] or 256 for i in range(count)]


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
