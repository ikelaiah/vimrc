"""Exercise real picker mappings in disposable projects and fresh Vim processes."""
import os
from pathlib import Path
import subprocess
import tempfile

config = Path('.vimrc').resolve()
with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp)

    def run(commands, folder='One', flags=''):
        project = home / folder
        project.mkdir(exist_ok=True)
        (project / 'alpha ü.txt').write_text('preview text\nvim: set number:\n')
        (project / 'binary.txt').write_bytes(b'a\0b')
        (project / 'large.txt').write_bytes(b'x' * 262145)
        (project / 'ignored').mkdir(exist_ok=True)
        (project / 'ignored' / 'skip.txt').touch()
        marker = home / 'passed'
        marker.write_text('')
        script = home / 'test.vim'
        script.write_text(r"""
set nomore
let g:corporate_safe_picker_glob = '**/*.txt'
let g:corporate_safe_picker_exclude = ['ignored']
edit alpha\ ü.txt
""" + commands + r"""
if !empty(v:errors)
    for err in v:errors
        echom err
    endfor
    cquit
endif
call writefile(['ok'], '../passed')
qa!
""")
        subprocess.run(['vim', '--cmd', 'let g:corporate_safe_auto_sessions=0' + flags,
                        '-Nu', config, '-es', '-i', 'NONE', '-V1', '-S', script],
                       env=dict(os.environ, HOME=tmp), cwd=project, timeout=20, check=True)
        assert marker.read_text().strip() == 'ok'

    run(r"""
call feedkeys(" Pa Pd", 'xt')
call assert_match('Favourites 1', getline(1))
call feedkeys("m", 'xt')
call assert_equal('alpha ü.txt', getline(3))
call feedkeys("q Pl", 'xt')
call assert_equal('alpha ü.txt', getline(3))
call feedkeys("q Pf", 'xt')
call assert_equal(3, len(b:project_rows))
call feedkeys("p", 'xt')
call assert_equal(3, winnr('$'))
call assert_equal('preview text', getbufline(winbufnr(b:preview_id), 2)[0])
call assert_false(getbufvar(winbufnr(b:preview_id), '&modifiable'))
call feedkeys("fbin\<CR>", 'xt')
call assert_equal('Binary file', getbufline(winbufnr(b:preview_id), 2)[0])
call feedkeys("flrg\<CR>", 'xt')
call assert_equal('File too large for preview', getbufline(winbufnr(b:preview_id), 2)[0])
call feedkeys("q", 'xt')
call assert_equal(1, winnr('$'))
call feedkeys(" Pfp", 'xt')
close
sleep 20m
call assert_equal(1, winnr('$'))
call writefile(['added'], 'new.txt')
CorporateSafeFiles
call assert_match('cached', getline(1))
call assert_equal(3, len(b:project_rows))
call feedkeys(' Pu', 'xt')
call assert_equal(4, len(b:project_rows))
close
let g:corporate_safe_picker_limit = 1
CorporateSafeFiles
call assert_equal(1, len(b:project_rows))
call assert_match('limit reached', getline(1))
close
let g:corporate_safe_picker_limit = 0
for key in ['v', 's', 't']
    call feedkeys(" Pffnew\<CR>p" . key, 'xt')
    call assert_equal('new.txt', expand('%:t'))
    call assert_equal(key ==# 't' ? 2 : 1, tabpagenr('$'))
    call assert_equal(key ==# 't' ? 1 : 2, winnr('$'))
    close
endfor
""")
    run("CorporateSafeFavourites\ncall assert_equal(1, winnr('$'))", 'Two')
    run("CorporateSafeFavourites\ncall assert_equal(1, winnr('$'))",
        flags=' | let g:corporate_safe_persist_favourites=0')
    run(r"""
CorporateSafeFavourites
call assert_equal('alpha ü.txt', getline(3))
close
call rename('alpha ü.txt', 'renamed.txt')
CorporateSafeFavourites
call assert_match('missing', getline(3))
call feedkeys('d', 'xt')
call assert_equal(1, winnr('$'))
""")
    run("CorporateSafeFavourites\ncall assert_equal(1, winnr('$'))")
    run("call feedkeys(' Pa Pm', 'xt')\ncall assert_equal('alpha ü.txt', getline(3))",
        'Private', ' | let g:corporate_safe_no_local_state=1')
    assert len(list(home.rglob('*.favourites.json'))) == 1
