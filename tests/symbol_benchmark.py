"""Measure real cached opening, filtering and contextual previews on Linux."""
import os
from pathlib import Path
import subprocess
import tempfile

config = Path('.vimrc').resolve()
with tempfile.TemporaryDirectory() as temp:
    work = Path(temp)
    for i in range(50):
        (work / f'part{i:02}.py').write_text(''.join(
            f'def sample{i:02}{n:02}{"needle" if i == 49 and n == 99 else ""}():\n    return {n}\n' for n in range(100)))
    script = work / 'time.vim'
    script.write_text(r"""
set nomore lines=48
let g:corporate_safe_auto_sessions = 0
CorporateSafeHealth
call assert_match('Indexed files / symbols: 0 / 0', join(getline(1,'$')))
close
let start = reltime()
CorporateSafeSymbols
let cold = reltimefloat(reltime(start))*1000
call assert_equal(5000, len(b:project_rows))
close
let start = reltime()
CorporateSafeSymbols
let cached = reltimefloat(reltime(start))*1000
let start = reltime()
call feedkeys("fsmplneedle\<CR>", 'xt')
let filtering = reltimefloat(reltime(start))*1000
call assert_equal(1, len(b:project_rows))
let start = reltime()
call feedkeys("p", 'xt')
let preview = reltimefloat(reltime(start))*1000
call assert_match('def sample4999', getbufline(winbufnr(b:preview_id), 5)[0])
call writefile([printf('5,000 symbols: cold %.1f ms, cached %.1f ms, filter %.1f ms, preview %.1f ms',
            \ cold, cached, filtering, preview)] + v:errors, 'results')
if !empty(v:errors)
    cquit
endif
qa!
""")
    result = subprocess.run(['vim', '-Nu', config, '-es', '-i', 'NONE', '-S', script],
                            cwd=work, env=dict(os.environ, HOME=temp), timeout=60)
    print((work / 'results').read_text())
    result.check_returncode()
