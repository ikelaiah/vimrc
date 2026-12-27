set nomore
call assert_equal(450, &timeoutlen)
edit demo/example.py
for topic in ['', 'G', 's', 'b', 'f', 'c', 't']
    call feedkeys(' ' . topic . '?', 'xt')
    call assert_match('Cheatsheet', getline(1))
    call assert_true(line('$') > 5)
endfor
call feedkeys('q', 'xt')
call assert_equal('example.py', expand('%:t'))
call feedkeys(" g\<C-U>\<CR>", 'xt')
call assert_equal([], getqflist())
call feedkeys(" g\<C-U>total\<CR>\<C-U>demo/*.py\<CR>", 'xt')
call assert_match('^Project search: total', getqflist({'title':1}).title)
CorporateSafeOutline
CorporateSafeTodos build-temp/legacy-flow.py
call assert_equal('TODO markers', getqflist({'title':1}).title)
call feedkeys(' cp', 'xt')
call assert_equal('Legacy outline', getqflist({'title':1}).title)
call feedkeys(' cn', 'xt')
call assert_equal('TODO markers', getqflist({'title':1}).title)
cclose
call feedkeys(' ss', 'xt')
let session = v:this_session
call assert_true(filereadable(session))
call feedkeys(' sd', 'xt')
call assert_false(filereadable(session))
call feedkeys(' ss', 'xt')
call assert_true(filereadable(session))
call feedkeys(' sd', 'xt')
if !empty(v:errors)
    call writefile(v:errors, '/dev/stderr')
    cquit
endif
qa!
