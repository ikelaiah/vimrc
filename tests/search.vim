set nomore lines=45
let g:corporate_safe_auto_sessions = 0
let g:corporate_safe_search_glob = '*.txt'
let g:corporate_safe_search_history_limit = 2
call writefile(['ü.x Ü.x üax', 'word words', 'a/b\c | %', 'one','two','three','four','five','six','seven','ü.x ü.x'], 'a ü.txt')
call writefile(['ü.x'], 'b.txt')
edit a\ ü.txt
call feedkeys(" rgü.x\<CR>\<CR>", 'xt')
call assert_equal(5, len(getqflist()))
let id = getqflist({'id':1}).id
call feedkeys(" rsjjp", 'xt')
call assert_match('5 matches in 2 files', getline(1))
call assert_equal('ü.x ü.x', getbufline(winbufnr(b:preview_id), 5)[0])
call assert_equal(1, len(getmatches(b:preview_id)))
call feedkeys("q ri", 'xt')
call assert_match('5  .txt', join(getline(1,'$')))
close
call assert_equal(id, getqflist({'id':1}).id)
let g:corporate_safe_search_case_sensitive = 1
call feedkeys("gg0v2l rg\<CR>", 'xt')
call assert_equal(4, len(getqflist()))
call feedkeys(" rga/b\\c | %\<CR>\<CR>", 'xt')
call assert_equal(1, len(getqflist()))
call feedkeys(" rh", 'xt')
call assert_equal(2, len(b:project_rows))
call feedkeys("je\<C-U>word\<CR>\<CR>", 'xt')
call assert_equal(2, len(getqflist()))
let g:corporate_safe_search_limit = 1
call feedkeys(' rl ri', 'xt')
call assert_match('truncated', getline(1))
close
let g:corporate_safe_search_limit = 0
call feedkeys("2G0 fw\<CR>", 'xt')
call assert_equal(1, len(getqflist()))
CorporateSafeClearSearchHistory
let windows = winnr('$')
CorporateSafeSearchHistory
call assert_equal(windows, winnr('$'))
if !empty(v:errors)
    for err in v:errors
        echom err
    endfor
    cquit
endif
call writefile(['passed'], 'search.ok')
qa!
