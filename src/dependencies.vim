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

" Keep the source statement as the primary location, including unknowns.
function! s:ImportGraph(refresh) abort
    let l:index = s:SymbolIndex(a:refresh)
    let l:map = s:ModuleMap(l:index)
    let l:rows = []
    let l:counts = {'local': 0, 'possible': 0, 'ambiguous': 0, 'unresolved': 0}
    let l:partial = l:index.limited
    let l:limit = max([1, get(g:, 'corporate_safe_symbol_limit', 5000)])
    for l:file in l:index.files
        let l:ext = tolower(fnamemodify(l:file, ':e'))
        let l:n = 0
        for l:line in s:AnalysisLines(l:file)
            let l:n += 1
            if strlen(l:line) > 4096 || s:LegacyIsCommentLine(l:line)
                continue
            endif
            let l:name = s:ImportName(l:line, l:ext)
            if empty(l:name)
                continue
            endif
            if len(l:rows) >= l:limit
                let l:partial = 1
                break
            endif
            let l:paths = s:ResolveModule(l:map, l:file, l:ext, l:name)
            let l:kind = empty(l:paths) ? 'unresolved' : len(l:paths) > 1 ? 'ambiguous' : 'possible'
            let l:destination = l:name
            if len(l:paths) == 1
                let l:destination = fnamemodify(l:paths[0], ':.')
                if l:name =~# '^\.\.\=/' || (l:ext ==# 'py' && l:name !~# '^\.'
                            \ && s:SlashPath(fnamemodify(l:paths[0], ':r')) ==# s:ProjectRoot() . '/' . tr(l:name, '.', '/'))
                    let l:kind = 'local'
                endif
            endif
            let l:counts[l:kind] += 1
            let l:row = s:SourceRow(l:file, l:line, l:n, l:name, l:kind)
            let l:row.target = len(l:paths) == 1 ? l:paths[0] : ''
            let l:row.label = printf('[%s] %s:%d -> %s', l:kind, fnamemodify(l:file, ':.'), l:n, l:destination)
            call add(l:rows, l:row)
        endfor
        if len(l:rows) >= l:limit
            let l:partial = 1
            break
        endif
    endfor
    let l:title = printf('Architecture%s  %d local  %d possible  %d ambiguous  %d unresolved',
                \ l:partial ? ' [partial]' : '', l:counts.local, l:counts.possible, l:counts.ambiguous, l:counts.unresolved)
    return {'rows':l:rows, 'title':l:title, 'counts':l:counts, 'partial':l:partial, 'files':l:index.files}
endfunction

function! s:Architecture() abort
    let l:graph = s:ImportGraph(0)
    call s:ProjectList(l:graph.title, l:graph.rows)
endfunction

function! s:Guide() abort
    let l:steps = [
                \ ['Read documentation and build files', 'CorporateSafeOverview'],
                \ ['Explore the directory layout', 'CorporateSafeProjectTree'],
                \ ['Find possible entry points', 'CorporateSafeEntryPoints'],
                \ ['Browse definitions', 'CorporateSafeSymbols'],
                \ ['Inspect import statements', 'CorporateSafeArchitecture'],
                \ ['Trace calls for the current name', 'CorporateSafeHierarchy'],
                \ ['Locate related tests for this file', 'CorporateSafeTests'],
                \ ['Review TODO and FIXME comments', 'CorporateSafeTodos']]
    let l:rows = []
    for [l:label, l:action] in l:steps
        call add(l:rows, {'label': printf('%d  %s', len(l:rows) + 1, l:label), 'action': l:action})
    endfor
    call s:ProjectList('Explore this repository   Space Pg reopens', l:rows)
endfunction

command! CorporateSafeArchitecture call <SID>Architecture()
command! CorporateSafeGuide call <SID>Guide()
