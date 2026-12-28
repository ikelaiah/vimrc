set nomore lines=55
let g:corporate_safe_auto_sessions = 0
call writefile(['import rates', 'import unknown', 'def total(x):', '    return tax(x) + total(x)', 'def tax(x):', '    return x'], 'bill.py')
call writefile(['from bill import total','def run(x):','    return total(x)'], 'main.py')
call writefile(['# total(1)', 'def check():', '    total(3)'], 'test_bill.py')
call writefile(['rate = 1'], 'rates.py')
call writefile(['def total(x):', '    return x'], 'alt.py')
edit bill.py
normal! 3G05l
let prior = getqflist()
call feedkeys(" Ia", 'xt')
call assert_match('2 defs (ambiguous)', getline(1))
call assert_match('3 calls', getline(1))
call assert_match('1 tests', getline(1))
call feedkeys('d', 'xt')
call assert_equal(2, len(b:project_rows))
call feedkeys('t', 'xt')
call assert_match('test reference', getline(3))
call assert_match('test filename', getline(4))
call feedkeys('q Ic', 'xt')
call assert_match('recursive', join(getline(3,'$')))
call feedkeys("fouttax\<CR>l", 'xt')
call assert_match('calls   tax', getline(1))
call feedkeys('b', 'xt')
call assert_match('calls   total', getline(1))
call feedkeys("frcrsv\<CR>l", 'xt')
call assert_equal(['total'], b:call_trail)
call feedkeys('q Ii', 'xt')
call assert_equal(3, len(b:project_rows))
call feedkeys('q IO', 'xt')
call assert_equal(2, len(b:project_rows))
call feedkeys('q Id', 'xt')
let deps = join(getline(3,'$'))
call assert_match('local.*rates', deps)
call assert_match('unresolved.*unknown', deps)
call assert_match('referenced by.*main.py', deps)
call feedkeys('q It', 'xt')
call assert_match('test_bill.py', getline(3))
call feedkeys('q', 'xt')
call assert_equal(prior, getqflist())
let sid = matchstr(maparg(' ss', 'n'), '<SNR>\d\+_')
for [ext, text, expected] in [['ts', 'import total from "./bill"', './bill'], ['js', "const x = require('m')", 'm'], ['java','import com.example.Bill;', 'com.example.Bill'], ['php', "require_once 'rates.php';", 'rates.php'], ['php','use App\Bill;', 'App\Bill'], ['sql','SELECT * FROM dbo.Bills', 'dbo.Bills']]
    call assert_equal(expected, call(sid . 'ImportName', [text, ext]), text)
endfor
call feedkeys(' Ib', 'xt')
call assert_match('Dependencies', getline(1))
call feedkeys(' In', 'xt')
call assert_match('tests', getline(1))
call feedkeys(" Ihj\<CR>", 'xt')
call assert_match('Dependencies', getline(1))
call feedkeys('q', 'xt')
CorporateSafeClearInvestigations
let g:corporate_safe_investigation_history_limit = 1
call feedkeys(' Iaq Idq Ih', 'xt')
call assert_equal(1, len(b:project_rows))
call feedkeys('q', 'xt')
CorporateSafeClearInvestigations
CorporateSafeInvestigationHistory
call assert_equal(1, winnr('$'))
if !empty(v:errors)
    for err in v:errors
        echom err
    endfor
    cquit
endif
call writefile(['passed'], 'impact.ok')
qa!
