import argparse
import sys
import tkinter
from pathlib import Path

from conecta_station.server import StationServer
from conecta_station.startup import startup_for
from conecta_station.tk_view import TkView
from conecta_station.window import StationWindow


def main():
    executable = Path(sys.argv[0]).resolve()
    parser = argparse.ArgumentParser()
    parser.add_argument('--key-file', default=executable.with_name('station.key'))
    parser.add_argument('--port', type=int, default=80)
    args = parser.parse_args()

    root = tkinter.Tk()
    window = None
    view = TkView(root, on_toggle=lambda: window.toggle())
    server = StationServer(Path(args.key_file).read_text().strip().encode(), args.port)
    window = StationWindow(server, startup_for(sys.platform, executable), view)
    window.open()
    root.mainloop()
    server.stop()


if __name__ == '__main__':
    main()
