_NAME = 'Conecta Station'


class Startup:
    def __init__(self, registry, executable):
        self._registry = registry
        self._executable = executable

    def registered(self):
        return self._registry.get(_NAME) == self._command()

    def register(self):
        self._registry.set(_NAME, self._command())

    def _command(self):
        return f'"{self._executable}"'


class WindowsRegistry:
    _RUN = r'Software\Microsoft\Windows\CurrentVersion\Run'

    def get(self, name):
        import winreg

        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, self._RUN) as key:
                return winreg.QueryValueEx(key, name)[0]
        except FileNotFoundError:
            return None

    def set(self, name, value):
        import winreg

        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, self._RUN, 0, winreg.KEY_SET_VALUE) as key:
            winreg.SetValueEx(key, name, 0, winreg.REG_SZ, value)


class _NoStartup:
    def registered(self):
        return True

    def register(self):
        pass


def startup_for(platform, executable):
    if platform == 'win32':
        return Startup(WindowsRegistry(), executable)
    return _NoStartup()
