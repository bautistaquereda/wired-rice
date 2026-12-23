# wired: pink ZapZap tray icon. Loaded through PYTHONPATH (flatpak override --user), it patches
# zapzap.assets.icons.tray_icon right after it is imported. Undo:
#   flatpak override --user --unset-env=PYTHONPATH com.rtosta.zapzap
import os, sys, importlib.abc, importlib.util

# first run the runtime's own sitecustomize (it adds /app/lib/python*/site-packages), which this file shadows
_here = os.path.dirname(os.path.abspath(__file__))
for _d in sys.path:
    _f = os.path.join(_d or ".", "sitecustomize.py")
    if os.path.abspath(_d or ".") != _here and os.path.isfile(_f):
        exec(compile(open(_f).read(), _f, "exec"), {"__name__": "sitecustomize", "__file__": _f})
        break

PINK, HOT = "#f5a9c8", "rgb(224, 96, 126)"
TARGET = "zapzap.assets.icons.tray_icon"

def _patch(mod):
    T = mod.TrayIcon
    T._DEFAULT_NOTIFICATION = T._DEFAULT_NOTIFICATION.replace("rgb(255, 0, 0)", HOT).replace("rgb(255, 255, 255)", "rgb(11, 10, 15)")
    T._getSvgByTheme = staticmethod(lambda theme, notify: T._SYMBOLIC.format(color=PINK, notify=notify))

class _Hook(importlib.abc.MetaPathFinder):
    def find_spec(self, name, path, target=None):
        if name != TARGET: return None
        sys.meta_path.remove(self)
        try: spec = importlib.util.find_spec(name)
        finally: sys.meta_path.insert(0, self)
        if spec is None or spec.loader is None: return spec
        orig = spec.loader.exec_module
        def exec_module(module):
            orig(module)
            try: _patch(module)
            except Exception as e: print("wired tray patch failed:", e, file=sys.stderr)
        spec.loader.exec_module = exec_module
        return spec

sys.meta_path.insert(0, _Hook())
