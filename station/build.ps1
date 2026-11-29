python -m pip install nuitka
python -m nuitka --onefile --windows-console-mode=disable --enable-plugin=tk-inter `
  --assume-yes-for-downloads --output-filename=ConectaStation.exe --output-dir=dist station.py
