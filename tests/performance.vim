set nomore
call assert_match('demo/\*\*', &path)
edit demo/example.py
let g:corporate_safe_search_limit = 2
let keys = " g\<C-U>total\<CR>\<C-U>demo/*.py\<CR>"
call feedkeys(keys, 'xt')
call assert_equal(2, len(getqflist()))
call assert_match('first 2 matches', getqflist({'title':1}).title)
let g:corporate_safe_search_limit = 0
call feedkeys(keys, 'xt')
call assert_equal(7, len(getqflist()))
call assert_notmatch('first', getqflist({'title':1}).title)
let g:corporate_safe_legacy_glob = 'build-temp/symbols.py'
call writefile(['def Test(test):', '    return test()', 'class Test:', '    pass'], g:corporate_safe_legacy_glob)
CorporateSafeDefinitions Test
call assert_equal([1, 3], map(getqflist(), 'v:val.lnum'))
call assert_equal('D', getqflist()[0].type)
call assert_equal(1, getqflist()[0].col)
if !empty(v:errors)
    call writefile(v:errors, '/dev/stderr')
    cquit
endif
qa!
