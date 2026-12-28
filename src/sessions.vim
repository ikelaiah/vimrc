" ----------------------------------------------------------
" Sessions
" ----------------------------------------------------------
" Keep buffers, window layout, tabs, and folds in per-project sessions.
set sessionoptions=buffers,curdir,folds,tabpages,winsize,winpos

let s:auto_session_root = ''
let s:startup_root = ''
let s:paused_session = ''
let s:last_session_save_status = 'not saved yet'
let s:last_session_restore_status = 'not restored yet'

" Auto-restore session when Vim starts with no file args, or with only a directory arg.
" Auto-save session on exit in those same cases.
function! s:ShouldAutoSession() abort
    if empty(s:session_dir) || get(g:, 'corporate_safe_no_local_state', 0)
        return 0
    endif
    if !get(g:, 'corporate_safe_auto_sessions', 1)
        return 0
    endif
    if argc() == 0
        return 1
    endif
    " Single argument that is a directory (e.g. vim .)
    if argc() == 1 && isdirectory(argv(0))
        return 1
    endif
    return 0
endfunction

function! s:NormalizePath(path) abort
    let l:path = s:GitPathWithSlashes(a:path)
    if has('win32') || has('win64')
        let l:path = tolower(l:path)
    endif
    return l:path
endfunction

function! s:SessionRootFromStartup() abort
    if argc() == 1 && isdirectory(argv(0))
        return s:NormalizePath(argv(0))
    endif
    return s:NormalizePath(getcwd())
endfunction

function! s:ProjectRoot() abort
    if !empty(s:auto_session_root)
        return s:auto_session_root
    endif
    if empty(s:startup_root)
        let s:startup_root = s:SessionRootFromStartup()
    endif
    return s:startup_root
endfunction

function! s:FindProjectExplorerWindow() abort
    let l:fallback = 0
    for l:winnr in range(1, winnr('$'))
        let l:buf = winbufnr(l:winnr)
        if getwinvar(l:winnr, 'corporate_safe_project_explorer', 0)
            return l:winnr
        endif
        if l:fallback == 0 && getbufvar(l:buf, '&filetype') ==# 'netrw'
            let l:fallback = l:winnr
        endif
    endfor
    return l:fallback
endfunction

function! s:CloseProjectExplorer(winnr) abort
    let l:current = exists('*win_getid') ? win_getid() : 0
    execute a:winnr . 'wincmd w'
    if winnr('$') > 1
        close
    else
        enew
    endif
    if l:current != 0 && win_gotoid(l:current)
        return
    endif
    silent! wincmd p
endfunction

function! s:OpenProjectExplorer() abort
    if !exists(":Lexplore")
        echom "Explorer unavailable. Install the bundled netrw runtime or use Space ff."
        return
    endif
    let l:explorer = s:FindProjectExplorerWindow()
    if l:explorer > 0
        call s:CloseProjectExplorer(l:explorer)
        return
    endif

    let l:current = exists('*win_getid') ? win_getid() : 0
    try
        execute 'silent keepalt Lexplore ' . fnameescape(s:ProjectRoot())
    catch
        echohl ErrorMsg
        echom 'Project explorer failed: ' . v:exception
        echohl None
        return
    endtry

    let l:explorer = s:FindProjectExplorerWindow()
    if l:explorer > 0
        call setwinvar(l:explorer, 'corporate_safe_project_explorer', 1)
        call setwinvar(l:explorer, '&winfixwidth', 1)
    endif
    if l:current != 0
        call win_gotoid(l:current)
    endif
endfunction

function! s:CurrentSessionRoot() abort
    if !empty(s:auto_session_root)
        return s:auto_session_root
    endif
    return s:NormalizePath(getcwd())
endfunction

function! s:SessionKey(path) abort
    let l:tail = fnamemodify(a:path, ':t')
    if empty(l:tail)
        if a:path =~# '^\a:/$'
            let l:tail = substitute(a:path, '[:/\\]', '', 'g')
        else
            let l:tail = 'root'
        endif
    endif
    let l:tail = substitute(l:tail, '[^A-Za-z0-9._-]', '_', 'g')
    if exists('*sha256')
        let l:key = sha256(a:path)[0:15]
    else
        let l:key = substitute(a:path, '[^A-Za-z0-9._-]', '_', 'g')
    endif
    return l:tail . '__' . l:key
endfunction

function! s:CurrentSessionFile() abort
    if empty(s:session_dir)
        return ''
    endif
    return s:session_dir . '/' . s:SessionKey(s:CurrentSessionRoot()) . '.vim'
endfunction

function! s:SessionAvailable(show_messages) abort
    if get(g:, 'corporate_safe_no_local_state', 0)
        if a:show_messages
            echohl WarningMsg
            echom 'Sessions unavailable: local state writes are disabled.'
            echohl None
        endif
        return 0
    endif
    if !empty(s:session_dir) && isdirectory(s:session_dir)
        return 1
    endif
    if a:show_messages
        echohl WarningMsg
        echom 'Sessions unavailable: session directory could not be created.'
        echohl None
    endif
    return 0
endfunction

function! s:IsTerminalBuffer(bufnr) abort
    if !bufexists(a:bufnr)
        return 0
    endif
    let l:name = bufname(a:bufnr)
    let l:bt = getbufvar(a:bufnr, '&buftype')
    return l:bt ==# 'terminal' || l:name =~# '^term://'
endfunction

function! s:HasTerminalBuffers() abort
    for l:buf in range(1, bufnr('$'))
        if s:IsTerminalBuffer(l:buf)
            return 1
        endif
    endfor
    return 0
endfunction

function! s:DropTerminalBuffers() abort
    for l:buf in range(1, bufnr('$'))
        if s:IsTerminalBuffer(l:buf)
            silent! execute 'bwipeout! ' . l:buf
        endif
    endfor
endfunction

function! s:CleanMissingBuffers() abort
    for l:buf in range(1, bufnr('$'))
        if !bufexists(l:buf)
            continue
        endif
        let l:name = bufname(l:buf)
        let l:ft   = getbufvar(l:buf, '&filetype')
        let l:bt   = getbufvar(l:buf, '&buftype')

        " Wipe terminal buffers
        if s:IsTerminalBuffer(l:buf)
            silent! execute 'bwipeout! ' . l:buf | continue
        endif
        " Wipe netrw (restores broken w:netrw_treetop state)
        if l:ft ==# 'netrw'
            silent! execute 'bwipeout! ' . l:buf | continue
        endif
        " Wipe quickfix / location list windows
        if l:bt ==# 'quickfix'
            silent! execute 'bwipeout! ' . l:buf | continue
        endif
        " Wipe nofile/nowrite scratch buffers (help, man, etc.)
        if l:bt ==# 'nofile' || l:bt ==# 'nowrite'
            silent! execute 'bwipeout! ' . l:buf | continue
        endif
        " Wipe unnamed buffers
        if empty(l:name)
            continue
        endif
        " Wipe listed buffers whose file no longer exists on disk
        if buflisted(l:buf) && !filereadable(expand(l:name))
            silent! execute 'bwipeout! ' . l:buf
        endif
    endfor
endfunction

function! s:SaveCurrentSession(force_for_exit) abort
    if !s:SessionAvailable(!a:force_for_exit)
        let s:last_session_save_status = get(g:, 'corporate_safe_no_local_state', 0) ? 'disabled: no local state' : 'unavailable: session directory missing'
        return
    endif
    let l:session_file = s:CurrentSessionFile()
    if a:force_for_exit
        call s:DropTerminalBuffers()
    elseif s:HasTerminalBuffers()
        echohl WarningMsg
        echom 'Session not saved: close terminal buffers first, or quit Vim and auto-save will skip them.'
        echohl None
        let s:last_session_save_status = 'skipped: terminal buffers open'
        return
    endif
    " Keep the last complete layout until its replacement is ready.
    let l:previous = v:this_session
    let l:pending = l:session_file . '.' . getpid() . '.pending'
    if !empty(getftype(l:pending))
        let s:last_session_save_status = 'pending file already exists: ' . l:pending
        echom 'Session not saved. Check ' . l:pending
        return
    endif
    try
        execute 'mksession ' . fnameescape(l:pending)
        let l:footer = ['" CorporateSafeComplete']
        if exists('*json_encode')
            call add(l:footer, '" CorporateSafeRoot ' . json_encode(s:CurrentSessionRoot()))
        endif
        if writefile(l:footer, l:pending, 'a') != 0
            throw 'Cannot finish session'
        endif
        if rename(l:pending, l:session_file) != 0
            throw 'Cannot replace ' . l:session_file
        endif
    catch
        let v:this_session = l:previous
        call delete(l:pending)
        echohl ErrorMsg
        echom 'Session save failed: ' . v:exception
        echohl None
        let s:last_session_save_status = 'failed: ' . v:exception
        return
    endtry
    let v:this_session = l:session_file
    let s:paused_session = ''
    let s:last_session_save_status = 'saved: ' . fnamemodify(l:session_file, ':~')
    if !a:force_for_exit
        echom 'Session saved: ' . fnamemodify(s:CurrentSessionRoot(), ':~')
    endif
endfunction

function! s:RestoreCurrentSession(show_messages) abort
    if !s:SessionAvailable(a:show_messages)
        let s:last_session_restore_status = get(g:, 'corporate_safe_no_local_state', 0) ? 'disabled: no local state' : 'unavailable: session directory missing'
        return
    endif
    let l:session_file = s:CurrentSessionFile()
    if !filereadable(l:session_file)
        if a:show_messages
            echom 'No session saved for: ' . fnamemodify(s:CurrentSessionRoot(), ':~')
        endif
        let s:last_session_restore_status = 'not found: ' . fnamemodify(l:session_file, ':~')
        return
    endif
    if s:HasTerminalBuffers()
        echom 'Close terminal buffers before restoring the session.'
        let s:last_session_restore_status = 'skipped: terminal buffers open'
        return
    endif
    let l:previous = v:this_session
    try
        " A truncated :mksession can otherwise execute a partial layout silently.
        let l:lines = readfile(l:session_file)
        " Older files end with project metadata or Vim's own modeline.
        " Vim's generated Ex commands differ between versions and platforms.
        let l:end = get(l:lines, -1, '')
        if len(l:lines) < 3 || l:end !~# '^" \%(CorporateSafeRoot \|CorporateSafeComplete$\|vim: set ft=vim :\s*$\)'
            throw 'Incomplete Vim session'
        endif
        if l:lines[-1] =~# '^" CorporateSafeRoot ' && exists('*json_decode')
            let l:root = json_decode(strpart(l:lines[-1], strlen('" CorporateSafeRoot ')))
            if type(l:root) != v:t_string || l:root !=# s:CurrentSessionRoot()
                throw 'Session root mismatch'
            endif
        endif
        execute 'source ' . fnameescape(l:session_file)
    catch
        let s:paused_session = l:session_file
        let v:this_session = l:previous
        echohl WarningMsg
        echom 'Session restore failed: ' . v:exception . '. Auto-save paused. Inspect the file before Space ss.'
        echohl None
        let s:last_session_restore_status = 'failed: ' . v:exception
        return
    endtry
    let s:paused_session = ''
    call s:CleanMissingBuffers()
    let v:this_session = l:session_file
    let s:last_session_restore_status = 'restored: ' . fnamemodify(l:session_file, ':~')
    if a:show_messages
        echom 'Session restored: ' . fnamemodify(s:CurrentSessionRoot(), ':~')
    endif
endfunction

function! s:DeleteCurrentSession() abort
    if !s:SessionAvailable(1)
        return
    endif
    let l:session_file = s:CurrentSessionFile()
    if !filereadable(l:session_file)
        echom 'No session file to delete for: ' . s:CurrentSessionRoot()
        return
    endif
    if delete(l:session_file) == 0
        let s:paused_session = l:session_file
        let s:last_session_save_status = 'deleted, auto-save paused until manual save'
        echom 'Session deleted (Space ss resumes saving): ' . fnamemodify(s:CurrentSessionRoot(), ':~')
        return
    endif
    echom 'Session deletion failed. Check permissions on ' . l:session_file
endfunction

function! s:MaybeRestoreAutoSession() abort
    if !s:ShouldAutoSession()
        return
    endif
    let s:auto_session_root = s:SessionRootFromStartup()
    let s:startup_root = s:auto_session_root
    execute 'cd ' . fnameescape(s:auto_session_root)
    call s:RestoreCurrentSession(0)
endfunction

function! s:MaybeSaveAutoSession() abort
    if !s:ShouldAutoSession()
        return
    endif
    if empty(s:auto_session_root)
        let s:auto_session_root = s:SessionRootFromStartup()
    endif
    if empty(s:paused_session) || s:paused_session !=# s:CurrentSessionFile()
        call s:SaveCurrentSession(1)
    endif
endfunction

augroup ProjectRoot
    autocmd!
    autocmd VimEnter * if empty(s:startup_root) | let s:startup_root = s:SessionRootFromStartup() | endif
augroup END

augroup Session
    autocmd!
    autocmd VimEnter * nested call s:MaybeRestoreAutoSession()
    autocmd VimLeavePre * call s:MaybeSaveAutoSession()
augroup END
