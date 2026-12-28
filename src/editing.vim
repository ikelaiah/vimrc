" ----------------------------------------------------------
" Performance
" ----------------------------------------------------------
set updatetime=300
set synmaxcol=240
set hidden
let &timeoutlen = get(g:, 'corporate_safe_timeoutlen', 900)

" ----------------------------------------------------------
" Indentation
" ----------------------------------------------------------
set expandtab
set tabstop=4
set shiftwidth=4
set softtabstop=4

set autoindent
set nrformats-=octal
set formatoptions-=o

augroup FileTypeSettings
    autocmd!
    autocmd FileType * setlocal formatoptions-=o
    autocmd FileType javascript,javascriptreact,typescript,typescriptreact,css,scss,sass,less,html,xml,json,yaml,toml,lua,vue,svelte setlocal tabstop=2 shiftwidth=2 softtabstop=2
    autocmd FileType markdown setlocal wrap linebreak colorcolumn=0
    autocmd FileType help setlocal colorcolumn=0 nolist
    autocmd FileType make setlocal noexpandtab
    autocmd FileType go setlocal noexpandtab tabstop=4 shiftwidth=4 softtabstop=0
    autocmd FileType * call s:ApplyFileStyle()
augroup END

" ----------------------------------------------------------
" Clipboard
" ----------------------------------------------------------
function! s:ClipboardAvailable() abort
    if !has('clipboard')
        return 0
    endif
    return has('gui_running') || has('win32') || has('mac') || !empty($DISPLAY)
                \ || (has('wayland_clipboard') && !empty($WAYLAND_DISPLAY))
endfunction

if s:active_profile ==# "private" && exists("&clipboard")
    set clipboard=
endif
if s:ClipboardAvailable()
    if get(g:, 'corporate_safe_auto_clipboard', 0)
        let &clipboard = has('unnamedplus') ? 'unnamed,unnamedplus' : 'unnamed'
    endif
endif

" ----------------------------------------------------------
" Whitespace visibility
" ----------------------------------------------------------
set nolist
set listchars=tab:»·,trail:·,nbsp:␣

" ----------------------------------------------------------
" Manual cleanup
" ----------------------------------------------------------
function! s:TrimTrailingWhitespace() abort
    if &modifiable == 0 || &readonly
        echohl WarningMsg
        echom 'Trailing whitespace not trimmed: buffer is not editable.'
        echohl None
        return
    endif
    let l:view = winsaveview()
    let l:changedtick = b:changedtick
    try
        keepjumps keeppatterns %s/\s\+$//e
    catch
        call winrestview(l:view)
        echohl ErrorMsg
        echom 'Trailing whitespace trim failed: ' . v:exception
        echohl None
        return
    endtry
    call winrestview(l:view)
    if b:changedtick == l:changedtick
        echom 'No trailing whitespace found.'
    else
        echom 'Trailing whitespace trimmed.'
    endif
endfunction

command! CorporateSafeTrimWhitespace call <SID>TrimTrailingWhitespace()

" ----------------------------------------------------------
" Yank highlight and wrap
" ----------------------------------------------------------
let s:yank_match_id = -1

function! s:ClearYankHighlight(timer) abort
    if s:yank_match_id != -1
        silent! call matchdelete(s:yank_match_id)
        let s:yank_match_id = -1
    endif
endfunction

function! s:HighlightYank() abort
    if !exists('*matchaddpos') || !exists('*timer_start')
        return
    endif
    if s:yank_match_id != -1
        silent! call matchdelete(s:yank_match_id)
        let s:yank_match_id = -1
    endif
    let l:start = getpos("'[")
    let l:end = getpos("']")
    if l:start[1] <= 0 || l:end[1] <= 0
        return
    endif
    let l:positions = []
    let l:last_line = min([l:end[1], l:start[1] + 80])
    for l:lnum in range(l:start[1], l:last_line)
        if l:lnum == l:start[1] && l:lnum == l:end[1]
            call add(l:positions, [l:lnum, l:start[2], max([1, l:end[2] - l:start[2] + 1])])
        elseif l:lnum == l:start[1]
            call add(l:positions, [l:lnum, l:start[2]])
        elseif l:lnum == l:end[1]
            call add(l:positions, [l:lnum, 1, max([1, l:end[2]])])
        else
            call add(l:positions, [l:lnum])
        endif
    endfor
    if !empty(l:positions)
        let s:yank_match_id = matchaddpos('IncSearch', l:positions, 10)
        call timer_start(180, function('<SID>ClearYankHighlight'))
    endif
endfunction

augroup HighlightYank
    autocmd!
    if exists('##TextYankPost')
        autocmd TextYankPost * silent! call s:HighlightYank()
    endif
augroup END
