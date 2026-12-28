let s:initial.profile = s:active_profile
let s:draft = copy(s:initial)
let s:styles = deepcopy(s:file_styles)

function! s:DraftValue(key, fallback) abort
    let l:preset = s:profiles[s:draft.profile][1]
    if s:draft.profile ==# 'private' && has_key(l:preset, a:key)
        return l:preset[a:key]
    endif
    return get(s:draft, a:key, get(l:preset, a:key, a:fallback))
endfunction

function! s:DraftLines(ft, compare) abort
    let l:lines = [a:compare ? 'Draft compared with factory defaults' : 'Preferences draft   Apply by exporting and restarting',
                \ a:compare ? 'Setting                  Draft      Factory' : 'Enter edit   x inherit   d compare   e export   q close']
    let l:style = get(s:styles, a:ft, {})
    let l:i = 0
    for [l:key, l:title, l:base, l:allowed] in s:pref_specs
        if l:i >= s:global_count && empty(a:ft)
            break
        endif
        let l:label = l:i < s:global_count ? l:title : a:ft . ' ' . l:title
        let l:value = l:i < s:global_count ? s:DraftValue(l:key, l:base) : get(l:style, l:key, l:base)
        call add(l:lines, printf('%-24s %-10s %s', l:label, l:value, a:compare ? l:base : ''))
        let l:i += 1
    endfor
    call add(l:lines, '0 = off, 1 = on. Zero search and picker limits mean unlimited.')
    if empty(a:ft)
        call add(l:lines, 'Open a file with a known filetype to edit indentation and wrapping.')
    endif
    if s:draft.profile ==# 'private' || s:DraftValue('no_local_state', 0)
        call add(l:lines, 'Local state disabled. No crash recovery or automatic sessions.')
    endif
    return l:lines
endfunction

function! s:EditDraft(clear) abort
    let l:i = line('.') - 3
    if l:i < 0 || l:i >= len(s:pref_specs) || (l:i >= s:global_count && empty(b:pref_ft))
        return
    endif
    let [l:key, l:title, l:base, l:allowed] = s:pref_specs[l:i]
    if s:draft.profile ==# 'private' && has_key(s:profiles.private[1], l:key)
        echo 'Locked by private profile'
        return
    endif
    let l:target = l:i < s:global_count ? s:draft : get(s:styles, b:pref_ft, {})
    if a:clear
        if l:key ==# 'profile'
            let s:draft.profile = 'default'
        elseif has_key(l:target, l:key)
            call remove(l:target, l:key)
        endif
    else
        let l:choice = input(l:title . ' (' . join(l:allowed, l:key ==# 'profile' ? '/' : '-') . '): ')
        if empty(l:choice)
            return
        endif
        if l:key ==# 'profile' && index(s:profile_names, l:choice) >= 0
            let s:draft.profile = l:choice
        elseif l:key !=# 'profile' && l:choice =~# '^\d\{1,8}$'
                    \ && str2nr(l:choice) >= l:allowed[0] && str2nr(l:choice) <= l:allowed[1]
            let l:target[l:key] = str2nr(l:choice)
        else
            echo 'Invalid preference. Draft unchanged.'
            return
        endif
    endif
    if l:i >= s:global_count
        if empty(l:target) && has_key(s:styles, b:pref_ft)
            call remove(s:styles, b:pref_ft)
        elseif !empty(l:target)
            let s:styles[b:pref_ft] = l:target
        endif
    endif
    setlocal noreadonly modifiable
    silent %delete _
    call setline(1, s:DraftLines(b:pref_ft, 0))
    setlocal nomodifiable nomodified readonly
    call cursor(l:i + 3, 1)
endfunction

function! s:Preferences(compare) abort
    let l:ft = get(b:, 'pref_ft', &filetype)
    if l:ft !~# '^[a-zA-Z0-9_.+-]\+$' || (!exists('b:pref_ft') && !empty(&buftype))
        let l:ft = ''
    endif
    let l:name = a:compare ? 'Defaults' : 'Configure'
    call s:ShowLegacyScratch('Corporate-Safe-' . l:name, s:DraftLines(l:ft, a:compare))
    let b:pref_ft = l:ft
    call cursor(3, 1)
    if !a:compare
        nnoremap <buffer> <CR> :call <SID>EditDraft(0)<CR>
        nnoremap <buffer> x :call <SID>EditDraft(1)<CR>
        nnoremap <buffer> d :CorporateSafeDefaults<CR>
        nnoremap <buffer> e :CorporateSafeExport<CR>
    endif
endfunction

function! s:SaveDraft() abort
    let l:path = input('New preferences file (empty cancels): ', '', 'file')
    if empty(l:path)
        return
    endif
    let l:path = fnamemodify(l:path, ':p')
    if !empty(getftype(l:path)) || l:path =~# '[[:cntrl:]]'
        echo 'Choose a new file. Existing files are protected.'
        return
    endif
    try
        execute 'noautocmd write ' . fnameescape(l:path)
    catch
        echo 'Could not save preferences: ' . v:exception
    endtry
endfunction

function! s:ExportPreferences() abort
    let l:lines = ['" Personal preferences. Merge before the starter loader and restart.',
                \ '" Press s to save a new snippet or q to close. Review before use.',
                \ "let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', " . string(s:draft.profile) . ')']
    for l:key in sort(keys(s:draft))
        if l:key !=# 'profile' && !(s:draft.profile ==# 'private' && has_key(s:profiles.private[1], l:key))
            call add(l:lines, 'let g:corporate_safe_' . l:key . ' = ' . s:draft[l:key])
        endif
    endfor
    if !empty(s:styles)
        call add(l:lines, 'let g:corporate_safe_filetypes = {')
        for l:ft in sort(keys(s:styles))
            call add(l:lines, '      \ ' . string(l:ft) . ': ' . string(s:styles[l:ft]) . ',')
        endfor
        call add(l:lines, '      \ }')
    endif
    if !empty(s:profile_warnings)
        call insert(l:lines, '" Some preferences were skipped. Check :CorporateSafeSettings', 2)
    endif
    call s:ShowLegacyScratch('Corporate-Safe-Export', l:lines)
    nnoremap <buffer> s :call <SID>SaveDraft()<CR>
endfunction

command! CorporateSafeConfigure call <SID>Preferences(0)
command! CorporateSafeDefaults call <SID>Preferences(1)
command! CorporateSafeExport call <SID>ExportPreferences()
