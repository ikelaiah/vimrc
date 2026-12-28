" Project-scoped paths. No additional history file for recent files.
let s:pins = {}

function! s:InsideProject(path) abort
    return stridx(s:NormalizePath(a:path), substitute(s:ProjectRoot(), '/$', '', '') . '/') == 0
endfunction

function! s:PinStore() abort
    if g:corporate_safe_no_local_state || !get(g:, 'corporate_safe_persist_favourites', 1)
                \ || empty(s:session_dir) || !exists('*json_encode') || !exists('*json_decode')
        return ''
    endif
    return s:session_dir . '/' . s:SessionKey(s:ProjectRoot()) . '.favourites.json'
endfunction

function! s:Pins() abort
    let l:root = s:ProjectRoot()
    if !has_key(s:pins, l:root)
        let l:file = s:PinStore()
        let l:paths = []
        if !empty(l:file) && !empty(getftype(l:file))
            try
                if getftype(l:file) !=# 'file'
                    throw 'Unsafe favourites path'
                endif
                let l:data = json_decode(join(readfile(l:file), "\n"))
                if l:data.root !=# l:root || type(l:data.paths) != v:t_list
                    throw 'Wrong project'
                endif
                for l:path in l:data.paths
                    if type(l:path) != v:t_string || !s:InsideProject(l:path)
                        throw 'Invalid project path'
                    endif
                    call add(l:paths, l:path)
                endfor
            catch
                echom 'Cannot read favourites. Using memory only for this project.'
                let s:pins[l:root] = {'paths': [], 'file': ''}
                return s:pins[l:root]
            endtry
        endif
        let s:pins[l:root] = {'paths': l:paths, 'file': l:file}
    endif
    return s:pins[l:root]
endfunction

function! s:TogglePin() abort
    let l:picker = get(b:, 'favourite_list', 0)
    if l:picker
        if line('.') < 3 || line('.') - 3 >= len(b:project_rows)
            return
        endif
        let l:path = b:project_rows[line('.') - 3].path
    elseif &buftype ==# '' && !empty(expand('%:p')) && s:InsideProject(expand('%:p'))
        let l:path = s:NormalizePath(expand('%:p'))
    else
        echom 'Choose a file in the startup project'
        return
    endif
    let l:store = s:Pins()
    let l:i = index(l:store.paths, l:path)
    if l:i >= 0
        call remove(l:store.paths, l:i)
    elseif filereadable(l:path)
        call insert(l:store.paths, l:path)
    else
        echom 'Save this file before adding it'
        return
    endif
    let l:file = l:store.file
    if !empty(l:file) && l:file ==# s:PinStore()
        let l:tmp = l:file . '.' . getpid() . '.pending'
        try
            if !empty(getftype(l:tmp)) || index(['', 'file'], getftype(l:file)) < 0
                throw 'Invalid path'
            endif
            let l:data = json_encode({'root': s:ProjectRoot(), 'paths': l:store.paths})
            if writefile([l:data], l:tmp) || rename(l:tmp, l:file)
                throw 'Write failed'
            endif
        catch
            let l:store.file = ''
        endtry
    endif
    if l:picker
        call s:HidePreview()
        close
        call s:PersonalFiles(1)
    endif
    echom (l:i >= 0 ? 'Removed favourite' : 'Added favourite')
                \ . (empty(l:store.file) || empty(s:PinStore()) ? ' (memory only)' : '')
endfunction

function! s:PersonalFiles(pinned) abort
    let l:rows = []
    let l:seen = {}
    if a:pinned
        let l:paths = s:Pins().paths
    else
        let l:buffers = sort(getbufinfo({'buflisted': 1}), {a,b -> get(b,'lastused',0) - get(a,'lastused',0)})
        let l:paths = map(l:buffers, 'v:val.name') + (g:corporate_safe_no_local_state ? [] : v:oldfiles)
    endif
    for l:name in l:paths
        if empty(l:name) || !s:InsideProject(l:name)
            continue
        endif
        let l:path = s:NormalizePath(l:name)
        if has_key(l:seen, l:path)
            continue
        endif
        let l:seen[l:path] = 1
        let l:missing = !filereadable(l:path)
        if a:pinned || !l:missing
            let l:label = strpart(l:path, strlen(substitute(s:ProjectRoot(), '/$', '', '') . '/'))
            call add(l:rows, {'path': l:path, 'label': (l:missing ? '[missing] ' : '') . l:label})
        endif
    endfor
    call s:ProjectList(a:pinned ? 'Favourites (d removes)' : 'Recent project files', l:rows)
    if a:pinned && !empty(l:rows)
        let b:favourite_list = 1
        nnoremap <silent> <buffer> d :call <SID>TogglePin()<CR>
    endif
endfunction

command! CorporateSafeFavourite call <SID>TogglePin()
command! CorporateSafeFavourites call <SID>PersonalFiles(1)
command! CorporateSafeRecentFiles call <SID>PersonalFiles(0)
