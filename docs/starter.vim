" Personal startup file. Keep this file when updating the distribution.
set noexrc nomodeline
let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', 'default')
" Add preferences here, before the loader.
" let g:corporate_safe_filetypes = {'python': {'indent': 4, 'column': 88}}

" Load only the fixed, user-controlled home path. Never search the project.
let s:home = expand('~')
if s:home !~# '^/' && s:home !~# '^\a:[/\\]' && s:home !~# '^\\\\'
    echoerr 'Corporate-Safe Vim needs an absolute home directory. Check :echo expand("~")'
    finish
endif
let s:config = s:home . '/.vim/corporate-safe.vim'
if !filereadable(s:config)
    echoerr 'Install the standalone vimrc at ' . s:config . ' and restart Vim.'
    finish
endif
let g:corporate_safe_separate_preferences = 1
execute 'source ' . fnameescape(s:config)
