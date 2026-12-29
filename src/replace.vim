" Preview exact text changes before loading any new target buffers.
function! s:ReplaceSnapshot(path) abort
    if getftype(a:path) !=# 'file' || !s:InsideProject(a:path)
        throw 'not a regular project file'
    endif
    if !filereadable(a:path) || filewritable(a:path) != 1
        throw 'unreadable or read-only'
    endif
    let l:size = getfsize(a:path)
    if l:size < 0 || l:size > get(g:, 'corporate_safe_replace_max_bytes', 2097152)
        throw 'file too large'
    endif
    let l:raw = readfile(a:path, 'b')
    if match(l:raw, '[\x00-\x08\x0a-\x0c\x0e-\x1f]') >= 0
        throw 'binary data'
    endif
    " Avoid normalizing mixed line endings on a later explicit :write.
    " In binary mode the last item is the unterminated tail or an empty
    " sentinel. Only earlier items represent lines with actual terminators.
    if match(l:raw, "\r$") >= 0 && match(l:raw[:-2], '\%(^\|[^\r]\)$') >= 0
        throw 'mixed line endings'
    endif
    return l:raw
endfunction

function! s:BufferText(raw) abort
    let l:lines = copy(a:raw)
    if len(l:lines) > 1 && empty(l:lines[-1])
        call remove(l:lines, -1)
    endif
    if !empty(l:lines)
        let l:lines[0] = substitute(l:lines[0], '^\%uFEFF', '', '')
    endif
    return map(l:lines, 'substitute(v:val, "\r$", "", "")')
endfunction

function! s:CheckReplaceBuffer(buf, before) abort
    if a:buf < 1 || !bufloaded(a:buf)
        return
    endif
    if index(['', 'utf-8'], getbufvar(a:buf, '&fileencoding')) < 0
        throw 'unsupported encoding'
    endif
    if getbufvar(a:buf, '&modified')
        throw 'unsaved edits'
    endif
    if !empty(getbufvar(a:buf, '&buftype')) || getbufvar(a:buf, '&readonly')
                \ || !getbufvar(a:buf, '&modifiable') || getbufvar(a:buf, '&binary')
        throw 'protected buffer'
    endif
    if getbufvar(a:buf, '&bufhidden') =~# '^\%(wipe\|delete\|unload\)$'
        throw 'buffer would discard edits when hidden'
    endif
    if getbufline(a:buf, 1, '$') !=# a:before
        throw 'buffer differs from disk'
    endif
endfunction

function! s:PlanFile(path, pattern, replacement, remaining, buffers) abort
    let l:raw = s:ReplaceSnapshot(a:path)
    let l:before = s:BufferText(l:raw)
    let l:i = match(l:before, a:pattern)
    if l:i < 0
        return {}
    endif
    let l:key = s:NormalizePath(a:path)
    let l:buf = get(a:buffers, l:key, -1)
    call s:CheckReplaceBuffer(l:buf, l:before)
    let l:changes = {}
    let l:count = 0
    let l:bytes = getfsize(a:path)
    while l:i >= 0
        let l:line = l:before[l:i]
        let l:pieces = []
        let l:pos = 0
        while 1
            let [l:hit, l:start, l:end] = matchstrpos(l:line, a:pattern, l:pos)
            if l:start < 0
                break
            endif
            let l:count += 1
            if l:count > a:remaining
                throw 'Replacement limit reached. Narrow the glob.'
            endif
            let l:bytes += strlen(a:replacement) - strlen(l:hit)
            if l:bytes > get(g:, 'corporate_safe_replace_max_bytes', 2097152)
                throw 'result too large'
            endif
            " Join literal chunks. Neither Ex nor substitute evaluates user text.
            call add(l:pieces, strpart(l:line, l:pos, l:start - l:pos))
            let l:pos = l:end
        endwhile
        call add(l:pieces, strpart(l:line, l:pos))
        let l:changes[l:i] = {'text': join(l:pieces, a:replacement), 'hits': len(l:pieces) - 1, 'enabled': 1}
        let l:i = match(l:before, a:pattern, l:i + 1)
    endwhile
    return {'path': a:path, 'key': l:key, 'buf': l:buf, 'raw': l:raw, 'changes': l:changes,
                \ 'count': l:count, 'selected': 1}
endfunction

function! s:ReplacePlan(text, replacement, glob, word) abort
    if empty(a:text) || a:text ==# a:replacement || empty(a:glob)
        echom 'No replacement requested'
        return
    endif
    if !s:SearchGlobSafe(a:glob) || a:glob =~# '^\%([~/\\$]\|\a:\)' || a:glob =~# '\%(^\|[/\\]\)\.\.\%($\|[/\\]\)'
        echom 'Choose a relative project glob'
        return
    endif
    let l:pattern = '\C\V' . (a:word ? '\<' : '') . escape(a:text, '\') . (a:word ? '\>' : '')
    let l:files = []
    let l:skips = []
    let l:seen = {}
    let l:budget = get(g:, 'corporate_safe_replace_max_total_bytes', 16777216)
    let l:buffers = {}
    for l:info in getbufinfo()
        if !empty(l:info.name) && empty(getbufvar(l:info.bufnr, '&buftype'))
            let l:buffers[s:NormalizePath(l:info.name)] = l:info.bufnr
        endif
    endfor
    let l:remaining = get(g:, 'corporate_safe_replace_max_matches', 1000)
    let l:root = s:ProjectRoot()
    for l:path in globpath(escape(l:root, ','), a:glob, 0, 1)
        if isdirectory(l:path)
            continue
        endif
        try
            let l:file = s:PlanFile(l:path, l:pattern, a:replacement, l:remaining, l:buffers)
            if empty(l:file) || has_key(l:seen, l:file.key)
                continue
            endif
            if len(l:files) >= get(g:, 'corporate_safe_replace_max_files', 100)
                throw 'Replacement limit reached. Narrow the glob.'
            endif
            let l:budget -= strlen(join(l:file.raw, "\n"))
            if l:budget < 0
                throw 'Replacement limit: total input bytes exceeded. Narrow the glob.'
            endif
            let l:seen[l:file.key] = 1
            let l:remaining -= l:file.count
            call add(l:files, l:file)
        catch /^Replacement limit/
            echom v:exception
            return
        catch /^Vim:Interrupt$/
            echom 'Preview cancelled. No changes.'
            return
        catch
            call add(l:skips, l:path . ' — ' . v:exception)
        endtry
    endfor
    if empty(l:files) && empty(l:skips)
        echom 'No matching files'
        return
    endif
    botright new
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted nomodeline nowrap undolevels=-1
    let b:plan = {'files': l:files, 'skips': l:skips, 'find': a:text, 'replacement': a:replacement}
    nnoremap <silent> <nowait> <buffer> <Space> :call <SID>SelectChanges(-1)<CR>
    " Buffered keystrokes can otherwise resolve to the global save/close mappings.
    nnoremap <silent> <buffer> <Space>x :call <SID>SelectChanges(-1)<Bar>call <SID>SelectChanges(-2)<CR>
    nnoremap <silent> <buffer> <Space>c :call <SID>SelectChanges(-1)<Bar>call <SID>ReviewContext()<CR>
    nnoremap <silent> <buffer> x :call <SID>SelectChanges(-2)<CR>
    nnoremap <silent> <buffer> c :call <SID>ReviewContext()<CR>
    nnoremap <silent> <buffer> ]f :call <SID>ReviewFile(1)<CR>
    nnoremap <silent> <buffer> [f :call <SID>ReviewFile(0)<CR>
    nnoremap <silent> <buffer> a :call <SID>SelectChanges(1)<CR>
    nnoremap <silent> <buffer> n :call <SID>SelectChanges(0)<CR>
    nnoremap <silent> <buffer> A :call <SID>ApplyChanges()<CR>
    nnoremap <silent> <buffer> q :close<CR>
    nnoremap <silent> <buffer> <Esc> :close<CR>
    call s:RenderChanges()
    call cursor(5, 1)
endfunction

function! s:RenderChanges() abort
    let b:plan.ready = 0
    let l:view = winsaveview()
    let l:title = empty(b:plan.replacement) ? 'DELETE ' . string(b:plan.find)
                \ : 'Replace ' . string(b:plan.find) . ' with ' . string(b:plan.replacement)
    let l:lines = [l:title,
                \ 'x line  c context  A apply  q quit', '', '']
    let l:count = 0
    let l:files = 0
    let b:owners = {}
    let b:headers = []
    for l:file in b:plan.files
        let l:first = len(l:lines) + 1
        call add(b:headers, l:first)
        let b:owners[l:first] = [l:file, '']
        call add(l:lines, '')
        let l:file.selected = 0
        for l:key in sort(keys(l:file.changes), 'n')
            let l:i = str2nr(l:key)
            let l:change = l:file.changes[l:key]
            let l:mark = l:change.enabled ? '[x]' : '[ ]'
            let l:file.selected += l:change.enabled ? l:change.hits : 0
            let b:owners[len(l:lines) + 1] = [l:file, l:key]
            let b:owners[len(l:lines) + 2] = [l:file, l:key]
            call add(l:lines, printf('%s %6d - %s', l:mark, l:i + 1, substitute(l:file.raw[l:i], "\r$", '', '')))
            call add(l:lines, printf('%s %6d + %s', l:mark, l:i + 1, l:change.text))
        endfor
        let l:mark = !l:file.selected ? ' ' : l:file.selected == l:file.count ? 'x' : '-'
        let l:lines[l:first - 1] = printf('[%s] %d/%d   %s', l:mark, l:file.selected, l:file.count, fnamemodify(l:file.path, ':.'))
        if l:file.selected
            let l:count += l:file.selected
            let l:files += 1
        endif
    endfor
    let b:plan.summary = printf('%d replacement%s in %d file%s', l:count, l:count == 1 ? '' : 's',
                \ l:files, l:files == 1 ? '' : 's')
    let l:lines[2] = b:plan.summary . ' selected'
    let l:lines[3] = 'Space file  a all  n none  [f/]f files'
    call extend(l:lines, map(copy(b:plan.skips), '"Skipped: " . v:val'))
    setlocal modifiable
    call setline(1, l:lines)
    setlocal nomodifiable nomodified
    call winrestview(l:view)
    let b:plan.ready = 1
endfunction

function! s:SelectChanges(value) abort
    let l:files = b:plan.files
    let l:value = a:value
    if l:value < 0
        if !has_key(b:owners, line('.'))
            return
        endif
        let [l:file, l:key] = b:owners[line('.')]
        if l:value == -2
            if empty(l:key)
                echo 'Choose a minus or plus line'
                return
            endif
            let b:plan.ready = 0
            let l:file.changes[l:key].enabled = !l:file.changes[l:key].enabled
            call s:RenderChanges()
            return
        endif
        let l:files = [l:file]
        let l:value = l:file.selected != l:file.count
    endif
    let b:plan.ready = 0
    for l:file in l:files
        for l:change in values(l:file.changes)
            let l:change.enabled = l:value
        endfor
    endfor
    call s:RenderChanges()
endfunction

function! s:ReviewFile(forward) abort
    let l:headers = copy(b:headers)
    for l:n in (a:forward ? l:headers : reverse(l:headers))
        if a:forward ? l:n > line('.') : l:n < line('.')
            call cursor(l:n, 1)
            return
        endif
    endfor
endfunction

function! s:ReviewContext() abort
    if !has_key(b:owners, line('.'))
        return
    endif
    let [l:file, l:key] = b:owners[line('.')]
    let l:i = empty(l:key) ? str2nr(sort(keys(l:file.changes), 'n')[0]) : str2nr(l:key)
    let l:lines = [l:file.path, 'Original snapshot   > current line   q return', '']
    let l:last = len(l:file.raw) - 1 - empty(l:file.raw[-1])
    for l:n in range(max([0, l:i - 3]), min([l:last, l:i + 3]))
        call add(l:lines, printf('%s %6d  %s', l:n == l:i ? '>' : ' ', l:n + 1,
                    \ substitute(l:file.raw[l:n], "\r$", '', '')))
    endfor
    call s:ShowLegacyScratch('Corporate-Safe-Replacement-Context', l:lines)
    call cursor(4 + min([3, l:i]), 1)
endfunction

function! s:ReviewChangedBuffer() abort
    let l:target = get(b:changed_targets, line('.'), {})
    if empty(l:target)
        echo 'Choose a Changed row'
        return
    endif
    if !bufloaded(l:target.buf) || s:NormalizePath(bufname(l:target.buf)) !=# l:target.key
        echo 'Changed buffer was closed or renamed'
        return
    endif
    split
    execute 'buffer ' . l:target.buf
    call cursor(l:target.line, 1)
    normal! zv
endfunction

function! s:ApplyFile(file) abort
    let l:b = a:file.buf
    if s:NormalizePath(a:file.path) !=# a:file.key
        throw 'target moved since preview'
    endif
    if l:b > 0 && (!bufexists(l:b) || s:NormalizePath(bufname(l:b)) !=# a:file.key)
        throw 'buffer moved or closed'
    endif
    if s:ReplaceSnapshot(a:file.path) !=# a:file.raw
        throw 'file changed since preview'
    endif
    if l:b < 1
        let l:b = bufadd(a:file.path)
        if l:b < 1
            throw 'cannot identify buffer'
        endif
    endif
    if !bufloaded(l:b)
        call bufload(l:b)
    endif
    if !bufloaded(l:b) || s:ReplaceSnapshot(a:file.path) !=# a:file.raw
        throw 'could not verify loaded file'
    endif
    if s:NormalizePath(bufname(l:b)) !=# s:NormalizePath(a:file.path)
        throw 'buffer renamed while loading'
    endif
    let l:lines = s:BufferText(a:file.raw)
    call s:CheckReplaceBuffer(l:b, l:lines)
    if getbufvar(l:b, '&undolevels') < 0 || &g:undolevels < 0
        throw 'undo disabled'
    endif
    let l:first = len(l:lines)
    for [l:i, l:change] in items(a:file.changes)
        if l:change.enabled
            let l:lines[l:i] = l:change.text
            let l:first = min([l:first, str2nr(l:i) + 1])
        endif
    endfor
    if !getbufvar(l:b, '&endofline') && !empty(a:file.raw[-1])
        call setbufvar(l:b, 'preserve_missing_eol', 1)
    endif
    call setbufvar(l:b, '&buflisted', 1)
    " One call creates one undo block per file. No :write or :substitute.
    if setbufline(l:b, 1, l:lines)
        throw 'buffer update failed'
    endif
    return {'buf': l:b, 'key': a:file.key, 'line': l:first}
endfunction

function! s:ApplyChanges() abort
    if !b:plan.ready
        echom 'Review interrupted. Close and preview again.'
        return
    endif
    let l:plan = b:plan
    let l:selected = filter(copy(l:plan.files), 'v:val.selected')
    if empty(l:selected)
        echom 'Select at least one file'
        return
    endif
    try
        let l:confirmation = s:ReplacementInput(l:plan.summary . '. Type APPLY for buffer edits only: ', '')
    catch /^Replacement cancelled$\|^Vim:Interrupt$/
        close
        return
    endtry
    if l:confirmation !=# 'APPLY'
        echom 'No changes applied'
        return
    endif
    let l:report = map(copy(l:plan.skips), '"Skipped: " . v:val')
    let l:changed = 0
    let l:stopped = 0
    let l:completed = 0
    let b:changed_targets = {}
    for l:file in l:selected
        if l:stopped
            call add(l:report, 'Not attempted: ' . l:file.path)
            continue
        endif
        try
            let b:changed_targets[len(l:report) + 5] = s:ApplyFile(l:file)
            let l:completed += 1
            let l:changed += l:file.selected
            call add(l:report, printf('Changed: %s (%d)', l:file.path, l:file.selected))
        catch /^Vim:Interrupt$/
            let l:stopped = 1
            call add(l:report, 'Interrupted, inspect: ' . l:file.path)
        catch
            call add(l:report, 'Skipped: ' . l:file.path . ' — ' . v:exception)
        endtry
    endfor
    unlet b:plan b:owners b:headers
    for l:key in ['<Space>x', '<Space>c', '<Space>', 'a', 'n', 'A', 'x', 'c', '[f', ']f']
        execute 'nunmap <buffer> ' . l:key
    endfor
    nnoremap <silent> <buffer> <CR> :call <SID>ReviewChangedBuffer()<CR>
    setlocal modifiable
    silent %delete _
    call setline(1, [printf('%d replacement%s in buffers. No files written.', l:changed, l:changed == 1 ? '' : 's'),
                \ printf('%d of %d selected files completed%s', l:completed, len(l:selected), l:stopped ? ' (interrupted)' : ''),
                \ 'Enter review changed buffer   u undo there   q close report', ''] + l:report)
    setlocal nomodifiable nomodified
    normal! gg
endfunction

" Limit the missing-final-newline exception to a normal buffer write.
function! s:PrepareReplacementWrite() abort
    if get(b:, 'preserve_missing_eol', 0) && !&l:endofline && &l:fixendofline && &l:modified
        let b:restore_fixeol = 1
        setlocal nofixendofline
    endif
endfunction

function! s:FinishReplacementWrite() abort
    if get(b:, 'restore_fixeol', 0)
        setlocal fixendofline
        unlet b:restore_fixeol
    endif
endfunction

augroup CorporateSafeReplacementWrite
    autocmd!
    autocmd BufWritePre * call s:PrepareReplacementWrite()
    autocmd BufWritePost,BufLeave,CursorMoved,InsertEnter * if exists('b:restore_fixeol') | call s:FinishReplacementWrite() | endif
    autocmd BufReadPost * unlet! b:preserve_missing_eol
augroup END

function! s:CancelReplacement() abort
    let s:replace_cancelled = 1
    return "\<C-U>\<CR>"
endfunction

function! s:ReplacementInput(prompt, default) abort
    let l:old = maparg('<Esc>', 'c', 0, 1)
    if get(l:old, 'buffer', 0) && !exists('*mapset')
        throw 'Replacement cancelled'
    endif
    let s:replace_cancelled = 0
    try
        cnoremap <nowait> <buffer> <expr> <Esc> <SID>CancelReplacement()
        let l:answer = input(a:prompt, a:default)
    finally
        cunmap <buffer> <Esc>
        if get(l:old, 'buffer', 0)
            call mapset('c', 0, l:old)
        endif
    endtry
    if s:replace_cancelled
        throw 'Replacement cancelled'
    endif
    return l:answer
endfunction

function! s:PromptReplace(word) abort
    try
        let l:text = a:word ? s:CursorWord() : s:ReplacementInput('Find exact text: ', '')
        if empty(l:text)
            return
        endif
        let l:replacement = s:ReplacementInput('Replace with (Enter empty deletes, Esc cancels): ', '')
        let l:glob = s:ReplacementInput('Project files: ', g:corporate_safe_search_glob)
        call s:ReplacePlan(l:text, l:replacement, l:glob, a:word)
    catch /^Replacement cancelled$\|^Vim:Interrupt$/
        echom 'Replacement cancelled'
    endtry
endfunction

command! CorporateSafeReplace call <SID>PromptReplace(0)
command! CorporateSafeReplaceWord call <SID>PromptReplace(1)
