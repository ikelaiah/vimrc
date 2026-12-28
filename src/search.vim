" ----------------------------------------------------------
" Project search (pure Vim)
" ----------------------------------------------------------
function! s:SearchGlobSafe(glob) abort
    if a:glob =~# '[`|[:cntrl:]]'
        echohl ErrorMsg
        echom 'Unsafe file glob. Avoid backticks, command separators and control characters.'
        echohl None
        return 0
    endif
    return 1
endfunction

function! s:SetQuickfixList(items, title) abort
    call setqflist([], ' ', {'items': a:items, 'title': a:title})
endfunction

function! s:ProjectGrep(pattern, glob, ...) abort
    let l:mode = a:0 ? a:1 : 'regex'
    let l:pattern = a:pattern
    if empty(l:pattern)
        echom 'Project search cancelled. Previous results are unchanged.'
        return
    endif
    if empty(a:glob)
        echom 'Project search cancelled. Previous results are unchanged.'
        return
    endif
    let l:glob = a:glob
    if !s:SearchGlobSafe(l:glob)
        return
    endif

    let l:query = {'text': a:pattern, 'mode': l:mode, 'glob': l:glob, 'cwd': getcwd()}
    if l:mode !=# 'regex'
        let l:pattern = (l:mode ==# 'exact' ? '\C' : '\c') . '\V' . escape(a:pattern, '\')
    endif
    let @/ = l:pattern
    try
        let l:limit = max([0, get(g:, 'corporate_safe_search_limit', 0)])
        let l:count = l:limit ? string(l:limit + 1) : ''
        " Reuse @/ so punctuation in the pattern never enters the Ex command.
        execute 'silent ' . l:count . 'vimgrep //gj ' . l:glob
    catch /^Vim\%((\a\+)\)\=:E\%(77\|479\)\>/
        cclose
        echom 'No files matched ' . l:glob . '. Check the project directory and glob.'
        return
    catch /^Vim\%((\a\+)\)\=:E480/
        cclose
        echom 'No project matches: ' . l:pattern . ' in ' . l:glob
        return
    catch
        echohl ErrorMsg
        echom v:exception
        echohl None
        return
    endtry

    let l:title = 'Project search: ' . l:pattern . ' in ' . l:glob
    let l:size = getqflist({'size': 1}).size
    let l:truncated = l:limit && l:size > l:limit
    if l:truncated
        let l:title .= ' (first ' . l:limit . ' matches)'
        call setqflist([], 'r', {'title': l:title, 'items': getqflist()[:l:limit - 1]})
    else
        call setqflist([], 'a', {'title': l:title})
    endif
    let l:query.truncated = l:truncated
    let l:query.count = l:truncated ? l:limit : l:size
    call setqflist([], 'a', {'context': {'corporate_search': l:query}})
    call s:RememberQuery(l:query)
    copen
    wincmd p
    echom l:truncated ? 'Showing first ' . l:limit . ' matches. Narrow the glob for more detail.' : 'Project search matches: ' . l:size . ' in ' . l:glob
endfunction

function! s:CursorWord() abort
    let l:word = ''
    silent! let l:word = expand('<cword>')
    return l:word
endfunction

function! s:PromptProjectGrep() abort
    let l:pattern = input('Vim pattern (empty cancels): ', s:CursorWord())
    if empty(l:pattern)
        call s:ProjectGrep('', '')
        return
    endif
    let l:glob = input('Files (e.g. **/*.py): ', get(g:, 'corporate_safe_search_glob', '**/*'))
    call s:ProjectGrep(l:pattern, l:glob)
endfunction

function! s:ProjectGrepWord() abort
    let l:word = s:CursorWord()
    if empty(l:word)
        echo 'No word under cursor'
        return
    endif
    let l:glob = input('Files (e.g. **/*.py): ', get(g:, 'corporate_safe_search_glob', '**/*'))
    call s:ProjectGrep('\<' . escape(l:word, '\.*$^~[]') . '\>', l:glob)
endfunction

function! s:OpenRecentFile() abort
    if empty(v:oldfiles)
        echo 'No recent files'
        return
    endif
    oldfiles
    let l:choice = input('Recent file number: ')
    if l:choice !~# '^\d\+$'
        echo 'Recent file open cancelled'
        return
    endif
    let l:index = str2nr(l:choice) - 1
    if l:index < 0 || l:index >= len(v:oldfiles)
        echo 'Recent file number out of range'
        return
    endif
    let l:file = v:oldfiles[l:index]
    if !filereadable(l:file)
        echo 'Recent file is not readable: ' . l:file
        return
    endif
    execute 'edit ' . fnameescape(l:file)
endfunction

function! s:QuickfixStep(direction) abort
    try
        if a:direction > 0
            cnext
        else
            cprevious
        endif
    catch
        echohl WarningMsg
        echom v:exception
        echohl None
    endtry
endfunction

function! s:QuickfixWindow() abort
    if empty(getqflist())
        echo 'Quickfix list is empty'
        return
    endif
    cwindow
endfunction

function! s:QuickfixOpen() abort
    for l:winnr in range(1, winnr('$'))
        if getbufvar(winbufnr(l:winnr), '&buftype') ==# 'quickfix'
            return 1
        endif
    endfor
    return 0
endfunction

function! s:QuickfixToggle() abort
    if s:QuickfixOpen()
        cclose
        return
    endif
    if empty(getqflist())
        echo 'Quickfix list is empty'
        return
    endif
    copen
endfunction

function! s:QuickfixHistory(direction) abort
    try
        if a:direction > 0
            cnewer
        else
            colder
        endif
        cwindow
    catch
        echohl WarningMsg
        echom v:exception
        echohl None
    endtry
endfunction
