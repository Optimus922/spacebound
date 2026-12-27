"""Run from any directory with Python 3 + Pillow installed."""
import runpy
from pathlib import Path

for script in ('sky', 'flora', 'tiles', 'cast', 'stations', 'items', 'frost', 'prologue', 'biomes', 'depths', 'ocean', 'arsenal'):
    runpy.run_path(str(Path(__file__).with_name(script+'.py')),run_name='__main__')
