" Keep navigation metadata only. Rebuild the evidence when revisiting it.
let s:investigations = []
let s:investigation_position = -1
let s:revisiting = 0

function! s:ClearInvestigations() abort
    let s:investigations = []
    let s:investigation_position = -1
endfunction

function! s:RememberInvestigation(mode, name, path) abort
    let b:investigation_view = 1
    let l:limit = get(g:, 'corporate_safe_investigation_history_limit', 20)
    if l:limit <= 0
        call s:ClearInvestigations()
        return
    endif
    let l:item = {'mode': a:mode, 'name': a:name, 'path': a:path}
    if s:revisiting || (!empty(s:investigations) && s:investigations[s:investigation_position] ==# l:item)
        return
    endif
    if s:investigation_position + 1 < len(s:investigations)
        call remove(s:investigations, s:investigation_position + 1, -1)
    endif
    call add(s:investigations, l:item)
    if len(s:investigations) > l:limit
        call remove(s:investigations, 0, len(s:investigations) - l:limit - 1)
    endif
    let s:investigation_position = len(s:investigations) - 1
endfunction

function! s:LeaveInvestigation() abort
    if get(b:, 'investigation_view', 0) && winnr('$') > 1
        let l:origin = b:picker_origin
        call s:HidePreview()
        close
        call win_gotoid(l:origin)
    endif
endfunction

function! s:Revisit(index) abort
    if a:index < 0 || a:index >= len(s:investigations)
        echo 'No further investigation history'
        return
    endif
    let l:item = s:investigations[a:index]
    call s:LeaveInvestigation()
    let s:revisiting = 1
    try
        let s:investigation_position = a:index
        if l:item.mode ==# 'dependencies'
            call s:Dependencies(l:item.path)
        else
            call s:Investigate(l:item.mode, l:item.name, l:item.path, [])
        endif
    finally
        let s:revisiting = 0
    endtry
endfunction

function! s:InvestigationHistory() abort
    if empty(s:investigations)
        echo 'No recent investigations'
        return
    endif
    call s:LeaveInvestigation()
    let l:rows = []
    for l:i in reverse(range(len(s:investigations)))
        let l:item = s:investigations[l:i]
        let l:label = printf('%s [%s] %s  %s', l:i == s:investigation_position ? '>' : ' ',
                    \ l:item.mode, l:item.name, fnamemodify(l:item.path, ':.'))
        call add(l:rows, {'label': l:label, 'investigation': l:i})
    endfor
    call s:ProjectList('Investigation history', l:rows)
    let b:investigation_view = 1
endfunction

command! CorporateSafeInvestigationHistory call <SID>InvestigationHistory()
command! CorporateSafeInvestigationBack call <SID>Revisit(s:investigation_position - 1)
command! CorporateSafeInvestigationNext call <SID>Revisit(s:investigation_position + 1)
command! CorporateSafeClearInvestigations call <SID>ClearInvestigations()
