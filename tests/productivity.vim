set nomore
let g:corporate_safe_picker_glob = 'sample/*.py'
let g:corporate_safe_legacy_glob = g:corporate_safe_picker_glob
call mkdir('sample', 'p')
call writefile(['def total(price):', '    return rounded(price)', 'total(1)'], 'sample/price list.py')
call writefile(['def total(price):', '    return price', 'total(2)', 'total(3)'], 'sample/second.py')
edit sample/price\ list.py
normal! 2GmA
normal! gg
call feedkeys(' fm', 'xt')
call assert_match('A  sample/price list.py:2', getline(3))
call feedkeys("\<CR>", 'xt')
call assert_equal(2, line('.'))
close
call feedkeys(' fl', 'xt')
call assert_match('Recent project jumps', getline(1))
call feedkeys('q', 'xt')
call feedkeys(' P?', 'xt')
call assert_match('Projects', getline(4))
call feedkeys('q', 'xt')
call feedkeys(' Ps', 'xt')
call assert_equal('Readable files: 2', getline(3))
call feedkeys('q', 'xt')
call feedkeys(' Pf', 'xt')
call assert_equal(4, line('$'))
call assert_true(search('second.py', 'w') > 0)
call feedkeys("\<CR>", 'xt')
call assert_equal('second.py', expand('%:t'))
close
call feedkeys(' ss', 'xt')
let saved = v:this_session
call feedkeys(' Pr', 'xt')
call assert_match('Recent projects', getline(1))
call feedkeys("\<CR>", 'xt')
call assert_match('Files in', getline(1))
call feedkeys('q', 'xt')
call assert_equal(saved, v:this_session)
CorporateSafeDuplicates total
call assert_equal(2, len(getqflist()))
CorporateSafeReferenceSummary total
call assert_equal('total: 5 mentions in 2 files', getqflist({'title':1}).title)
call assert_equal(2, len(getqflist()))
cclose
call cursor(2, 15)
call feedkeys(' fA', 'xt')
let report = join(getline(1,'$'), "\n")
call assert_match('Symbol: total', report)
call assert_match('Definitions: 2   Mentions: 5   Likely calls: 3   Files: 2', report)
call assert_match('callee:rounded', report)
call assert_true(search('second.py:4:.*call') > 0)
call feedkeys("\<CR>", 'xt')
call assert_equal('second.py', expand('%:t'))
call assert_equal(4, line('.'))
call assert_equal('total: 5 mentions in 2 files', getqflist({'title':1}).title)
call feedkeys(' sd', 'xt')
if !empty(v:errors)
    call writefile(v:errors, '/dev/stderr')
    cquit
endif
qa!
