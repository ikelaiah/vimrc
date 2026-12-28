" ----------------------------------------------------------
" Built-in project file search
" ----------------------------------------------------------
if get(g:, 'corporate_safe_deep_find', 1)
    let &path .= ',' . get(g:, 'corporate_safe_find_path', '**')
endif
set tags=./tags;,tags;

set wildignore+=*/node_modules/*
set wildignore+=*/dist/*
set wildignore+=*/build/*
set wildignore+=*/vendor/*
set wildignore+=*/.git/*
set wildignore+=*/.venv/*
set wildignore+=*/venv/*
set wildignore+=*/coverage/*
set wildignore+=*/.pytest_cache/*
set wildignore+=*/.mypy_cache/*
set wildignore+=*/.next/*
set wildignore+=*/target/*

" ----------------------------------------------------------
" Buffers
" ----------------------------------------------------------

function! s:ChangeToFileDir() abort
    let l:dir = expand('%:p:h')
    if empty(l:dir) || !isdirectory(l:dir)
        echo 'No file directory for current buffer'
        return
    endif
    execute 'lcd ' . fnameescape(l:dir)
    pwd
endfunction

" ----------------------------------------------------------
" Netrw (VSCode-style sidebar)
" ----------------------------------------------------------
let g:netrw_banner=0
let g:netrw_liststyle=3
let g:netrw_browse_split=0
let g:netrw_altv=1
let g:netrw_winsize=25
let g:netrw_sort_by = 'name'
let g:netrw_keepdir = 1

" Fix C-l conflict with netrw's refresh binding
augroup NetrwFix
    autocmd!
    autocmd FileType netrw noremap <buffer> <C-l> <C-w>l
augroup END
