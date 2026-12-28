let g:corporate_safe_auto_sessions = get(g:, 'corporate_safe_auto_sessions', 1)
let g:corporate_safe_deep_find = get(g:, 'corporate_safe_deep_find', 1)
let g:corporate_safe_search_glob = get(g:, 'corporate_safe_search_glob', '**/*')
let g:corporate_safe_legacy_glob = get(g:, 'corporate_safe_legacy_glob', get(g:, 'corporate_safe_search_glob', '**/*'))
let g:corporate_safe_no_local_state = get(g:, 'corporate_safe_no_local_state', 0)
let g:corporate_safe_auto_clipboard = get(g:, 'corporate_safe_auto_clipboard', 0)
let g:corporate_safe_large_file_bytes = get(g:, 'corporate_safe_large_file_bytes', 2097152)
filetype plugin indent on
syntax on

" ----------------------------------------------------------
" Leader key (must be set before any mappings)
" ----------------------------------------------------------
let mapleader=" "

" ----------------------------------------------------------
" File trust safety
" ----------------------------------------------------------
set noexrc
set nomodeline
set modelines=0

" ==========================================================
" Ensure vim directories exist
" ==========================================================

function! s:EnsureDir(path) abort
    if !isdirectory(a:path)
        try
            call mkdir(a:path, 'p')
        catch
            " Check again in case another Vim created the directory.
        endtry
    endif
    if filewritable(a:path) == 2
        return a:path
    endif
    echohl WarningMsg
    echom 'Vim directory unavailable or read-only: ' . a:path
    echohl None
    return ''
endfunction

if has('win32') || has('win64')
    let s:state_root = $HOME . '/vimfiles'
else
    let s:state_root = $HOME . '/.vim'
endif

if get(g:, 'corporate_safe_no_local_state', 0)
    let s:backup_dir = ''
    let s:undo_dir = ''
    let s:swap_dir = ''
    let s:session_dir = ''
else
    let s:backup_dir = s:EnsureDir(s:state_root . '/backup')
    let s:undo_dir = s:EnsureDir(s:state_root . '/undo')
    let s:swap_dir = s:EnsureDir(s:state_root . '/swap')
    let s:session_dir = s:EnsureDir(s:state_root . '/sessions')
endif
