" Resolve startup settings before recovery directories, mappings and sessions.
" Only the installed vimrc or an explicit --cmd can select a profile.
let s:profile_names = ['default', 'large', 'private', 'terminal']
let s:profiles = {
            \ 'default': ['Standard editing and recovery', {}],
            \ 'large': ['Bound project scans and disable deep :find',
            \   {'deep_find': 0, 'search_limit': 500, 'picker_limit': 2000, 'picker_batch_size': 200,
            \    'symbol_file_limit': 500, 'symbol_limit': 2000}],
            \ 'private': ['Disable local state and automatic clipboard sharing',
            \   {'no_local_state': 1, 'auto_sessions': 0, 'auto_clipboard': 0,
            \    'persist_favourites': 0, 'search_history_limit': 0,
            \    'investigation_history_limit': 0}],
            \ 'terminal': ['Use terminal colours and a longer mapping timeout',
            \   {'truecolor': 0, 'timeoutlen': 1200}]}
let s:profile_warnings = []
let s:profile_overrides = []

function! s:ProfileWarning(message) abort
    call add(s:profile_warnings, a:message)
    echohl WarningMsg
    echom 'Corporate-Safe Vim: ' . a:message
    echohl None
endfunction

function! s:SelectProfile() abort
    let l:name = get(g:, 'corporate_safe_profile', 'default')
    if type(l:name) != v:t_string || !has_key(s:profiles, l:name)
        call s:ProfileWarning('Unknown profile. Using default settings. Privacy is not guaranteed. Check :CorporateSafeProfiles.')
        let l:name = 'default'
    endif
    for [l:key, l:value] in items(s:profiles[l:name][1])
        let l:option = 'corporate_safe_' . l:key
        if has_key(g:, l:option) && l:name !=# 'private'
            if g:[l:option] !=# l:value
                call add(s:profile_overrides, l:key)
            endif
        else
            let g:[l:option] = l:value
        endif
    endfor
    return l:name
endfunction

" A session-only draft. Capture explicit options before profile defaults.
let s:pref_specs = [
            \ ['profile', 'Startup profile', 'default', s:profile_names],
            \ ['truecolor', 'True colour', 'auto', [0, 1]],
            \ ['search_limit', 'Search matches', 0, [0, 99999999]],
            \ ['picker_limit', 'Picker files', 0, [0, 99999999]],
            \ ['auto_sessions', 'Automatic sessions', 1, [0, 1]],
            \ ['timeoutlen', 'Timeout (ms)', 900, [1, 60000]],
            \ ['deep_find', 'Deep find', 1, [0, 1]],
            \ ['no_local_state', 'Disable local state', 0, [0, 1]],
            \ ['auto_clipboard', 'Automatic clipboard', 0, [0, 1]],
            \ ['picker_batch_size', 'Picker batch size', 0, [0, 100000]],
            \ ['indent', 'Indent width', 'inherit', [1, 16]],
            \ ['expandtab', 'Expand tabs', 'inherit', [0, 1]],
            \ ['wrap', 'Wrap lines', 'inherit', [0, 1]],
            \ ['column', 'Guide column', 'inherit', [0, 999]]]
let s:global_count = 10
let s:initial = {}
for s:spec in s:pref_specs[1 : s:global_count - 1]
    let s:key = 'corporate_safe_' . s:spec[0]
    if has_key(g:, s:key)
        let s:value = g:[s:key]
        if type(s:value) == v:t_number && s:value >= s:spec[3][0] && s:value <= s:spec[3][1]
            let s:initial[s:spec[0]] = s:value
        else
            call s:ProfileWarning('Outside editor range. Export omits ' . s:spec[0])
        endif
    endif
endfor
let s:active_profile = s:SelectProfile()

" Accept data only. Never execute option strings or read a project config.
function! s:FileStyles() abort
    let l:styles = get(g:, 'corporate_safe_filetypes', {})
    if type(l:styles) != v:t_dict
        call s:ProfileWarning('Filetype preferences must be a dictionary.')
        return {}
    endif
    let l:valid = {}
    let l:ranges = {'indent': [1, 16], 'expandtab': [0, 1], 'wrap': [0, 1], 'column': [0, 999]}
    for [l:ft, l:style] in items(l:styles)
        if l:ft !~# '^[a-zA-Z0-9_.+-]\+$' || type(l:style) != v:t_dict
            call s:ProfileWarning('Ignoring an invalid filetype preference.')
            continue
        endif
        for [l:key, l:value] in items(l:style)
            if !has_key(l:ranges, l:key) || type(l:value) != v:t_number
                        \ || l:value < l:ranges[l:key][0] || l:value > l:ranges[l:key][1]
                call s:ProfileWarning('Ignoring invalid setting for ' . l:ft . '. See the profile guide.')
                continue
            endif
            if !has_key(l:valid, l:ft)
                let l:valid[l:ft] = {}
            endif
            let l:valid[l:ft][l:key] = l:value
        endfor
    endfor
    return l:valid
endfunction

let s:file_styles = s:FileStyles()

function! s:SetIndent(width) abort
    let &l:tabstop = a:width
    let &l:shiftwidth = a:width
    let &l:softtabstop = &l:expandtab ? a:width : 0
endfunction

function! s:ApplyFileStyle() abort
    if !empty(&buftype) || !has_key(s:file_styles, &filetype)
        return
    endif
    let l:style = s:file_styles[&filetype]
    if has_key(l:style, 'expandtab')
        let &l:expandtab = l:style.expandtab
    endif
    if has_key(l:style, 'indent')
        call s:SetIndent(l:style.indent)
    endif
    if has_key(l:style, 'wrap')
        let &l:wrap = l:style.wrap
    endif
    if has_key(l:style, 'column')
        let &l:colorcolumn = l:style.column ? string(l:style.column) : ''
    endif
endfunction

function! s:IndentPrompt() abort
    if !empty(&buftype) || !&modifiable
        echo 'Choose an editable file buffer'
        return
    endif
    let l:width = input('Indent width for this buffer (1-16, empty cancels): ')
    if l:width =~# '^\%([1-9]\|1[0-6]\)$'
        call s:SetIndent(str2nr(l:width))
    elseif !empty(l:width)
        echo 'Expected an indent width from 1 to 16'
    endif
endfunction

function! s:ProfileList() abort
    let l:rows = []
    for l:name in s:profile_names
        let l:label = (s:active_profile ==# l:name ? '* ' : '  ') . printf('%-10s %s', l:name, s:profiles[l:name][0])
        call add(l:rows, {'profile': l:name, 'label': l:label})
    endfor
    call s:ProjectList('Startup profiles   * active   Enter shows setup', l:rows)
endfunction

function! s:ProfileDetail(name) abort
    let l:profile = s:profiles[a:name]
    let l:lines = ['Startup profile   ' . a:name, l:profile[0], '', 'Try in a new shell session',
                \ '  vim --cmd "let g:corporate_safe_profile=' . string(a:name) . '" .',
                \ '', 'Or add before the settings in your installed vimrc and restart',
                \ "  let g:corporate_safe_profile = get(g:, 'corporate_safe_profile', " . string(a:name) . ')', '', 'Preset values']
    for l:key in sort(keys(l:profile[1]))
        call add(l:lines, printf('  %-32s %s', l:key, string(l:profile[1][l:key])))
    endfor
    if empty(l:profile[1])
        call add(l:lines, '  No preset overrides')
    endif
    if a:name ==# 'private'
        call extend(l:lines, ['', 'No swap or crash recovery. Existing files remain on disk.'])
    endif
    call extend(l:lines, ['', 'Preview only. No settings changed.   q closes'])
    call s:ShowLegacyScratch('Corporate-Safe-Profile-' . a:name, l:lines)
endfunction

function! s:PrivateWarning() abort
    if s:active_profile !=# 'private'
        return ''
    endif
    if &swapfile || &backup || &writebackup || &undofile || (exists('&viminfo') && !empty(&viminfo))
                \ || (exists('&clipboard') && &clipboard =~# 'unnamed')
                \ || !g:corporate_safe_no_local_state
        return 'WARNING: Private profile protections changed. Check :CorporateSafeSettings'
    endif
    return ''
endfunction

function! s:PrivateNotice() abort
    let l:warning = s:PrivateWarning()
    echohl WarningMsg
    echom empty(l:warning) ? 'PRIVATE: Crash recovery disabled. Save your work. Existing files remain.' : l:warning
    echohl None
endfunction

augroup CorporateSafePrivacy
    autocmd!
    if s:active_profile ==# 'private'
        autocmd VimEnter * call s:PrivateNotice()
    endif
augroup END

function! s:SettingsReport() abort
    let l:lines = ['Active profile   ' . s:active_profile,
                \ 'Explicit overrides: ' . (empty(s:profile_overrides) ? 'none' : join(sort(copy(s:profile_overrides)), ', ')),
                \ 'Swap: ' . s:YesNo(&swapfile) . '   Backup: ' . s:YesNo(&backup) . '   Write backup: ' . s:YesNo(&writebackup),
                \ 'Persistent undo: ' . s:YesNo(&undofile) . '   Viminfo: ' . s:VimInfoStatus(),
                \ 'Mapping timeout (ms): ' . &timeoutlen,
                \ 'Deep find: ' . s:YesNo(g:corporate_safe_deep_find),
                \ 'Local state disabled: ' . s:YesNo(g:corporate_safe_no_local_state),
                \ 'Automatic sessions requested: ' . s:YesNo(g:corporate_safe_auto_sessions),
                \ 'Search limit: ' . get(g:, 'corporate_safe_search_limit', 0),
                \ 'Picker batch size: ' . get(g:, 'corporate_safe_picker_batch_size', 0),
                \ 'Picker limit: ' . get(g:, 'corporate_safe_picker_limit', 0),
                \ 'Analysis file limit: ' . get(g:, 'corporate_safe_symbol_file_limit', 2000),
                \ 'Symbol limit: ' . get(g:, 'corporate_safe_symbol_limit', 5000),
                \ '', 'Current buffer   ' . (empty(&filetype) ? '(no filetype)' : &filetype),
                \ printf('Indent: %d   tabstop: %d   expandtab: %s', shiftwidth(), &tabstop, s:YesNo(&expandtab)),
                \ 'Wrap: ' . s:YesNo(&wrap) . '   guide column: ' . (empty(&colorcolumn) ? 'off' : &colorcolumn),
                \ '', 'Space Up previews profiles. q closes.']
    if !empty(s:PrivateWarning())
        call insert(l:lines, s:PrivateWarning(), 1)
    endif
    call s:ShowLegacyScratch('Corporate-Safe-Settings', l:lines + s:profile_warnings)
endfunction

command! CorporateSafeProfiles call <SID>ProfileList()
command! CorporateSafeSettings call <SID>SettingsReport()
command! CorporateSafeIndent call <SID>IndentPrompt()
