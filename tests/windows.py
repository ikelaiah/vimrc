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
