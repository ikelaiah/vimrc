"""Exercise the native Windows console build on a local drive alias."""
import os
from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[1]
work = Path('V:/Work Space')
folders = [Path(os.environ.get('ChocolateyToolsLocation', 'C:/tools')), Path(os.environ['ProgramFiles'])]
vim = next((exe for folder in folders for exe in (folder / 'Vim').rglob('vim.exe')), None)
if vim is None:
    vim = next(folders[0].rglob('vim.exe'), None)
if vim is None:
    raise FileNotFoundError(f'No native vim.exe in {folders}')
env = dict(os.environ, CS_PLATFORM='native', SSH_CONNECTION='192.0.2.1 22 192.0.2.2 22',
           HOME=str(Path(os.environ['RUNNER_TEMP']) / 'Vim Home'))
for term in ('unknown', 'truecolor'):
    print(vim, work, term, flush=True)
    try:
        subprocess.run([vim, '-es', '-n', '-i', 'NONE', '-V1vim.log', '-Nu', root / '.vimrc',
                        '-S', root / 'tests/portable.vim'], cwd=work, stdin=subprocess.DEVNULL,
                       env=dict(env, COLORTERM=term), timeout=30, check=True)
        assert (work / 'result.txt').read_text().strip() == 'passed'
        (work / 'result.txt').rename(work / (term + '.txt'))
    finally:
        for filename in ('vim.log', 'errors.txt'):
            log = work / filename
            if log.exists():
                print(log.read_text(encoding='utf-8', errors='replace')[-2500:])

library = Path(env['HOME']) / '.vim'
library.mkdir(exist_ok=True)
(library / 'corporate-safe.vim').write_bytes((root / '.vimrc').read_bytes())
subprocess.run([vim, '-es', '-n', '-i', 'NONE', '-V1', '-Nu', root / 'docs/starter.vim',
                '-S', root / 'tests/starter.vim'], cwd=work, stdin=subprocess.DEVNULL,
               env=env, timeout=30, check=True)
assert (work / 'starter.txt').read_text().strip() == 'passed'

discovery = work / 'Discovery'
discovery.mkdir()
subprocess.run([vim, '-es', '-n', '-i', 'NONE', '-V1', '-Nu', root / '.vimrc',
                '-S', root / 'tests/discovery.vim'], cwd=discovery, stdin=subprocess.DEVNULL,
               env=env, timeout=30, check=True)
assert (discovery / 'discovery.txt').read_text().strip() == 'passed'

explore = work / 'Explore'
explore.mkdir()
result = subprocess.run([vim, '-es', '-n', '-i', 'NONE', '-V1', '-Nu', root / '.vimrc',
                '-S', root / 'tests/explore.vim'], cwd=explore, stdin=subprocess.DEVNULL,
               env=env, timeout=30, check=False)
if result.returncode and (explore / 'errors.txt').exists():
    print((explore / 'errors.txt').read_text(encoding='utf-8', errors='replace'))
result.check_returncode()
assert (explore / 'explored.txt').read_text().strip() == 'passed'
