"""Verify the build without editing checkout files."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile

root = Path(__file__).resolve().parents[1]
version = (root / 'VERSION').read_text().strip()
assert f'## [{version}]' in (root / 'CHANGELOG.md').read_text()
assert f'version-{version}-' in (root / 'README.md').read_text()
for path in ['README.md', 'docs/installation.md']:
    assert f'/v{version}/.vimrc' in (root / path).read_text()

with tempfile.TemporaryDirectory() as tmp:
    work = Path(tmp)
    for path in ('src', 'docs', 'assets', 'demo', 'scripts'):
        shutil.copytree(root / path, work / path)
    for path in ('VERSION', 'LICENSE', 'CHANGELOG.md', 'README.md', '.vimrc'):
        shutil.copy(root / path, work / path)

    def build(*args, error=None):
        result = subprocess.run([sys.executable, 'scripts/build.py', *args],
                                cwd=work, capture_output=True, text=True)
        if error:
            assert result.returncode and error in result.stderr, result.stderr
        else:
            assert result.returncode == 0, result.stderr

    build('--check', '--package')
    dist = work / 'dist'
    first = {p.name: p.read_bytes() for p in dist.iterdir()}
    (work / '.vimrc').write_text('stale')
    build('--check', error='stale')
    build('--package')
    assert first == {p.name: p.read_bytes() for p in dist.iterdir()}
    for line in first['SHA256SUMS'].decode().splitlines():
        checksum, name = line.split()
        assert hashlib.sha256(first[name]).hexdigest() == checksum
    with ZipFile(dist / f'corporate-safe-vim-{version}.zip') as archive:
        assert archive.testzip() is None
        assert archive.read('.vimrc') == first['corporate-safe.vimrc'] == (root / '.vimrc').read_bytes()
        assert archive.read('docs/keyboard.md') == (root / 'docs/keyboard.md').read_bytes()
        assert not any(n.startswith(('src/', 'scripts/')) for n in archive.namelist())

    # Exercise the downloadable file with no source tree alongside it.
    run = work / 'standalone'
    run.mkdir()
    shutil.copy(dist / 'corporate-safe.vimrc', run / 'vimrc')
    subprocess.run(['vim', '-Nu', 'vimrc', '-n', '-i', 'NONE', '-es',
                    '+call feedkeys(" f?", "xt")',
                    '+if !search("Find file in project path", "n") | cquit | endif',
                    '+CorporateSafeHealth',
                    f"+if g:corporate_safe_vim_version !=# '{version}' | cquit | endif",
                    '+qa!'], cwd=run, env=dict(os.environ, HOME=str(run)), check=True)

    catalog = work / 'src/mappings.tsv'
    with catalog.open('a') as out:
        out.write('s\tnnoremap <leader>ss :quit<CR>\tConflicting key\n')
    build(error='Duplicate mapping')
print('Reproducibility, freshness, duplicate detection and standalone startup passed.')
