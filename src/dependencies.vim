" No import is evaluated. Only paths already in the local index can resolve.
function! s:ImportName(text, ext) abort
    if a:ext ==# 'py'
        return matchstr(a:text, '^\s*\%(from\|import\)\s\+\zs[[:alnum:]_.]\+')
    elseif a:ext =~# '^[jt]sx\?$'
        return matchstr(a:text, '\%(\<from\s*\|\<import\s*\|\<require\s*(\s*\)[''"]\zs[^''"]\+')
    elseif a:ext ==# 'php'
        return matchstr(a:text, '^\s*\%(use\|include_once\|require_once\|include\|require\)\s*[( ]*[''"]\=\zs[[:alnum:]_./\\-]\+')
    elseif a:ext ==# 'java'
        return matchstr(a:text, '^\s*import\s\+\zs[[:alnum:]_.]\+')
    elseif a:ext ==# 'sql'
        return matchstr(a:text, '\c\<\%(from\|join\|update\|into\)\s\+\zs[[:alnum:]_.]\+')
    endif
    return ''
endfunction

function! s:ModuleMap(index) abort
    let l:map = {}
    for l:file in a:index.files
        let l:base = s:SlashPath(fnamemodify(l:file, ':r'))
        let l:keys = [l:base, fnamemodify(l:base, ':t')]
        if l:base =~# '/\%(index\|__init__\)$'
            call add(l:keys, s:SlashPath(fnamemodify(l:base, ':h')))
        endif
        for l:key in l:keys
            if !has_key(l:map, l:key)
                let l:map[l:key] = []
            endif
            call add(l:map[l:key], l:file)
        endfor
    endfor
    for l:row in a:index.rows
        if l:row.path =~? '\.sql$'
            let l:key = 'sql:' . tolower(l:row.symbol)
            let l:map[l:key] = get(l:map, l:key, []) + [l:row.path]
        endif
    endfor
    return l:map
endfunction

function! s:ResolveModule(map, file, ext, name) abort
    if a:ext ==# 'sql'
        return get(a:map, 'sql:' . tolower(substitute(a:name, '^.*\.', '', '')), [])
    endif
    let l:dir = s:SlashPath(fnamemodify(a:file, ':h'))
    let l:key = substitute(a:name, '\\', '/', 'g')
    if a:ext =~# '^\%(py\|java\)$'
        let l:key = substitute(l:key, '^\.', './', '')
        let l:key = substitute(l:key, '\k\zs\.', '/', 'g')
    else
        let l:key = substitute(l:key, '\.\%(php\|[jt]sx\?\)$', '', '')
    endif
    if l:key =~# '^\.\.\=/'
        return get(a:map, s:SlashPath(simplify(l:dir . '/' . l:key)), [])
    endif
    return get(a:map, s:ProjectRoot() . '/' . l:key, get(a:map, fnamemodify(l:key, ':t'), []))
endfunction

function! s:Dependencies(path) abort
    let l:index = s:SymbolIndex(0)
    let l:map = s:ModuleMap(l:index)
    let l:rows = []
    let l:target = s:NormalizePath(a:path)
    let l:partial = l:index.limited
    for l:file in l:index.files
        let l:ext = tolower(fnamemodify(l:file, ':e'))
        let l:self = s:NormalizePath(l:file) ==# l:target
        let l:n = 0
        for l:text in s:AnalysisLines(l:file)
            let l:n += 1
            if strlen(l:text) > 4096 || s:LegacyIsCommentLine(l:text)
                continue
            endif
            let l:name = s:ImportName(l:text, l:ext)
            if empty(l:name)
                continue
            endif
            let l:paths = s:ResolveModule(l:map, l:file, l:ext, l:name)
            if l:self && len(l:paths) == 1
                call add(l:rows, {'path': l:paths[0], 'label': '[local] ' . l:name . '  ' . fnamemodify(l:paths[0], ':.')})
            elseif l:self
                call add(l:rows, s:SourceRow(l:file, l:text, l:n, l:name, empty(l:paths) ? 'unresolved' : 'ambiguous'))
            elseif len(l:paths) == 1 && s:NormalizePath(l:paths[0]) ==# l:target
                call add(l:rows, s:SourceRow(l:file, l:text, l:n, l:name, 'referenced by'))
            endif
            if len(l:rows) >= get(g:, 'corporate_safe_symbol_limit', 5000)
                let l:partial = 1
                break
            endif
        endfor
        if len(l:rows) >= get(g:, 'corporate_safe_symbol_limit', 5000)
            break
        endif
    endfor
    call s:ProjectList(s:IndexTitle('Dependencies  ' . fnamemodify(a:path, ':t'), {'limited':l:partial}), l:rows)
    if !empty(l:rows)
        call s:RememberInvestigation('dependencies', '', a:path)
    endif
endfunction

command! CorporateSafeDependencies call <SID>Dependencies(expand('%:p'))
