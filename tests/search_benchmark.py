"""Time actual result filtering and contextual preview on stock Vim."""
from pathlib import Path
import os
import subprocess
import tempfile

config = Path('.vimrc').resolve()
with tempfile.TemporaryDirectory() as tmp:
    work = Path(tmp)
    for i in range(100):
        (work / f'part{i:02}.txt').write_text(''.join(
            f'target sample{i:02}{n:02}\n' for n in range(100)))
    script = work / 'measure.vim'
    script.write_text(r"""
set nomore lines=45
let g:corporate_safe_auto_sessions = 0
let g:corporate_safe_search_glob = '*.txt'
call feedkeys(" rgtarget\<CR>\<CR> rs", 'xt')
call assert_equal(10000, len(b:project_rows))
let start = reltime()
call feedkeys("fsmpl9999\<CR>", 'xt')
let filtering = reltimefloat(reltime(start))*1000
call assert_equal(1, len(b:project_rows))
let start = reltime()
call feedkeys('p', 'xt')
let preview = reltimefloat(reltime(start))*1000
call assert_equal(['target sample9999'], getbufline(winbufnr(b:preview_id), 5))
call writefile([printf('10,000 results: filter %.1f ms, preview %.1f ms', filtering, preview)] + v:errors, 'results')
if !empty(v:errors)
    cquit
endif
qa!
""")
    subprocess.run(['vim', '-Nu', config, '-es', '-i', 'NONE', '-S', script],
                   cwd=work, env=dict(os.environ, HOME=tmp), timeout=60, check=True)
    print((work / 'results').read_text())
