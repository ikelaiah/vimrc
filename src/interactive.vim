" Keep the original records so filtering never has to parse displayed text.
function! s:Subsequence(label, query) abort
    let l:rest = tolower(a:label)
    " Match separate words independently, as matchfuzzy() does.
    if a:query =~# ' '
        for l:word in split(a:query, ' \+')
            if !s:Subsequence(a:label, l:word)
                return 0
            endif
        endfor
        return 1
    endif
    for l:char in split(tolower(a:query), '\zs')
        let l:i = stridx(l:rest, l:char)
        if l:i < 0
            return 0
        endif
        let l:rest = strpart(l:rest, l:i + strlen(l:char))
    endfor
    return 1
endfunction

function! s:PromptFilter() abort
    " Use a picker-local command-line mapping for the duration of input().
    try
        cnoremap <buffer> <Esc> <C-U><CR>
        let l:query = input('Fuzzy filter: ')
    finally
        cunmap <buffer> <Esc>
    endtry
    if !empty(trim(l:query))
        call s:FilterRows(l:query)
    endif
endfunction

function! s:FilterRows(query) abort
    let b:picker_query = a:query
    if empty(trim(a:query))
        let b:project_rows = b:all_rows
    elseif exists('*matchfuzzy')
        let b:project_rows = matchfuzzy(b:all_rows, a:query, {'key': 'label'})
    else
        let b:project_rows = filter(copy(b:all_rows), 's:Subsequence(v:val.label, a:query)')
    endif
    setlocal modifiable
    silent %delete _
    let l:hint = 'f filter   r reset   / search   Enter select   q close'
    if get(b:, 'file_list', 0)
        let l:hint = 'f filter  r reset  p preview  v/s split  t tab  Enter open  q close'
    endif
    if exists('b:scan') && !b:scan.done
        let l:hint = 'm more  ' . l:hint
    endif
    if winwidth(0) < 80
        let l:hint = b:file_list ? 'f filter  p preview  Enter open  q quit' : 'f filter  Enter choose  q quit'
        if exists('b:scan') && !b:scan.done
            let l:hint = 'm more  ' . l:hint
        endif
    endif
    let l:hint = get(b:, "analysis_hint", l:hint)
    let l:empty = 'No matches. Press r to reset.'
    if exists('b:scan') && !b:scan.done
        let l:empty = 'No matches yet. Press m to scan more files.'
    endif
    let l:labels = map(copy(b:project_rows), 'v:val.label')
    if get(g:, 'corporate_safe_ascii', 0)
        call map(l:labels, 'substitute(v:val, "[^ -~]", "?", "g")')
    endif
    call setline(1, [b:list_title . ' (' . len(l:labels) . ')', l:hint]
                \ + (empty(l:labels) ? [l:empty] : l:labels))
    setlocal nomodifiable nomodified
    call cursor(3, 1)
    call s:UpdatePreview()
endfunction

function! s:PickBuffer() abort
    let l:rows = []
    for l:b in getbufinfo({'buflisted': 1})
        let l:name = empty(l:b.name) ? '[No Name]' : fnamemodify(l:b.name, ':~:.')
        let l:label = printf('%3d %s%s %s', l:b.bufnr, l:b.bufnr == bufnr('%') ? '%' : ' ',
                    \ l:b.changed ? '+' : ' ', l:name)
        call add(l:rows, {'label': l:label, 'buffer': l:b.bufnr})
    endfor
    call s:ProjectList('Buffers', l:rows)
endfunction

function! s:PickHistory() abort
    let l:rows = []
    let l:seen = {}
    for l:i in range(1, min([&history, 100]))
        let l:cmd = histget(':', -l:i)
        if !empty(l:cmd) && l:cmd !~# '[[:cntrl:]]' && !has_key(l:seen, l:cmd)
            let l:seen[l:cmd] = 1
            call add(l:rows, {'label': ':' . l:cmd, 'history': l:cmd})
        endif
    endfor
    call s:ProjectList('Recent commands (Enter previews)', l:rows)
endfunction

function! s:Palette(dashboard) abort
    let l:items = [
                \ ['Browse files', 'CorporateSafeFiles'],
                \ ['Project summary', 'CorporateSafeProjectSummary'],
                \ ['Recent projects', 'CorporateSafeRecentProjects'],
                \ ['Bookmarks', 'CorporateSafeBookmarks'],
                \ ['Recent locations', 'CorporateSafeLocations'],
                \ ['Switch buffer', 'CorporateSafeBuffers'],
                \ ['Favourites', 'CorporateSafeFavourites'],
                \ ['Recent files', 'CorporateSafeRecentFiles'],
                \ ['Refresh file list', 'CorporateSafeRefresh']]
    if !a:dashboard
        call extend(l:items, [
                    \ ['Review change impact', 'CorporateSafeImpact'],
                    \ ['Explore call hierarchy', 'CorporateSafeHierarchy'],
                    \ ['Find incoming calls', 'CorporateSafeIncoming'],
                    \ ['Find outgoing calls', 'CorporateSafeOutgoingPicker'],
                    \ ['Maintenance queue', 'CorporateSafeMaintenance'],
                    \ ['Explore SQL usage', 'CorporateSafeSQL'],
                    \ ['Inspect file dependencies', 'CorporateSafeDependencies'],
                    \ ['Find related tests', 'CorporateSafeTests'],
                    \ ['Open investigation history', 'CorporateSafeInvestigationHistory'],
                    \ ['Previous investigation', 'CorporateSafeInvestigationBack'],
                    \ ['Next investigation', 'CorporateSafeInvestigationNext'],
                    \ ['Browse startup profiles', 'CorporateSafeProfiles'],
                    \ ['Draft startup preferences', 'CorporateSafeConfigure'],
                    \ ['Preview preference export', 'CorporateSafeExport'],
                    \ ['Compare draft with defaults', 'CorporateSafeDefaults'],
                    \ ['Inspect active settings', 'CorporateSafeSettings'],
                    \ ['Set buffer indent width', 'CorporateSafeIndent'],
                    \ ['Clear investigation history', 'CorporateSafeClearInvestigations'],
                    \ ['Explore project symbols', 'CorporateSafeSymbols'],
                    \ ['Browse current outline', 'CorporateSafeOutlinePicker'],
                    \ ['Refresh symbol index', 'CorporateSafeRefreshSymbols'],
                    \ ['Literal project search', 'CorporateSafeLiteral'],
                    \ ['Preview literal replacements', 'CorporateSafeReplace'],
                    \ ['Replace word under cursor', 'CorporateSafeReplaceWord'],
                    \ ['Browse search results', 'CorporateSafeResults'],
                    \ ['Search history', 'CorporateSafeSearchHistory'],
                    \ ['Repeat last search', 'CorporateSafeRepeat'],
                    \ ['Clear search history', 'CorporateSafeClearSearchHistory'],
                    \ ['Search statistics', 'CorporateSafeStatistics'],
                    \ ['Project dashboard', 'CorporateSafeDashboard'],
                    \ ['Find keyboard shortcuts', 'CorporateSafeShortcuts'],
                    \ ['Review recent commands', 'CorporateSafeHistory'],
                    \ ['Toggle focus mode', 'CorporateSafeFocus'],
                    \ ['Health and diagnostics', 'CorporateSafeHealth']])
    endif
    call add(l:items, ['Repository overview', 'CorporateSafeOverview'])
    call add(l:items, ['Guided exploration', 'CorporateSafeGuide'])
    call add(l:items, ['Architecture evidence', 'CorporateSafeArchitecture'])
    call add(l:items, ['Exploration workspace', 'CorporateSafeWorkspace'])
    let l:tasks = s:ProjectTasks()
    let l:title = a:dashboard ? 'Project: ' . s:ProjectRoot() : 'Command palette'
    if a:dashboard
        let l:title = &columns < 80 ? 'Project: ' . fnamemodify(s:ProjectRoot(), ':t') : l:title
        let l:title .= printf('   Buffers %d   Favourites %d', len(getbufinfo({'buflisted': 1})), len(s:Pins().paths))
        call extend(l:items, [['Search project', 'CorporateSafeDashboardSearch'],
                    \ ['Health', 'CorporateSafeHealth'], ['Keyboard shortcuts', 'CorporateSafeShortcuts']])
        " Lowercase f and r already filter and reset all pickers.
        let l:keys = ['F', 'c', 'P', 'a', 'J', 'b', 'm', 'R', 'u', 'o', 'g', 'x', 'w', 's', 'h', '?']
        let l:task_count = len(l:tasks)
        call extend(l:keys, map(copy(l:tasks), 'v:val[0]'))
        call extend(l:items, map(l:tasks, 'v:val[1:]'))
        for l:i in range(len(l:items))
            let l:items[l:i][0] = '[' . l:keys[l:i] . '] ' . l:items[l:i][0]
        endfor
    else
        call extend(l:items, map(l:tasks, 'v:val[1:]'))
    endif
    call s:ProjectList(l:title, map(l:items, '{"label": v:val[0], "action": v:val[1]}'))
    if a:dashboard
        let b:analysis_hint = 'Tab task view  f filter  r reset  Enter choose  q close'
        let b:dashboard_rows = b:all_rows
        let b:task_count = l:task_count
        let b:task_view = 0
        nnoremap <silent> <buffer> <Tab> :call <SID>ToggleTasks()<CR>
        call s:FilterRows('')
        for l:i in range(len(l:items))
            execute 'nnoremap <silent> <buffer> ' . l:keys[l:i] . ' :call <SID>DashboardAction(' . l:i . ')<CR>'
        endfor
    endif
endfunction

function! s:ToggleTasks() abort
    let b:task_view = !b:task_view
    let b:all_rows = b:task_view ? b:dashboard_rows[-b:task_count:] : b:dashboard_rows
    let b:analysis_hint = (b:task_view ? 'Tab all actions' : 'Tab task view') . '  f filter  r reset  Enter choose  q close'
    call s:FilterRows('')
endfunction

function! s:DashboardAction(index) abort
    let l:action = b:dashboard_rows[a:index].action
    let l:origin = b:picker_origin
    close
    if win_gotoid(l:origin)
        execute l:action
    endif
endfunction

function! s:PickShortcut() abort
    let l:rows = []
    for l:topic in s:help_topics
        if l:topic !=# '?'
            for l:label in s:help_pages[l:topic][1:]
                call add(l:rows, {'label': l:label, 'topic': l:topic})
            endfor
        endif
    endfor
    call s:ProjectList('Keyboard shortcuts', l:rows)
endfunction

function! s:Focus() abort
    if exists('w:focus_options')
        let [&l:number, &l:relativenumber, &l:list, &l:cursorline, &l:signcolumn,
                    \ &l:foldcolumn, &l:colorcolumn] = w:focus_options
        unlet w:focus_options
    else
        let w:focus_options = [&l:number, &l:relativenumber, &l:list, &l:cursorline,
                    \ &l:signcolumn, &l:foldcolumn, &l:colorcolumn]
        setlocal nonumber norelativenumber nolist nocursorline signcolumn=no foldcolumn=0 colorcolumn=
    endif
endfunction

" Splits copy display options but do not copy window variables.
function! s:RestoreSplitGuides() abort
    let l:prior = getwinvar(winnr('#'), 'focus_options', [])
    if !empty(l:prior) && !exists('w:focus_options')
        let w:focus_options = l:prior
        call s:Focus()
    endif
endfunction

augroup CorporateSafeFocus
    autocmd!
    autocmd WinNew * call s:RestoreSplitGuides()
    autocmd BufLeave * if exists('w:focus_options') | call s:Focus() | endif
augroup END

command! CorporateSafePalette call <SID>Palette(0)
command! CorporateSafeDashboard call <SID>Palette(1)
command! CorporateSafeShortcuts call <SID>PickShortcut()
command! CorporateSafeHistory call <SID>PickHistory()
command! CorporateSafeBuffers call <SID>PickBuffer()
command! CorporateSafeFocus call <SID>Focus()
command! CorporateSafeDashboardSearch call <SID>PromptProjectGrep()
