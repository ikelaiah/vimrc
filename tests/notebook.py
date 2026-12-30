"""Drive independent Vim processes against isolated homes and projects."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

vimrc = Path('.vimrc').resolve()
enable = 'let g:corporate_safe_notebook_persist = 1'


def run(commands, settings=enable, cwd=None):
    script = root / 'check.vim'
    marker = root / 'passed'
    if marker.exists():
        marker.unlink()
    script.write_text('set nomore\nedit main.py\n' + commands + r"""
if !empty(v:errors)
    for err in v:errors
        echom err
    endfor
    cquit
endif
call writefile(['ok'], '../passed')
qa!
""")
    subprocess.run(['vim', '--cmd', 'let g:corporate_safe_auto_sessions = 0',
                    '--cmd', settings, '-Nu', vimrc, '-es', '-V1', '-S', script],
                   cwd=cwd or project, env=dict(os.environ, HOME=str(home)),
                   stdin=subprocess.DEVNULL, check=True, timeout=15)
    assert marker.exists()


with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    home = root / 'Vim Home'
    project = root / 'My Project'
    other = root / 'Other'
    for folder in [home, project, other]:
        folder.mkdir()
    source = project / 'main.py'
    source.write_text('private_source_text\nsecond line\n')
    (other / 'main.py').write_text('other\n')
    record = r"""
call cursor(2, 3)
call feedkeys(" PnCheck inactive records\<CR> PN", 'xt')
call assert_match('^\[OK\] main.py:2:3', getline(3))
call feedkeys('x', 'xt')
call assert_equal('markdown', &filetype)
call assert_false(&swapfile || &undofile || &modified)
call assert_match('    Check inactive records', join(getline(1, '$')))
call assert_notmatch('private_source_text', join(getline(1, '$')))
call assert_equal('', expand('%'))
"""
    run(record, 'let g:corporate_safe_notebook_persist = 0')
    assert not list(home.rglob('*.notebook.json'))
    assert b'Check inactive records' not in (home / '.viminfo').read_bytes()
    run(record, enable + ' | let g:corporate_safe_no_local_state = 1')
    assert not list(home.rglob('*.notebook.json'))
    run(record)
    store, = home.rglob('*.notebook.json')
    assert store.stat().st_mode & 0o077 == 0
    assert 'private_source_text' not in store.read_text()
    assert list(project.iterdir()) == [source]
    run("CorporateSafeNotebook\ncall assert_equal('main.py', expand('%:t'))", cwd=other)
    run("""CorporateSafeNotebook
CorporateSafeNote
CorporateSafeExportNotebook
CorporateSafeClearNotebook!
call assert_equal('main.py', expand('%:t'))""", enable + " | let g:corporate_safe_profile = 'private'")
    run(r"""
call feedkeys(" PN\<CR>", 'xt')
call assert_equal([2, 3], [line('.'), col('.')])
call setline(1, 'unsaved')
CorporateSafeNotebook
call assert_match('^\[CHANGED\]', getline(3))
""")
    run(r"""
call feedkeys(" Pk Pk Pw", 'xt')
call assert_equal(1, len(filter(getline(1, '$'), 'v:val =~# "main.py:"')))
call assert_match('OK', getline('$'))
call writefile(['changed externally'], 'main.py')
call feedkeys("G\<CR>", 'xt')
call assert_true(exists('b:workspace_panel'))
""")
    source.write_text('different contents\nsecond line\n')
    run(r"""
CorporateSafeNotebook
call assert_match('^\[CHANGED\]', getline(3))
call feedkeys("\<CR>vst", 'xt')
call assert_true(exists('b:notebook'))
""")
    source.unlink()
    run(r"""
CorporateSafeNotebook
call assert_match('^\[MISSING\]', getline(3))
""")
    source.symlink_to(other / 'main.py')
    run("CorporateSafeNotebook\ncall assert_equal('main.py', expand('%:t'))")
    source.unlink()
    source.write_text('restored\n')
    run('CorporateSafeClearNotebook!')
    assert not store.exists()
    run(r"""
call setline(1, 'unsaved')
call feedkeys(" PnUnverified\<CR>", 'xt')
edit!
CorporateSafeNotebook
call assert_match('^\[UNKNOWN\]', getline(3))
""")
    saved = store.read_text()
    run(r"""
CorporateSafeNotebook
let store = glob(expand('~/.vim/sessions/*.notebook.json'))
call writefile(['changed elsewhere'], store)
call feedkeys('d', 'xt')
call assert_equal(['changed elsewhere'], readfile(store))
""")
    store.write_text(saved)
    bad = json.loads(saved)
    bad['notes'][0]['path'] = str(other / 'main.py')
    for invalid in [json.dumps(bad), '{broken']:
        store.write_text(invalid)
        run('CorporateSafeClearNotebook!')
        assert store.read_text() == invalid
print('Notebook privacy, export, navigation and persistence passed')
