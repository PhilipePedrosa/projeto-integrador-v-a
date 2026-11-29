import unittest

try:
    import tkinter
except ImportError:
    tkinter = None


@unittest.skipIf(tkinter is None, 'Tkinter is not installed on this computer.')
class TkViewTest(unittest.TestCase):
    def setUp(self):
        from conecta_station.tk_view import TkView

        self.root = tkinter.Tk()
        self.root.withdraw()
        self.toggled = 0
        self.view = TkView(self.root, on_toggle=self.toggle)

    def tearDown(self):
        self.root.destroy()

    def toggle(self):
        self.toggled += 1

    def test_shows_the_color_the_label_and_the_button(self):
        self.view.show('green', 'Ligado', 'Desligar')

        self.assertEqual(self.view.circle_color(), 'green')
        self.assertEqual(self.view.label['text'], 'Ligado')
        self.assertEqual(self.view.button['text'], 'Desligar')

    def test_the_button_calls_the_toggle(self):
        self.view.button.invoke()

        self.assertEqual(self.toggled, 1)
