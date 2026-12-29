" Classify paths only. No project configuration is sourced.
function! s:Landmark(path) abort
    let l:name = tolower(fnamemodify(a:path, ':t'))
    if l:name =~# '^\%(readme\|contributing\|architecture\|getting.started\)\>'
        return 'docs'
    elseif l:name =~# '^\%(main\|app\|index\|server\|start\|manage\|__main__\)\.\%(py\|php\|[jt]sx\?\|java\|go\|sh\|rs\|rb\|c\|cpp\)$'
        return 'possible entry'
    elseif index(['makefile','pom.xml','build.gradle','package.json','composer.json','go.mod','cargo.toml','dockerfile','gemfile','pyproject.toml','requirements.txt'], l:name) >= 0
        return 'build'
    elseif a:path =~? '\(^\|/\)\(tests\?\|spec\|__tests__\)/\|^test_\|_test\.\|\.test\.'
        return 'test'
    elseif a:path =~? '\(^\|/\)migrations\?/'
        return 'migration'
    elseif a:path =~? '\(^\|/\)config\(/\|\.\)\|\.\(ini\|toml\|ya\?ml\)$'
        return 'config'
    endif
    return 'source'
endfunction

function! s:OverviewRows(scan, mode) abort
    " Classify only newly discovered paths when resuming a scan.
    let l:groups = {}
    let l:types = {}
    let l:rows = []
    for l:item in a:scan.rows
        let l:name = l:item.label
        let l:ext = tolower(fnamemodify(l:name, ':e'))
        let l:ext = empty(l:ext) ? 'other' : l:ext
        let l:types[l:ext] = get(l:types, l:ext, 0) + 1
        if !has_key(l:item, 'landmark')
            let l:item.landmark = s:Landmark(l:name)
        endif
        let l:kind = l:item.landmark
        if a:mode ==# 'entries' && l:kind !=# 'possible entry'
            continue
        endif
        if a:mode ==# 'tree'
            let l:parts = split(l:name, '/')
            let l:label = join(l:parts, ' / ')
            call add(l:rows, {'path': l:item.path, 'label': l:label})
        else
            if !has_key(l:groups, l:kind)
                let l:groups[l:kind] = []
            endif
            call add(l:groups[l:kind], {'path': l:item.path, 'label': '[' . l:kind . '] ' . l:name})
        endif
    endfor
    for l:k in ['docs','possible entry','build','test','migration','config','source']
        call extend(l:rows, get(l:groups, l:k, []))
    endfor
    if a:mode ==# 'tree'
        call sort(l:rows, {a,b -> a.path ==# b.path ? 0 : a.path <# b.path ? -1 : 1})
    endif
    let l:keys = sort(sort(keys(l:types)), {a,b -> l:types[b] - l:types[a]})
    let l:counts = map(l:keys[:4], 'v:val . " " . l:types[v:val]')
    let l:status = a:scan.limited ? 'capped' : a:scan.done ? 'complete' : 'partial'
    let l:title = printf('%s [%s%s] %d scanned  %s  %s', a:mode, l:status,
                \ a:scan.errors ? ', unreadable' : '', len(a:scan.rows), join(l:counts, '  '), a:scan.root)
    return [l:title, l:rows]
endfunction

function! s:Overview(mode) abort
    if !exists('*readdir') || !exists('*glob2regpat')
        echo 'Overview needs readdir and glob2regpat. Use :CorporateSafeFiles.'
        return
    endif
    let l:batch = get(g:, 'corporate_safe_picker_batch_size', 0)
    let l:max = get(g:, 'corporate_safe_picker_limit', 0)
    let l:scan = s:NewScan(s:ProjectRoot(), l:batch > 0 ? min([l:batch, 500]) : 200,
                \ l:max > 0 ? l:max : 5000, get(g:, 'corporate_safe_picker_exclude', []), '', 0)
    call s:ScanBatch(l:scan)
    " Allow one extra bounded step when a wide root held only directories.
    if empty(l:scan.rows) && !l:scan.done && len(l:scan.dirs) > 1
        call s:ScanBatch(l:scan)
    endif
    let [l:title, l:rows] = s:OverviewRows(l:scan, a:mode)
    if empty(l:rows) && l:scan.done
        echom l:title . ' - no matching files'
        return
    endif
    call s:ProjectList(l:title, l:rows, l:scan)
    let b:overview = a:mode
endfunction

command! CorporateSafeOverview call <SID>Overview('Overview')
command! CorporateSafeEntryPoints call <SID>Overview('entries')
command! CorporateSafeProjectTree call <SID>Overview('tree')
