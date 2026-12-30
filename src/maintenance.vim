" A temporary worklist of maintenance notes, separate from quickfix.
function! s:MaintenanceRows() abort
    let l:index = s:SymbolIndex(0)
    let l:rows = []
    let l:limit = max([1, get(g:, 'corporate_safe_symbol_limit', 5000)])
    let l:partial = l:index.limited
    let l:pattern = s:LegacyTodoSpecs()[0].pattern
    let l:dirty = {}
    for l:info in getbufinfo({'bufmodified': 1})
        if !empty(l:info.name)
            let l:dirty[s:NormalizePath(l:info.name)] = 1
        endif
    endfor
    let l:skipped = 0
    for l:file in l:index.files
        if !empty(l:dirty) && has_key(l:dirty, s:NormalizePath(l:file))
            let l:skipped += 1
            continue
        endif
        let l:n = 0
        for l:text in s:AnalysisLines(l:file)
            let l:n += 1
            if strlen(l:text) > 4096
                let l:partial = 1
                continue
            endif
            let l:tag = matchstr(l:text, l:pattern)
            if empty(l:tag)
                continue
            endif
            let l:row = s:SourceRow(l:file, l:text, l:n, l:tag, 'maintenance')
            let l:row.reviewed = 0
            let l:row.detail = printf('%s  %s:%d  %s', toupper(l:tag), fnamemodify(l:file, ':.'),
                        \ l:n, strcharpart(substitute(strpart(l:text, l:row.col - 1 + strlen(l:tag)), '^[ :\t-]*', '', ''), 0, 100))
            let l:row.label = '[ ] ' . l:row.detail
            call add(l:rows, l:row)
            if len(l:rows) >= l:limit
                let l:partial = 1
                break
            endif
        endfor
        if len(l:rows) >= l:limit | break | endif
    endfor
    return [l:rows, (l:partial ? ' [partial]' : '') . (l:skipped ? '  unsaved files skipped: ' . l:skipped : '')]
endfunction

function! s:MaintenanceUpdate(action) abort
    let l:n = line('.')
    if a:action ==# 'toggle'
        let l:item = l:n < 3 ? {} : get(b:project_rows, l:n - 3, {})
        if empty(l:item)
            return
        endif
        let l:item.reviewed = !l:item.reviewed
        let l:item.label = (l:item.reviewed ? '[x] ' : '[ ] ') . l:item.detail
    elseif a:action ==# 'pending'
        let b:pending_only = !b:pending_only
    endif
    let l:pending = filter(copy(b:maintenance), '!v:val.reviewed')
    let b:all_rows = b:pending_only ? l:pending : b:maintenance
    let b:list_title = printf('Maintenance  %d/%d pending%s%s', len(l:pending), len(b:maintenance),
                \ b:pending_only ? ' [pending only]' : '', b:maintenance_status)
    call s:FilterRows(b:picker_query)
    call cursor(min([l:n, line('$')]), 1)
    call s:UpdatePreview()
endfunction

function! s:Maintenance() abort
    let [l:rows, l:status] = s:MaintenanceRows()
    if empty(l:rows)
        echom 'No maintenance markers in indexed files' . l:status
        return
    endif
    call s:ProjectList('Maintenance', l:rows)
    let b:maintenance = l:rows
    let b:maintenance_status = l:status
    let b:pending_only = 0
    let b:analysis_hint = 'x reviewed  u pending/all  f filter  p preview  v inspect  q close'
    nnoremap <silent> <buffer> x :call <SID>MaintenanceUpdate('toggle')<CR>
    nnoremap <silent> <buffer> u :call <SID>MaintenanceUpdate('pending')<CR>
    " Preserve the queue when opening a source file for investigation.
    nnoremap <silent> <buffer> <CR> :call <SID>InspectNote('split')<CR>
    nnoremap <silent> <buffer> v :call <SID>InspectNote('vsplit')<CR>
    nnoremap <silent> <buffer> s :call <SID>InspectNote('split')<CR>
    nnoremap <silent> <buffer> t :call <SID>InspectNote('tabedit')<CR>
    call s:MaintenanceUpdate('')
endfunction

function! s:InspectNote(command) abort
    let l:item = line('.') < 3 ? {} : get(b:project_rows, line('.') - 3, {})
    if empty(l:item)
        return
    endif
    let l:lines = s:AnalysisLines(l:item.path)
    if get(l:lines, l:item.lnum - 1, '') !=# l:item.source_text
        echo 'Source changed. Reopen the maintenance queue.'
        return
    endif
    for l:buf in getbufinfo({'bufmodified': 1})
        if !empty(l:buf.name) && s:NormalizePath(l:buf.name) ==# s:NormalizePath(l:item.path)
            echo 'Unsaved edits. Review the buffer first.'
            return
        endif
    endfor
    call s:HidePreview()
    execute a:command . ' ' . fnameescape(l:item.path)
    call cursor(l:item.lnum, l:item.col)
    normal! zv
endfunction

command! CorporateSafeMaintenance call <SID>Maintenance()
