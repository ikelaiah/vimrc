set nomore
let g:corporate_safe_auto_sessions = 0
let g:corporate_safe_picker_batch_size = 2
let g:corporate_safe_picker_exclude = ['skip']
set wildignore+=*.tmp
for dir in ['skip', 'node_modules', 'source tree', '.hidden']
    call mkdir(dir, 'p')
    call writefile(['file'], dir . '/late.py')
endfor
for file in ['a.py', 'b.txt', 'c.txt', 'd.tmp', '.secret']
    call writefile([file], file)
endfor
let start = getcwd()
call feedkeys(" Pf", 'xt')
call assert_match('partial', getline(1))
call assert_equal(1, b:scan.next)
call assert_equal(['a.py', 'b.txt'], map(copy(b:project_rows), 'v:val.label'))
call feedkeys("q Pfflate\<CR>", 'xt')
call assert_equal(0, len(b:project_rows))
call feedkeys('m', 'xt')
call assert_equal('source tree/late.py', getline(3))
call assert_equal(1, len(b:project_rows))
call feedkeys('rm', 'xt')
call assert_match('complete', getline(1))
call assert_equal(['a.py', 'b.txt', 'c.txt', 'source tree/late.py'], map(copy(b:project_rows), 'v:val.label'))
call assert_equal(2, b:scan.next)
call feedkeys("q Pf", 'xt')
call assert_match('cached', getline(1))
call feedkeys(" Pujm", 'xt')
call assert_equal('b.txt', getline('.'))
call feedkeys("q", 'xt')
let g:corporate_safe_picker_limit = 3
call feedkeys(" Pfm", 'xt')
call assert_equal(3, len(b:project_rows))
call assert_match('limit reached', getline(1))
call feedkeys("q", 'xt')
let g:corporate_safe_picker_glob = '*.txt'
call feedkeys(" Pf", 'xt')
call assert_false(exists('b:scan'))
call assert_equal(2, len(b:project_rows))
call feedkeys("q", 'xt')
let g:corporate_safe_picker_glob = '**/*'
let g:corporate_safe_picker_limit = 0
call feedkeys(" Pu", 'xt')
wincmd p
write new.txt
wincmd p
call feedkeys("mmq Pf", 'xt')
call assert_match('partial', getline(1))
call feedkeys("mmflate\<CR>\<CR>", 'xt')
call assert_equal('late.py', expand('%:t'))
call assert_equal(start, getcwd())
for i in range(130)
    call writefile([], printf('000%03d.tmp', i))
endfor
call feedkeys(' Pu', 'xt')
call assert_equal(0, len(b:all_rows))
call assert_match('No matches yet', getline(3))
call feedkeys('m', 'xt')
call assert_equal('a.py', getline(3))
call feedkeys('q', 'xt')
if !empty(v:errors)
    call writefile(v:errors, 'errors.txt')
    cquit
endif
call writefile(['passed'], 'discovery.txt')
qa!
