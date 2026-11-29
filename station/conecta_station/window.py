class StationWindow:
    def __init__(self, server, startup, view):
        self._server = server
        self._startup = startup
        self._view = view

    def open(self):
        if not self._startup.registered() and self._view.ask_startup():
            self._startup.register()
        self._start()

    def toggle(self):
        if self._server.running:
            self._server.stop()
            self._show()
        else:
            self._start()

    def _start(self):
        try:
            self._server.start()
        except OSError:
            pass
        self._show()

    def _show(self):
        if self._server.running:
            self._view.show('green', 'Ligado', 'Desligar')
        else:
            self._view.show('red', 'Desligado', 'Ligar')
