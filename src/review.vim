" Keep review data local to this list. Evidence always uses its selected Git scope.
function! s:ReviewSource(file, staged) abort
    if a:file.binary || !a:file.regular
        return []
    endif
    if a:staged
        return s:ReviewGit(['cat-file', 'blob', a:file.oid], get(g:, 'corporate_safe_analysis_max_bytes', 1048576))
    endif
    return s:AnalysisLines(s:ProjectRoot() . '/' . a:file.name)
endfunction

function! s:ReviewSymbols(data) abort
    let l:max = min([s:ReviewLimit('symbol_limit', 200), get(g:, 'corporate_safe_symbol_limit', 5000)])
    let l:owners = {}
    for l:file in a:data.files
        call extend(l:file, {'names':[], 'calls':[], 'refs':[], 'tests':{}, 'imports':[], 'done':0, 'ambiguous':0})
        let l:ext = tolower(fnamemodify(l:file.name, ':e'))
        if l:file.binary || !l:file.regular || index(s:languages, l:ext) < 0 || empty(l:file.hunks)
            continue
        endif
        try
            let l:lines = s:ReviewSource(l:file, a:data.staged)
        catch /Review/
            let a:data.partial = 1
            continue
        endtry
        if empty(l:lines)
            let a:data.partial = 1
            continue
        endif
        let l:n = 0
        let l:h = 0
        let l:owner = ''
        for l:text in l:lines
            let l:n += 1
            while l:h < len(l:file.hunks) && l:n >= l:file.hunks[l:h][0] + max([1,l:file.hunks[l:h][1]])
                let l:h += 1
            endwhile
            if strlen(l:text) > 4096
                let a:data.partial = 1
                continue
            endif
            let l:decl = s:Declaration(l:text, l:ext)
            if !empty(l:decl)
                let l:owner = l:decl[1]
            elseif l:ext ==# 'py' && l:text =~# '^\S'
                let l:owner = ''
            endif
            let l:import = s:ImportName(l:text, l:ext)
            if !empty(l:import) && len(l:file.imports) < 100
                call add(l:file.imports, printf('%s:%d  %s', l:file.name, l:n, l:import))
            endif
            if l:h >= len(l:file.hunks) || l:n < l:file.hunks[l:h][0] || l:file.hunks[l:h][1] == 0
                        \ || l:owner !~# '^[a-zA-Z_][a-zA-Z_0-9]*$' || index(l:file.names, l:owner) >= 0
                continue
            endif
            if len(l:owners) >= l:max
                let a:data.partial = 1
                break
            endif
            call add(l:file.names, l:owner)
            let l:owners[l:owner] = get(l:owners, l:owner, []) + [l:file]
        endfor
    endfor
    return l:owners
endfunction

function! s:ReviewEvidence(data) abort
    let l:owners = s:ReviewSymbols(a:data)
    if empty(l:owners)
        return
    endif
    let l:args = ['grep', '-I', '-n', '-z', '-w', '-F', '--no-textconv']
    if a:data.staged
        call add(l:args, '--cached')
    endif
    for l:name in keys(l:owners)
        call extend(l:args, ['-e', l:name])
    endfor
    try
        let l:matches = s:ReviewGit(l:args + ['--'], s:ReviewLimit('diff_bytes', 1048576))
    catch /Review/
        let a:data.partial = 1
        return
    endtry
    let l:defs = {}
    let l:remaining = get(g:, 'corporate_safe_symbol_limit', 5000)
    for l:hit in l:matches
        let l:parts = split(l:hit, "\n", 1)
        if len(l:parts) != 3 || strlen(l:parts[2]) > 4096 || l:parts[0] =~# '[[:cntrl:]]'
            let a:data.partial = 1
            continue
        endif
        let [l:path,l:n,l:text] = l:parts
        if s:LegacyIsCommentLine(l:text)
            continue
        endif
        let l:decl = s:Declaration(l:text, tolower(fnamemodify(l:path, ':e')))
        let l:seen = {}
        for l:word in split(l:text, '[^a-zA-Z_0-9]\+')
            if !has_key(l:owners, l:word) || has_key(l:seen, l:word)
                continue
            endif
            let l:seen[l:word] = 1
            if get(l:decl, 1, '') ==# l:word
                let l:defs[l:word] = get(l:defs, l:word, 0) + 1
                if l:defs[l:word] > 1
                    for l:file in l:owners[l:word]
                        let l:file.ambiguous = 1
                    endfor
                endif
                continue
            endif
            for l:file in l:owners[l:word]
                let l:label = printf('%s:%s  %s', l:path, l:n, l:word)
                call add(l:file.refs, l:label)
                if l:text =~# '\<' . l:word . '\>\s*('
                    call add(l:file.calls, l:label)
                endif
                if s:IsTestFile(l:path)
                    let l:file.tests[l:path] = l:label
                endif
                let l:remaining -= 1
                if l:remaining <= 0
                    let a:data.partial = 1
                    return
                endif
            endfor
        endfor
    endfor
endfunction

function! s:ReviewLabel(file) abort
    let l:name = a:file.kind ==# 'R' ? a:file.old . ' -> ' . a:file.name : a:file.name
    let l:info = a:file.binary ? 'binary' : empty(a:file.names) ? 'no symbol resolved' :
                \ join(a:file.names, ', ') . printf('  %d calls  %d refs  %s', len(a:file.calls), len(a:file.refs),
                \ empty(a:file.tests) ? 'no matching test found' : len(a:file.tests) . ' candidate tests')
    return printf('[%s] %s %s  %s%s', a:file.done ? 'x' : ' ', a:file.kind, l:name,
                \ a:file.ambiguous ? '[ambiguous] ' : '', l:info)
endfunction

function! s:DrawReview() abort
    let l:pos = line('.')
    let l:data = b:review
    let b:all_rows = []
    let l:done = 0
    for l:file in l:data.files
        let l:done += l:file.done
        if !b:pending || !l:file.done
            call add(b:all_rows, {'file':l:file, 'label':s:ReviewLabel(l:file)})
        endif
    endfor
    let b:list_title = printf('Review %s%s  %d/%d reviewed%s', l:data.staged ? 'staged' : 'unstaged',
                \ l:data.partial ? ' [partial]' : '', l:done, len(l:data.files), b:pending ? '  pending' : '')
    call s:FilterRows(b:picker_query)
    call cursor(max([3,min([l:pos,line('$')])]), 1)
endfunction

function! s:ReviewView(lines, number) abort
    botright new
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted nomodeline undolevels=-1
    call setline(1, empty(a:lines) ? ['No evidence found in this scope'] : a:lines)
    setlocal nomodifiable nomodified readonly
    nnoremap <silent> <buffer> q :close<CR>
    call cursor(a:number, 1)
    normal! zz
endfunction

function! s:ReviewAction(key) abort
    try
        let l:fresh = s:ChangeSet(b:review.staged)
        if l:fresh.id !=# b:review.id || a:key ==# 'r'
            if empty(l:fresh.files)
                close
                echo 'No changes remain'
                return
            endif
            call s:ReviewEvidence(l:fresh)
            let b:review = l:fresh
            let b:pending = 0
            let b:picker_query = ''
            call s:DrawReview()
            echo 'Review refreshed. Marks reset.'
            return
        endif
        if a:key ==# 'm'
            call s:ReviewReport()
            return
        endif
        if a:key ==# 'u'
            let b:pending = !b:pending
            call s:DrawReview()
            return
        endif
        let l:row = line('.') < 3 ? {} : get(b:project_rows, line('.')-3, {})
        if empty(l:row)
            return
        endif
        let l:file = l:row.file
        if a:key ==# 'n'
            let l:path = s:ProjectRoot() . '/' . l:file.name
            if b:review.staged || !l:file.regular || l:file.binary || !s:InsideProject(l:path)
                        \ || getftype(l:path) !=# 'file' || getbufvar(bufnr(l:path), '&modified', 0)
                echo 'Annotate a saved working file, not a snapshot'
                return
            endif
            execute 'split ' . fnameescape(l:path)
            call cursor(max([1, get(get(l:file.hunks, 0, []), 0, 1)]), 1)
            call s:Annotate()
        elseif a:key ==# 'x'
            let l:file.done = !l:file.done
            call s:DrawReview()
        elseif a:key ==# 'c'
            call s:ReviewView(l:file.calls, 1)
        elseif a:key ==# 't'
            call s:ReviewView(values(l:file.tests), 1)
        elseif a:key ==# 'i'
            call s:ReviewView(l:file.imports, 1)
        elseif a:key ==# 'a'
            call s:ReviewView(l:file.refs, 1)
        elseif a:key ==# 'd' || l:file.binary || !l:file.regular
            call s:ReviewView(l:file.diff, 1)
        else
            let l:n = max([1, get(get(l:file.hunks, 0, []), 0, 1)])
            let l:path = s:ProjectRoot() . '/' . l:file.name
            if a:key ==# 'open' && !b:review.staged && s:InsideProject(l:path)
                        \ && getftype(l:path) ==# 'file' && !getbufvar(bufnr(l:path), '&modified', 0)
                execute 'split ' . fnameescape(l:path)
                call cursor(l:n, 1)
            else
                call s:ReviewView(s:ReviewSource(l:file, b:review.staged), l:n)
            endif
        endif
    catch /^Review\|^Start Vim/
        echom v:exception
    endtry
endfunction

function! s:Review(staged) abort
    try
        let l:data = s:ChangeSet(a:staged)
        if empty(l:data.files)
            echo 'No tracked changes in this scope'
            return
        endif
        call s:ReviewEvidence(l:data)
        call s:ProjectList('Change impact', [{'label':'Loading'}])
        let b:review = l:data
        let b:pending = 0
        let b:analysis_hint = 'p preview  d diff  c calls  a refs  t tests  i imports  x mark  u pending  n note  m report  f filter  r refresh  q close'
        setlocal wrap nolist
        for l:key in split('p d c a t i x u r n m')
            execute 'nnoremap <silent> <buffer> ' . l:key . ' :call <SID>ReviewAction("' . l:key . '")<CR>'
        endfor
        nnoremap <silent> <buffer> <CR> :call <SID>ReviewAction('open')<CR>
        call s:DrawReview()
    catch /^Review\|^Start Vim/
        echom v:exception
    endtry
endfunction

command! CorporateSafeReview call <SID>Review(0)
command! CorporateSafeReviewStaged call <SID>Review(1)

function! s:ReviewReport() abort
    let l:data = b:review
    let l:lines = ['# Change impact review', '', l:data.staged ? 'Staged changes' : 'Unstaged changes',
                \ '', 'Candidate matches only. Test coverage has not been measured.']
    if l:data.partial
        call add(l:lines, 'Partial analysis. Check the remaining changes separately.')
    endif
    call extend(l:lines, ['', '## Review checklist', ''])
    for l:file in l:data.files
        call add(l:lines, '- [' . (l:file.done ? 'x' : ' ') . '] ' . l:file.kind . ' ' .
                    \ escape(l:file.name, '\`*_[]<>!&'))
        for l:name in l:file.names
            call add(l:lines, '  - ' . l:name . (l:file.ambiguous ? ' (check ambiguous definitions)' : ''))
        endfor
        call add(l:lines, printf('  - %d possible calls, %d references, %d candidate tests',
                    \ len(l:file.calls), len(l:file.refs), len(l:file.tests)))
        for l:test in sort(keys(l:file.tests))
            call add(l:lines, '  - ' . escape(l:test, '\`*_[]<>!&'))
        endfor
    endfor
    call extend(l:lines, ['', '## Follow-up', ''])
    call s:DraftMarkdown(l:lines)
endfunction
