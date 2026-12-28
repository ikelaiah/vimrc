" ----------------------------------------------------------
" Legacy code navigation (pure Vim heuristics)
" ----------------------------------------------------------
function! s:LegacyDefaultGlob() abort
    return get(g:, 'corporate_safe_legacy_glob', get(g:, 'corporate_safe_search_glob', '**/*'))
endfunction

function! s:LegacyPromptGlob() abort
    let l:glob = input('Files (e.g. **/*.py): ', s:LegacyDefaultGlob())
    if empty(l:glob)
        echo 'Legacy search cancelled'
        return ''
    endif
    if !s:SearchGlobSafe(l:glob)
        return ''
    endif
    return l:glob
endfunction

function! s:LegacyResolveGlob(prompt) abort
    if a:prompt
        return s:LegacyPromptGlob()
    endif
    let l:glob = s:LegacyDefaultGlob()
    if !s:SearchGlobSafe(l:glob)
        return ''
    endif
    return l:glob
endfunction

function! s:LegacyResolveSymbol(arg, prompt) abort
    let l:default = empty(a:arg) ? s:CursorWord() : a:arg
    let l:symbol = empty(a:arg) ? input(a:prompt . ': ', l:default) : a:arg
    let l:symbol = substitute(l:symbol, '^\s*\|\s*$', '', 'g')
    if empty(l:symbol)
        echo 'Symbol navigation cancelled'
        return ''
    endif
    if l:symbol =~# '[[:space:][:cntrl:]|;&<>`]' || l:symbol !~# '^[A-Za-z0-9_.$#-]\+$'
        echohl WarningMsg
        echom 'Use one symbol name only. Spaces, shell characters, and paths are not accepted here.'
        echohl None
        return ''
    endif
    return l:symbol
endfunction

function! s:LegacySymbolPattern(symbol) abort
    if a:symbol !~# '^\k\+$'
        return '\V' . escape(a:symbol, '\') . '\m'
    endif
    return '\<' . escape(a:symbol, '\.*$^~[]') . '\>'
endfunction

function! s:LegacyStatementKeywordGuard() abort
    return '\%(\%(if\|for\|foreach\|while\|switch\|catch\|return\|throw\|sizeof\|typeof\|function\|def\|class\|new\|using\|include\|require\|print\|echo\)\>\)\@!'
endfunction

function! s:LegacyDefinitionPatterns(symbol, shell) abort
    let l:word = s:LegacySymbolPattern(a:symbol)
    let l:c_like_head = s:LegacyStatementKeywordGuard() . '\%(\k\+\s\+\)\{1,6}\%([*&]\s*\)*'
    return [
        \ '\c^\s*\%(export\s\+\)\=\%(abstract\s\+\)\=class\s\+' . l:word,
        \ '\c^\s*\%(async\s\+\)\=def\s\+' . l:word . '\s*(',
        \ '\c^\s*sub\s\+' . l:word,
        \ '\c^\s*\%(export\s\+\)\=\%(async\s\+\)\=function\s\+' . l:word . '\s*(',
        \ '\c^\s*function\s\+\%(global:\|script:\|local:\)\=' . l:word,
        \ '\c^\s*\%(\%(public\|private\|protected\|static\|final\|abstract\|override\|virtual\)\s\+\)*function\s\+' . l:word . '\s*(',
        \ '\c^\s*func\s\+\%((.\{-})\s\+\)\=' . l:word . '\s*(',
        \ '\c^\s*\%(\%(public\|private\|protected\|friend\|static\)\s\+\)*\%(sub\|function\)\s\+' . l:word,
        \ '\c^\s*\%(create\|alter\)\s\+\%(or\s\+replace\s\+\)\=\%(procedure\|proc\|function\|package\)\s\+\%(\k\+\.\)\=' . l:word,
        \ '\c^\s*\%(create\|alter\)\s\+\%(procedure\|proc\|function\)\s\+\%(\[[^]]\+\]\.\)\=\[\=' . l:word . '\]\=',
        \ '\c^\s*\%(form\|method\|module\)\s\+' . l:word,
        \ '\c^\s*function\s\+' . l:word,
        \ '\c^\s*program-id\.\s\+' . l:word,
        \ '\c^\s*' . l:word . '\s\+\%(section\|paragraph\)\.',
        \ '\c^\s*' . l:word . '\.\s*$',
        \ '^\s*\%(function\s\+\)\=' . l:word . '\s*()' . (a:shell ? '' : '\s*{'),
        \ '\c^\s*' . l:word . '\s*[:=]\s*\%(async\s\+\)\=function\>',
        \ '\c^\s*' . l:word . '\s*[:=]\s*\%(async\s\+\)\=.\{-}=>',
        \ '\c^\s*' . l:c_like_head . l:word . '\s*(.\{-})\s*\%({\|$\)',
        \ ]
endfunction

function! s:LegacyOutlinePatterns() abort
    let l:c_like_head = s:LegacyStatementKeywordGuard() . '\%(\k\+\s\+\)\{1,6}\%([*&]\s*\)*'
    return [
        \ {'kind': 'class', 'pattern': '\c^\s*\%(export\s\+\)\=\%(abstract\s\+\)\=class\s\+\k\+'},
        \ {'kind': 'python', 'pattern': '\c^\s*\%(async\s\+\)\=def\s\+\k\+\s*('},
        \ {'kind': 'perl', 'pattern': '\c^\s*sub\s\+\k\+'},
        \ {'kind': 'function', 'pattern': '\c^\s*\%(export\s\+\)\=\%(async\s\+\)\=function\s\+\k\+\s*('},
        \ {'kind': 'powershell', 'pattern': '\c^\s*function\s\+\%(global:\|script:\|local:\)\=\k\+'},
        \ {'kind': 'method', 'pattern': '\c^\s*\%(\%(public\|private\|protected\|static\|final\|abstract\|override\|virtual\)\s\+\)*function\s\+\k\+\s*('},
        \ {'kind': 'go', 'pattern': '\c^\s*func\s\+\%((.\{-})\s\+\)\=\k\+\s*('},
        \ {'kind': 'vb', 'pattern': '\c^\s*\%(\%(public\|private\|protected\|friend\|static\)\s\+\)*\%(sub\|function\)\s\+\k\+'},
        \ {'kind': 'sql', 'pattern': '\c^\s*\%(create\|alter\)\s\+\%(or\s\+replace\s\+\)\=\%(procedure\|proc\|function\|package\)\s\+\%(\k\+\.\)\=\k\+'},
        \ {'kind': 'tsql', 'pattern': '\c^\s*\%(create\|alter\)\s\+\%(procedure\|proc\|function\)\s\+\%(\[[^]]\+\]\.\)\=\[\=\k\+\]\='},
        \ {'kind': 'abap', 'pattern': '\c^\s*\%(form\|method\|module\)\s\+\k\+'},
        \ {'kind': 'cobol-program', 'pattern': '\c^\s*program-id\.\s\+[A-Za-z0-9_-]\+'},
        \ {'kind': 'cobol-section', 'pattern': '\c^\s*[A-Za-z0-9_-]\+\s\+\%(section\|paragraph\)\.'},
        \ {'kind': 'cobol-para', 'pattern': '\c^\s*[A-Za-z0-9_-]\+\.\s*$'},
        \ {'kind': 'shell', 'pattern': '^\s*\%(function\s\+\)\=\k\+\s*()' . (&filetype =~# '^\%(sh\|bash\|zsh\)$' ? '' : '\s*{')},
        \ {'kind': 'js-prop', 'pattern': '\c^\s*\k\+\s*[:=]\s*\%(async\s\+\)\=function\>'},
        \ {'kind': 'js-arrow', 'pattern': '\c^\s*\k\+\s*[:=]\s*\%(async\s\+\)\=.\{-}=>'},
        \ {'kind': 'c-like', 'pattern': '\c^\s*' . l:c_like_head . '\k\+\s*(.\{-})\s*\%({\|$\)'},
        \ ]
endfunction

let s:legacy_call_keywords = {
    \ 'if': 1,
    \ 'for': 1,
    \ 'foreach': 1,
    \ 'while': 1,
    \ 'switch': 1,
    \ 'catch': 1,
    \ 'return': 1,
    \ 'throw': 1,
    \ 'sizeof': 1,
    \ 'typeof': 1,
    \ 'function': 1,
    \ 'def': 1,
    \ 'class': 1,
    \ 'new': 1,
    \ 'using': 1,
    \ 'include': 1,
    \ 'require': 1,
    \ 'print': 1,
    \ 'echo': 1,
    \ }

function! s:LegacyOutlineKind(text) abort
    for l:pattern in s:LegacyOutlinePatterns()
        if a:text =~# l:pattern.pattern
            return l:pattern.kind
        endif
    endfor
    return ''
endfunction

function! s:LegacySymbolFromDefinitionLine(text) abort
    let l:patterns = [
        \ '\c\<class\s\+\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<def\s\+\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<sub\s\+\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<function\s\+\%(global:\|script:\|local:\)\=\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<func\s\+\%((.\{-})\s\+\)\=\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<\%(procedure\|proc\|package\)\s\+\%(\[[^]]\+\]\.\|\k\+\.\)\=\[\=\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<\%(form\|method\|module\)\s\+\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<program-id\.\s\+\zs[A-Za-z0-9_-]\+',
        \ ]
    for l:pattern in l:patterns
        let l:match = matchstr(a:text, l:pattern)
        if !empty(l:match)
            return substitute(l:match, '[\[\]]', '', 'g')
        endif
    endfor
    if a:text =~# '\c^\s*[A-Za-z0-9_-]\+\s\+\%(section\|paragraph\)\.'
        return matchstr(a:text, '\c^\s*\zs[A-Za-z0-9_-]\+\ze\s\+\%(section\|paragraph\)\.')
    endif
    if a:text =~# '\c^\s*[A-Za-z0-9_-]\+\.'
        return matchstr(a:text, '\c^\s*\zs[A-Za-z0-9_-]\+\ze\.')
    endif
    if a:text =~# '('
        let l:head = matchstr(a:text, '^.\{-}\ze(')
        let l:match = matchstr(l:head, '[A-Za-z0-9_.$#-]\+\s*$')
        return substitute(l:match, '\s\+$', '', '')
    endif
    return ''
endfunction

function! s:LegacyCurrentContext() abort
    let l:current = line('.')
    let l:start = 0
    let l:kind = ''
    for l:lnum in reverse(range(1, l:current))
        let l:kind = s:LegacyOutlineKind(getline(l:lnum))
        if !empty(l:kind)
            let l:start = l:lnum
            break
        endif
    endfor
    if l:start == 0
        return {}
    endif

    let l:start_indent = indent(l:start)
    let l:end = line('$')
    for l:lnum in range(l:start + 1, line('$'))
        if l:kind ==# 'python' && getline(l:lnum) !~# '^\s*$' && indent(l:lnum) <= l:start_indent
            let l:end = l:lnum - 1
            break
        endif
        let l:next_kind = s:LegacyOutlineKind(getline(l:lnum))
        if !empty(l:next_kind) && indent(l:lnum) <= l:start_indent
            let l:end = l:lnum - 1
            break
        endif
    endfor

    let l:name = s:LegacySymbolFromDefinitionLine(getline(l:start))
    return {
        \ 'bufnr': bufnr('%'),
        \ 'name': empty(l:name) ? '(unknown)' : l:name,
        \ 'kind': l:kind,
        \ 'start': l:start,
        \ 'end': l:end,
        \ 'indent': l:start_indent,
        \ 'text': getline(l:start),
        \ }
endfunction

function! s:LegacyIsCommentLine(text) abort
    return a:text =~# '^\s*\(#\|//\|--\|/\*\|\*\|REM\>\|rem\>\|''\)'
endfunction

function! s:LegacyIsCallKeyword(name) abort
    let l:name = tolower(substitute(a:name, '^.\+\.', '', ''))
    return has_key(s:legacy_call_keywords, l:name)
endfunction

function! s:LegacyCallCandidatesFromLine(text, lnum) abort
    if s:LegacyIsCommentLine(a:text)
        return []
    endif

    let l:calls = []
    let l:pos = 0
    while 1
        let l:start = match(a:text, '[A-Za-z_][A-Za-z0-9_.$#]*\s*(', l:pos)
        if l:start < 0
            break
        endif
        let l:raw = matchstr(a:text, '[A-Za-z_][A-Za-z0-9_.$#]*\s*(', l:start)
        let l:name = matchstr(l:raw, '^[A-Za-z_][A-Za-z0-9_.$#]*')
        let l:pos = l:start + strlen(l:raw)
        if !empty(l:name) && !s:LegacyIsCallKeyword(l:name)
            call add(l:calls, {'name': l:name, 'col': l:start + 1})
        endif
    endwhile

    let l:legacy_patterns = [
        \ '\c\<call\s\+function\s\+\(["'']\)\=\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<call\s\+\(["'']\)\=\zs[A-Za-z0-9_.$#-]\+',
        \ '\c\<perform\s\+\zs[A-Za-z0-9_-]\+',
        \ ]
    for l:pattern in l:legacy_patterns
        let l:pos = 0
        while 1
            let l:name = matchstr(a:text, l:pattern, l:pos)
            if empty(l:name)
                break
            endif
            let l:start = match(a:text, l:pattern, l:pos)
            let l:pos = l:start + strlen(l:name)
            if !s:LegacyIsCallKeyword(l:name)
                call add(l:calls, {'name': l:name, 'col': l:start + 1})
            endif
        endwhile
    endfor

    return l:calls
endfunction

function! s:LegacyOutgoingItemsForContext(context) abort
    if empty(a:context)
        return []
    endif
    let l:items = []
    let l:start = min([a:context.start + 1, a:context.end])
    for l:lnum in range(l:start, a:context.end)
        let l:text = getline(l:lnum)
        for l:call in s:LegacyCallCandidatesFromLine(l:text, l:lnum)
            call add(l:items, {
                \ 'bufnr': bufnr('%'),
                \ 'lnum': l:lnum,
                \ 'col': l:call.col,
                \ 'type': 'C',
                \ 'text': '[callee:' . l:call.name . '] ' . l:text,
                \ })
        endfor
    endfor
    return s:DedupQuickfixItems(l:items)
endfunction

function! s:LegacyTodoSpecs() abort
    return [
        \ {'kind': 'todo', 'pattern': '\c\<\%(TODO\|FIXME\|HACK\|BUG\|XXX\|DEPRECATED\|WORKAROUND\)\>'},
        \ ]
endfunction

function! s:LegacyHotspotSpecs() abort
    return [
        \ {'kind': 'secret-literal', 'pattern': '\c\%(password\|passwd\|pwd\|secret\|api[_-]\=key\|token\)\s*[=:]\s*[''"][^''"]\+[''"]'},
        \ {'kind': 'dynamic-eval', 'pattern': '\c\<\%(eval\|execScript\|Invoke-Expression\)\s*('},
        \ {'kind': 'shell-exec', 'pattern': '\c\%(Runtime\.getRuntime\|ProcessBuilder\|shell_exec\|passthru\|Start-Process\|system\|exec\|popen\)\s*('},
        \ {'kind': 'sql-string', 'pattern': '\c[''"].*\%(select\|insert\|update\|delete\)\s\+'},
        \ {'kind': 'ssl-disabled', 'pattern': '\c\%(verify\s*=\s*false\|rejectUnauthorized\s*:\s*false\|SSL_VERIFYPEER.\{-}false\|ssl_verify_none\)'},
        \ {'kind': 'debug-leftover', 'pattern': '\c\%(debugger\|console\.log\|printStackTrace\|var_dump\|dd\)\s*('},
        \ {'kind': 'broad-catch', 'pattern': '\c\<except\s*:\|catch\s*(.\{-})'},
        \ {'kind': 'unsafe-temp', 'pattern': '\c\%(/tmp/\|mktemp\|tempnam\)'},
        \ ]
endfunction

function! s:QuickfixItemKey(item) abort
    let l:bufnr = get(a:item, 'bufnr', 0)
    let l:name = get(a:item, 'filename', '')
    if empty(l:name) && l:bufnr > 0
        let l:name = bufname(l:bufnr)
    endif
    return l:name . ':' . get(a:item, 'lnum', 0) . ':' . get(a:item, 'col', 0) . ':' . get(a:item, 'text', '')
endfunction

function! s:QuickfixLineKey(item) abort
    let l:bufnr = get(a:item, 'bufnr', 0)
    let l:name = get(a:item, 'filename', '')
    if empty(l:name) && l:bufnr > 0
        let l:name = bufname(l:bufnr)
    endif
    return l:name . ':' . get(a:item, 'lnum', 0)
endfunction

function! s:DedupQuickfixItems(items) abort
    let l:seen = {}
    let l:deduped = []
    for l:item in a:items
        let l:key = s:QuickfixItemKey(l:item)
        if has_key(l:seen, l:key)
            continue
        endif
        let l:seen[l:key] = 1
        call add(l:deduped, l:item)
    endfor
    return l:deduped
endfunction

function! s:DecorateQuickfixItems(items, kind, type) abort
    if empty(a:kind) || a:kind ==# 'raw'
        return a:items
    endif
    let l:decorated = []
    for l:item in a:items
        let l:copy = copy(l:item)
        let l:copy.type = a:type
        let l:copy.text = '[' . a:kind . '] ' . get(l:copy, 'text', '')
        call add(l:decorated, l:copy)
    endfor
    return l:decorated
endfunction

function! s:DefinitionItems(symbol, glob) abort
    " Scan the tree once. Check the language rules only on candidate lines.
    let l:patterns = s:LegacyDefinitionPatterns(a:symbol, 0)
    let l:shell_patterns = s:LegacyDefinitionPatterns(a:symbol, 1)
    let l:candidates = s:CollectVimgrepItems(['\c' . s:LegacySymbolPattern(a:symbol)], a:glob, '', 'D')
    let l:seen = {}
    let l:matches = []
    for l:item in l:candidates
        let l:key = s:QuickfixLineKey(l:item)
        if has_key(l:seen, l:key)
            continue
        endif
        let l:seen[l:key] = 1
        let l:shell = bufname(l:item.bufnr) =~? '\.\%(sh\|bash\|zsh\|ksh\)$'
        for l:pattern in (l:shell ? l:shell_patterns : l:patterns)
            if l:item.text =~# l:pattern
                let l:item.col = 1
                let l:item.type = "D"
                let l:item.end_col = matchend(l:item.text, l:pattern) + 1
                let l:item.text = '[definition] ' . l:item.text
                call add(l:matches, l:item)
                break
            endif
        endfor
    endfor
    return l:matches
endfunction

function! s:CollectVimgrepItems(patterns, glob, kind, type) abort
    let l:specs = map(copy(a:patterns), "{'pattern': v:val, 'kind': a:kind}")
    return s:CollectLegacyPatternItems(l:specs, a:glob, a:type)
endfunction

function! s:CollectLegacyPatternItems(specs, glob, type) abort
    " Intermediate searches should never consume the user's quickfix history.
    let l:items = []
    noautocmd keepalt botright 1new
    try
        for l:spec in a:specs
            try
                let l:flags = empty(l:spec.kind) ? '/j ' : '/gj '
                execute 'silent lvimgrep /' . escape(l:spec.pattern, '/') . l:flags . a:glob
            catch /^Vim\%((\a\+)\)\=:E480/
                continue
            catch /^Vim\%((\a\+)\)\=:E\%(77\|479\)\>/
                echom 'No matching files for ' . a:glob
                return []
            endtry
            call extend(l:items, s:DecorateQuickfixItems(getloclist(0), l:spec.kind, a:type))
        endfor
    finally
        noautocmd close!
    endtry
    return s:DedupQuickfixItems(l:items)
endfunction

function! s:ShowQuickfixItems(items, title, empty_message) abort
    call s:SetQuickfixList(a:items, a:title)
    if empty(a:items)
        cclose
        echom a:empty_message
        return 0
    endif
    copen
    wincmd p
    echom a:title . ': ' . len(a:items)
    return 1
endfunction

function! s:QuickfixItemLocation(item) abort
    let l:bufnr = get(a:item, 'bufnr', 0)
    let l:name = get(a:item, 'filename', '')
    if empty(l:name) && l:bufnr > 0
        let l:name = bufname(l:bufnr)
    endif
    if empty(l:name)
        let l:name = '[buffer]'
    else
        let l:name = fnamemodify(l:name, ':.')
    endif
    return l:name . ':' . get(a:item, 'lnum', 0)
endfunction

function! s:JumpFromInspection() abort
    let l:item = get(b:inspection_targets, line('.'), {})
    if empty(l:item)
        echo 'Move to a result line and press Enter'
        return
    endif
    if !bufexists(l:item.bufnr)
        echo 'Buffer no longer available. Run the inspection again.'
        return
    endif
    execute 'buffer ' . l:item.bufnr
    call cursor(l:item.lnum, l:item.col)
    normal! zv
endfunction

function! s:QuickfixReportLines(title, items, limit, offset, targets) abort
    let l:lines = [a:title . ' (' . len(a:items) . ')']
    if empty(a:items)
        call add(l:lines, '  none')
        return l:lines
    endif
    let l:count = 0
    for l:item in a:items
        let l:count += 1
        if l:count > a:limit
            call add(l:lines, '  ... ' . (len(a:items) - a:limit) . ' more')
            break
        endif
        let a:targets[a:offset + len(l:lines) + 1] = l:item
        call add(l:lines, '  ' . s:QuickfixItemLocation(l:item) . ': ' . get(l:item, 'text', ''))
    endfor
    return l:lines
endfunction

function! s:ShowLegacyScratch(name, lines) abort
    botright new
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
    execute 'file ' . fnameescape(a:name)
    call setline(1, empty(a:lines) ? ['(no output)'] : a:lines)
    nnoremap <buffer> q :close<CR>
    setlocal nomodifiable nomodified readonly
    normal! gg
endfunction

function! s:LegacyOutline() abort
    if line('$') == 1 && empty(getline(1)) && empty(expand('%:p'))
        echo 'No file content to outline'
        return
    endif

    let l:items = []
    let l:patterns = s:LegacyOutlinePatterns()
    for l:lnum in range(1, line('$'))
        let l:text = getline(l:lnum)
        for l:pattern in l:patterns
            if l:text =~# l:pattern.pattern
                let l:col = match(l:text, '\S') + 1
                if l:col <= 0
                    let l:col = 1
                endif
                call add(l:items, {
                    \ 'bufnr': bufnr('%'),
                    \ 'lnum': l:lnum,
                    \ 'col': l:col,
                    \ 'type': 'O',
                    \ 'text': '[' . l:pattern.kind . '] ' . l:text,
                    \ })
                break
            endif
        endfor
    endfor
    call s:ShowQuickfixItems(l:items, 'Legacy outline', 'No likely functions or classes found in current file.')
endfunction

function! s:LegacyDefinitions(arg) abort
    let l:symbol = s:LegacyResolveSymbol(a:arg, 'Definition symbol')
    if empty(l:symbol)
        return
    endif
    let l:glob = s:LegacyResolveGlob(empty(a:arg))
    if empty(l:glob)
        return
    endif
    let l:items = s:DefinitionItems(l:symbol, l:glob)
    call s:ShowQuickfixItems(l:items, 'Likely definitions for ' . l:symbol, 'No likely definitions found for: ' . l:symbol)
endfunction

function! s:LegacyReferences(arg) abort
    let l:symbol = s:LegacyResolveSymbol(a:arg, 'Reference symbol')
    if empty(l:symbol)
        return
    endif
    let l:glob = s:LegacyResolveGlob(empty(a:arg))
    if empty(l:glob)
        return
    endif
    let l:items = s:CollectVimgrepItems([s:LegacySymbolPattern(l:symbol)], l:glob, 'reference', 'R')
    call s:ShowQuickfixItems(l:items, 'References for ' . l:symbol, 'No references found for: ' . l:symbol)
endfunction

function! s:LegacyCallSites(arg) abort
    let l:symbol = s:LegacyResolveSymbol(a:arg, 'Called symbol')
    if empty(l:symbol)
        return
    endif
    let l:glob = s:LegacyResolveGlob(empty(a:arg))
    if empty(l:glob)
        return
    endif

    let l:pattern = s:LegacySymbolPattern(l:symbol) . '\s*('
    let l:hits = s:CollectVimgrepItems([l:pattern], l:glob, 'raw', 'C')
    let l:items = s:CallSiteItems(l:symbol, l:hits)
    call s:ShowQuickfixItems(l:items, 'Call sites for ' . l:symbol, 'No likely calls to ' . l:symbol)
endfunction

function! s:CallSiteItems(symbol, hits) abort
    let l:pattern = s:LegacySymbolPattern(a:symbol) . '\s*('
    " A bare name() can be a shell declaration or a call in other languages.
    let l:definitions = s:LegacyDefinitionPatterns(a:symbol, 0)
    let l:items = []
    for l:hit in a:hits
        let l:text = l:hit.text
        if match(l:text, l:pattern, l:hit.col - 1) != l:hit.col - 1 || s:LegacyIsCommentLine(l:text)
            continue
        endif
        " Exclude declarations, but keep later calls on the same line.
        let l:declaration = 0
        for l:rule in l:definitions
            if l:text =~# l:rule && match(l:text, l:pattern) + 1 == l:hit.col
                let l:declaration = 1
                break
            endif
        endfor
        if !l:declaration
            let l:item = copy(l:hit)
            let l:item.type = 'C'
            let l:item.text = '[call] ' . l:text
            call add(l:items, l:item)
        endif
    endfor
    return l:items
endfunction

function! s:SymbolSummary(arg, duplicates) abort
    let l:symbol = s:LegacyResolveSymbol(a:arg, 'Symbol')
    if empty(l:symbol)
        return
    endif
    let l:glob = s:LegacyResolveGlob(empty(a:arg))
    if empty(l:glob)
        return
    endif
    if a:duplicates
        let l:defs = s:DefinitionItems(l:symbol, l:glob)
        if len(l:defs) < 2
            echom 'No duplicate definitions for ' . l:symbol
            return
        endif
        call s:ShowQuickfixItems(l:defs, 'Possible duplicate definitions: ' . l:symbol, '')
        return
    endif
    let l:refs = s:CollectVimgrepItems([s:LegacySymbolPattern(l:symbol)], l:glob, 'reference', 'R')
    let l:counts = {}
    let l:files = []
    for l:ref in l:refs
        if !has_key(l:counts, l:ref.bufnr)
            let l:counts[l:ref.bufnr] = 0
            call add(l:files, l:ref)
        endif
        let l:counts[l:ref.bufnr] += 1
    endfor
    for l:first in l:files
        let l:first.text = printf('%d mentions | %s', l:counts[l:first.bufnr], l:first.text)
    endfor
    call s:ShowQuickfixItems(l:files, printf('%s: %d mentions in %d files', l:symbol, len(l:refs), len(l:files)), 'No references for ' . l:symbol)
endfunction

function! s:InvestigateFunction() abort
    let l:context = s:LegacyCurrentContext()
    if empty(l:context) || line('.') > l:context.end || l:context.name ==# '(unknown)'
        echo 'Place the cursor inside a named function.'
        return
    endif
    call s:LegacyInspect(l:context.name)
endfunction

function! s:StepDefinition(direction) abort
    let l:lnum = line('.') + a:direction
    let l:rules = s:LegacyOutlinePatterns()
    while l:lnum >= 1 && l:lnum <= line('$')
        let l:text = getline(l:lnum)
        for l:rule in l:rules
            if l:text =~# l:rule.pattern
                normal! m'
                call cursor(l:lnum, match(l:text, '\S') + 1)
                normal! zv
                return
            endif
        endfor
        let l:lnum += a:direction
    endwhile
    echo a:direction > 0 ? 'No later definition' : 'No earlier definition'
endfunction

function! s:LegacyFlow(arg) abort
    let l:symbol = s:LegacyResolveSymbol(a:arg, 'Flow symbol')
    if empty(l:symbol)
        return
    endif
    let l:glob = s:LegacyResolveGlob(empty(a:arg))
    if empty(l:glob)
        return
    endif

    let l:definitions = s:DefinitionItems(l:symbol, l:glob)
    let l:references = s:CollectVimgrepItems([s:LegacySymbolPattern(l:symbol)], l:glob, 'reference', 'R')
    let l:definition_lines = {}
    for l:item in l:definitions
        let l:definition_lines[s:QuickfixLineKey(l:item)] = 1
    endfor

    let l:items = copy(l:definitions)
    for l:item in l:references
        if has_key(l:definition_lines, s:QuickfixLineKey(l:item))
            continue
        endif
        call add(l:items, l:item)
    endfor
    let l:items = s:DedupQuickfixItems(l:items)
    call s:ShowQuickfixItems(l:items, 'Symbol flow for ' . l:symbol, 'No definitions or references found for: ' . l:symbol)
endfunction

function! s:LegacyOutgoingCalls() abort
    let l:context = s:LegacyCurrentContext()
    if empty(l:context)
        echohl WarningMsg
        echom 'No current function/class context found. Move the cursor inside a likely function first.'
        echohl None
        return
    endif
    let l:items = s:LegacyOutgoingItemsForContext(l:context)
    call s:ShowQuickfixItems(l:items, 'Outgoing calls from ' . l:context.name, 'No likely outgoing calls found in: ' . l:context.name)
endfunction

function! s:LegacyInspect(arg) abort
    let l:symbol = s:LegacyResolveSymbol(a:arg, 'Inspect symbol')
    if empty(l:symbol)
        return
    endif
    let l:glob = s:LegacyResolveGlob(empty(a:arg))
    if empty(l:glob)
        return
    endif

    let l:context = s:LegacyCurrentContext()
    let l:definitions = s:DefinitionItems(l:symbol, l:glob)
    " Reuse raw reference hits to avoid scanning the whole tree a third time.
    let l:hits = s:CollectVimgrepItems([s:LegacySymbolPattern(l:symbol)], l:glob, 'raw', 'R')
    let l:calls = s:CallSiteItems(l:symbol, l:hits)
    let l:references = s:DecorateQuickfixItems(l:hits, 'reference', 'R')
    let l:files = {}
    for l:hit in l:references + l:definitions + l:calls
        let l:files[l:hit.bufnr] = 1
    endfor
    let l:outgoing = s:LegacyOutgoingItemsForContext(l:context)
    let l:lines = [
        \ 'Legacy Symbol Inspection',
        \ 'Enter opens a result in this split. Press q to close the report.',
        \ '',
        \ 'Symbol: ' . l:symbol,
        \ printf('Definitions: %d   Mentions: %d   Likely calls: %d   Files: %d',
        \        len(l:definitions), len(l:references), len(l:calls), len(l:files)),
        \ 'File glob: ' . l:glob,
        \ 'Current file: ' . (empty(expand('%:p')) ? '[no file]' : fnamemodify(expand('%:p'), ':.')),
        \ ]
    if empty(l:context)
        call extend(l:lines, ['Current context: none found', ''])
    else
        call extend(l:lines, [
            \ 'Current context: ' . l:context.kind . ' ' . l:context.name . ' lines ' . l:context.start . '-' . l:context.end,
            \ 'Context line: ' . l:context.text,
            \ '',
            \ ])
    endif
    let l:targets = {}
    call extend(l:lines, s:QuickfixReportLines('Likely definitions', l:definitions, 12, len(l:lines), l:targets))
    call add(l:lines, '')
    call extend(l:lines, s:QuickfixReportLines('Likely call sites', l:calls, 20, len(l:lines), l:targets))
    call add(l:lines, '')
    call extend(l:lines, s:QuickfixReportLines('Text references', l:references, 20, len(l:lines), l:targets))
    call add(l:lines, '')
    call extend(l:lines, s:QuickfixReportLines('Likely outgoing calls in current context', l:outgoing, 20, len(l:lines), l:targets))
    call extend(l:lines, [
        \ '',
        \ 'Workflow',
        \ '  Use Space fd to jump to likely definitions.',
        \ '  Use Space fc to step through callers/references.',
        \ '  Use Space fO inside a function to inspect callees.',
        \ '  Use ]q and [q to move through quickfix results.',
        \ '',
        \ 'Press q to close this report.',
        \ ])
    call s:ShowLegacyScratch('Corporate-Safe-Legacy-Inspection', l:lines)
    let b:inspection_targets = l:targets
    nnoremap <silent> <buffer> <CR> :call <SID>JumpFromInspection()<CR>
endfunction

function! s:LegacyTodos(arg) abort
    let l:glob = empty(a:arg) ? s:LegacyDefaultGlob() : a:arg
    if empty(l:glob) || !s:SearchGlobSafe(l:glob)
        return
    endif
    let l:items = s:CollectLegacyPatternItems(s:LegacyTodoSpecs(), l:glob, 'T')
    call s:ShowQuickfixItems(l:items, 'TODO markers', 'No TODO/FIXME/HACK/BUG markers found in: ' . l:glob)
endfunction

function! s:LegacyTodosPrompt() abort
    let l:glob = s:LegacyPromptGlob()
    if empty(l:glob)
        return
    endif
    call s:LegacyTodos(l:glob)
endfunction

function! s:LegacyHotspots(arg) abort
    let l:glob = empty(a:arg) ? s:LegacyDefaultGlob() : a:arg
    if empty(l:glob) || !s:SearchGlobSafe(l:glob)
        return
    endif
    let l:items = s:CollectLegacyPatternItems(s:LegacyHotspotSpecs(), l:glob, 'H')
    call s:ShowQuickfixItems(l:items, 'Legacy hotspots', 'No legacy hotspot patterns found in: ' . l:glob)
endfunction

function! s:LegacyHotspotsPrompt() abort
    let l:glob = s:LegacyPromptGlob()
    if empty(l:glob)
        return
    endif
    call s:LegacyHotspots(l:glob)
endfunction

function! s:FindUpwardTags(start) abort
    let l:start = empty(a:start) ? getcwd() : a:start
    let l:found = findfile('tags', fnamemodify(l:start, ':p') . ';')
    return empty(l:found) ? '' : fnamemodify(l:found, ':p')
endfunction

function! s:LegacyTagsHealth() abort
    let l:file_dir = empty(expand('%:p')) ? '' : expand('%:p:h')
    let l:tagfiles = exists('*tagfiles') ? tagfiles() : []
    let l:lines = [
        \ 'Corporate-Safe Vim Tags Health',
        \ '',
        \ 'Tags option: ' . &tags,
        \ 'Current file: ' . (empty(expand('%:p')) ? '[no file]' : fnamemodify(expand('%:p'), ':.')),
        \ 'Current file upward tags: ' . (empty(l:file_dir) ? '[no file]' : (empty(s:FindUpwardTags(l:file_dir)) ? 'not found' : fnamemodify(s:FindUpwardTags(l:file_dir), ':.'))),
        \ 'Working directory upward tags: ' . (empty(s:FindUpwardTags(getcwd())) ? 'not found' : fnamemodify(s:FindUpwardTags(getcwd()), ':.')),
        \ '',
        \ 'Resolved tag files',
        \ ]
    if empty(l:tagfiles)
        call add(l:lines, '  none resolved yet')
    else
        for l:file in l:tagfiles
            call add(l:lines, '  ' . fnamemodify(l:file, ':.'))
        endfor
    endif
    call extend(l:lines, [
        \ '',
        \ 'Usage',
        \ '  Space ft or :CorporateSafeTag {name} jumps through existing tags.',
        \ '  This vimrc does not generate tags; use an approved ctags tool if your workplace allows it.',
        \ '',
        \ 'Press q to close this report.',
        \ ])
    call s:ShowLegacyScratch('Corporate-Safe-Tags-Health', l:lines)
endfunction

function! s:LegacyTagJump(arg) abort
    let l:symbol = s:LegacyResolveSymbol(a:arg, 'Tag symbol')
    if empty(l:symbol)
        return
    endif
    try
        let l:matches = taglist('^' . escape(l:symbol, '\.^$~[]') . '$')
    catch
        let l:matches = []
    endtry
    if empty(l:matches)
        echohl WarningMsg
        echom 'No tag matches found for ' . l:symbol . '. Generate a tags file with your approved ctags tool, then retry.'
        echohl None
        return
    endif
    execute 'tjump ' . l:symbol
endfunction

command! CorporateSafeInvestigate call <SID>InvestigateFunction()
command! -nargs=? CorporateSafeDuplicates call <SID>SymbolSummary(<q-args>, 1)
command! -nargs=? CorporateSafeReferenceSummary call <SID>SymbolSummary(<q-args>, 0)
command! -nargs=? CorporateSafeCallSites call <SID>LegacyCallSites(<q-args>)
command! CorporateSafeNextDefinition call <SID>StepDefinition(1)
command! CorporateSafePreviousDefinition call <SID>StepDefinition(-1)
command! CorporateSafeOutline call <SID>LegacyOutline()
command! -nargs=? CorporateSafeDefinitions call <SID>LegacyDefinitions(<q-args>)
command! -nargs=? CorporateSafeReferences call <SID>LegacyReferences(<q-args>)
command! -nargs=? CorporateSafeCallers call <SID>LegacyReferences(<q-args>)
command! -nargs=? CorporateSafeFlow call <SID>LegacyFlow(<q-args>)
command! CorporateSafeOutgoing call <SID>LegacyOutgoingCalls()
command! -nargs=? CorporateSafeInspect call <SID>LegacyInspect(<q-args>)
command! -nargs=? CorporateSafeTodos call <SID>LegacyTodos(<q-args>)
command! -nargs=? CorporateSafeHotspots call <SID>LegacyHotspots(<q-args>)
command! -nargs=? CorporateSafeTag call <SID>LegacyTagJump(<q-args>)
command! CorporateSafeTagsHealth call <SID>LegacyTagsHealth()
