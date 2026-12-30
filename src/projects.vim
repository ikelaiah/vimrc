" Project lists keep paths separate from their displayed labels. No quickfix changes.
function! s:OpenProjectRow(...) abort
    let l:row = get(b:project_rows, line('.') - 3, {})
    if line('.') < 3 || empty(l:row)
        echo 'Select a result and press Enter'
        return
    endif
    if !has_key(l:row, 'path') && !has_key(l:row, 'root')
        let l:origin = b:picker_origin
        close
        if !win_gotoid(l:origin)
            echom 'Original window closed'
            return
        endif
        if has_key(l:row, 'profile')
            call s:ProfileDetail(l:row.profile)
        elseif has_key(l:row, 'investigation')
            call s:Revisit(l:row.investigation)
        elseif has_key(l:row, 'query')
            call s:RunQuery(l:row.query, a:0 && a:1 ==# 'edit')
        elseif has_key(l:row, 'buffer')
            if buflisted(l:row.buffer)
                execute 'buffer ' . l:row.buffer
            else
                echom 'Buffer no longer available'
            endif
        elseif has_key(l:row, 'history')
            " No trailing Enter. Review the command before running it.
            call feedkeys(':' . l:row.history, 'int')
        elseif has_key(l:row, 'topic')
            call s:ShowHelp(l:row.topic)
            call cursor(index(s:help_pages[l:row.topic], l:row.label) + 4, 1)
        else
            " Only fixed command names from s:Palette reach this branch.
            execute l:row.action
        endif
        return
    endif
    if has_key(l:row, 'root')
        close
        call s:ProjectFiles(l:row.root, 0)
        return
    endif
    if has_key(l:row, 'note') && !s:NoteReady(l:row.note)
        return
    endif
    if !filereadable(l:row.path) && !bufloaded(l:row.path)
        echom 'File no longer available: ' . l:row.path
        return
    endif
    call s:HidePreview()
    if a:0
        let l:origin = b:picker_origin
        close
        if !win_gotoid(l:origin)
            return
        endif
    endif
    execute (a:0 ? a:1 : 'edit') . ' ' . fnameescape(l:row.path)
    call cursor(get(l:row, 'lnum', 1), get(l:row, 'col', 1))
    normal! zv
endfunction

function! s:ProjectList(title, rows, ...) abort
    if empty(a:rows) && !a:0
        echom a:title . ': no entries'
        return
    endif
    let l:origin = win_getid()
    botright new
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted nowrap undolevels=-1
    if winwidth(0) < 80
        setlocal nonumber norelativenumber
    endif
    let b:picker_origin = l:origin
    let b:list_title = a:title
    let b:all_rows = a:rows
    if a:0
        let b:scan = a:1
        let b:discovery_list = 1
        nnoremap <silent> <buffer> m :call <SID>MoreFiles()<CR>
    endif
    let b:file_list = a:0 || has_key(a:rows[0], 'path')
    call s:FilterRows('')
    nnoremap <silent> <buffer> f :call <SID>PromptFilter()<CR>
    nnoremap <silent> <buffer> <Esc> :close<CR>
    nnoremap <silent> <buffer> r :call <SID>FilterRows('')<CR>
    nnoremap <silent> <buffer> q :close<CR>
    nnoremap <silent> <buffer> <CR> :call <SID>OpenProjectRow()<CR>
    if b:file_list
        call s:FileKeys()
    endif
    call cursor(3, 1)
endfunction

let s:picker_cache = {}
let s:picker_generation = 0
function! s:InvalidatePicker() abort
    let s:picker_cache = {}
    let s:picker_generation += 1
endfunction
augroup CorporateSafePicker
    autocmd!
    autocmd BufWritePost * call s:InvalidatePicker()
augroup END

function! s:RefreshFiles() abort
    call s:InvalidatePicker()
    if get(b:, 'discovery_list', 0)
        call s:HidePreview()
        close
    endif
    call s:ProjectFiles(s:ProjectRoot(), 0)
endfunction

function! s:FileResults(title, rows) abort
    call s:ProjectList(a:title, a:rows)
    if !empty(a:rows)
        let b:discovery_list = 1
    endif
endfunction

function! s:ProjectFiles(root, summary) abort
    let l:rows = []
    let l:count = 0
    let l:types = {}
    let l:glob = get(g:, 'corporate_safe_picker_glob', '**/*')
    if empty(l:glob) || l:glob =~# '[`|[:cntrl:]]'
                \ || l:glob =~# '^\%([~/\\]\|\a:\)' || l:glob =~# '\%(^\|[/\\]\)\.\.\%($\|[/\\]\)'
        echom 'Choose a relative file glob such as src/**/*.py'
        return
    endif
    let l:skip = get(g:, 'corporate_safe_picker_exclude', [])
    let l:max = get(g:, 'corporate_safe_picker_limit', 0)
    let l:ttl = get(g:, 'corporate_safe_picker_cache_seconds', 30)
    let l:batch = a:summary ? 0 : get(g:, 'corporate_safe_picker_batch_size', 0)
    if type(l:batch) != v:t_number || l:batch < 0 || l:batch > 100000
        echom 'Picker batch size must be an integer from 0 to 100000'
        return
    endif
    let l:key = string([a:root, l:glob, l:batch, l:skip, l:max, &wildignore, &wildignorecase, &suffixes])
    if !a:summary && l:ttl > 0 && get(s:picker_cache, 'key', '') ==# l:key
                \ && localtime() - s:picker_cache.time < l:ttl
        call s:FileResults(s:picker_cache.title . ' [cached]', s:picker_cache.rows)
        return
    endif
    if !a:summary && l:batch && l:glob ==# '**/*' && exists('*readdir') && exists('*glob2regpat')
        let l:scan = s:NewScan(a:root, l:batch, l:max, l:skip, l:key, l:ttl)
        call s:ScanBatch(l:scan)
        call s:ProjectList(l:scan.title, l:scan.rows, l:scan)
        return
    endif
    let l:limited = 0
    echo 'Scanning ' . a:root . ' ... Ctrl-C interrupts'
    redraw
    let l:prefix = substitute(a:root, '/$', '', '') . '/'
    for l:path in globpath(escape(a:root, ','), l:glob, 0, 1)
        if !filereadable(l:path)
            continue
        endif
        let l:name = strpart(l:path, strlen(l:prefix))
        if !a:summary
            if !empty(l:skip) && !empty(filter(split(l:name, '[/\\]')[:-2], 'index(l:skip, v:val) >= 0'))
                continue
            endif
            if l:max > 0 && l:count >= l:max
                let l:limited = 1
                break
            endif
        endif
        let l:count += 1
        if a:summary
            let l:ext = tolower(fnamemodify(l:name, ':e'))
            let l:ext = empty(l:ext) ? '(no extension)' : '.' . l:ext
            let l:types[l:ext] = get(l:types, l:ext, 0) + 1
        else
            call add(l:rows, {'label': l:name, 'path': l:path})
        endif
    endfor
    if !a:summary
        let l:title = 'Files in ' . a:root . (l:limited ? ' [limit reached]' : '')
        if l:ttl > 0
            let s:picker_cache = {'key': l:key, 'time': localtime(), 'title': l:title, 'rows': l:rows}
        endif
        call s:FileResults(l:title, l:rows)
        return
    endif
    let l:lines = ['Project: ' . a:root, 'File glob: ' . l:glob,
                \ 'Readable files: ' . l:count, '', 'Files by extension']
    for l:key in sort(keys(l:types))
        call add(l:lines, printf('  %-20s %d', l:key, l:types[l:key]))
    endfor
    call s:ShowLegacyScratch('Corporate-Safe-Project-Summary', l:lines + ['', 'q closes this report'])
endfunction

function! s:RecentProjects() abort
    if empty(s:session_dir) || !exists('*json_decode')
        echom 'Recent projects require session storage and Vim JSON support.'
        return
    endif
    let l:rows = []
    for l:file in globpath(escape(s:session_dir, ','), '*.vim', 0, 1)
        " Read only the metadata comment, never execute sessions to build the list.
        try
            let l:tail = get(readfile(l:file, '', -1), 0, '')
            if l:tail !~# '^" CorporateSafeRoot '
                continue
            endif
            let l:root = json_decode(strpart(l:tail, strlen('" CorporateSafeRoot ')))
            if type(l:root) == v:t_string && isdirectory(l:root)
                call add(l:rows, {'root': l:root, 'label': l:root, 'time': getftime(l:file)})
            endif
        catch
            continue
        endtry
    endfor
    call sort(l:rows, {a,b -> b.time - a.time})
    call s:ProjectList('Recent projects', l:rows)
endfunction

function! s:ProjectLocations(bookmarks) abort
    let l:rows = []
    let l:root = substitute(s:ProjectRoot(), '/$', '', '') . '/'
    if a:bookmarks
        let l:locations = []
        for l:mark in split('ABCDEFGHIJKLMNOPQRSTUVWXYZ', '\zs')
            let [l:buf, l:line, l:col, l:offset] = getpos("'" . l:mark)
            if l:line > 0
                call add(l:locations, {'bufnr': l:buf, 'lnum': l:line, 'col': l:col, 'mark': l:mark})
            endif
        endfor
    else
        let l:locations = reverse(getjumplist()[0])
    endif
    for l:item in l:locations
        let l:name = bufname(l:item.bufnr)
        if empty(l:name) || !empty(getbufvar(l:item.bufnr, '&buftype'))
            continue
        endif
        let l:path = s:NormalizePath(l:name)
        if stridx(l:path, l:root) != 0
            continue
        endif
        let l:label = (a:bookmarks ? l:item.mark . '  ' : '') . strpart(l:path, strlen(l:root)) . ':' . l:item.lnum
        call add(l:rows, {'path': l:path, 'lnum': l:item.lnum, 'label': l:label,
                    \ 'col': l:item.col + (a:bookmarks ? 0 : 1)})
    endfor
    call s:ProjectList(a:bookmarks ? 'Project bookmarks (set with mA to mZ)' : 'Recent project jumps', l:rows)
endfunction

command! CorporateSafeFiles call <SID>ProjectFiles(<SID>ProjectRoot(), 0)
command! CorporateSafeProjectSummary call <SID>ProjectFiles(<SID>ProjectRoot(), 1)
command! CorporateSafeRecentProjects call <SID>RecentProjects()
command! CorporateSafeBookmarks call <SID>ProjectLocations(1)
command! CorporateSafeLocations call <SID>ProjectLocations(0)
command! CorporateSafeRefresh call <SID>RefreshFiles()
