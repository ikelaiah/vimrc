function! s:MappingLines() abort
    let l:lines = []
    for l:topic in s:help_topics
        call extend(l:lines, s:help_pages[l:topic] + [''])
    endfor
    return l:lines
endfunction

function! s:ShowHelp(topic) abort
    if !get(b:, 'corporate_safe_help', 0)
        botright new
        setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
        let b:corporate_safe_help = 1
    endif
    setlocal modifiable
    silent %delete _
    call setline(1, ['Corporate-Safe Vim Cheatsheet ' . g:corporate_safe_vim_version,
        \ 's searches shortcuts    q closes help    Space ? returns to the index', ''] + s:help_pages[a:topic])
    normal! gg
    nnoremap <buffer> s :CorporateSafeShortcuts<CR>
    nnoremap <buffer> q :close<CR>
    setlocal nomodifiable nomodified
endfunction
