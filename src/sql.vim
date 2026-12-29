" Static, bounded SQL references. No SQL client, connection or query execution.
function! s:SqlMask(line, state) abort
    let l:out = ''
    let l:pos = 0
    while l:pos < strlen(a:line)
        let l:rest = strpart(a:line, l:pos)
        if a:state.block
            let l:end = stridx(l:rest, '*/')
            if l:end < 0
                break
            endif
            let l:size = l:end + 2
            let a:state.block = 0
        elseif a:state.quote
            let l:end = stridx(l:rest, "'")
            if l:end < 0
                break
            endif
            let l:size = l:end + 1
            let a:state.quote = 0
        else
            let l:next = match(l:rest, "--\\|/\\*\\|'")
            if l:next < 0
                return l:out . l:rest
            endif
            let l:out .= strpart(l:rest, 0, l:next)
            let l:pos += l:next
            let l:token = strpart(l:rest, l:next, 2)
            if l:token ==# '--'
                break
            endif
            let a:state.block = l:token ==# '/*'
            let a:state.quote = !a:state.block
            let l:size = a:state.block ? 2 : 1
        endif
        let l:out .= repeat(' ', l:size)
        let l:pos += l:size
    endwhile
    return l:out
endfunction

let s:sql_op = '\c\<\%(create\s\+\%(or\s\+replace\s\+\)\=\%(table\|view\|procedure\|function\|trigger\)\%(\s\+if\s\+not\s\+exists\)\=\|alter\s\+table\|drop\s\+table\%(\s\+if\s\+exists\)\=\|delete\s\+from\|insert\s\+into\|merge\s\+into\|truncate\s\+table\|update\|from\|join\|call\|exec\%[ute]\)\>'
let s:sql_part = '\%(\[[^]]\+\]\|"[^"]\+"\|\x60[^\x60]\+\x60\|[[:alpha:]_#][[:alnum:]_$#]*\)'
let s:sql_name = '^\s\+\zs' . s:sql_part . '\%(\.' . s:sql_part . '\)*'

function! s:SqlReferences(filter) abort
    let l:index = s:SymbolIndex(0)
    let l:rows = []
    let l:counts = {'define': 0, 'read': 0, 'write': 0, 'call': 0}
    let l:limit = max([1, get(g:, 'corporate_safe_symbol_limit', 5000)])
    let l:partial = l:index.limited
    for l:file in l:index.files
        if l:file !~? '\.sql$'
            continue
        endif
        let l:state = {'quote': 0, 'block': 0}
        let l:lnum = 0
        for l:line in s:AnalysisLines(l:file)
            let l:lnum += 1
            if strlen(l:line) > 4096
                let l:partial = 1
                continue
            endif
            let l:sql = s:SqlMask(l:line, l:state)
            let l:pos = 0
            while l:pos < strlen(l:sql)
                let [l:op, l:start, l:end] = matchstrpos(l:sql, s:sql_op, l:pos)
                if l:start < 0
                    break
                endif
                let l:pos = l:end
                let [l:name, l:col, l:stop] = matchstrpos(strpart(l:sql, l:end), s:sql_name)
                if empty(l:name)
                    continue
                endif
                let l:pos += l:stop
                let l:plain = substitute(l:name, '[]["\x60]', '', 'g')
                if !empty(a:filter) && tolower(a:filter) !=# tolower(l:plain)
                            \ && tolower(a:filter) !=# tolower(matchstr(l:plain, '[^.]*$'))
                    continue
                endif
                let l:kind = l:op =~? '^create' ? 'define' : l:op =~? '^\%(from\|join\)' ? 'read'
                            \ : l:op =~? '^\%(call\|exec\)' ? 'call' : 'write'
                let l:counts[l:kind] += 1
                let l:row = s:SourceRow(l:file, l:line, l:lnum, l:name, l:kind)
                let l:row.col = l:end + l:col + 1
                let l:row.label = printf('[%s] %s  %s  %s:%d', l:kind, l:name, toupper(l:op), fnamemodify(l:file, ':.'), l:lnum)
                call add(l:rows, l:row)
                if len(l:rows) >= l:limit
                    let l:partial = 1
                    break
                endif
            endwhile
            if len(l:rows) >= l:limit | break | endif
        endfor
        if len(l:rows) >= l:limit | break | endif
    endfor
    let l:title = printf('SQL%s  Definitions %d  Reads %d  Writes %d  Calls %d', l:partial ? ' [partial]' : '',
                \ l:counts.define, l:counts.read, l:counts.write, l:counts.call)
    call s:ProjectList(l:title, l:rows)
endfunction

command! -nargs=? CorporateSafeSQL call <SID>SqlReferences(<q-args>)
command! CorporateSafeSQLHere call <SID>SqlReferences(<SID>CursorWord())
