import unittest

from conecta_station.startup import Startup, WindowsRegistry, startup_for


class FakeRegistry:
    def __init__(self):
        self.values = {}

    def get(self, name):
        return self.values.get(name)

    def set(self, name, value):
        self.values[name] = value


class StartupTest(unittest.TestCase):
    def test_is_not_registered_at_first(self):
        self.assertFalse(Startup(FakeRegistry(), r'C:\Conecta\ConectaStation.exe').registered())

    def test_registers_the_utility_to_start_with_the_computer(self):
        registry = FakeRegistry()
        startup = Startup(registry, r'C:\Conecta\ConectaStation.exe')

        startup.register()

        self.assertTrue(startup.registered())
        self.assertEqual(registry.values['Conecta Station'], r'"C:\Conecta\ConectaStation.exe"')


    def test_uses_the_registry_of_windows_on_windows(self):
        startup = startup_for('win32', r'C:\Conecta\ConectaStation.exe')

        self.assertIsInstance(startup._registry, WindowsRegistry)

    def test_never_asks_on_other_systems(self):
        startup = startup_for('darwin', '/Applications/station.py')

        self.assertTrue(startup.registered())
