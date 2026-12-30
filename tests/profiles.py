"""Exercise real startup order, including normal viminfo handling."""
import os
from pathlib import Path
import subprocess
import tempfile

config = Path('.vimrc').resolve()


def check(settings, assertions, private=False, installed=False):
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        home = root / 'Vim Home'
        home.mkdir()
        project = root / 'example'
        project.mkdir()
        (project / '.vimrc').write_text('let g:ran_project_config = 1\n')
        (project / 'sample.py').write_text('print("test")\n')
        script = root / 'check.vim'
        script.write_text(r"""
set nomore
edit sample.py
call assert_false(exists('g:ran_project_config'))
call assert_false(&exrc || &modeline)
""" + assertions + r"""
if !empty(v:errors)
    for err in v:errors
        echom err
    endfor
    cquit
endif
call writefile(['passed'], '../ok')
qa!
""")
        startup = config
        if installed:
            startup = home / ".vimrc"
            startup.write_text("let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', 'large')\n" + config.read_text())
        subprocess.run(['vim', '--cmd', settings, '-Nu', startup, '-es', '-V1', '-S', script],
                       cwd=project, env=dict(os.environ, HOME=str(home), COLORTERM='truecolor'),
                       stdin=subprocess.DEVNULL, check=True, timeout=20)
        assert (root / 'ok').read_text().strip() == 'passed'
        if (project / 'my prefs.vim').exists():
            startup = home / '.vimrc'
            startup.write_bytes((project / 'my prefs.vim').read_bytes() + config.read_bytes())
            subprocess.run(['vim', '-Nu', startup, '-es', 'sample.py',
                            "+if &shiftwidth != 3 || &wrap || g:corporate_safe_search_limit != 340 || g:corporate_safe_picker_limit != 2000 | cquit | endif",
                            '+qa!'], cwd=project, env=dict(os.environ, HOME=str(home)), check=True, timeout=20)
        if private:
            assert set(home.rglob('*')) == ({startup} if installed else set()), list(home.rglob('*'))
            assert sorted(p.name for p in project.iterdir()) == ['.vimrc', 'sample.py']


check("let g:corporate_safe_auto_sessions=0", r"""
call assert_equal(900, &timeoutlen)
call assert_equal(1, g:corporate_safe_deep_find)
call assert_equal(4, &shiftwidth)
call feedkeys(" Upfpriv\<CR>\<CR>", 'xt')
call assert_match('Startup profile   private', getline(1))
call assert_match('crash recovery', join(getline(1,'$')))
call feedkeys('q Us', 'xt')
call assert_equal('Active profile   default', getline(1))
call feedkeys("q Ui3\<CR>", 'xt')
call assert_equal([3,3,3], [&tabstop, &shiftwidth, &softtabstop])
call feedkeys(" Ui99\<CR>", 'xt')
call assert_equal(3, &shiftwidth)
call assert_false(&modified)
edit other.py
call assert_equal(4, &shiftwidth)
""")
check("let g:corporate_safe_profile='large' | let g:corporate_safe_search_limit=42", r"""
call assert_equal(0, g:corporate_safe_deep_find)
call assert_equal(500, g:corporate_safe_symbol_file_limit)
call assert_equal(2000, g:corporate_safe_picker_limit)
call assert_equal(200, g:corporate_safe_picker_batch_size)
call assert_equal(42, g:corporate_safe_search_limit)
CorporateSafeSettings
call assert_match('overrides: search_limit', getline(2))
""")
check("let g:corporate_safe_profile='private' | let g:corporate_safe_auto_clipboard=1 | let g:corporate_safe_no_local_state=0", r"""
call assert_equal(1, g:corporate_safe_no_local_state)
call assert_equal(0, g:corporate_safe_auto_clipboard)
call assert_equal(0, g:corporate_safe_auto_sessions)
call assert_equal(0, g:corporate_safe_persist_favourites)
call assert_false(&backup || &swapfile || &undofile || &writebackup)
call assert_equal('', &viminfo)
let oldpath = $PATH
let $PATH = getcwd() . '/missing-bin'
call feedkeys(" Pd\<Tab>", 'xt')
call assert_equal(3, len(b:project_rows))
call assert_notmatch('notebook\|staged\|Annotate', join(getline(1,'$')))
call feedkeys("q Gi", 'xt')
call assert_equal('sample.py', expand('%:t'))
let $PATH = oldpath
call feedkeys(" Pa ss", 'xt')
CorporateSafeHealth
call assert_match('Startup profile: private', join(getline(1,'$')))
""", private=True)
check("let g:corporate_safe_profile='terminal'", r"""
call assert_equal(1200, &timeoutlen)
call assert_false(&termguicolors)
""")
check("let g:corporate_safe_profile='typo'", r"""
CorporateSafeHealth
call assert_match('Startup profile: default', join(getline(1,'$')))
call assert_match('Profile warnings: 1', join(getline(1,'$')))
""")
check("""let g:corporate_safe_filetypes = {'python': {'indent': 3, 'expandtab': 0,
 'wrap': 1, 'column': 72}, 'javascript': {'indent': 4},
 'yaml': {'indent': 0, 'wrap': '1 | let g:injected=1'}}""".replace('\n', ''), r"""
call assert_equal([3,3,0,0,1,'72'], [&tabstop,&shiftwidth,&softtabstop,&expandtab,&wrap,&colorcolumn])
edit app.js
call assert_equal(4, &shiftwidth)
edit settings.yaml
call assert_equal(2, &shiftwidth)
call assert_false(exists('g:injected'))
edit Makefile
call assert_false(&expandtab)
""")
check("let g:corporate_safe_profile='private'", r"""
call assert_false(&swapfile || &undofile || &backup || &writebackup)
call assert_equal('', &viminfo)
call feedkeys(" Upflarge\<CR>\<CR>", 'xt')
call assert_true(index(getline(1,'$'), "  let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', 'large')") >= 0)
call feedkeys('q Us', 'xt')
call assert_equal('Active profile   private', getline(1))
call feedkeys('q', 'xt')
set backup
CorporateSafeSettings
call assert_match('WARNING: Private', getline(2))
set nobackup
""", private=True, installed=True)
check("let g:corporate_safe_filetypes={'python':{'indent':3},'bad':[]}", r"""
split other.js
call assert_equal(2, &shiftwidth)
close
call assert_equal(3, &shiftwidth)
CorporateSafeSettings
call assert_match('invalid filetype preference', join(getline(1,'$')))
""")
check("let g:corporate_safe_filetypes={'python':{'wrap':0,'indent':5},'bad':{'column':'oops'}}", r"""
call feedkeys(" Uc\<CR>large\<CR>jj\<CR>340\<CR>", 'xt')
call assert_match('340', getline(5))
call feedkeys("\<CR>999999999\<CR>d", 'xt')
call assert_match('340', getline(5))
call feedkeys("q13G\<CR>3\<CR>e", 'xt')
call assert_match('Personal preferences', getline(1))
call assert_false(join(getline(1,'$')) =~# 'oops')
call feedkeys("ssample.py\<CR>", 'xt')
call assert_equal(['print("test")'], readfile('sample.py'))
call feedkeys("smy prefs.vim\<CR>", 'xt')
call assert_equal(getline(1,'$'), readfile('my prefs.vim'))
call feedkeys('qq', 'xt')
call assert_equal(5, &shiftwidth)
call assert_false(exists('g:corporate_safe_search_limit'))
source my\ prefs.vim
call assert_equal(340, g:corporate_safe_search_limit)
call assert_equal(3, g:corporate_safe_filetypes.python.indent)
call assert_equal('large', g:corporate_safe_profile)
""")
check("let g:corporate_safe_profile='private' | let g:corporate_safe_auto_sessions=1", r"""
call feedkeys(" Uc10G\<CR>0x", 'xt')
call assert_match('Disable local state\s\+1', getline(10))
call feedkeys('q', 'xt')
CorporateSafeExport
call assert_false(join(getline(1,'$')) =~# 'auto_sessions')
call feedkeys('q', 'xt')
call assert_equal(0, g:corporate_safe_auto_sessions)
""", private=True)

check("let g:corporate_safe_profile='private'", r"""
call feedkeys(" Pk Pw", 'xt')
call assert_equal('Trail disabled', getline('$'))
call feedkeys('q', 'xt')
""", private=True)
