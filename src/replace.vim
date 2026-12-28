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
    if match(l:raw, "\r$") >= 0 && match(l:raw, '[^\r]$') >= 0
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
        let l:changes[l:i] = join(l:pieces, a:replacement)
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
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted nomodeline undolevels=-1
    let b:plan = {'files': l:files, 'skips': l:skips, 'find': a:text, 'replacement': a:replacement}
    nnoremap <silent> <nowait> <buffer> <Space> :call <SID>SelectChanges(-1)<CR>
    nnoremap <silent> <buffer> a :call <SID>SelectChanges(1)<CR>
    nnoremap <silent> <buffer> n :call <SID>SelectChanges(0)<CR>
    nnoremap <silent> <buffer> A :call <SID>ApplyChanges()<CR>
    nnoremap <silent> <buffer> q :close<CR>
    nnoremap <silent> <buffer> <Esc> :close<CR>
    call s:RenderChanges()
    call cursor(5, 1)
endfunction

function! s:RenderChanges() abort
    let l:line = line('.')
    let l:lines = ['Replace ' . string(b:plan.find) . ' with ' . string(b:plan.replacement),
                \ 'Space toggle file   a all   n none   A review and apply   q cancel', '', '']
    let l:count = 0
    let l:files = 0
    let b:owners = {}
    for l:file in b:plan.files
        let l:first = len(l:lines) + 1
        call add(l:lines, printf('[%s] %s   %d matches', l:file.selected ? 'x' : ' ', l:file.path, l:file.count))
        for l:key in sort(keys(l:file.changes), 'n')
            let l:i = str2nr(l:key)
            call add(l:lines, printf('%6d - %s', l:i + 1, substitute(l:file.raw[l:i], "\r$", '', '')))
            call add(l:lines, printf('%6d + %s', l:i + 1, l:file.changes[l:key]))
        endfor
        for l:n in range(l:first, len(l:lines))
            let b:owners[l:n] = l:file
        endfor
        if l:file.selected
            let l:count += l:file.count
            let l:files += 1
        endif
    endfor
    let b:plan.summary = printf('%d replacements in %d files', l:count, l:files)
    let l:lines[2] = b:plan.summary . ' selected'
    call extend(l:lines, map(copy(b:plan.skips), '"Skipped: " . v:val'))
    setlocal modifiable
    call setline(1, l:lines)
    setlocal nomodifiable nomodified
    call cursor(l:line, 1)
endfunction

function! s:SelectChanges(value) abort
    if a:value == -1
        let l:file = get(b:owners, line('.'), {})
        if empty(l:file)
            return
        endif
        let l:file.selected = !l:file.selected
    else
        for l:file in b:plan.files
            let l:file.selected = a:value
        endfor
    endif
    call s:RenderChanges()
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
    for [l:i, l:text] in items(a:file.changes)
        let l:lines[l:i] = l:text
    endfor
    if !getbufvar(l:b, '&endofline') && !empty(a:file.raw[-1])
        call setbufvar(l:b, '&fixendofline', 0)
    endif
    call setbufvar(l:b, '&buflisted', 1)
    " One call creates one undo block per file. No :write or :substitute.
    if setbufline(l:b, 1, l:lines)
        throw 'buffer update failed'
    endif
endfunction

function! s:ApplyChanges() abort
    let l:plan = b:plan
    let l:selected = filter(copy(l:plan.files), 'v:val.selected')
    if empty(l:selected)
        echom 'Select at least one file'
        return
    endif
    if input(l:plan.summary . '. Type APPLY for buffer edits only: ') !=# 'APPLY'
        echom 'No changes applied'
        return
    endif
    let l:report = map(copy(l:plan.skips), '"Skipped: " . v:val')
    let l:changed = 0
    let l:stopped = 0
    let l:completed = 0
    for l:file in l:selected
        if l:stopped
            call add(l:report, 'Not attempted: ' . l:file.path)
            continue
        endif
        try
            call s:ApplyFile(l:file)
            let l:completed += 1
            let l:changed += l:file.count
            call add(l:report, printf('Changed: %s (%d)', l:file.path, l:file.count))
        catch /^Vim:Interrupt$/
            let l:stopped = 1
            call add(l:report, 'Interrupted, inspect: ' . l:file.path)
        catch
            call add(l:report, 'Skipped: ' . l:file.path . ' — ' . v:exception)
        endtry
    endfor
    unlet b:plan b:owners
    for l:key in ['<Space>', 'a', 'n', 'A']
        execute 'nunmap <buffer> ' . l:key
    endfor
    setlocal modifiable
    silent %delete _
    call setline(1, [printf('%d replacements in buffers. No files written.', l:changed),
                \ printf('%d of %d selected files completed%s', l:completed, len(l:selected), l:stopped ? ' (interrupted)' : ''),
                \ 'q close   Space bb review buffers   u undo in each buffer', ''] + l:report)
    setlocal nomodifiable nomodified
    normal! gg
endfunction

function! s:PromptReplace(word) abort
    let l:text = a:word ? s:CursorWord() : input('Find exact text: ')
    if empty(l:text)
        return
    endif
    let l:replacement = input('Replace with (empty deletes): ')
    let l:glob = input('Project files: ', g:corporate_safe_search_glob)
    call s:ReplacePlan(l:text, l:replacement, l:glob, a:word)
endfunction

command! CorporateSafeReplace call <SID>PromptReplace(0)
command! CorporateSafeReplaceWord call <SID>PromptReplace(1)
