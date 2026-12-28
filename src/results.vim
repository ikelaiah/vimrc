" Queries are kept in memory. Quickfix context belongs to its own list.
let s:search_history = []

function! s:RememberQuery(query) abort
    let l:limit = max([0, get(g:, 'corporate_safe_search_history_limit', 20)])
    call filter(s:search_history, 'v:val !=# a:query')
    call insert(s:search_history, a:query)
    if len(s:search_history) > l:limit
        call remove(s:search_history, l:limit, -1)
    endif
endfunction

function! s:RunQuery(query, edit) abort
    if getcwd() !=# a:query.cwd
        echom 'Return to the original search directory: ' . a:query.cwd
        return
    endif
    let l:text = a:edit ? input('Search (' . a:query.mode . '): ', a:query.text) : a:query.text
    if empty(l:text)
        return
    endif
    let l:glob = a:edit ? input('Files: ', a:query.glob) : a:query.glob
    call s:ProjectGrep(l:text, l:glob, a:query.mode)
endfunction

function! s:SearchHistory(repeat) abort
    if empty(s:search_history)
        echom 'No recent searches'
    elseif a:repeat
        call s:RunQuery(s:search_history[0], 0)
    else
        let l:rows = []
        for l:q in s:search_history
            let l:label = printf('%s  %s  %s  (%d%s)', l:q.mode, l:q.text, l:q.glob, l:q.count, l:q.truncated ? '+' : '')
            call add(l:rows, {'label': l:label, 'query': l:q})
        endfor
        call s:ProjectList('Search history (Enter repeats, e edits)', l:rows)
        nnoremap <silent> <buffer> e :call <SID>OpenProjectRow('edit')<CR>
    endif
endfunction

function! s:Literal(text, exact) abort
    if !empty(a:text)
        let l:glob = input('Files: ', g:corporate_safe_search_glob)
        call s:ProjectGrep(a:text, l:glob, a:exact ? 'exact' : 'literal')
    endif
endfunction

function! s:VisualLiteral() abort
    let l:first = getpos("'<")
    let l:last = getpos("'>")
    if l:first[1] != l:last[1]
        echom 'Select text on one line'
        return
    endif
    let l:line = getline(l:first[1])
    let l:end = l:last[2] - 1
    if &selection !=# 'exclusive'
        let l:end += strlen(matchstr(strpart(l:line, l:end), '^.'))
    endif
    call s:Literal(strpart(l:line, l:first[2] - 1, l:end - l:first[2] + 1),
                \ get(g:, 'corporate_safe_search_case_sensitive', 0))
endfunction

function! s:SearchResults(stats) abort
    let l:list = getqflist({'context': 1, 'items': 1})
    if type(l:list.context) != v:t_dict || !has_key(l:list.context, 'corporate_search')
        echom 'Select a project search in quickfix first'
        return
    endif
    let l:q = l:list.context.corporate_search
    let l:files = {}
    let l:types = {}
    let l:rows = []
    for l:item in l:list.items
        let l:name = bufname(l:item.bufnr)
        if empty(l:name) || !l:item.valid
            continue
        endif
        let l:files[l:name] = get(l:files, l:name, 0) + 1
        if a:stats
            let l:ext = fnamemodify(l:name, ':e')
            let l:ext = empty(l:ext) ? '(no extension)' : '.' . l:ext
            let l:types[l:ext] = get(l:types, l:ext, 0) + 1
        else
            let l:label = printf('%s:%d:%d  %s', l:name, l:item.lnum, l:item.col, l:item.text)
            call add(l:rows, {'label': l:label, 'path': fnamemodify(l:name, ':p'), 'lnum': l:item.lnum,
                        \ 'col': l:item.col, 'source_text': l:item.text, 'width': max([1, get(l:item, 'end_col', 0) - l:item.col])})
        endif
    endfor
    let l:title = printf('%s   %d matches in %d files%s', l:q.text, len(l:list.items), len(l:files),
                \ l:q.truncated ? ' [truncated]' : '')
    if a:stats
        let l:lines = [l:title, '', 'By extension']
        for l:key in sort(keys(l:types))
            call add(l:lines, printf('%6d  %s', l:types[l:key], l:key))
        endfor
        call extend(l:lines, ['', 'Most matches'])
        for l:name in sort(keys(l:files), {a,b -> l:files[b] - l:files[a]})[:9]
            call add(l:lines, printf('%6d  %s', l:files[l:name], l:name))
        endfor
        call s:ShowLegacyScratch('Corporate-Safe-Search-Statistics', l:lines)
    else
        call s:ProjectList(l:title, l:rows)
    endif
endfunction

command! -bang CorporateSafeLiteral call <SID>Literal(input('Literal text: '), <bang>0 || get(g:, 'corporate_safe_search_case_sensitive', 0))
command! CorporateSafeResults call <SID>SearchResults(0)
command! CorporateSafeStatistics call <SID>SearchResults(1)
command! CorporateSafeSearchHistory call <SID>SearchHistory(0)
command! CorporateSafeRepeat call <SID>SearchHistory(1)
command! CorporateSafeClearSearchHistory let s:search_history = []
