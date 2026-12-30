" Notes outlive the shorter trail, but never evict another finding.
let s:notebooks = {}

function! s:NoteLimit() abort
    let l:limit = get(g:, 'corporate_safe_notebook_limit', 100)
    return s:active_profile ==# 'private' || type(l:limit) != v:t_number ? 0 : l:limit
endfunction

function! s:Notes() abort
    let l:root = s:ProjectRoot()
    if !has_key(s:notebooks, l:root)
        let s:notebooks[l:root] = []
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
    if s:TrailLimit() > 0
        call s:PinLocation()
    endif
    echo 'Finding recorded in Space PN'
endfunction

function! s:NoteRows() abort
    let l:rows = []
    let l:start = strlen(substitute(s:ProjectRoot(), '/$', '', '') . '/')
    for l:item in s:Notes()
        let l:label = printf('%s:%d:%d  %s', strpart(l:item.path, l:start), l:item.line, l:item.col, l:item.text)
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
    setlocal wrap nomodeline nolist
    let b:analysis_hint = 'Enter open  p preview  e edit  d delete  f filter  r reset  q close'
    call s:FilterRows('')
    nnoremap <silent> <buffer> e :call <SID>ChangeNote(0)<CR>
    nnoremap <silent> <buffer> d :call <SID>ChangeNote(1)<CR>
endfunction

command! CorporateSafeNote call <SID>Annotate()
command! CorporateSafeNotebook call <SID>Notebook()
