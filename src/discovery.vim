" One cursor per picker. Each request reads whole directories but limits
" directory reads and entry checks before returning control to the user.
function! s:NewScan(root, batch, max, skip, key, ttl) abort
    let l:ignore = []
    let l:prune = []
    for l:pattern in split(&wildignore, '\\\@<!,')
        let l:pattern = substitute(l:pattern, '\\,', ',', 'g')
        if l:pattern =~# '^\*/[^/*?{}[\]]\+/\*$'
            call add(l:prune, l:pattern[2:-3])
        else
            call add(l:ignore, glob2regpat(l:pattern))
        endif
    endfor
    let l:base = substitute(a:root, '/$', '', '') . '/'
    return {'root': a:root, 'base': l:base, 'batch': a:batch, 'max': a:max, 'skip': copy(a:skip),
                \ 'key': a:key, 'ttl': a:ttl, 'generation': s:picker_generation,
                \ 'dirs': [''], 'next': 0, 'entries': [], 'pos': 0, 'rows': [],
                \ 'ignore': join(l:ignore, '\|'), 'prune': l:prune, 'ic': &wildignorecase || has('win32'),
                \ 'done': 0, 'limited': 0, 'errors': 0}
endfunction

function! s:ScanBatch(scan) abort
    let l:s = a:scan
    let l:target = len(l:s.rows) + l:s.batch
    let l:budget = max([128, l:s.batch * 2])
    let l:reads = 0
    while len(l:s.rows) < l:target && l:budget > 0
        if l:s.pos >= len(l:s.entries)
            if l:s.next >= len(l:s.dirs) || l:reads >= 32
                break
            endif
            let l:s.prefix = l:s.dirs[l:s.next]
            let l:dir = l:s.base . l:s.prefix
            let l:s.next += 1
            let l:reads += 1
            if !empty(l:s.prefix) && getftype(l:dir[:-2]) !=# 'dir'
                let l:s.errors += 1
                continue
            endif
            try
                let l:s.entries = readdir(l:dir)
            catch /^Vim\%((\a\+)\)\=:E/
                let l:s.errors += 1
                let l:s.entries = []
            endtry
            let l:s.pos = 0
            continue
        endif
        let l:name = l:s.entries[l:s.pos]
        let l:s.pos += 1
        let l:budget -= 1
        if l:name =~# '^\.' || l:name =~# '[[:cntrl:]]'
            continue
        endif
        let l:label = l:s.prefix . l:name
        let l:path = l:s.base . l:label
        let l:type = getftype(l:path)
        if l:type ==# 'dir'
            if index(l:s.skip, l:name) < 0 && index(l:s.prune, l:name, 0, l:s.ic) < 0
                call add(l:s.dirs, l:label . '/')
            endif
        elseif l:type ==# 'file' && filereadable(l:path)
            if !empty(l:s.ignore) && (l:s.ic ? l:path =~? l:s.ignore || l:name =~? l:s.ignore
                        \ : l:path =~# l:s.ignore || l:name =~# l:s.ignore)
                continue
            endif
            call add(l:s.rows, {'label': l:label, 'path': l:path})
            if l:s.max > 0 && len(l:s.rows) >= l:s.max
                let l:s.limited = 1
                break
            endif
        endif
    endwhile
    let l:s.done = l:s.limited || (l:s.pos >= len(l:s.entries) && l:s.next >= len(l:s.dirs))
    let l:status = l:s.limited ? ' [limit reached]' : l:s.done ? ' [complete]' : ' [partial: m for more]'
    let l:s.title = 'Files in ' . l:s.root . l:status . (l:s.errors ? ' [unreadable directories]' : '')
    if l:s.done
        let l:s.dirs = []
        let l:s.entries = []
    endif
    if l:s.done && !l:s.errors && l:s.ttl > 0 && l:s.generation == s:picker_generation
        let s:picker_cache = {'key': l:s.key, 'time': localtime(), 'title': l:s.title, 'rows': l:s.rows}
    endif
endfunction

function! s:MoreFiles() abort
    if b:scan.done
        return
    endif
    let l:selected = line('.') < 3 ? {} : get(b:project_rows, line('.') - 3, {})
    call s:ScanBatch(b:scan)
    if exists('b:overview')
        let [b:list_title, b:all_rows] = s:OverviewRows(b:scan, b:overview)
    else
        let b:list_title = b:scan.title
    endif
    call s:FilterRows(b:picker_query)
    if !empty(l:selected)
        call cursor(3 + index(b:project_rows, l:selected), 1)
        call s:UpdatePreview()
    endif
endfunction
