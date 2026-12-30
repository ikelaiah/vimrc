" Notes outlive the shorter trail, but never evict another finding.
let s:notebooks = {}

function! s:NoteLimit() abort
    let l:limit = get(g:, 'corporate_safe_notebook_limit', 100)
    return s:active_profile ==# 'private' || type(l:limit) != v:t_number ? 0 : min([1000, l:limit])
endfunction

" Lazily open one data file per startup project. Never source notebook data.
let s:note_stores = {}

function! s:NoteFile() abort
    if get(g:, 'corporate_safe_notebook_persist', 0) isnot 1 || g:corporate_safe_no_local_state
                \ || s:NoteLimit() <= 0 || empty(s:session_dir) || !exists('*json_encode')
                \ || !exists('*json_decode') || !exists('*sha256')
        return ''
    endif
    let l:file = s:session_dir . '/' . s:SessionKey(s:ProjectRoot()) . '.notebook.json'
    return s:InsideProject(l:file) || s:NormalizePath(s:session_dir) ==# s:ProjectRoot() ? '' : l:file
endfunction

function! s:ValidNote(item) abort
    return type(a:item) == v:t_dict && len(a:item) == 5
                \ && type(a:item.path) == v:t_string && a:item.path !~# '[[:cntrl:]]'
                \ && stridx(a:item.path, substitute(s:ProjectRoot(), '/$', '', '') . '/') == 0
                \ && a:item.path !~# '/\.\.\?/' && s:NormalizePath(a:item.path) ==# a:item.path
                \ && type(a:item.line) == v:t_number && a:item.line > 0 && a:item.line < 2147483647
                \ && type(a:item.col) == v:t_number && a:item.col > 0 && a:item.col < 2147483647
                \ && type(a:item.text) == v:t_string && !empty(a:item.text)
                \ && strlen(a:item.text) <= 2048 && a:item.text !~# '[[:cntrl:]]'
                \ && type(a:item.stamp) == v:t_string && a:item.stamp =~# '^\%([a-f0-9]\{64}\)\?$'
endfunction

function! s:LoadNotes(root) abort
    let l:file = s:NoteFile()
    if empty(l:file)
        return []
    endif
    let l:raw = []
    let l:notes = []
    try
        if !empty(getftype(l:file))
            if getftype(l:file) !=# 'file' || getfsize(l:file) < 0 || getfsize(l:file) > 4194304
                throw 'Invalid notebook file'
            endif
            let l:raw = readfile(l:file)
            let l:data = json_decode(join(l:raw, "\n"))
            if type(l:data) != v:t_dict || type(l:data.root) != v:t_string || l:data.root !=# a:root
                        \ || l:data.version isnot 1
                        \ || type(l:data.notes) != v:t_list || len(l:data.notes) > 1000
                throw 'Wrong project or format'
            endif
            for l:item in l:data.notes
                if !s:ValidNote(l:item)
                    throw 'Invalid note'
                endif
                call add(l:notes, l:item)
            endfor
        endif
        let s:note_stores[a:root] = {'file': l:file, 'raw': l:raw}
        return l:notes
    catch
        echom 'Cannot read notebook. Existing file preserved. Using memory only.'
        return []
    endtry
endfunction

function! s:SaveNotes() abort
    let l:root = s:ProjectRoot()
    let l:store = get(s:note_stores, l:root, {})
    if empty(l:store) || l:store.file !=# s:NoteFile()
        if get(g:, 'corporate_safe_notebook_persist', 0)
            echom 'Notebook changes are in memory only'
        endif
        return
    endif
    let l:file = l:store.file
    let l:pending = l:file . '.' . getpid() . '.tmp'
    let l:created = 0
    try
        if empty(l:store.raw) ? !empty(getftype(l:file)) :
                    \ (getftype(l:file) !=# 'file' || getfsize(l:file) > 4194304 || readfile(l:file) !=# l:store.raw)
            throw 'Notebook changed on disk'
        endif
        if empty(s:Notes())
            if !empty(l:store.raw) && delete(l:file) != 0
                throw 'Cannot delete notebook'
            endif
            let l:store.raw = []
            return
        endif
        let l:data = json_encode({'version': 1, 'root': l:root, 'notes': s:Notes()})
        if strlen(l:data) >= 4194304 || !empty(getftype(l:pending))
            throw 'Cannot create notebook'
        endif
        call writefile([], l:pending)
        let l:created = 1
        if has('unix') && !setfperm(l:pending, 'rw-------')
            throw 'Cannot restrict notebook permissions'
        endif
        if writefile([l:data], l:pending) || rename(l:pending, l:file)
            throw 'Cannot replace notebook'
        endif
        let l:created = 0
        let l:store.raw = [l:data]
    catch
        echom 'Notebook save failed or file changed. Export your in-memory findings.'
    finally
        if l:created
            call delete(l:pending)
        endif
    endtry
endfunction

" Verify saved content on demand. Keep only a digest, never a source excerpt.
function! s:NoteStamp(path) abort
    let l:size = getfsize(a:path)
    if !exists('*sha256') || l:size < 0 || l:size > 1048576 || !filereadable(a:path)
                \ || getftype(a:path) !=# 'file' || !s:InsideProject(a:path)
        return ''
    endif
    try
        return sha256(string(readfile(a:path, 'b')))
    catch
        return ''
    endtry
endfunction

function! s:NoteStatus(item, cache) abort
    let l:path = a:item.path
    if !s:InsideProject(l:path) || getftype(l:path) ==# 'link'
        return 'UNKNOWN'
    endif
    if empty(getftype(l:path))
        return 'MISSING'
    endif
    if getbufvar(bufnr(l:path), '&modified', 0)
        return 'CHANGED'
    endif
    if empty(a:item.stamp)
        return 'UNKNOWN'
    endif
    if !has_key(a:cache, l:path)
        let a:cache[l:path] = s:NoteStamp(l:path)
    endif
    let l:stamp = a:cache[l:path]
    return empty(l:stamp) ? 'UNKNOWN' : l:stamp ==# a:item.stamp ? 'OK' : 'CHANGED'
endfunction

function! s:NoteReady(note) abort
    if s:NoteLimit() <= 0 || index(s:Notes(), a:note) < 0 || s:NoteStatus(a:note, {}) !=# 'OK'
        echo 'Location unavailable or changed. Verify the source and annotate again.'
        return 0
    endif
    return 1
endfunction

function! s:ExportNotes() abort
    if s:NoteLimit() <= 0 || empty(s:Notes())
        echo 'No findings available'
        return
    endif
    let l:report = ['# Investigation', '', '## Findings']
    let l:number = 0
    let l:cache = {}
    let l:start = strlen(substitute(s:ProjectRoot(), '/$', '', '') . '/')
    for l:note in s:Notes()
        let l:number += 1
        " Indent user data as Markdown code, including markup-like filenames.
        call extend(l:report, ['', '### Finding ' . l:number . ' [' . s:NoteStatus(l:note, l:cache) . ']',
                    \ '', printf('    %s:%d:%d', strpart(l:note.path, l:start), l:note.line, l:note.col),
                    \ '    ' . l:note.text])
    endfor
    call extend(l:report, ['', '## Follow-up', ''])
    call s:DraftMarkdown(l:report)
endfunction

function! s:DraftMarkdown(lines) abort
    botright new
    setlocal bufhidden=wipe noswapfile noundofile nobuflisted nomodeline undolevels=-1
    setlocal filetype=markdown
    call setline(1, a:lines)
    setlocal nomodified undolevels<
    echo 'Review all findings. Use :write path.md to save or :q to discard.'
endfunction

function! s:ClearNotes() abort
    if s:NoteLimit() <= 0
        return
    endif
    call filter(s:Notes(), '0')
    call s:SaveNotes()
    call s:RefreshWorkspace()
    if get(b:, 'notebook', 0)
        call s:HidePreview()
        close
    endif
endfunction

command! CorporateSafeExportNotebook call <SID>ExportNotes()
command! -bang CorporateSafeClearNotebook if <bang>0 | call <SID>ClearNotes() | else | echo 'Use :CorporateSafeClearNotebook! to delete this project notebook' | endif

function! s:Notes() abort
    let l:root = s:ProjectRoot()
    if !has_key(s:notebooks, l:root)
        let s:notebooks[l:root] = s:LoadNotes(l:root)
    endif
    return s:notebooks[l:root]
endfunction

function! s:FindNote(location) abort
    let l:path = s:NormalizePath(a:location.path)
    for l:item in s:Notes()
        if l:item.path ==# l:path && l:item.line == a:location.line && l:item.col == a:location.col
            return l:item
        endif
    endfor
    return {}
endfunction

function! s:NoteSuffix(location) abort
    if s:NoteLimit() <= 0
        return ''
    endif
    let l:note = s:FindNote(a:location)
    return empty(l:note) ? '' : '  ' . l:note.text
endfunction

function! s:NotePrompt(default) abort
    let l:before = histnr('input')
    try
        let l:text = trim(input('Finding: ', a:default))
        if l:text =~# '[[:cntrl:]]' || strlen(l:text) > 2048
            echo 'Enter a single line of up to 2048 bytes. No changes made.'
            return ''
        endif
        return l:text
    catch /^Vim:Interrupt$/
        return ''
    finally
        " A note should not end up in viminfo's input history.
        if histnr('input') > l:before
            call histdel('input', -1)
        endif
    endtry
endfunction

function! s:Annotate() abort
    if s:NoteLimit() <= 0
        echo 'Notebook disabled'
        return
    endif
    let l:path = expand('%:p')
    if !empty(&buftype) || getftype(l:path) !=# 'file' || !s:InsideProject(l:path)
                \ || l:path =~# '[[:cntrl:]]'
        echo 'Choose a saved file inside the project'
        return
    endif
    let l:location = {'path': s:NormalizePath(l:path), 'line': line('.'), 'col': col('.')}
    let l:note = s:FindNote(l:location)
    if empty(l:note) && len(s:Notes()) >= s:NoteLimit()
        echo 'Notebook full. Remove a finding first.'
        return
    endif
    let l:text = s:NotePrompt(get(l:note, 'text', ''))
    if empty(l:text)
        return
    endif
    if empty(l:note)
        let l:note = l:location
        call add(s:Notes(), l:note)
    endif
    let l:note.text = l:text
    let l:note.stamp = &modified ? '' : s:NoteStamp(l:note.path)
    if s:TrailLimit() > 0
        call s:PinLocation()
    endif
    echo 'Finding recorded in Space PN'
    call s:SaveNotes()
endfunction

function! s:NoteRows() abort
    let l:rows = []
    let l:cache = {}
    let l:start = strlen(substitute(s:ProjectRoot(), '/$', '', '') . '/')
    for l:item in s:Notes()
        let l:label = printf('[%s] %s:%d:%d  %s', s:NoteStatus(l:item, l:cache), strpart(l:item.path, l:start), l:item.line, l:item.col, l:item.text)
        call add(l:rows, {'note': l:item, 'label': l:label, 'path': l:item.path,
                    \ 'lnum': l:item.line, 'col': l:item.col, 'width': 1})
    endfor
    return l:rows
endfunction

function! s:ChangeNote(drop) abort
    let l:row = line('.') < 3 ? {} : get(b:project_rows, line('.') - 3, {})
    if empty(l:row) || s:NoteLimit() <= 0
        return
    endif
    let l:notes = s:Notes()
    let l:i = index(l:notes, l:row.note)
    if l:i < 0
        echo 'Reopen the notebook'
        return
    endif
    if a:drop
        call remove(l:notes, l:i)
    else
        let l:text = s:NotePrompt(l:row.note.text)
        if empty(l:text)
            return
        endif
        let l:notes[l:i].text = l:text
    endif
    call s:SaveNotes()
    call s:RefreshWorkspace()
    if empty(l:notes)
        call s:HidePreview()
        close
        return
    endif
    let l:pos = line('.')
    let b:all_rows = s:NoteRows()
    call s:FilterRows(b:picker_query)
    call cursor(min([l:pos, line('$')]), 1)
    call s:UpdatePreview()
endfunction

function! s:Notebook() abort
    if s:NoteLimit() <= 0
        echo 'Notebook disabled'
        return
    endif
    let l:rows = s:NoteRows()
    if empty(l:rows)
        echo 'Use Space Pn in a source file to record a finding'
        return
    endif
    call s:ProjectList('Investigation notebook', l:rows)
    let b:notebook = 1
    nnoremap <silent> <buffer> x :CorporateSafeExportNotebook<CR>
    setlocal wrap nomodeline nolist
    let b:analysis_hint = 'Enter open  p preview  e edit  d delete  x export  f filter  r reset  q close'
    call s:FilterRows('')
    nnoremap <silent> <buffer> e :call <SID>ChangeNote(0)<CR>
    nnoremap <silent> <buffer> d :call <SID>ChangeNote(1)<CR>
endfunction

command! CorporateSafeNote call <SID>Annotate()
command! CorporateSafeNotebook call <SID>Notebook()
