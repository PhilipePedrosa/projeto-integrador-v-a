import tkinter
from tkinter import messagebox


class TkView:
    def __init__(self, root, on_toggle):
        self._root = root
        root.title('Conecta Station')
        root.resizable(False, False)
        frame = tkinter.Frame(root, padx=24, pady=20)
        frame.pack()
        self._canvas = tkinter.Canvas(frame, width=20, height=20, highlightthickness=0)
        self._circle = self._canvas.create_oval(2, 2, 18, 18, outline='')
        self._canvas.grid(row=0, column=0)
        self.label = tkinter.Label(frame, width=10, anchor='w', font=('Segoe UI', 12))
        self.label.grid(row=0, column=1, padx=(8, 16))
        self.button = tkinter.Button(frame, width=10, command=on_toggle)
        self.button.grid(row=0, column=2)

    def ask_startup(self):
        return messagebox.askyesno(
            'Conecta Station', 'Iniciar o servidor do posto junto com o computador?', parent=self._root
        )

    def show(self, color, label, button):
        self._canvas.itemconfigure(self._circle, fill=color)
        self.label['text'] = label
        self.button['text'] = button

    def circle_color(self):
        return self._canvas.itemcget(self._circle, 'fill')
