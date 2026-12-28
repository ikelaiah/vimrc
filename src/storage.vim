" ----------------------------------------------------------
" Backup safety
" ----------------------------------------------------------
set diffopt+=vertical

if get(g:, 'corporate_safe_no_local_state', 0)
    let g:netrw_dirhistmax = 0
    set nobackup
    set nowritebackup
    set noswapfile
    set noundofile
    if exists('&viminfo')
        set viminfo=
    endif
    if exists('&shada')
        set shada=
    endif
else
    set backup
    set writebackup
    set swapfile
    set undofile
endif

set autoread
augroup AutoRead
    autocmd!
    autocmd FocusGained,BufEnter * checktime
augroup END

function! s:MaybeApplyLargeFileMode() abort
    let l:already_applied = get(b:, 'corporate_safe_large_file_applied', 0)
    let l:limit = get(g:, 'corporate_safe_large_file_bytes', 2097152)
    if l:limit <= 0
        return
    endif
    let l:file = expand('<afile>:p')
    if empty(l:file)
        let l:file = expand('%:p')
    endif
    let l:size = getfsize(l:file)
    if l:size <= l:limit
        return
    endif

    let b:corporate_safe_large_file = 1
    let b:corporate_safe_large_file_applied = 1
    setlocal nolist nowrap
    if exists('&syntax')
        setlocal syntax=OFF
    endif
    if exists('&foldmethod')
        setlocal foldmethod=manual
    endif
    if !l:already_applied
        echom 'Large file mode: disabled syntax, folds, wrap, and listchars for ' . fnamemodify(l:file, ':~')
    endif
endfunction

augroup LargeFileMode
    autocmd!
    autocmd BufReadPost * call s:MaybeApplyLargeFileMode()
    autocmd FileType * call s:MaybeApplyLargeFileMode()
augroup END

augroup NoLocalState
    autocmd!
    if get(g:, 'corporate_safe_no_local_state', 0)
        autocmd BufNewFile,BufRead,BufEnter * setlocal noswapfile
    endif
augroup END

if !get(g:, 'corporate_safe_no_local_state', 0)
    if !empty(s:backup_dir)
        let &backupdir = s:backup_dir . '//'
    endif
    if !empty(s:swap_dir)
        let &directory = s:swap_dir . '//'
    endif
    if !empty(s:undo_dir)
        let &undodir = s:undo_dir . '//'
    endif
endif
