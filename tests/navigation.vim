set nomore
let g:corporate_safe_legacy_glob = 'build-temp/navigation.py'
call writefile(['def run(value):', '    return value', '# run(1)', 'alias = run', 'def other():', '    return run(run(2))', 'obj.run (3)', 'rerun(2)', 'run()'], g:corporate_safe_legacy_glob)
edit build-temp/navigation.py
CorporateSafeDefinitions run
call assert_equal([1], map(getqflist(), 'v:val.lnum'))
CorporateSafeCallSites run
call assert_equal([6, 6, 7, 9], map(getqflist(), 'v:val.lnum'))
call assert_equal([12, 16, 5, 1], map(getqflist(), 'v:val.col'))
call assert_match('Call sites', getqflist({'title':1}).title)
cclose
call cursor(1,1)
call feedkeys(' fn', 'xt')
call assert_equal(5, line('.'))
call feedkeys(' fn', 'xt')
call assert_equal(5, line('.'))
call feedkeys(' fp', 'xt')
call assert_equal(1, line('.'))
call assert_match('Call sites', getqflist({'title':1}).title)
call cursor(6,12)
CorporateSafeInspect run
call assert_true(search('navigation.py:1:.*definition') > 0)
call feedkeys("\<CR>", 'xt')
call assert_equal('navigation.py', expand('%:t'))
call assert_equal(1, line('.'))
call assert_match('Call sites', getqflist({'title':1}).title)
if !empty(v:errors)
    call writefile(v:errors, '/dev/stderr')
    cquit
endif
qa!
