set nomore
let g:corporate_safe_auto_sessions = 0
let g:corporate_safe_picker_glob = '*.txt'
call writefile(['one'], 'alpha file.txt')
call writefile(['two'], 'second.txt')
edit second.txt
let origin = win_getid()
call feedkeys(" Pdfscnd\<CR>", 'xt')
call assert_match('No matches', getline(3))
call feedkeys("r\<CR>fafl\<CR>", 'xt')
call assert_equal('alpha file.txt', getline(3))
call feedkeys("\<CR>", 'xt')
call assert_equal('alpha file.txt', expand('%:t'))
close
call feedkeys(" afswtchbuf\<CR>\<CR>falph\<CR>\<CR>", 'xt')
call assert_equal(origin, win_getid())
call assert_equal('alpha file.txt', expand('%:t'))
call feedkeys(" bbfscnd\<CR>\<CR>", 'xt')
call assert_equal('second.txt', expand('%:t'))
call feedkeys(" ?sfbookm\<CR>\<CR>", 'xt')
call assert_match('Bookmarks', getline('.'))
call feedkeys('q', 'xt')
call histadd(':', 'let g:danger = 42')
let g:preview = ''
autocmd CmdlineChanged : if getcmdline() =~# "danger" | let g:preview = getcmdline() | endif
call feedkeys(" :fdngr\<CR>\<CR>\<Esc>", 'xt')
call assert_equal('let g:danger = 42', g:preview)
call assert_false(exists('g:danger'))
call assert_equal(origin, win_getid())
setlocal number relativenumber list cursorline foldcolumn=2 colorcolumn=75
call feedkeys(" Z", 'xt')
call assert_equal([0,0,0,0,0,''], [&number,&relativenumber,&list,&cursorline,&foldcolumn,&colorcolumn])
call feedkeys(" Z", 'xt')
call assert_equal([1,1,1,1,2,'75'], [&number,&relativenumber,&list,&cursorline,&foldcolumn,&colorcolumn])
if !empty(v:errors)
    for err in v:errors
        echom err
    endfor
    cquit
endif
qa!
