"""Generate and verify the current lean embedded Planner design."""
from pathlib import Path
import runpy
runpy.run_path(str(Path(__file__).with_name("embedded_design.py")),run_name="__main__")
