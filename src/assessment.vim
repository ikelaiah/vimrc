" A point-in-time inventory, separate from Vim's own configuration health.
function! s:AssessmentData(refresh) abort
    " Reuse at most 8 MiB of file content for this invocation only.
    let s:scan_lines = {}
    let s:scan_budget = 8388608
    try
        let l:graph = s:ImportGraph(a:refresh)
        let [l:notes,l:status] = s:MaintenanceRows()
    finally
        unlet! s:scan_lines s:scan_budget
    endtry
    let l:issues = []
    let l:incoming = {}
    let l:tests = []
    let l:large = []
    let l:threshold = max([1,get(g:, 'corporate_safe_assessment_bytes', 65536)])
    for l:edge in l:graph.rows
        if empty(l:edge.target)
            call add(l:issues,l:edge)
        else
            if !has_key(l:incoming,l:edge.target)
                let l:incoming[l:edge.target] = {}
            endif
            let l:incoming[l:edge.target][l:edge.path] = 1
        endif
    endfor
    let l:shared = []
    for l:file in l:graph.files
        let l:label = fnamemodify(l:file, ':.')
        if s:IsTestFile(l:file)
            call add(l:tests, {'path':l:file,'label':l:label})
        endif
        let l:size = getfsize(l:file)
        if l:size >= l:threshold
            call add(l:large, {'path':l:file,'label':printf('%d bytes  %s',l:size,l:label),'rank':l:size})
        endif
        let l:count = len(get(l:incoming,l:file,{}))
        if l:count >= 2
            call add(l:shared, {'path':l:file,'label':printf('%d importers  %s',l:count,l:label),'rank':l:count})
        endif
    endfor
    let l:groups = []
    for [l:title,l:rows] in [['Maintenance markers',l:notes], ['Unresolved or ambiguous imports',l:issues],
                \ ['Shared dependencies',sort(l:shared,{a,b -> b.rank-a.rank})],
                \ ['Large indexed files',sort(l:large,{a,b -> b.rank-a.rank})], ['Possible test files',l:tests]]
        call add(l:groups, {'label':printf('%4d  %s',len(l:rows),l:title),'title':l:title,'items':l:rows})
    endfor
    let l:title = printf('Repository assessment  %d indexed files%s',len(l:graph.files),l:status)
    if l:graph.partial && l:status !~# 'partial'
        let l:title .= ' [partial]'
    endif
    return [l:title,l:groups]
endfunction

function! s:AssessmentAction(action) abort
    if a:action ==# 'refresh'
        let [b:list_title,b:all_rows] = s:AssessmentData(1)
        call s:FilterRows('')
    elseif a:action ==# 'report'
        let l:lines = ['# Repository assessment', '', b:list_title, '',
                    \ 'Saved-file estimates only. Test names do not establish coverage.']
        for l:group in b:all_rows
            call extend(l:lines, ['', '## ' . l:group.title . ' (' . len(l:group.items) . ')', ''])
            for l:item in l:group.items
                call add(l:lines, '    ' . strpart(l:item.path,strlen(s:ProjectRoot())+1) . ':' . get(l:item,'lnum',1))
            endfor
        endfor
        call s:DraftMarkdown(l:lines)
    else
        let l:group = line('.') < 3 ? {} : get(b:project_rows,line('.')-3,{})
        if !empty(l:group)
            call s:ProjectList(l:group.title, l:group.items)
        endif
    endif
endfunction

function! s:Assessment() abort
    let [l:title,l:groups] = s:AssessmentData(0)
    call s:ProjectList(l:title,l:groups)
    let b:analysis_hint = 'Enter inspect  f filter  r refresh  m report  q close'
    setlocal wrap nolist
    nnoremap <silent> <buffer> <CR> :call <SID>AssessmentAction('inspect')<CR>
    nnoremap <silent> <buffer> r :call <SID>AssessmentAction('refresh')<CR>
    nnoremap <silent> <buffer> m :call <SID>AssessmentAction('report')<CR>
    call s:FilterRows('')
endfunction
command! CorporateSafeAssessment call <SID>Assessment()
