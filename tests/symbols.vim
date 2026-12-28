set nomore lines=42
let g:corporate_safe_auto_sessions = 0
let sid = matchstr(maparg(' ss', 'n'), '<SNR>\d\+_')
let short = call(sid . 'SourceRow', ['a.py', 'def f():', 1, 'f', 'def'])
call assert_equal(5, short.col)
let cases = [
    \ ['py', 'async def lookup(user):', 'lookup'],
    \ ['py', 'class Customer:', 'Customer'],
    \ ['ts', 'export interface User {', 'User'],
    \ ['ts', 'type Status = string', 'Status'],
    \ ['js', 'export const tax = (price) => price * 0.1', 'tax'],
    \ ['js', 'export function send() {}', 'send'],
    \ ['php', 'public static function work() {', 'work'],
    \ ['php', 'trait Logger {', 'Logger'],
    \ ['java', 'public String title(String id) {', 'title'],
    \ ['java', 'public class Invoice {', 'Invoice'],
    \ ['sh', 'start_worker() {', 'start_worker'],
    \ ['sql', 'CREATE OR REPLACE VIEW dbo.orders AS', 'orders'],
    \ ['sql', 'CREATE TRIGGER audit AFTER UPDATE', 'audit'],
    \ ['md', '## New features', 'New features'],
    \ ['yaml', 'service-name: web', 'service-name']]
for [ext, text, name] in cases
    call assert_equal(name, get(call(sid . 'Declaration', [text, ext]), 1, ''), text)
endfor
call writefile(['def lookup(user):', '    return user'], 'a ü.py')
call writefile(['class Bill:'], 'b.py')
call writefile(["def skipped():\n"], 'binary.py')
let g:corporate_safe_analysis_glob = '*.py'
edit a\ ü.py
let prior = getqflist()
call feedkeys(' Is', 'xt')
call assert_equal(2, len(b:project_rows))
call feedkeys("flkup\<CR>p", 'xt')
call assert_match('def lookup', getbufline(winbufnr(b:preview_id), 2)[0])
call feedkeys("q Io\<CR>", 'xt')
call assert_equal(5, col('.'))
close
call writefile(['class Other:'], 'c.py')
CorporateSafeSymbols
call assert_equal(2, len(b:project_rows))
close
call feedkeys(' Iu', 'xt')
call assert_equal(3, len(b:project_rows))
close
let g:corporate_safe_symbol_limit = 1
CorporateSafeSymbols
call assert_match('partial', getline(1))
call assert_equal(1, len(b:project_rows))
close
let g:corporate_safe_symbol_limit = 20
let g:corporate_safe_symbol_file_limit = 1
CorporateSafeSymbols
call assert_match('partial', getline(1))
close
call assert_equal(prior, getqflist())
if !empty(v:errors)
    for err in v:errors
        echom err
    endfor
    cquit
endif
call writefile(['passed'], 'symbols.ok')
qa!
