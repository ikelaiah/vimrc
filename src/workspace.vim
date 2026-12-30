" One optional panel per tab. Only an explicit pin records a location.
let s:trail = []

function! s:WorkspaceActions() abort
    return [
                \ ['Guide', 'CorporateSafeGuide'],
                \ ['Investigation notebook', 'CorporateSafeNotebook'],
                \ ['Playbooks', 'CorporateSafePlaybooks'],
                \ ['Overview', 'CorporateSafeOverview'],
                \ ['File picker', 'CorporateSafeFiles'],
                \ ['Architecture', 'CorporateSafeArchitecture'],
                \ ['Dependency map', 'CorporateSafeMap'],
                \ ['Repository assessment', 'CorporateSafeAssessment'],
                \ ['Maintenance queue', 'CorporateSafeMaintenance'],
                \ ['Explore SQL usage', 'CorporateSafeSQL'],
                \ ['Project symbols', 'CorporateSafeSymbols'],
                \ ['File outline', 'CorporateSafeOutlinePicker'],
                \ ['File dependencies', 'CorporateSafeDependencies'],
                \ ['Calls at cursor', 'CorporateSafeHierarchy'],
                \ ['Impact at cursor', 'CorporateSafeImpact'],
                \ ['Related tests', 'CorporateSafeTests'],
                \ ['Investigation history', 'CorporateSafeInvestigationHistory'],
                \ ['Review replacement', 'CorporateSafeReplaceWord']]
endfunction

function! s:TrailLimit() abort
    return s:active_profile ==# 'private' ? 0 : get(g:, 'corporate_safe_investigation_history_limit', 20)
endfunction

function! s:PinLocation() abort
    if s:TrailLimit() <= 0
        echo 'Trail disabled by history settings'
        return
    endif
    let l:path = expand('%:p')
    if !empty(&buftype) || empty(l:path) || !s:InsideProject(l:path) || getftype(l:path) !=# 'file'
        echo 'Choose a saved file inside the project'
        return
    endif
    let l:item = {'path': l:path, 'line': line('.'), 'col': col('.')}
    call filter(s:trail, 'v:val.path !=# l:path || v:val.line != l:item.line || v:val.col != l:item.col')
    let l:item.stamp = &modified ? '' : s:NoteStamp(l:path)
    call insert(s:trail, l:item)
    let s:trail = s:trail[:s:TrailLimit()-1]
    call s:RefreshWorkspace()
    echo 'Pinned location in Space Pw'
endfunction

function! s:DrawWorkspace() abort
    if !get(b:, 'workspace_panel', 0)
        return
    endif
    let l:pos = line('.')
    let l:rows = ['Explore  ' . fnamemodify(s:ProjectRoot(), ':t'), 'Enter open   q close', '']
    let b:workspace_rows = {}
    for [l:title, l:action] in s:WorkspaceActions()
        call add(l:rows, '  ' . l:title)
        let b:workspace_rows[len(l:rows)] = {'action': l:action}
    endfor
    if s:TrailLimit() > 0
        call extend(l:rows, ['', 'Trail   Space Pk pin   d drop'])
        let l:cache = {}
        for l:item in s:trail
            call add(l:rows, printf('  [%s] %s:%d', s:NoteStatus(l:item, l:cache), fnamemodify(l:item.path, ':t'), l:item.line) . s:NoteSuffix(l:item))
            let b:workspace_rows[len(l:rows)] = l:item
        endfor
    else
        call add(l:rows, 'Trail disabled')
    endif
    setlocal modifiable
    silent %delete _
    call setline(1, l:rows)
    setlocal nomodifiable nomodified
    call cursor(min([l:pos, len(l:rows)]), 1)
endfunction

function! s:RefreshWorkspace() abort
    if win_id2win(get(t:, 'explorer_panel', 0)) && exists('*win_execute')
        call win_execute(t:explorer_panel, 'call ' . expand('<SID>') . 'DrawWorkspace()')
    endif
endfunction

function! s:WorkspaceSelect(drop) abort
    let l:item = get(b:workspace_rows, line('.'), {})
    if empty(l:item)
        return
    endif
    if a:drop
        if has_key(l:item, 'path')
            call filter(s:trail, 'v:val !=# l:item')
            call s:DrawWorkspace()
        endif
        return
    endif
    if has_key(l:item, 'path') && (!filereadable(l:item.path) || !s:InsideProject(l:item.path)
                \ || getftype(l:item.path) !=# 'file' || index(s:trail, l:item) < 0)
        echo 'Location unavailable. Press d to remove it.'
        return
    endif
    if has_key(l:item, 'path') && s:NoteStatus(l:item, {}) !=# 'OK'
        echo 'Verify the source and pin the location again.'
        return
    endif
    if !win_gotoid(get(t:, 'explorer_source', 0)) || !empty(&buftype)
        echo 'Focus a source window and press Space Pw'
        return
    endif
    if has_key(l:item, 'action')
        execute l:item.action
    else
        execute 'edit ' . fnameescape(l:item.path)
        call cursor(l:item.line, l:item.col)
        normal! zv
    endif
endfunction

function! s:Workspace() abort
    if get(b:, 'workspace_panel', 0)
        close
        return
    endif
    if !empty(&buftype)
        echo 'Open the workspace from a source window'
        return
    endif
    let t:explorer_source = win_getid()
    if win_id2win(get(t:, 'explorer_panel', 0)) && !getbufvar(winbufnr(t:explorer_panel), 'workspace_panel', 0)
        unlet t:explorer_panel
    endif
    if !win_gotoid(get(t:, 'explorer_panel', 0)) || !get(b:, 'workspace_panel', 0)
        if &columns >= 100
            topleft 32vnew
            setlocal winfixwidth
        else
            botright 12new
        endif
        let t:explorer_panel = win_getid()
        setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted nonumber norelativenumber
        setlocal nowrap nomodeline undolevels=-1 nolist colorcolumn=
        let b:workspace_panel = 1
        nnoremap <silent> <buffer> <CR> :call <SID>WorkspaceSelect(0)<CR>
        nnoremap <silent> <buffer> d :call <SID>WorkspaceSelect(1)<CR>
        nnoremap <silent> <buffer> q :close<CR>
        nnoremap <silent> <buffer> <Esc> :close<CR>
        autocmd BufEnter <buffer> call s:DrawWorkspace()
    endif
    call s:DrawWorkspace()
    call cursor(4, 1)
endfunction

command! CorporateSafeWorkspace call <SID>Workspace()
command! CorporateSafePinLocation call <SID>PinLocation()
function! s:ClearTrail() abort
    let s:trail = []
    call s:RefreshWorkspace()
endfunction
command! CorporateSafeClearTrail call <SID>ClearTrail()
