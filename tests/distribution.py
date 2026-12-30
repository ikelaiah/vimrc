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
        assert archive.read('docs/starter.vim') == first['starter.vim']
        for name in ('main.py', 'tests/test_customer.py', 'sql/customers.sql', 'README.md'):
            assert archive.read('demo/legacy-app/' + name)
        assert archive.read('docs/learning-a-codebase.md')
        for asset in ('docs/notebook.md', 'assets/notebook.png', 'assets/report.png'):
            assert archive.read(asset) == (root / asset).read_bytes()
        assert archive.testzip() is None
        assert archive.read('.vimrc') == first['corporate-safe.vimrc'] == (root / '.vimrc').read_bytes()
        assert archive.read('docs/keyboard.md') == (root / 'docs/keyboard.md').read_bytes()
        assert not any(n.startswith(('src/', 'scripts/')) for n in archive.namelist())

        archive.extractall(work / 'bundle')

    # Follow the packaged tutorial using only the released files.
    demo = work / 'bundle/demo/legacy-app'
    exercise = work / 'walkthrough.vim'
    exercise.write_text(r"""
set nomore
call feedkeys("4G0 PnStart with customer 42.\<CR>", 'xt')
edit repositories/customer_repository.py
call feedkeys("6G0 PnLookup uses only the ID.\<CR>", 'xt')
edit sql/customers.sql
call feedkeys("4G0 PnThe view requires an active customer.\<CR>", 'xt')
edit tests/test_customer.py
call feedkeys("10G0 PnAdd an inactive customer case.\<CR> PNfinactive\<CR>x", 'xt')
if &filetype !=# 'markdown' | cquit | endif
write ../../report.md
qa!
""")
    subprocess.run(['vim', '-Nu', '../../.vimrc', '-i', 'NONE', '-es', 'main.py',
                    '-S', exercise], cwd=demo, env=dict(os.environ, HOME=str(work)), check=True,
                   stdin=subprocess.DEVNULL, timeout=15)
    report = (work / 'bundle/report.md').read_text()
    assert report.count('[OK]') == 4
    assert 'sql/customers.sql:4:1' in report and 'Add an inactive customer case.' in report
    assert str(work) not in report and 'WHERE active = 1' not in report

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


    # A separate startup file survives replacement of the distribution.
    home = work / 'Vim Home'
    library = home / '.vim'
    library.mkdir(parents=True)
    startup = home / '.vimrc'
    startup.write_bytes(first['starter.vim'].replace(b"'default'", b"'large'"))
    saved = startup.read_bytes()
    (run / 'corporate-safe.vim').write_text('let g:loaded_project = 1')
    cmd = ['vim', '-Nu', startup, '-i', 'NONE', '-es', '-V1']
    env = dict(os.environ, HOME=str(home))
    missing = subprocess.run(cmd + ['+qa!'], cwd=run, env=env, capture_output=True)
    assert missing.returncode and b'Install the standalone vimrc' in missing.stderr
    target = library / 'corporate-safe.vim'
    for profile in ['large', 'private']:
        target.write_bytes(first['corporate-safe.vimrc'])
        override = [] if profile == 'large' else ['--cmd', "let g:corporate_safe_profile='private'"]
        subprocess.run(cmd + override + [
            "+if exists('g:loaded_project') || !exists(':CorporateSafeSettings') | cquit | endif",
            '+CorporateSafeHealth',
            "+if !search('Installation: separate preferences', 'n') || !search('Configuration: found', 'n') | cquit | endif",
            '+close',
            '+CorporateSafeSettings',
            f"+if getline(1) !=# 'Active profile   {profile}' | cquit | endif",
            '+qa!'], cwd=run, env=env, check=True, capture_output=True)
        assert startup.read_bytes() == saved

    catalog = work / 'src/mappings.tsv'
    with catalog.open('a') as out:
        out.write('s\tnnoremap <leader>ss :quit<CR>\tConflicting key\n')
    build(error='Duplicate mapping')
print('Reproducibility, freshness, duplicate detection and standalone startup passed.')
