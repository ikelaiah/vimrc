" ==========================================================
" Corporate-Safe Vim Configuration
" Plugin-free stock Vim: no additional plugins or external tools
" ==========================================================

set nocompatible
if v:version < 802 || !has('quickfix') || !has('mksession') || !has('find_in_path') || !has('persistent_undo')
    echoerr 'Corporate-Safe Vim requires Vim 8.2+ with +quickfix, +mksession, +find_in_path and +persistent_undo.'
    finish
endif
if has('multi_byte')
    set encoding=utf-8
    set fileencodings=utf-8,default,latin1
endif
let g:corporate_safe_vim_version = '@VERSION@'
let s:distribution_path = expand('<sfile>:p')
