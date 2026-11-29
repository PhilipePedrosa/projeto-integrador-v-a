import unittest

from conecta_station.window import StationWindow


class FakeServer:
    def __init__(self, busy=False):
        self.running = False
        self.busy = busy

    def start(self):
        if self.busy:
            raise OSError('port in use')
        self.running = True

    def stop(self):
        self.running = False


class FakeStartup:
    def __init__(self, registered):
        self._registered = registered
        self.registrations = 0

    def registered(self):
        return self._registered

    def register(self):
        self._registered = True
        self.registrations += 1


class FakeView:
    def __init__(self, answer=True):
        self.answer = answer
        self.questions = 0
        self.shown = None

    def ask_startup(self):
        self.questions += 1
        return self.answer

    def show(self, color, label, button):
        self.shown = (color, label, button)


def open_window(registered=True, answer=True):
    server, startup, view = FakeServer(), FakeStartup(registered), FakeView(answer)
    window = StationWindow(server, startup, view)
    window.open()
    return window, server, startup, view


class StationWindowTest(unittest.TestCase):
    def test_asks_to_start_with_the_computer_and_registers_on_yes(self):
        _, _, startup, view = open_window(registered=False)

        self.assertEqual(view.questions, 1)
        self.assertEqual(startup.registrations, 1)

    def test_does_not_register_on_no(self):
        _, _, startup, _ = open_window(registered=False, answer=False)

        self.assertFalse(startup.registered())

    def test_does_not_ask_when_it_already_starts_with_the_computer(self):
        _, _, _, view = open_window(registered=True)

        self.assertEqual(view.questions, 0)

    def test_opens_with_the_server_on(self):
        _, server, _, view = open_window()

        self.assertTrue(server.running)
        self.assertEqual(view.shown, ('green', 'Ligado', 'Desligar'))

    def test_the_button_turns_the_server_off(self):
        window, server, _, view = open_window()

        window.toggle()

        self.assertFalse(server.running)
        self.assertEqual(view.shown, ('red', 'Desligado', 'Ligar'))

    def test_the_button_turns_the_server_on_again(self):
        window, server, _, view = open_window()

        window.toggle()
        window.toggle()

        self.assertTrue(server.running)
        self.assertEqual(view.shown, ('green', 'Ligado', 'Desligar'))


    def test_stays_off_when_the_port_is_busy(self):
        server, view = FakeServer(busy=True), FakeView()

        StationWindow(server, FakeStartup(True), view).open()

        self.assertEqual(view.shown, ('red', 'Desligado', 'Ligar'))
