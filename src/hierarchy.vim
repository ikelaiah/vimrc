" A single evidence scan supplies the hierarchy and impact views.
function! s:Evidence(data, symbol) abort
    let l:out = {'definitions': [], 'references': [], 'incoming': [], 'outgoing': [], 'tests': [], 'limited': a:data.limited}
    let l:defs = {}
    for l:row in a:data.rows
        let l:defs[l:row.path . ':' . l:row.lnum] = l:row
        if l:row.symbol ==# a:symbol
            call add(l:out.definitions, l:row)
        endif
    endfor
    let l:pattern = '\C\V\<' . escape(a:symbol, '\') . '\>'
    let l:remaining = max([1, get(g:, 'corporate_safe_symbol_limit', 5000)])
    for l:path in a:data.files
        let l:owner = ''
        let l:n = 0
        let l:tested = 0
        let l:python = l:path =~? '\.py$'
        let l:indent = 0
        for l:text in s:AnalysisLines(l:path)
            let l:n += 1
            if strlen(l:text) > 4096 || l:text =~# '^\s*$' || s:LegacyIsCommentLine(l:text)
                continue
            endif
            let l:definition = get(l:defs, l:path . ':' . l:n, {})
            let l:decl = get(l:definition, 'symbol', '')
            if !empty(l:decl)
                let l:owner = l:decl
                let l:indent = match(l:text, '\S')
            elseif l:python && match(l:text, '\S') <= l:indent
                let l:owner = ''
            endif
            if l:decl !=# a:symbol && l:text =~# l:pattern
                let l:row = s:SourceRow(l:path, l:text, l:n, a:symbol, 'reference')
                let l:row.col = match(l:text, l:pattern) + 1
                let l:row.label .= '  ' . trim(l:text)
                call add(l:out.references, l:row)
                if !l:tested && s:IsTestFile(l:path)
                    let l:test = copy(l:row)
                    let l:test.label = '[test reference] ' . fnamemodify(l:path, ':.')
                    call add(l:out.tests, l:test)
                    let l:tested = 1
                endif
                let l:remaining -= 1
            endif
            if l:owner ==# a:symbol || l:text =~# l:pattern
                for l:call in s:LegacyCallCandidatesFromLine(l:text, l:n)
                    let l:name = substitute(l:call.name, '^.*\.', '', '')
                    if !empty(l:decl) && l:name ==# l:decl && l:call.col == l:definition.col
                        continue
                    endif
                    if l:name !=# a:symbol && l:owner !=# a:symbol
                        continue
                    endif
                    let l:row = s:SourceRow(l:path, l:text, l:n, l:name, 'call')
                    let l:row.col = l:call.col + strlen(l:call.name) - strlen(l:name)
                    let l:location = fnamemodify(l:path, ':.') . ':' . l:n
                    let l:suffix = l:owner ==# l:name ? ' (recursive)' : ''
                    if l:name ==# a:symbol
                        let l:in = copy(l:row)
                        let l:in.next = l:owner
                        let l:in.label = '[incoming] ' . (empty(l:owner) ? '(file)' : l:owner) . l:suffix . '  ' . l:location
                        call add(l:out.incoming, l:in)
                    endif
                    if l:owner ==# a:symbol
                        let l:row.next = l:name
                        let l:row.label = '[outgoing] ' . l:name . l:suffix . '  ' . l:location
                        call add(l:out.outgoing, l:row)
                    endif
                    let l:remaining -= 1
                    if l:remaining <= 0
                        break
                    endif
                endfor
            endif
            if l:remaining <= 0
                let l:out.limited = 1
                return l:out
            endif
        endfor
    endfor
    return l:out
endfunction

function! s:DrillCall(back) abort
    let l:trail = copy(b:call_trail)
    if a:back
        if len(l:trail) < 2
            echo 'At the first symbol'
            return
        endif
        call remove(l:trail, -1)
    else
        let l:next = line('.') < 3 ? '' : get(get(b:project_rows, line('.') - 3, {}), 'next', '')
        if empty(l:next)
            echo 'Select an incoming or outgoing call'
            return
        endif
        if index(l:trail, l:next) >= 0 || len(l:trail) > get(g:, 'corporate_safe_call_depth', 2)
            echo 'Cycle or depth limit reached'
            return
        endif
        call add(l:trail, l:next)
    endif
    let l:path = b:analysis_path
    call s:HidePreview()
    close
    call s:Investigate('calls', l:trail[-1], l:path, l:trail)
endfunction
