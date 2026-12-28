"""Linux benchmark: median wall time and peak RSS of isolated Vim processes."""
from pathlib import Path
import os
import statistics
import subprocess
import sys
import tempfile
import time

config = Path(sys.argv[1] if len(sys.argv) > 1 else '.vimrc').resolve()
times, peaks = [], []
with tempfile.TemporaryDirectory() as temp:
    for run in range(11):
        start = time.perf_counter()
        child = subprocess.Popen(['vim', '-Nu', config, '-n', '-es', '-i', 'NONE', '+qa!'],
                                 cwd=temp, env=dict(os.environ, HOME=temp))
        _, status, usage = os.wait4(child.pid, 0)
        child.returncode = os.waitstatus_to_exitcode(status)
        if child.returncode:
            raise SystemExit(child.returncode)
        if run:  # Discard the first start, which creates the state directories.
            times.append((time.perf_counter() - start) * 1000)
            peaks.append(usage.ru_maxrss)
print(f'{config.name}: median of 10 warm launches including exit: '
      f'{statistics.median(times):.1f} ms, {statistics.median(peaks)/1024:.1f} MiB peak RSS')
