"""Linux integration checks. Every process and Git operation uses a disposable fixture."""
import os
from pathlib import Path
import subprocess
import tempfile
import time

root = Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory() as temp:
    home = Path(temp) / 'Vim home 日本'
    project = home / 'Example project café'
    project.mkdir(parents=True)
    env = dict(os.environ, HOME=str(home))
    command = ['vim', '-Nu', str(root / '.vimrc'), '-n', '-i', 'NONE', '-es']
    script = home / 'test.vim'

    def vim(lines):
        script.write_text(lines + """
if !empty(v:errors)
    call writefile(v:errors, '/dev/stderr')
    cquit
endif
qa!
""")
        subprocess.run(command + ['-V1', '-S', str(script)], cwd=project,
                       env=env, check=True, timeout=90)

    def git(*args):
        return subprocess.check_output(['git', *args], cwd=project, env=env)

    git('init', '-q')
    path = project / 'notes [a] ü.txt'
    other = project / 'notes a ü.txt'
    for file in [path, other]:
        file.write_text('original\n')
    git('add', '.')
    git('-c', 'user.name=Fixture', '-c', 'user.email=test@example.invalid', 'commit', '-qm', 'initial')
    path.write_text('staged\n')
    other.write_text('untouched\n')
    edit = "execute 'edit ' . fnameescape('notes [a] ü.txt')\n"
    vim(edit + """
CorporateSafeGitStage
close
call setline(1, 'unsaved')
CorporateSafeGitRestore
call assert_equal('unsaved', getline(1))
call assert_match('Restore cancelled', execute('messages'))
""")
    assert git('show', ':' + path.name) == b'staged\n'
    assert git('show', ':' + other.name) == b'original\n'

    # Save a known layout, then terminate an independent Vim before VimLeavePre.
    vim(edit + "call feedkeys(' ss', 'xt')")
    sessions = home / '.vim/sessions'
    session, = sessions.glob('*.vim')
    saved = session.read_bytes()
    ready = project / 'ready'
    process = subprocess.Popen(command + ['-c', "call writefile([], 'ready')", '-c', 'sleep 30'],
                               cwd=project, env=env)
    try:
        for _ in range(200):
            if ready.exists():
                break
            time.sleep(0.025)
        assert ready.exists()
    finally:
        process.kill()
        process.wait()
    assert session.read_bytes() == saved
    vim("""call feedkeys(' sr', 'xt')
call assert_equal('notes [a] ü.txt', expand('%:t'))
call feedkeys(' sd', 'xt')
""")
    assert not list(sessions.glob('*.vim'))

    # A read-only existing directory is unavailable even when mkdir succeeds elsewhere.
    sessions.chmod(0o555)
    try:
        vim("""CorporateSafeHealth
call assert_match('Auto sessions effective: no', join(getline(1,'$')))
call assert_match('Sessions: unavailable', join(getline(1,'$')))
""")
    finally:
        sessions.chmod(0o755)

    for i in range(10001):
        folder = project / 'src' / str(i // 100)
        folder.mkdir(exist_ok=True, parents=True)
        (folder / f'file{i}.txt').write_text('needle\n')
    git('add', 'src')
    vim(r"""
let g:corporate_safe_search_glob = 'src/**/*.txt'
call feedkeys(" g\<C-U>needle\<CR>\<CR>", 'xt')
call assert_equal(10001, len(getqflist()))
call feedkeys(" g\<C-U>\<CR>", 'xt')
call assert_equal(10001, len(getqflist()))
call feedkeys(" g\<C-U>absent\<CR>\<C-U>src/0/*.txt\<CR>", 'xt')
call assert_match('No project matches', execute('messages'))
""")
