"""Run real preview/select/apply flows and compare disk bytes afterwards."""
import os
from pathlib import Path
import subprocess
import tempfile
import signal
import time

config = Path('.vimrc').resolve()
with tempfile.TemporaryDirectory() as tmp:
    project = Path(tmp) / 'Project Space'
    project.mkdir()
    files = {
        'a ü.txt': b'cat cat\ncats bobcat\ncat\n',
        'b.txt': b'cat\r\ncat\r\n',
        'c.txt': b'cat',
        'data.bin': b'cat\x00cat',
        'locked.txt': b'cat',
        'huge.txt': b'cat' * 100,
    }
    (Path(tmp) / 'outside.txt').write_text('cat')
    (project / 'escape.txt').symlink_to(Path(tmp) / 'outside.txt')

    def run(body, interrupt=False):
        for name, data in files.items():
            path = project / name
            if path.exists():
                path.chmod(0o600)
            path.write_bytes(data)
        (project / 'locked.txt').chmod(0o444)
        script = Path(tmp) / 'run.vim'
        marker = Path(tmp) / 'ok'
        marker.write_text('')
        script.write_text(r"""
set nomore
let g:corporate_safe_search_glob = '[abc]*.txt'
let g:corporate_safe_replace_max_bytes = 256
let sid = matchstr(maparg(' ss', 'n'), '<SNR>\d\+_')
edit a\ ü.txt
let original = bufnr('%')
call setqflist([{'bufnr': original, 'lnum': 1, 'text': 'prior'}])
let prior = getqflist()
""" + body + r"""
call assert_equal(prior, getqflist())
if !empty(v:errors)
    for err in v:errors
        echom err
    endfor
    cquit
endif
call writefile(['yes'], '../ok')
qa!
""")
        args = ['vim', '--cmd', 'let g:corporate_safe_no_local_state=1',
                '-Nu', config, '-es', '-i', 'NONE', '-V1', '-S', script]
        with subprocess.Popen(args, cwd=project, env=dict(os.environ, HOME=tmp), stdin=subprocess.DEVNULL) as proc:
            try:
                if interrupt:
                    for _ in range(500):
                        if (project / 'reading').exists():
                            proc.send_signal(signal.SIGINT)
                            break
                        time.sleep(0.01)
                    else:
                        raise AssertionError('Vim never reached the second file')
                assert proc.wait(timeout=20) == 0
            finally:
                if proc.poll() is None:
                    proc.kill()
        assert marker.read_text().strip() == 'yes'
        assert not (Path(tmp) / '.vim').exists()
        assert (Path(tmp) / 'outside.txt').read_text() == 'cat'

    run(r"""
setlocal readonly
call feedkeys(" rrcat\<CR>dog\<CR>\<CR>", 'xt')
call assert_match('protected buffer', join(getline(1,'$')))
call rename('b.txt', 'moved.txt')
call delete('c.txt')
call feedkeys("AAPPLY\<CR>", 'xt')
call assert_match('0 replacements', getline(1))
call assert_false(getbufvar(original,'&modified'))
call delete('moved.txt')
""")
    run(r"""
call feedkeys(" rrcat\<CR>dog\<CR>\<CR>A\<Esc>", 'xt')
call assert_false(&modified)
let original_map = maparg('<Esc>', 'c')
for keys in [" rr\<Esc>", " rrcat\<CR>\<Esc>", " rrcat\<CR>dog\<CR>\<Esc>"]
    call feedkeys(keys, 'xt')
    call assert_equal(1, winnr('$'))
    call assert_equal(original_map, maparg('<Esc>', 'c'))
endfor
edit c.txt
setlocal fixendofline
call feedkeys(" rrcat\<CR>\<CR>\<C-U>c.txt\<CR>", 'xt')
call assert_match('^DELETE', getline(1))
call feedkeys("q rrcat\<CR>dog\<CR>\<C-U>c.txt\<CR>AAPPLY\<CR>q", 'xt')
call assert_equal('dog', getline(1))
undo
call assert_equal('cat', getline(1))
call assert_true(&fixendofline)
redo
write
call assert_true(&fixendofline)
call assert_equal(['dog'], readfile('c.txt','b'))
""")
    run(r"""
call feedkeys(" rrcat\<CR>dog\<CR>\<CR>n", 'xt')
call assert_false(&wrap)
vertical resize 24
call feedkeys("jx", 'xt')
call assert_match('2 replacements in 1 file', getline(3))
call assert_match('^\[-\] 2/5', getline(5))
call feedkeys("jxc", 'xt')
call assert_match('> \+1  cat cat', getline('.'))
call assert_match('cats bobcat', join(getline(1,'$')))
call feedkeys("q", 'xt')
call assert_match('0 replacements', getline(3))
call feedkeys("jx]f", 'xt')
call assert_match('b.txt', getline('.'))
call feedkeys("[f", 'xt')
call assert_match('a ü.txt', getline('.'))
call feedkeys("]fjx", 'xt')
call assert_match('3 replacements in 2 files', getline(3))
call assert_false(bufloaded('b.txt'))
call feedkeys("AAPPLY\<CR>", 'xt')
call assert_match('3 replacements in buffers', getline(1))
call assert_equal(['cat cat', 'dogs bobdog', 'cat'], getbufline(original, 1, '$'))
call assert_equal(['dog', 'cat'], getbufline('b.txt', 1, '$'))
call assert_false(bufloaded('c.txt'))
call feedkeys("5G\<CR>", 'xt')
call assert_equal(original, bufnr('%'))
call assert_equal(2, line('.'))
undo
call assert_equal('cats bobcat', getline(2))
close
call feedkeys("6G\<CR>", 'xt')
call assert_equal('dog', getline(1))
undo
call assert_equal(['cat', 'cat'], getline(1, '$'))
""")
    for name, data in files.items():
        assert (project / name).read_bytes() == data
    run(r"""
call feedkeys(" rwkitten\<CR>\<CR>njx", 'xt')
call assert_match('2 replacements in 1 file', getline(3))
call feedkeys(" ", 'xt')
call assert_match('3 replacements in 1 file', getline(3))
call feedkeys(" x", 'xt')
call assert_match('2 replacements in 1 file', getline(3))
call writefile(['new disk contents'], 'a ü.txt')
call feedkeys("AAPPLY\<CR>", 'xt')
call assert_match('0 replacements', getline(1))
call assert_match('file changed since preview', join(getline(1, '$')))
call assert_false(getbufvar(original, '&modified'))
""")
    run(r"""
call feedkeys(" rrcat\<CR>dog\<CR>\<CR>", 'xt')
call assert_match('8 replacements in 3 files', getline(3))
call assert_match('+ dog dog', getline(7))
call feedkeys("n", 'xt')
call assert_match('0 replacements', getline(3))
call feedkeys("a ", 'xt')
call assert_match('3 replacements in 2 files', getline(3))
call feedkeys("Ano\<CR>", 'xt')
call assert_false(getbufvar(original, '&modified'))
call feedkeys("AAPPLY\<CR>", 'xt')
call assert_match('3 replacements', getline(1))
call assert_false(getbufvar(original, '&modified'))
call assert_equal(['dog', 'dog'], getbufline('b.txt', 1, '$'))
call assert_equal(['dog'], getbufline('c.txt', 1, '$'))
close
buffer b.txt
undo
call assert_equal(['cat','cat'], getline(1,'$'))
buffer c.txt
undo
call assert_equal(['cat'], getline(1,'$'))
""")
    for name, data in files.items():
        assert (project / name).read_bytes() == data
    run(r"""
call feedkeys(" rw\<CR>\<CR>AAPPLY\<CR>", 'xt')
call assert_match('6 replacements', getline(1))
close
call assert_equal([' ', 'cats bobcat', ''], getline(1, '$'))
undo
call assert_equal('cat cat', getline(1))
""")
    run(r"""
let replacement = '\=execute("let g:ran=1") & | % / \1'
call call(sid . 'ReplacePlan', ['cat', replacement, 'a*.txt', 0])
call feedkeys("AAPPLY\<CR>", 'xt')
call assert_false(exists('g:ran'))
call assert_equal(replacement . ' ' . replacement, getbufline(original, 1)[0])
""")
    run(r"""
call feedkeys(" rrcat\<CR>dog\<CR>\<CR>q", 'xt')
call assert_false(&modified)
let g:corporate_safe_replace_max_matches = 1
call call(sid . 'ReplacePlan', ['cat','dog','*.txt',0])
call assert_equal(1, winnr('$'))
let g:corporate_safe_replace_max_matches = 100
let g:corporate_safe_replace_max_files = 1
call call(sid . 'ReplacePlan', ['cat','dog','[abc]*.txt',0])
call assert_equal(1, winnr('$'))
call call(sid . 'ReplacePlan', ['cat','dog','../*.txt',0])
call assert_equal(1, winnr('$'))
call assert_false(&modified)
""")
    run(r"""
call setline(1, 'cat unsaved')
call call(sid . 'ReplacePlan', ['cat','dog','*',0])
let preview = join(getline(1,'$'))
for reason in ['unsaved edits','binary data','regular project file','read-only','too large']
    call assert_match(reason, preview)
endfor
call writefile(['external change'], 'b.txt')
call delete('c.txt')
call feedkeys("AAPPLY\<CR>", 'xt')
call assert_match('0 replacements', getline(1))
call assert_match('file changed', join(getline(1,'$')))
call assert_equal(['cat unsaved'], getbufline(original, 1))
""")
    run(r"""
call call(sid . 'ReplacePlan', ['cat','dog','[abc]*.txt',0])
call setbufline(original, 1, 'new draft')
call feedkeys("AAPPLY\<CR>", 'xt')
call assert_match('3 replacements', getline(1))
call assert_match('unsaved edits', join(getline(1,'$')))
call assert_equal(['new draft'], getbufline(original, 1))
""")
    run(r"""
autocmd BufReadPost b.txt call writefile(['ready'], 'reading') | sleep 10
call call(sid . 'ReplacePlan', ['cat','dog','[abc]*.txt',0])
call feedkeys("AAPPLY\<CR>", 'xt')
let report = join(getline(1,'$'))
call assert_match('Changed: .*a ü.txt', report)
call assert_match('Interrupted, inspect: .*b.txt', report)
call assert_match('Not attempted: .*c.txt', report)
call assert_equal(['dog dog'], getbufline(original, 1))
call assert_false(bufloaded('c.txt'))
""", interrupt=True)
    run(r"""
let g:corporate_safe_replace_max_total_bytes = 10
call call(sid . 'ReplacePlan', ['cat','dog','[bc].txt',0])
call assert_match('total input bytes', execute('messages'))
call assert_equal(1, winnr('$'))
let g:corporate_safe_replace_max_total_bytes = 13
call call(sid . 'ReplacePlan', ['cat','dog','[bc].txt',0])
call assert_equal(2, len(b:plan.files))
close
call assert_false(bufexists('b.txt'))
call assert_false(bufexists('c.txt'))
call setline(1, 'cat older')
write
call feedkeys("ggA new\<Esc>", 'xt')
write
unlet g:corporate_safe_replace_max_total_bytes
call call(sid . 'ReplacePlan', ['cat','dog','a*.txt',0])
call feedkeys("AAPPLY\<CR>q", 'xt')
call assert_equal('dog older new', getline(1))
undo
call assert_equal('cat older new', getline(1))
undo
call assert_equal('cat older', getline(1))
""")
    (project / 'bom [1] #.dat').write_bytes(b'\xef\xbb\xbfcat\n')
    (project / 'mixed.dat').write_bytes(b'cat\r\ncat\n')
    (project / 'blank-mixed.dat').write_bytes(b'cat\r\n\ncat\r\n')
    (project / 'latin.dat').write_bytes(b'cat \xe9\n')
    run(r"""
call call(sid . 'ReplacePlan', ['cat','dog','*.dat',0])
call assert_match('blank-mixed.dat.*mixed line endings', join(getline(1,'$')))
call assert_equal(2, len(filter(getline(1,'$'), 'v:val =~# "mixed line endings"')))
call feedkeys("AAPPLY\<CR>", 'xt')
call assert_match('1 replacement', getline(1))
call assert_match('Skipped: .*latin.dat', join(getline(1,'$')))
close
call call(sid . 'ReplacePlan', ['cat','dog','[bc].txt',0])
call feedkeys("AAPPLY\<CR>q", 'xt')
for info in getbufinfo({'bufmodified': 1})
    execute 'buffer ' . info.bufnr
    write
endfor
""")
    assert (project / 'bom [1] #.dat').read_bytes() == b'\xef\xbb\xbfdog\n'
    assert (project / 'b.txt').read_bytes() == b'dog\r\ndog\r\n'
    assert (project / 'c.txt').read_bytes() == b'dog'
    assert (project / 'latin.dat').read_bytes() == b'cat \xe9\n'
