# -*- mode: python ; coding: utf-8 -*-


from PyInstaller.utils.hooks import collect_data_files, collect_dynamic_libs, copy_metadata

a = Analysis(
    ['src/nexa_app.py'],
    pathex=['src'],
    binaries=collect_dynamic_libs('uiautomation'),
    datas=[('src/web_stt_bridge.html', 'src')] + collect_data_files('imageio_ffmpeg', includes=['binaries/*.exe']) + copy_metadata('imageio-ffmpeg') + copy_metadata('nvidia-riva-client') + copy_metadata('Markdown'),
    hiddenimports=['nexa_aop_daemon', 'win_ocr', 'image_fetcher', 'sherpa_onnx', 'edge_tts', 'miniaudio', 'sounddevice', 'pynput.keyboard._win32', 'pynput.mouse._win32', 'ddgs', 'pypdf', 'uiautomation', 'comtypes', 'pycaw.pycaw', 'mss', 'bs4', 'markdown', 'dotenv', 'markdown.extensions.tables', 'markdown.extensions.fenced_code', 'markdown.extensions.nl2br', 'riva.client', 'grpc._cython.cygrpc'],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name='Nexa',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    console=False,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    icon=['assets/nexa_logo.ico'],
)
coll = COLLECT(
    exe,
    a.binaries,
    a.datas,
    strip=False,
    upx=True,
    upx_exclude=[],
    name='Nexa',
)
