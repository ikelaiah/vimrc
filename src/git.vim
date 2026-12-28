" ----------------------------------------------------------
" Git workflow (optional, stock Vim wrapper around git)
" ----------------------------------------------------------
function! s:SystemList(command) abort
    if exists('*systemlist')
        return systemlist(a:command)
    endif
    return split(system(a:command), "\n")
endfunction

function! s:GitExecutableStatus() abort
    return executable('git') ? 'available' : 'unavailable'
endfunction

function! s:GitAvailable(show_message) abort
    if executable('git')
        return 1
    endif
    if a:show_message
        echohl WarningMsg
        echom 'Git is unavailable: no git executable found in PATH.'
        echohl None
    endif
    return 0
endfunction

function! s:GitWorkingDir() abort
    let l:dir = expand('%:p:h')
    if empty(l:dir) || !isdirectory(l:dir)
        let l:dir = getcwd()
    endif
    return l:dir
endfunction

function! s:GitRoot() abort
    if !s:GitAvailable(0)
        return ''
    endif
    let l:dir = s:GitWorkingDir()
    let l:cmd = 'git -C ' . shellescape(l:dir) . ' rev-parse --show-toplevel'
    let l:lines = s:SystemList(l:cmd)
    if v:shell_error != 0 || empty(l:lines)
        return ''
    endif
    for l:line in reverse(copy(l:lines))
        if !empty(l:line) && l:line !~# '^warning:'
            return s:NormalizePath(l:line)
        endif
    endfor
    return ''
endfunction

function! s:GitRootStatus() abort
    if !s:GitAvailable(0)
        return 'unavailable'
    endif
    let l:root = s:GitRoot()
    return empty(l:root) ? 'not inside a git repo' : fnamemodify(l:root, ':~')
endfunction

function! s:GitRequireRoot() abort
    let l:root = s:GitRoot()
    if !empty(l:root)
        return l:root
    endif
    if s:GitAvailable(1)
        echohl WarningMsg
        echom 'Git repository not detected for the current buffer or working directory.'
        echohl None
    endif
    return ''
endfunction

function! s:GitOutputBufferName(title) abort
    return 'Corporate-Safe-Git-' . substitute(a:title, '[^A-Za-z0-9._-]', '-', 'g')
endfunction

function! s:ShowOutputBuffer(name, lines) abort
    botright new
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
    execute 'file ' . fnameescape(a:name)
    call setline(1, empty(a:lines) ? ['(no output)'] : a:lines)
    nnoremap <buffer> q :close<CR>
    setlocal nomodifiable nomodified readonly
    normal! gg
endfunction

function! s:GitOutput(args, title) abort
    let l:root = s:GitRequireRoot()
    if empty(l:root)
        return 0
    endif
    let l:args = empty(a:args) ? 'status --short --branch' : a:args
    if l:args =~# '[[:cntrl:]]'
        echohl ErrorMsg
        echom 'Unsafe git arguments: control characters are not allowed.'
        echohl None
        return 0
    endif

    let l:cmd = 'git -C ' . shellescape(l:root) . ' -c color.ui=false --no-pager ' . l:args
    let l:lines = s:SystemList(l:cmd)
    let l:exit = v:shell_error
    if empty(l:lines)
        let l:lines = [l:exit == 0 ? 'Done.' : '(no output)']
    endif
    call s:ShowOutputBuffer(s:GitOutputBufferName(a:title), [
        \ '$ ' . l:cmd,
        \ 'Repository: ' . fnamemodify(l:root, ':~'),
        \ 'Exit: ' . l:exit,
        \ '',
        \ ] + l:lines)
    return l:exit == 0
endfunction

function! s:GitShell(args) abort
    let l:root = s:GitRequireRoot()
    if empty(l:root)
        return
    endif
    execute '!git -C ' . shellescape(l:root, 1) . ' ' . a:args
endfunction

function! s:SlashPath(path) abort
    let l:path = substitute(a:path, '\\', '/', 'g')
    return l:path ==# '/' || l:path =~# '^\a:/$' ? l:path : substitute(l:path, '/\+$', '', '')
endfunction

function! s:GitPathWithSlashes(path) abort
    " Avoid resolving UNC paths through the local drive or dropping the share prefix.
    if has('win32') && s:SlashPath(a:path) =~# '^//'
        return s:SlashPath(a:path)
    endif
    let l:path = fnamemodify(a:path, ':p')
    return s:SlashPath(simplify(exists('*resolve') ? resolve(l:path) : l:path))
endfunction

function! s:GitRelativeFile() abort
    if !empty(&buftype) || getftype(expand('%:p')) ==# 'link'
        echom 'Select a regular file before running a file-specific Git command.'
        return ''
    endif
    let l:file = expand('%:p')
    if empty(l:file)
        echo 'No file path for current buffer'
        return ''
    endif
    let l:root = s:GitRequireRoot()
    if empty(l:root)
        return ''
    endif

    let l:file_path = s:GitPathWithSlashes(l:file)
    let l:root_path = s:GitPathWithSlashes(l:root)
    let l:file_cmp = (has('win32') || has('win64')) ? tolower(l:file_path) : l:file_path
    let l:root_cmp = (has('win32') || has('win64')) ? tolower(l:root_path) : l:root_path
    let l:prefix = l:root_cmp =~# '/$' ? l:root_cmp : l:root_cmp . '/'
    if stridx(l:file_cmp, l:prefix) != 0
        echohl WarningMsg
        echom 'Current file is outside the git repository root.'
        echohl None
        return ''
    endif
    return strpart(l:file_path, strlen(l:prefix))
endfunction

function! s:GitStatus() abort
    call s:GitOutput('status --short --branch', 'Status')
endfunction

function! s:GitChangedFiles() abort
    let l:root = s:GitRequireRoot()
    if empty(l:root)
        return
    endif
    " Git emits the destination first for -z renames. Vim system() maps NUL to SOH.
    let l:cmd = 'git -C ' . shellescape(l:root) . ' -c color.ui=false status --porcelain=v1 -z -uall'
    let l:lines = split(system(l:cmd), "\x01")
    if v:shell_error != 0
        call s:GitOutput('status --short --branch', 'Status')
        return
    endif

    let l:items = []
    let l:skip_source = 0
    for l:line in l:lines
        if l:skip_source
            let l:skip_source = 0
            continue
        endif
        if len(l:line) < 4 || l:line =~# '^warning:'
            continue
        endif
        let l:path = strpart(l:line, 3)
        let l:skip_source = l:line[0:1] =~# '[RC]'
        if empty(l:path)
            continue
        endif
        call add(l:items, {
            \ 'filename': l:root . '/' . l:path,
            \ 'lnum': 1,
            \ 'col': 1,
            \ 'text': l:line[0:1] . ' ' . l:path,
            \ })
    endfor

    call s:SetQuickfixList(l:items, 'Git changed files')
    if empty(l:items)
        cclose
        echom 'No changed git files.'
        return
    endif
    copen
endfunction

function! s:GitDiffFile() abort
    let l:file = s:GitRelativeFile()
    if empty(l:file)
        return
    endif
    call s:GitOutput('--literal-pathspecs diff -- ' . shellescape(l:file), 'Diff')
endfunction

function! s:GitDiffStagedFile() abort
    let l:file = s:GitRelativeFile()
    if empty(l:file)
        return
    endif
    call s:GitOutput('--literal-pathspecs diff --staged -- ' . shellescape(l:file), 'Staged-Diff')
endfunction

function! s:GitLog() abort
    call s:GitOutput('log --oneline --decorate --graph -30', 'Log')
endfunction

function! s:GitBlameFile() abort
    let l:file = s:GitRelativeFile()
    if empty(l:file)
        return
    endif
    call s:GitOutput('--literal-pathspecs blame --date=short -- ' . shellescape(l:file), 'Blame')
endfunction

function! s:GitStageFile() abort
    let l:file = s:GitRelativeFile()
    if empty(l:file)
        return
    endif
    call s:GitOutput('--literal-pathspecs add -- ' . shellescape(l:file), 'Stage-File')
endfunction

function! s:GitStageAll() abort
    if confirm('Stage all git changes?', "&Stage all\n&Cancel", 2) != 1
        echo 'Stage all cancelled'
        return
    endif
    call s:GitOutput('add -A', 'Stage-All')
endfunction

function! s:GitUnstageFile() abort
    let l:file = s:GitRelativeFile()
    if empty(l:file)
        return
    endif
    call s:GitOutput('--literal-pathspecs restore --staged -- ' . shellescape(l:file), 'Unstage-File')
endfunction

function! s:GitUnstageAll() abort
    if confirm('Unstage all git changes?', "&Unstage all\n&Cancel", 2) != 1
        echo 'Unstage all cancelled'
        return
    endif
    call s:GitOutput('restore --staged .', 'Unstage-All')
endfunction

function! s:GitCommitPrompt() abort
    let l:message = input('Commit message: ')
    if empty(l:message)
        echo 'Commit cancelled'
        return
    endif
    call s:GitOutput('commit -m ' . shellescape(l:message), 'Commit')
endfunction

function! s:GitRestoreFile() abort
    let l:file = s:GitRelativeFile()
    if empty(l:file)
        return
    endif
    if &modified
        echom 'Restore cancelled. Save or discard unsaved buffer changes first.'
        return
    endif
    if confirm('Discard working-tree changes to ' . l:file . ' and restore from HEAD? Staging stays unchanged.', "&Restore\n&Cancel", 2) != 1
        echo 'Restore cancelled'
        return
    endif
    call s:GitOutput('--literal-pathspecs restore --source=HEAD --worktree -- ' . shellescape(l:file), 'Restore-File')
    checktime
endfunction

function! s:GitUserArgsSafe(args) abort
    return a:args !~# '[|;&<>`]' && a:args !~# '\$('
endfunction

function! s:GitCommand(args) abort
    if !empty(a:args) && !s:GitUserArgsSafe(a:args)
        echohl ErrorMsg
        echom 'Unsafe git arguments. Run shell pipes, redirects, and command separators outside :Git.'
        echohl None
        return
    endif
    call s:GitOutput(a:args, empty(a:args) ? 'Status' : 'Command')
endfunction

command! -nargs=* CorporateSafeGit call <SID>GitCommand(<q-args>)
command! CorporateSafeGitStatus call <SID>GitStatus()
command! CorporateSafeGitChangedFiles call <SID>GitChangedFiles()
command! CorporateSafeGitDiff call <SID>GitDiffFile()
command! CorporateSafeGitStagedDiff call <SID>GitDiffStagedFile()
command! CorporateSafeGitLog call <SID>GitLog()
command! CorporateSafeGitBlame call <SID>GitBlameFile()
command! CorporateSafeGitStage call <SID>GitStageFile()
command! CorporateSafeGitStageAll call <SID>GitStageAll()
command! CorporateSafeGitUnstage call <SID>GitUnstageFile()
command! CorporateSafeGitUnstageAll call <SID>GitUnstageAll()
command! CorporateSafeGitCommit call <SID>GitCommitPrompt()
command! CorporateSafeGitRestore call <SID>GitRestoreFile()

if exists(':Git') != 2 || get(g:, 'corporate_safe_git_command_owner', '') ==# 'corporate-safe-vim'
    command! -nargs=* Git call <SID>GitCommand(<q-args>)
    let g:corporate_safe_git_command_owner = 'corporate-safe-vim'
endif
