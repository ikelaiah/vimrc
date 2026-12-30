" Read disk content only. Never :edit a file just to preview it.
function! s:PreviewLines(path, row) abort
    if has_key(a:row, 'note') && !s:NoteReady(a:row.note)
        return ['Verify this location before previewing it.']
    endif
    let l:size = getfsize(a:path)
    if getftype(a:path) !=# 'file' || l:size < 0 || !filereadable(a:path)
        return ['Unavailable or not a regular file']
    endif
    if l:size > get(g:, 'corporate_safe_preview_bytes', 262144)
        return ['File too large for preview']
    endif
    try
        let l:lines = readfile(a:path, 'b')
    catch
        return ['Cannot read this file']
    endtry
    " readfile() represents an embedded NUL as a newline inside a string.
    if match(l:lines, '[\x00-\x08\x0a-\x0c\x0e-\x1f]') >= 0
        return ['Binary file']
    endif
    if has_key(a:row, 'width')
        let l:actual = substitute(get(l:lines, a:row.lnum - 1, ''), "\r$", '', '')
        if a:row.lnum > len(l:lines) || (has_key(a:row, 'source_text') && a:row.source_text !=# l:actual)
            return ['Location changed. Refresh the results.']
        endif
        let l:n = get(g:, 'corporate_safe_search_context_lines', 3)
        let l:first = max([1, a:row.lnum - max([0, l:n])])
        let l:last = a:row.lnum + max([0, l:n])
        let a:row.highlight = [a:row.lnum - l:first + 2, a:row.col, a:row.width]
        let l:context = l:lines[l:first - 1 : l:last - 1]
        for l:i in range(len(l:context))
            let l:col = l:first + l:i == a:row.lnum ? a:row.col : 1
            if strlen(l:context[l:i]) > 600
                let l:start = max([0, strchars(strpart(l:context[l:i], 0, l:col - 1)) - 120])
                if l:col > 1
                    let a:row.highlight[1] -= byteidxcomp(l:context[l:i], l:start)
                endif
                let l:context[l:i] = strcharpart(l:context[l:i], l:start, 500)
            endif
        endfor
        return map(l:context, 'substitute(v:val, "\r$", "", "")')
    endif
    return empty(l:size) ? ['Empty file'] : map(l:lines[:7], 'strpart(substitute(v:val, "\r$", "", ""), 0, 500)')
endfunction

function! s:HidePreview() abort
    if exists('b:preview_id')
        if win_id2win(b:preview_id) && getwinvar(b:preview_id, 'preview_owner', -1) == bufnr('%')
            call win_execute(b:preview_id, 'close')
        endif
        unlet b:preview_id
    endif
endfunction

function! s:UpdatePreview() abort
    if !exists('b:preview_id') || !win_id2win(b:preview_id)
                \ || getwinvar(b:preview_id, 'preview_owner', -1) != bufnr('%')
        return
    endif
    let l:row = line('.') < 3 ? {} : get(b:project_rows, line('.') - 3, {})
    if has_key(l:row, 'highlight')
        unlet l:row.highlight
    endif
    let l:lines = empty(l:row) ? ['Select a file'] : ['Preview   ' . l:row.label] + s:PreviewLines(l:row.path, l:row)
    let l:buf = winbufnr(b:preview_id)
    call setbufvar(l:buf, '&readonly', 0)
    call setbufvar(l:buf, '&modifiable', 1)
    call deletebufline(l:buf, 1, '$')
    call setbufline(l:buf, 1, l:lines)
    call setbufvar(l:buf, '&modified', 0)
    call setbufvar(l:buf, '&modifiable', 0)
    call setbufvar(l:buf, '&readonly', 1)
    call win_execute(b:preview_id, 'call clearmatches()')
    if has_key(l:row, 'highlight')
        call win_execute(b:preview_id, 'call matchaddpos("Search", [' . string(l:row.highlight) . '])')
        call win_execute(b:preview_id, 'call cursor(' . l:row.highlight[0] . ',' . l:row.highlight[1] . ') | normal! zz')
    endif
endfunction

function! s:TogglePreview() abort
    if exists('b:preview_id') && win_id2win(b:preview_id)
        call s:HidePreview()
        return
    endif
    let l:picker = win_getid()
    let l:owner = bufnr('%')
    try
        botright 9new
    catch /^Vim\%((\a\+)\)\=:E36/
        echom 'More screen space needed for preview'
        return
    endtry
    let w:preview_owner = l:owner
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted nowrap nomodeline
    setlocal nonumber norelativenumber nolist readonly nomodifiable undolevels=-1
    nnoremap <silent> <buffer> q :close<CR>
    let l:preview = win_getid()
    call win_gotoid(l:picker)
    let b:preview_id = l:preview
    call s:UpdatePreview()
endfunction

" Also close our own preview after :q or replacing the list buffer.
function! s:CloseOrphan(id, owner, timer) abort
    if win_id2win(a:id) && getwinvar(a:id, 'preview_owner', -1) == a:owner && winnr('$') > 1
        call win_execute(a:id, 'close')
    endif
endfunction

function! s:FileKeys() abort
    nnoremap <silent> <buffer> p :call <SID>TogglePreview()<CR>
    nnoremap <silent> <buffer> v :call <SID>OpenProjectRow('vsplit')<CR>
    nnoremap <silent> <buffer> s :call <SID>OpenProjectRow('split')<CR>
    nnoremap <silent> <buffer> t :call <SID>OpenProjectRow('tabedit')<CR>
    nnoremap <silent> <buffer> q :call <SID>HidePreview()<Bar>close<CR>
    nnoremap <silent> <buffer> <Esc> :call <SID>HidePreview()<Bar>close<CR>
    if exists('*timer_start')
        autocmd BufWinLeave <buffer> if exists('b:preview_id') | call timer_start(0, function('<SID>CloseOrphan', [b:preview_id, bufnr('%')])) | endif
    endif
    autocmd CursorMoved <buffer> call s:UpdatePreview()
endfunction
