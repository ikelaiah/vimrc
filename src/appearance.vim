" ----------------------------------------------------------
" Truecolor if supported
" ----------------------------------------------------------
let s:ssh = !empty($SSH_CONNECTION) || !empty($SSH_TTY) || !empty($SSH_CLIENT)
let s:rgb = $COLORTERM =~? '^\%(truecolor\|24bit\)$' || $TERM =~? '-direct$'
            \ || (!s:ssh && !empty($WT_SESSION))
let s:want_rgb = get(g:, 'corporate_safe_truecolor', s:rgb)
if exists('&termguicolors') && !has('gui_running')
    silent! let &termguicolors = s:want_rgb
endif

" ----------------------------------------------------------
" Theme fallback
" ----------------------------------------------------------
set background=dark
silent! colorscheme gruvbox
if !exists('g:colors_name') || g:colors_name !=# "gruvbox"
    silent! colorscheme desert
endif

" ----------------------------------------------------------
" Reduce message noise
" ----------------------------------------------------------
set shortmess+=F
set shortmess+=I

" ----------------------------------------------------------
" Interface
" ----------------------------------------------------------
set number
set norelativenumber
set cursorline
if exists('&signcolumn')
    set signcolumn=yes
endif

set backspace=indent,eol,start
set confirm
set nostartofline
if exists('&breakindent')
    set breakindent
endif
if exists('&virtualedit')
    set virtualedit=block
endif

set ruler
set showcmd
set showmode
set laststatus=2

set scrolloff=6
set sidescrolloff=6

set splitbelow
set splitright

set wildmenu
set wildmode=longest:full
set wildignorecase
set infercase
set completeopt=menuone,noinsert,noselect
set switchbuf=useopen

set colorcolumn=100

" ----------------------------------------------------------
" Searching
" ----------------------------------------------------------
set ignorecase
set smartcase
set incsearch
set hlsearch
set nowrapscan
if exists('&inccommand')
    set inccommand=nosplit
endif

" ----------------------------------------------------------
" Statusline
" ----------------------------------------------------------
function! s:StatuslineEncoding() abort
    return empty(&fileencoding) ? &encoding : &fileencoding
endfunction

execute 'set statusline=%f\ %m%r\ [%Y]\ %{'.expand('<SID>').'StatuslineEncoding()}\ %{&fileformat}\ %=%l:%c\ (%p%%)'
