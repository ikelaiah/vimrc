" Isolated HOME and working tree are supplied by the workflow.
set nomore
call assert_equal(readfile(expand('<sfile>:p:h:h') . '/VERSION')[0], g:corporate_safe_vim_version)
call assert_equal('utf-8', &encoding)
call assert_equal(0, &modeline)
if $CS_PLATFORM ==# 'native'
    call assert_true(has('win32'))
    call assert_match('vimfiles', &directory)
    call assert_match('^\a:', getcwd())
elseif $CS_PLATFORM ==# 'git-bash'
    call assert_false(has('win32'))
    call assert_match('\.vim/swap', &directory)
endif
if $CS_VERSION !=# ''
    call assert_equal(str2nr($CS_VERSION), v:version)
endif
let requested = $COLORTERM ==# 'truecolor'
let enabled = exists('&termguicolors') && &termguicolors
if requested && !enabled && has('win32')
    " A headless Windows console can expose the option but reject RGB.
    " Verify independently that this Vim cannot switch it on.
    silent! set termguicolors
    call assert_false(&termguicolors)
elseif exists('&termguicolors')
    call assert_equal(requested, enabled)
endif
call assert_equal(!empty(maparg(' y', 'n')), !empty(maparg(' p', 'n')))
if !has('clipboard')
    call assert_equal('', maparg(' y', 'n'))
endif
" Check UNC and drive formatting without contacting a server.
let sid = matchstr(maparg(' ss', 'n'), '<SNR>\d\+_')
call assert_equal('//server/share/Team Files', call(sid . 'SlashPath', ['\\server\share\Team Files\']))
call assert_equal('D:/', call(sid . 'SlashPath', ['D:\']))
call assert_equal('D:/Work Space', call(sid . 'SlashPath', ['D:\Work Space\']))
let file = 'Résumé 日本.py'
call writefile(['def lookup():', '    return 1', 'lookup()'], file)
execute 'edit ' . fnameescape(file)
let g:corporate_safe_picker_glob = "*.py"
call feedkeys(" afbrwsfl\<CR>\<CR>frpy\<CR>", "xt")
call assert_equal(file, getline(3))
call assert_true(call(sid . 'Subsequence', [file, 'R日y']))
call assert_false(call(sid . 'Subsequence', [file, 'yr日']))
call feedkeys("p", "xt")
call assert_equal('def lookup():', getbufline(winbufnr(b:preview_id), 2)[0])
call feedkeys("q", "xt")
call assert_equal(1, winnr('$'))
call feedkeys(" Pa Pm", "xt")
call assert_equal(tolower(file), tolower(getline(3)))
call feedkeys("d", "xt")
let g:corporate_safe_search_glob = '*.py'
call feedkeys(" rglookup\<CR>\<CR>", "xt")
call assert_equal(2, len(getqflist()))
cclose
call feedkeys(" rrlookup\<CR>resolve\<CR>\<CR>njxc", "xt")
call assert_match('def lookup', getline('.'))
call feedkeys("qAAPPLY\<CR>", "xt")
call assert_match('1 replacement in buffers', getline(1))
call feedkeys("5G\<CR>", "xt")
call assert_equal('def resolve():', getline(1))
call assert_equal('lookup()', getline(3))
undo
close
call feedkeys('q', 'xt')
call feedkeys(" rrlookup\<CR>resolve\<CR>\<CR>AAPPLY\<CR>", "xt")
call assert_match('2 replacements', getline(1))
call feedkeys('q', 'xt')
call assert_equal('def resolve():', getline(1))
call assert_equal('def lookup():', readfile(file)[0])
undo
call assert_equal('def lookup():', getline(1))
call feedkeys(' Is', 'xt')
call assert_match('lookup', getline(3))
call feedkeys('qgg0w Ia', 'xt')
call assert_match('lookup', getline(1))
call feedkeys('q', 'xt')
CorporateSafeOutline
call assert_equal(1, len(getqflist()))
cclose
call feedkeys(' ss', 'xt')
call assert_true(filereadable(v:this_session))
call feedkeys(' ss', 'xt')
call assert_true(filereadable(v:this_session))
call assert_match('^" CorporateSafeComplete', readfile(v:this_session, '', -2)[0])
CorporateSafeRecentProjects
call assert_match("Recent projects", getline(1))
call feedkeys("q", "xt")
bwipeout!
call feedkeys(' sr', 'xt')
call assert_equal(file, expand('%:t'))
call feedkeys(' Up', 'xt')
call assert_match('Startup profiles', getline(1))
call assert_equal(4, len(b:project_rows))
call feedkeys('q Uc', 'xt')
call assert_match('Preferences draft', getline(1))
call feedkeys('e', 'xt')
call assert_match('Personal preferences', getline(1))
call feedkeys('q', 'xt')
call feedkeys('q Us', 'xt')
call assert_equal('Active profile   default', getline(1))
call feedkeys('q', 'xt')
CorporateSafeHealth
let report = join(getline(1,'$'))
call assert_match('Recommendations', report)
call assert_match('Installation: standalone', report)
call assert_match('Configuration: found', report)
call assert_match('Replacement input budget (bytes): 16777216', report)
call assert_match('Search history entries: 1', report)
call assert_match('Cached picker files:', report)
call assert_match('Truecolor requested: ' . (requested ? 'yes' : 'no'), report)
if requested && !enabled
    call assert_match('Vim could not enable RGB', report)
endif
call assert_match('SSH session: yes', join(getline(1,'$')))
call assert_match('Clipboard access:', join(getline(1,'$')))
call feedkeys('q', 'xt')
call feedkeys(' sd', 'xt')
if !empty(v:errors)
    call writefile(v:errors, 'errors.txt')
    cquit
endif
call writefile(['passed'], 'result.txt')
qa!
