" Project analysis is demand-driven. Never load a source buffer to index it.
let s:index = {}
let s:languages = ['py','js','jsx','ts','tsx','php','java','sql','sh','bash','zsh','md','markdown','yml','yaml']
augroup CorporateSafeIndex
    autocmd!
    autocmd BufWritePost * let s:index = {}
augroup END

function! s:Declaration(line, ext) abort
    " Python dominates many mixed indexes. Avoid the generic modifier
    " expressions for ordinary statements, comments and imports.
    if a:ext ==# 'py'
        if stridx(a:line, 'def') < 0 && stridx(a:line, 'class') < 0
            return []
        endif
        let l:match = matchlist(a:line, '^\s*\%(async\s\+\)\=\(def\|class\)\s\+\([[:alnum:]_$]\+\)')
        return empty(l:match) ? [] : l:match[1:2]
    endif
    let l:t = a:line
    let l:kind = ''
    let l:name = ''
    if a:ext =~# '^m\%(d\|arkdown\)$'
        let l:kind = 'heading'
        let l:name = matchstr(l:t, '^\s*#\{1,6}\s\+\zs.\+')
    elseif a:ext =~# '^ya\?ml$'
        let l:kind = 'key'
        let l:name = matchstr(l:t, '^[[:alnum:]_.-]\+\ze:\%(\s\|$\)')
    elseif a:ext ==# 'sql'
        let l:m = matchlist(l:t, '\c^\s*\%(create\|alter\)\s\+\%(or\s\+replace\s\+\)\=\(procedure\|proc\|function\|view\|trigger\)\s\+\%(\[\=\k\+\]\=\.\)\=\[\=\(\k\+\)')
        if !empty(l:m)
            let [l:kind, l:name] = [tolower(l:m[1]), l:m[2]]
        endif
    elseif a:ext =~# '^\%(sh\|bash\|zsh\)$'
        let l:kind = 'function'
        let l:name = matchstr(l:t, '^\s*\%(function\s\+\)\=\zs[[:alnum:]_-]\+\ze\s*()\s*')
        if empty(l:name)
            let l:name = matchstr(l:t, '^\s*function\s\+\zs[[:alnum:]_-]\+')
        endif
    elseif l:t =~# '^\s*\%(\k\+\s\+\)*\%(class\|interface\|trait\|type\|def\|function\)\s'
        let l:m = matchlist(l:t, '^\s*\%(\%(async\|export\|default\|public\|protected\|abstract\|static\|final\|private\|declare\)\s\+\)*\(class\|interface\|trait\|type\|def\|function\)\s\+&\=\([[:alnum:]_$]\+\)')
        if !empty(l:m)
            let [l:kind, l:name] = [l:m[1], l:m[2]]
        endif
    elseif a:ext =~# '^[jt]sx\?$' && l:t =~# '=>'
        let l:kind = 'arrow'
        let l:name = matchstr(l:t, '^\s*\%(export\s\+\)\=\%(const\|let\|var\)\s\+\zs[[:alnum:]_$]\+\ze\%(:[^=]*\)\=\s*=')
    elseif a:ext ==# 'java' && l:t =~# '^\s*\%([[:alnum:]_<>.,?\[\]]\+\s\+\)\+\k\+\s*('
                \ && l:t !~# '^\s*\%(return\|new\|throw\)\>'
        let l:kind = 'method'
        let l:name = s:LegacySymbolFromDefinitionLine(l:t)
    endif
    return empty(l:name) ? [] : [l:kind, l:name]
endfunction

function! s:AnalysisLines(path) abort
    if exists('s:scan_lines') && has_key(s:scan_lines, a:path)
        return s:scan_lines[a:path]
    endif
    let l:size = getfsize(a:path)
    if l:size < 0 || l:size > get(g:, 'corporate_safe_analysis_max_bytes', 1048576)
                \ || getftype(a:path) !=# 'file' || !s:InsideProject(a:path)
        return []
    endif
    try
        let l:lines = readfile(a:path)
        if exists('s:scan_lines') && l:size <= s:scan_budget && match(l:lines, "\n") < 0
            let s:scan_lines[a:path] = l:lines
            let s:scan_budget -= l:size
        endif
        return match(l:lines, "\n") >= 0 ? [] : l:lines
    catch /^Vim\%((\a\+)\)\=:E/
        return []
    endtry
endfunction

function! s:SourceRow(path, line, number, name, kind) abort
    " A short name like f must not select the f in def or function.
    let l:start = a:name =~# '^\k\+$' ? match(a:line, '\C\V\<' . escape(a:name, '\') . '\>') : -1
    let l:col = max([0, l:start < 0 ? stridx(a:line, a:name) : l:start]) + 1
    return {'path': a:path, 'lnum': a:number, 'col': l:col, 'source_text': a:line,
                \ 'width': max([1, strlen(a:name)]), 'symbol': a:name, 'kind': a:kind,
                \ 'label': printf('[%s] %s  %s:%d', a:kind, a:name, fnamemodify(a:path, ':.'), a:number)}
endfunction

function! s:ExtractSymbols(path, lines, rows, limit) abort
    let l:ext = tolower(fnamemodify(a:path, ':e'))
    let l:n = 0
    for l:line in a:lines
        let l:n += 1
        if strlen(l:line) > 4096 || empty(l:line)
            continue
        endif
        let l:decl = s:Declaration(l:line, l:ext)
        if !empty(l:decl)
            if len(a:rows) >= a:limit
                return 0
            endif
            call add(a:rows, s:SourceRow(a:path, l:line, l:n, l:decl[1], l:decl[0]))
        endif
    endfor
    return 1
endfunction

function! s:SymbolIndex(refresh) abort
    let l:root = s:ProjectRoot()
    let l:glob = get(g:, 'corporate_safe_analysis_glob', '**/*')
    let l:max = max([1, get(g:, 'corporate_safe_symbol_file_limit', 2000)])
    let l:limit = max([1, get(g:, 'corporate_safe_symbol_limit', 5000)])
    let l:ttl = get(g:, 'corporate_safe_symbol_cache_seconds', 60)
    let l:key = string([l:root, l:glob, l:max, l:limit, &wildignore, get(g:, 'corporate_safe_analysis_max_bytes', 1048576)])
    if !a:refresh && l:ttl > 0 && get(s:index, 'key', '') ==# l:key && localtime() - s:index.time < l:ttl
        return s:index
    endif
    let l:next = {'key': l:key, 'files': [], 'rows': [], 'limited': 0}
    if empty(l:glob) || !s:SearchGlobSafe(l:glob) || l:glob =~# '^\%([~/\\$]\|\a:\)' || index(split(l:glob, '[/\\]'), '..') >= 0
        echom 'Use a relative analysis glob'
        return l:next
    endif
    echo 'Indexing project. Ctrl-C cancels.'
    let l:seen = {}
    let l:scanned = 0
    for l:path in globpath(escape(l:root, ','), l:glob, 0, 1)
        if index(s:languages, tolower(fnamemodify(l:path, ':e'))) < 0
            continue
        endif
        if l:scanned >= l:max
            let l:next.limited = 1
            break
        endif
        let l:scanned += 1
        let l:lines = s:AnalysisLines(l:path)
        if empty(l:lines) || has_key(l:seen, l:path)
            continue
        endif
        let l:seen[l:path] = 1
        call add(l:next.files, l:path)
        if !s:ExtractSymbols(l:path, l:lines, l:next.rows, l:limit)
            let l:next.limited = 1
            break
        endif
    endfor
    let l:next.time = localtime()
    let s:index = l:ttl > 0 ? l:next : {}
    return l:next
endfunction

function! s:IndexTitle(title, index) abort
    return a:title . (a:index.limited ? ' [partial: limit reached]' : '')
endfunction

function! s:Symbols(refresh) abort
    let l:data = s:SymbolIndex(a:refresh)
    call s:ProjectList(s:IndexTitle('Project symbols', l:data), l:data.rows)
endfunction

function! s:OutlinePicker() abort
    let l:path = expand('%:p')
    if empty(l:path) || &buftype !=# '' || line2byte(line('$') + 1) > get(g:, 'corporate_safe_analysis_max_bytes', 1048576)
        echom 'Choose a named source file within the analysis size limit'
        return
    endif
    let l:rows = []
    let l:full = s:ExtractSymbols(l:path, getline(1,'$'), l:rows, max([1, get(g:, 'corporate_safe_symbol_limit', 5000)]))
    call s:ProjectList('Outline' . (l:full ? '' : ' [partial]'), l:rows)
endfunction

command! CorporateSafeSymbols call <SID>Symbols(0)
command! CorporateSafeRefreshSymbols call <SID>Symbols(1)
command! CorporateSafeOutlinePicker call <SID>OutlinePicker()
