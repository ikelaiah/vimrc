set nomore
let g:corporate_safe_auto_sessions = 0
let g:corporate_safe_picker_batch_size = 2
call mkdir('src', 'p')
call writefile(['# Help'], 'README.md')
call writefile(['{}'], 'package.json')
call writefile(['import helper', 'import absent'], 'src/main.py')
call writefile(['def greet():', '    pass'], 'src/helper.py')
let prior = getqflist()
call feedkeys(' Pdo', 'xt')
call assert_match('partial', getline(1))
call assert_match('docs.*README', getline(3))
call feedkeys('mm', 'xt')
call assert_match('complete.*4 scanned.*py 2', getline(1))
call assert_match('possible entry.*main.py', getline(4))
call feedkeys('q Pemm', 'xt')
call assert_equal(1, len(b:project_rows))
call feedkeys("p", 'xt')
call assert_match('import helper', getbufline(winbufnr(b:preview_id), 2)[0])
call feedkeys('q Ptmm', 'xt')
call assert_match('src / helper', join(getline(1,'$')))
call feedkeys('q', 'xt')
let g:corporate_safe_picker_limit = 1
call feedkeys(" Po", "xt")
call assert_match("capped", getline(1))
call feedkeys("q", "xt")
unlet g:corporate_safe_picker_limit
call feedkeys(" Pg", 'xt')
call assert_match('Explore this repository', getline(1))
call feedkeys("7G\<CR>", 'xt')
call assert_match('Architecture.*1 possible.*1 unresolved', getline(1))
call assert_match('helper.py', getline(3))
call feedkeys("j\<CR>", 'xt')
call assert_equal('import absent', getline('.'))
close
call mkdir('extra')
call writefile(['pass'], 'extra/helper.py')
call feedkeys(' Iuq Px', 'xt')
call assert_match('ambiguous', getline(3))
call feedkeys('q', 'xt')
let g:corporate_safe_ascii = 1
call writefile(["# help"], "caf日.md")
call feedkeys(" Pomm", "xt")
call assert_match("caf?.md", join(getline(1,"$")))
call assert_true(!empty(filter(copy(b:project_rows), "v:val.path =~# 'caf日.md'")))
call feedkeys("q", "xt")
for i in range(130)
    call mkdir(printf('000%d', i))
endfor
call feedkeys(' Po', 'xt')
call assert_true(len(b:project_rows) > 0)
call feedkeys('q', 'xt')
edit src/main.py
call cursor(2, 1)
call feedkeys(" Pk Pw", 'xt')
call assert_match('main.py:2', getline('$'))
call feedkeys("\<CR>", 'xt')
call assert_match('Explore this repository', getline(1))
call feedkeys('q', 'xt')
edit src/helper.py
call feedkeys(" PwG\<CR>", 'xt')
call assert_equal('main.py', expand('%:t'))
call assert_equal(2, line('.'))
call feedkeys(" PwGd", 'xt')
call assert_false(getline('$') =~# 'main.py')
call feedkeys('q', 'xt')
call feedkeys(" Pk Pw", 'xt')
CorporateSafeClearTrail
call assert_false(getline('$') =~# 'main.py')
call feedkeys('q', 'xt')
call writefile(['CREATE TABLE dbo.customers (id INT);', 'SELECT * FROM dbo.customers JOIN sales ON 1=1;',
            \ "SELECT 'FROM fake'; -- JOIN hidden", '/* INSERT INTO nope', 'UPDATE fake */',
            \ 'UPDATE [dbo].[customers] SET id=1;', 'CALL audit();'], 'orders.sql')
call feedkeys(' Iuq Iq', 'xt')
call assert_match('Definitions 1  Reads 2  Writes 1  Calls 1', getline(1))
call assert_equal(5, len(b:project_rows))
call feedkeys('q', 'xt')
CorporateSafeSQL customers
call assert_equal(3, len(b:project_rows))
call feedkeys("G\<CR>", 'xt')
call assert_equal('orders.sql', expand('%:t'))
call assert_equal(6, line('.'))
call assert_equal(8, col('.'))
close
call assert_equal(prior, getqflist())
if !empty(v:errors)
    call writefile(v:errors, 'errors.txt')
    cquit
endif
call writefile(['passed'], 'explored.txt')
qa!
