"""Measure discovery, repeat opening and filtering in an isolated project."""
import os
from pathlib import Path
import subprocess
import tempfile

config = Path('.vimrc').resolve()
with tempfile.TemporaryDirectory() as home:
    project = Path(home) / 'Project'
    project.mkdir()
    for i in range(10000):
        (project / f'example-{i:04}.txt').touch()
    script = Path(home) / 'time.vim'
    script.write_text(r"""
set nomore
let g:corporate_safe_auto_sessions = 0
let g:corporate_safe_picker_glob = '*.txt'
let results = []
for phase in ['Initial', 'Repeat']
    let start = reltime()
    CorporateSafeFiles
    call add(results, printf('%s opening %.1f ms', phase, reltimefloat(reltime(start))*1000))
    call assert_equal(10000, len(b:project_rows))
    if phase == 'Repeat'
        let start = reltime()
        call feedkeys("fxmpl9999\<CR>", 'xt')
        call add(results, printf('Filter %.1f ms', reltimefloat(reltime(start))*1000))
        call assert_equal('example-9999.txt', getline(3))
    endif
    close
endfor
call writefile(results + v:errors, '../results')
if !empty(v:errors)
    cquit
endif
qa!
""")
    subprocess.run(['vim', '-Nu', config, '-es', '-i', 'NONE', '-S', script],
                   cwd=project, env=dict(os.environ, HOME=home), check=True, timeout=60)
    print((Path(home) / 'results').read_text())
