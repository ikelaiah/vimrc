function! s:IsTestFile(path) abort
    return fnamemodify(a:path, ':t') =~? '^\%(test_\|spec_\)\|\%(_test\|\.test\|\.spec\|Test\)\.[^.]\+$'
endfunction

function! s:RelatedTests(files, path, hits) abort
    let l:base = tolower(fnamemodify(a:path, ':t:r'))
    let l:names = ['test_' . l:base, l:base . '_test', l:base . 'test', l:base . '.test', l:base . '.spec']
    let l:rows = copy(a:hits)
    for l:file in a:files
        if index(l:names, tolower(fnamemodify(l:file, ':t:r'))) >= 0
            call add(l:rows, {'path': l:file, 'label': '[test filename] ' . fnamemodify(l:file, ':.')})
        endif
    endfor
    return l:rows
endfunction

function! s:ImpactTitle(name, evidence, path) abort
    let l:files = {}
    let l:outside = 0
    for l:row in a:evidence.references
        if fnamemodify(l:row.path, ':p:h') !=# fnamemodify(a:path, ':p:h')
            let l:outside = 1
        endif
        let l:files[l:row.path] = get(l:files, l:row.path, 0) + 1
    endfor
    let l:top = sort(keys(l:files), {a,b -> l:files[b] - l:files[a]})[:2]
    let l:leaders = map(l:top, 'fnamemodify(v:val, ":t") . " (" . l:files[v:val] . ")"')
    let l:defs = len(a:evidence.definitions)
    let l:tests = len(uniq(sort(map(copy(a:evidence.tests), 'v:val.path'))))
    return printf('%s: %d defs%s  %d refs in %d files  %d calls  %d tests  %s',
                \ a:name, l:defs, l:defs > 1 ? ' (ambiguous)' : '', len(a:evidence.references),
                \ len(l:files), len(a:evidence.incoming), l:tests, join(l:leaders, ', '))
                \ . (l:outside ? ' [other directories]' : '')
endfunction

function! s:ImpactSection(section) abort
    let b:all_rows = a:section ==# 'all' ? b:impact_all : b:evidence[a:section]
    call s:FilterRows('')
endfunction

function! s:Investigate(mode, symbol, path, trail) abort
    if empty(a:symbol) && a:mode !=# 'tests'
        echo 'Place the cursor on a symbol'
        return
    endif
    let l:data = s:SymbolIndex(0)
    let l:e = empty(a:symbol) ? {'tests': [], 'limited': l:data.limited} : s:Evidence(l:data, a:symbol)
    let l:e.tests = s:RelatedTests(l:data.files, a:path, l:e.tests)
    let l:title = a:mode . '   ' . a:symbol
    if a:mode ==# 'impact'
        let l:title = s:ImpactTitle(a:symbol, l:e, a:path)
        let l:rows = l:e.definitions + l:e.incoming + l:e.references + l:e.tests
    elseif a:mode ==# 'calls'
        let l:rows = l:e.definitions + l:e.incoming + l:e.outgoing
    else
        let l:rows = l:e[a:mode]
    endif
    call s:ProjectList(s:IndexTitle(l:title, l:e), l:rows)
    if empty(l:rows)
        return
    endif
    call s:RememberInvestigation(a:mode, a:symbol, a:path)
    let b:analysis_path = a:path
    let b:call_trail = empty(a:trail) ? [a:symbol] : a:trail
    if a:mode ==# 'impact'
        let b:impact_all = l:rows
        let b:evidence = l:e
        for [l:key, l:name] in items({'d':'definitions','c':'incoming','R':'references','t':'tests','a':'all'})
            execute 'nnoremap <silent> <buffer> ' . l:key . ' :call <SID>ImpactSection("' . l:name . '")<CR>'
        endfor
        let b:analysis_hint = 'd defs  c callers  R refs  t tests  a all  p preview  Enter open  q close'
    elseif a:mode !=# 'tests'
        nnoremap <silent> <buffer> l :call <SID>DrillCall(0)<CR>
        nnoremap <silent> <buffer> b :call <SID>DrillCall(1)<CR>
        let b:analysis_hint = 'l follow call  b back  f filter  p preview  Enter open  q close'
    endif
    call s:FilterRows('')
endfunction

command! CorporateSafeImpact call <SID>Investigate('impact', <SID>CursorWord(), expand('%:p'), [])
command! CorporateSafeHierarchy call <SID>Investigate('calls', <SID>CursorWord(), expand('%:p'), [])
command! CorporateSafeIncoming call <SID>Investigate('incoming', <SID>CursorWord(), expand('%:p'), [])
command! CorporateSafeOutgoingPicker call <SID>Investigate('outgoing', <SID>CursorWord(), expand('%:p'), [])
command! CorporateSafeTests call <SID>Investigate('tests', <SID>CursorWord(), expand('%:p'), [])
