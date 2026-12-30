" One hop per keypress. Never recursively expand a cycle.
function! s:MapRows(graph, trail) abort
    let l:rows = []
    let l:focus = get(a:trail, -1, '')
    for l:edge in a:graph.rows
        let l:out = empty(l:focus) || l:edge.path ==# l:focus
        if !l:out && l:edge.target !=# l:focus
            continue
        endif
        let l:row = copy(l:edge)
        let l:row.next = l:out ? l:edge.target : l:edge.path
        if !empty(l:focus)
            let l:dest = empty(l:row.next) ? l:edge.symbol : fnamemodify(l:row.next, ':.')
            let l:row.label = printf('  %s %s  [%s]  %s:%d', l:out ? '->' : '<-', l:dest,
                        \ l:edge.kind, fnamemodify(l:edge.path, ':t'), l:edge.lnum)
            if index(a:trail, l:row.next) >= 0
                let l:row.label .= '  [visited]'
            endif
        endif
        call add(l:rows, l:row)
    endfor
    return l:rows
endfunction

function! s:MapMove(action) abort
    if a:action ==# 'refresh'
        let b:graph = s:ImportGraph(1)
        let b:route = []
    elseif a:action ==# 'back'
        if !empty(b:route)
            call remove(b:route, -1)
        endif
    elseif a:action ==# 'all'
        let b:route = []
    elseif a:action ==# 'enter'
        let l:row = line('.') < 3 ? {} : get(b:project_rows, line('.')-3, {})
        if empty(l:row) || empty(l:row.next)
            echo 'No unique destination. Use p to inspect the import.'
            return
        endif
        if empty(b:route)
            call add(b:route, l:row.path)
        endif
        let l:seen = index(b:route, l:row.next)
        if l:seen >= 0
            let b:route = b:route[:l:seen]
        else
            call add(b:route, l:row.next)
        endif
    endif
    let b:all_rows = s:MapRows(b:graph, b:route)
    let b:list_title = empty(b:route) ? b:graph.title :
                \ 'Map' . (b:graph.partial ? ' [partial]' : '') . '  ' .
                \ join(map(copy(b:route[max([0,len(b:route)-3]):]), 'fnamemodify(v:val, ":t")'), ' / ')
    call s:FilterRows('')
endfunction

function! s:DependencyMap() abort
    let l:origin = s:NormalizePath(expand('%:p'))
    let l:graph = s:ImportGraph(0)
    if empty(l:graph.rows)
        echo 'No imports in the current analysis scope'
        return
    endif
    call s:ProjectList(l:graph.title, l:graph.rows)
    let b:graph = l:graph
    let b:route = []
    let b:analysis_hint = 'Enter follow  b back  a all  p preview  o source  f filter  r refresh  q close'
    setlocal wrap nolist
    nnoremap <silent> <buffer> <CR> :call <SID>MapMove('enter')<CR>
    nnoremap <silent> <buffer> b :call <SID>MapMove('back')<CR>
    nnoremap <silent> <buffer> a :call <SID>MapMove('all')<CR>
    nnoremap <silent> <buffer> r :call <SID>MapMove('refresh')<CR>
    nnoremap <silent> <buffer> o :call <SID>OpenProjectRow()<CR>
    for l:edge in l:graph.rows
        if s:NormalizePath(l:edge.path) ==# l:origin || (!empty(l:edge.target) && s:NormalizePath(l:edge.target) ==# l:origin)
            let b:route = [empty(l:edge.target) || s:NormalizePath(l:edge.path) ==# l:origin ? l:edge.path : l:edge.target]
            break
        endif
    endfor
    call s:MapMove('draw')
endfunction

command! CorporateSafeMap call <SID>DependencyMap()
