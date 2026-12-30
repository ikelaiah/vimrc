" Read-only Git plumbing. Pass arguments directly, never through the shell.
function! s:ReviewGit(args, limit) abort
    if !exists('*job_start') || !executable('git')
        throw 'Review requires Git and Vim with +job'
    endif
    let l:out = tempname()
    let l:cmd = ['git', '--no-pager', '--no-optional-locks', '-c', 'core.fsmonitor=false',
                \ '-c', 'color.ui=false', '-c', 'core.quotePath=false', '-C', s:ProjectRoot()] + a:args
    try
        let l:job = job_start(l:cmd, {'in_io':'null', 'out_io':'file', 'out_name':l:out, 'err_io':'null',
                    \ 'env': {'GIT_TERMINAL_PROMPT':'0', 'GIT_NO_LAZY_FETCH':'1'}})
        let l:start = reltime()
        while job_status(l:job) ==# 'run'
            if getfsize(l:out) > a:limit || reltimefloat(reltime(l:start)) > 10
                call job_stop(l:job, 'kill')
                throw 'Review partial: Git output or time limit reached'
            endif
            sleep 5m
        endwhile
        let l:exit = get(job_info(l:job), 'exitval', -1)
        if l:exit != 0 && !(a:args[0] ==# 'grep' && l:exit == 1)
            throw 'Review unavailable. Check the Git repository and index.'
        endif
        if getfsize(l:out) > a:limit
            throw 'Review partial: byte limit reached'
        endif
        return readfile(l:out)
    finally
        call delete(l:out)
    endtry
endfunction

function! s:ReviewLimit(name, default) abort
    return max([1, get(g:, 'corporate_safe_review_' . a:name, a:default)])
endfunction

function! s:ChangeSet(staged) abort
    let l:root = s:ReviewGit(['rev-parse', '--show-toplevel'], 8192)
    if len(l:root) != 1 || s:NormalizePath(l:root[0]) !=# s:ProjectRoot()
        throw 'Start Vim at the Git repository root for review'
    endif
    let l:args = ['diff', '--no-ext-diff', '--no-textconv', '--ignore-submodules=all',
                \ '--raw', '--no-abbrev', '-z', '--patch', '--unified=0', '--find-renames', '--no-color']
    if a:staged
        call add(l:args, '--cached')
    endif
    let l:lines = s:ReviewGit(l:args + ['--'], s:ReviewLimit('diff_bytes', 1048576))
    let l:data = {'staged': a:staged, 'files': [], 'partial': 0,
                \ 'id': exists('*sha256') ? sha256(string(l:lines)) : string(l:lines)}
    if empty(l:lines)
        return l:data
    endif
    " readfile represents NULs inside a line as newlines. Refuse ambiguous names.
    let l:boundary = stridx(l:lines[0], "\n\n")
    if l:boundary < 0
        throw 'Review unavailable: conflict or unsupported filename'
    endif
    let l:raw = split(strpart(l:lines[0], 0, l:boundary), "\n", 1)
    let l:lines[0] = strpart(l:lines[0], l:boundary + 2)
    let l:i = 0
    let l:max = s:ReviewLimit('file_limit', 100)
    while l:i < len(l:raw)
        let l:meta = split(l:raw[l:i])
        if len(l:meta) != 5 || l:meta[4] !~# '^[AMDRT][0-9]*$'
            throw 'Review unavailable: resolve conflicts first'
        endif
        let l:kind = l:meta[4][0]
        let l:old = get(l:raw, l:i+1, '')
        let l:i += l:kind ==# 'R' ? 3 : 2
        let l:name = get(l:raw, l:i-1, '')
        if empty(l:name) || (l:name . l:old) =~# '[[:cntrl:]]'
            throw 'Review unavailable: unsupported filename'
        endif
        if len(l:data.files) == l:max
            let l:data.partial = 1
            break
        endif
        call add(l:data.files, {'name':l:name, 'old':l:old, 'kind':l:kind, 'oid':l:meta[3],
                    \ 'regular':l:meta[1] =~# '^100', 'diff':[], 'hunks':[], 'binary':0})
    endwhile
    let l:n = -1
    for l:line in l:lines
        if l:line =~# '^diff --git '
            let l:n += 1
            if l:n >= len(l:data.files)
                if !l:data.partial
                    throw 'Review unavailable: unsupported type change'
                endif
                break
            endif
            let l:file = l:data.files[l:n]
        elseif l:n < 0
            throw 'Unexpected Git output'
        endif
        call add(l:file.diff, l:line)
        if l:line =~# '^Binary files '
            let l:file.binary = 1
        elseif l:line =~# '^@@ '
            let l:range = split(matchstr(l:line, ' +\zs[0-9,]\+'), ',')
            call add(l:file.hunks, [str2nr(l:range[0]), str2nr(get(l:range, 1, '1'))])
        endif
    endfor
    if l:n+1 < len(l:data.files)
        throw 'Incomplete Git patch'
    endif
    return l:data
endfunction
