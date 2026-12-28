"""Run against fresh Vim processes so exit-time session writes are observable."""
from pathlib import Path
import os
import subprocess
import tempfile

config = Path('.vimrc').resolve()
with tempfile.TemporaryDirectory() as temp:
    work = Path(temp)
    env = dict(os.environ, HOME=temp)

    def run(*args):
        subprocess.run(args, cwd=work, env=env, check=True, timeout=30)

    def vim(commands):
        (work / 'verify.vim').write_text(commands + """
if !empty(v:errors)
    call writefile(v:errors, '/dev/stderr')
    cquit
endif
qa!
""")
        run('vim', '-Nu', config, '-n', '-es', '-V1', '-i', 'NONE', '-S', 'verify.vim')

    run('git', 'init', '-q')
    (work / 'before.txt').write_text('original')
    run('git', 'add', 'before.txt')
    run('git', '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'base')
    run('git', 'mv', 'before.txt', 'a -> b ü.txt')
    vim(r"""
edit a\ ->\ b\ ü.txt
CorporateSafeGitChangedFiles
call assert_equal(1, len(filter(getqflist(), 'bufname(v:val.bufnr) ==# "a -> b ü.txt"')))
cclose
let g:corporate_safe_picker_glob = '../*'
CorporateSafeFiles
call assert_equal(1, winnr('$'))
call feedkeys(' ss', 'xt')
""")
    session, = (work / '.vim/sessions').glob('*.vim')
    original = session.read_bytes()
    assert b'SessionLoad' in original
    qualified = original.replace(b'let SessionLoad', b'let g:SessionLoad')
    session.write_bytes(b'" setup\n' + qualified)
    vim("call feedkeys(' sr', 'xt')\ncall assert_equal('a -> b ü.txt', expand('%:t'))")
    for broken in [b'', b'let v:this_session = "test"\nlet g:partial_layout = 1\n',
                   original.split(b'" CorporateSafeRoot')[0] + b'" CorporateSafeRoot "wrong"\n',
                   original.replace(b'unlet SessionLoad', b'throw "broken layout"\nunlet SessionLoad')]:
        session.write_bytes(broken)
        vim("""
call feedkeys(' sr', 'xt')
call assert_false(exists('g:partial_layout'))
call assert_match('Auto-save paused', execute('messages'))
""")
        assert session.read_bytes() == broken
    (work / 'recovered.txt').write_text('recovered')
    vim("edit recovered.txt\ncall feedkeys(' ss', 'xt')")
    assert b'recovered.txt' in session.read_bytes()
    vim("call feedkeys(' sr', 'xt')\ncall assert_equal('recovered.txt', expand('%:t'))")
