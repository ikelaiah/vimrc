"""Optional Linux benchmark. Creates up to 50,000 empty files in a temporary tree."""
import os
from pathlib import Path
import subprocess
import tempfile
import time

config = Path('.vimrc').resolve()
with tempfile.TemporaryDirectory() as folder:
    root = Path(folder)
    home, tree = root / 'Home', root / 'Tree'
    home.mkdir()
    tree.mkdir()
    (root / 'measure.vim').write_text("""
let start = reltime()
CorporateSafeOverview
let first = reltimefloat(reltime(start))*1000
let shown = len(b:all_rows)
let start = reltime()
call feedkeys('m', 'xt')
let more = reltimefloat(reltime(start))*1000
let start = reltime()
call feedkeys('q', 'xt')
call writefile([printf('%d rows, first %.1f ms, next %.1f ms, close %.1f ms', shown, first, more, reltimefloat(reltime(start))*1000)], '../stats')
qa!
""")
    for i in range(500):
        part = tree / f'folder{i:03d}'
        part.mkdir()
        for j in range(100):
            (part / f'{j:03d}.py').touch()
        if i not in (9, 99, 499):
            continue
        command = ['vim', '-Nu', config, '-i', 'NONE', '-es']
        start = time.perf_counter()
        subprocess.run(command + ['+qa!'], cwd=tree, env=dict(os.environ, HOME=str(home)), check=True)
        launch = 1000 * (time.perf_counter() - start)
        child = subprocess.Popen(command + ['-S', root / 'measure.vim'], cwd=tree,
                                 env=dict(os.environ, HOME=str(home)))
        _, status, usage = os.wait4(child.pid, 0)
        child.returncode = os.waitstatus_to_exitcode(status)
        if child.returncode:
            raise SystemExit(child.returncode)
        print(f'{100*(i+1)} files, launch+exit {launch:.1f} ms, '
              f'{usage.ru_maxrss/1024:.1f} MiB peak RSS, {(root/"stats").read_text().strip()}')
