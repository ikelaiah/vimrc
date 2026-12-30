" Only these built-in actions can run. Never read a project playbook file.
let s:steps = {
            \ 'overview': ['Identify the README and build files', 'CorporateSafeOverview'],
            \ 'entry': ['Open a likely entry point', 'CorporateSafeEntryPoints'],
            \ 'map': ['Follow an import from this file', 'CorporateSafeMap'],
            \ 'symbols': ['Open a definition worth tracing', 'CorporateSafeSymbols'],
            \ 'calls': ['Trace the name under the cursor', 'CorporateSafeHierarchy'],
            \ 'sql': ['Compare database reads and writes', 'CorporateSafeSQL'],
            \ 'tests': ['Inspect possible tests for this file', 'CorporateSafeTests'],
            \ 'maintenance': ['Choose a maintenance marker', 'CorporateSafeMaintenance'],
            \ 'impact': ['Review impact for the name under the cursor', 'CorporateSafeImpact'],
            \ 'review': ['Review tracked working changes', 'CorporateSafeReview'],
            \ 'staged': ['Check the staged snapshot', 'CorporateSafeReviewStaged'],
            \ 'note': ['Record a finding on this line', 'CorporateSafeNote'],
            \ 'report': ['Draft a report from project notes', 'CorporateSafeExportNotebook']}

function! s:PlaybookCatalog() abort
    let l:books = {'First day': ['overview','entry','map','symbols','tests'],
                \ 'Trace a bug': ['symbols','calls','sql','tests','impact'],
                \ 'Review a change': ['review','tests','staged'],
                \ 'Maintenance handoff': ['maintenance','map','tests']}
    if s:NoteLimit() > 0
        call extend(l:books['Maintenance handoff'], ['note','report'])
    endif
    let l:custom = get(g:, 'corporate_safe_playbooks', {})
    if type(l:custom) == v:t_dict
        for [l:name,l:ids] in items(l:custom)
            if type(l:ids) != v:t_list || empty(l:ids) || len(l:ids) > 32
                        \ || l:name =~# '[[:cntrl:]]' || empty(trim(l:name)) || strlen(l:name) > 60
                        \ || has_key(l:books,l:name)
                continue
            endif
            let l:valid = 1
            for l:id in l:ids
                if type(l:id) != v:t_string || !has_key(s:steps,l:id)
                            \ || (s:NoteLimit() <= 0 && index(['note','report'],l:id) >= 0)
                    let l:valid = 0
                    break
                endif
            endfor
            if l:valid
                let l:books[l:name] = copy(l:ids)
            endif
        endfor
    endif
    return l:books
endfunction

function! s:PlaybookDraw() abort
    let l:state = t:corporate_safe_playbook
    let b:all_rows = []
    if empty(l:state.active)
        let b:list_title = 'Choose a playbook'
        let b:analysis_hint = 'Enter choose  f filter  q close'
        for l:name in sort(keys(l:state.books))
            let l:total = len(l:state.books[l:name])
            let l:done = len(get(l:state.marks, l:name, {}))
            call add(b:all_rows, {'book':l:name,'label':printf('%s  %d/%d', l:name,l:done,l:total)})
        endfor
    else
        let l:name = l:state.active
        let l:done = l:state.marks[l:name]
        let b:list_title = printf('%s  %d/%d complete', l:name, len(l:done), len(l:state.books[l:name]))
        let b:analysis_hint = 'Enter run  x toggle  b playbooks  R restart  f filter  q close'
        for l:id in l:state.books[l:name]
            let l:i = len(b:all_rows)
            let l:label = printf('[%s] %d  %s', has_key(l:done,l:i) ? 'x' : ' ', l:i+1, s:steps[l:id][0])
            call add(b:all_rows, {'step':l:i, 'id':l:id, 'label':l:label})
        endfor
    endif
    call s:FilterRows('')
    if !empty(l:state.active)
        call cursor(get(l:state.positions,l:state.active,0)+3, 1)
    endif
endfunction

function! s:PlaybookSelect(key) abort
    let l:row = line('.') < 3 ? {} : get(b:project_rows, line('.')-3, {})
    let l:state = t:corporate_safe_playbook
    let l:name = l:state.active
    if a:key ==# 'back'
        let l:state.active = ''
    elseif a:key ==# 'restart' && !empty(l:name)
        let l:state.marks[l:name] = {}
        let l:state.positions[l:name] = 0
    elseif empty(l:row)
        return
    elseif has_key(l:row, 'book')
        if a:key !=# 'open'
            return
        endif
        let l:state.active = l:row.book
        let l:state.marks[l:row.book] = get(l:state.marks,l:row.book,{})
    elseif a:key ==# 'toggle'
        let l:marks = l:state.marks[l:name]
        if has_key(l:marks,l:row.step)
            call remove(l:marks,l:row.step)
        else
            let l:marks[l:row.step] = 1
        endif
        let l:state.positions[l:name] = min([l:row.step+1,len(l:state.books[l:name])-1])
    elseif a:key ==# 'open'
        let l:state.positions[l:name] = l:row.step
        let l:origin = b:picker_origin
        close
        if win_gotoid(l:origin) && empty(&buftype)
            execute s:steps[l:row.id][1]
        endif
        return
    endif
    call s:PlaybookDraw()
endfunction

function! s:Playbooks() abort
    if !empty(&buftype)
        echo 'Open playbooks from a source window'
        return
    endif
    if !exists('t:corporate_safe_playbook') || t:corporate_safe_playbook.root !=# s:ProjectRoot()
        let t:corporate_safe_playbook = {'root':s:ProjectRoot(),'books':s:PlaybookCatalog(),'marks':{},'positions':{},'active':''}
    endif
    call s:ProjectList('Playbooks', [{'label':'Choose'}])
    setlocal wrap nolist
    nnoremap <silent> <buffer> <CR> :call <SID>PlaybookSelect('open')<CR>
    nnoremap <silent> <buffer> x :call <SID>PlaybookSelect('toggle')<CR>
    nnoremap <silent> <buffer> b :call <SID>PlaybookSelect('back')<CR>
    nnoremap <silent> <buffer> R :call <SID>PlaybookSelect('restart')<CR>
    call s:PlaybookDraw()
endfunction

command! CorporateSafePlaybooks call <SID>Playbooks()
