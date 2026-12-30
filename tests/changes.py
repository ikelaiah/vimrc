"""Real index, partial staging and path handling, isolated from user Git settings."""
import os
from pathlib import Path
import subprocess
import tempfile
import time

config = Path('.vimrc').resolve()


def git(*args):
    subprocess.run(['git', *args], cwd=repo, env=env, check=True, stdout=subprocess.DEVNULL)


def check(body):
    script = home / 'run.vim'
    script.write_text('set nomore\n' + body + """
if !empty(v:errors)
    call writefile(v:errors, '../failed')
    cquit
endif
call writefile(['ok'], '../ok')
qa!
""")
    (home / 'ok').unlink(missing_ok=True)
    result = subprocess.run(['vim', '-Nu', config, '-i', 'NONE', '-es', '-V1', '-S', script],
                            cwd=repo, env=env, capture_output=True, timeout=30)
    if (home / 'failed').exists():
        raise AssertionError((home / 'failed').read_text())
    assert not result.returncode and (home / 'ok').exists(), result.stderr[-1600:]


with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp)
    repo = home / 'sample project'
    repo.mkdir()
    env = dict(os.environ, HOME=tmp, GIT_CONFIG_NOSYSTEM='1')
    git('init', '-q')
    git('config', 'user.name', 'Fixture')
    git('config', 'user.email', 'fixture@example.invalid')
    source = repo / 'customer data.py'
    source.write_text('def original():\n    return 0\n')
    (repo / 'old.py').write_text('def old(): pass\n')
    (repo / 'gone.py').write_text('def gone(): pass\n')
    git('add', '.')
    git('commit', '-qm', 'baseline')
    git('mv', 'old.py', 'new name.py')
    git('rm', 'gone.py')
    source.write_text('def staged():\n    return 1\n')
    (repo / 'blob.bin').write_bytes(b'\0data')
    (repo / 'odd ;$file.py').write_text('def added(): pass\n')
    git('add', '.')
    source.write_text('def working():\n    return 2\n')
    check(r"""
let sid = matchstr(execute('function /_ChangeSet'), '<SNR>\d\+_ChangeSet')
let Collect = function(sid)
let staged = Collect(1)
call assert_equal(5, len(staged.files))
call assert_equal(['A','A','D','M','R'], sort(map(copy(staged.files),'v:val.kind')))
call assert_equal(1, staged.files[0].binary)
let change = staged.files[1]
call assert_match('+def staged', join(change.diff))
call assert_notmatch('working', join(change.diff))
call assert_equal([[1, 2]], change.hunks)
let work = Collect(0)
call assert_equal(1, len(work.files))
call assert_match('+def working', join(work.files[0].diff))
let g:corporate_safe_review_file_limit = 2
call assert_true(Collect(1).partial)
let g:corporate_safe_review_diff_bytes = 10
try
    call Collect(1)
    call assert_report('Expected a byte limit')
catch /partial/
endtry
""")
