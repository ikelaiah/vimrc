function! s:YesNo(value) abort
    return a:value ? 'yes' : 'no'
endfunction

function! s:PathStatus(path) abort
    if empty(a:path)
        return get(g:, 'corporate_safe_no_local_state', 0) ? 'disabled' : 'unavailable'
    endif
    return fnamemodify(a:path, ':~') . ' [' . (isdirectory(a:path) ? 'ok' : 'missing') . ']'
endfunction

function! s:LocalStateStatus() abort
    return get(g:, 'corporate_safe_no_local_state', 0) ? 'disabled' : 'enabled'
endfunction

function! s:VimInfoStatus() abort
    if exists('&viminfo')
        return empty(&viminfo) ? 'disabled' : 'enabled'
    endif
    if exists('&shada')
        return empty(&shada) ? 'disabled' : 'enabled'
    endif
    return 'unavailable'
endfunction

function! s:OptionStatus(option, value) abort
    return exists(a:option) ? s:YesNo(a:value) : 'unavailable'
endfunction

function! s:NetrwStatus() abort
    return exists(':Lexplore') == 2 ? 'available' : 'unavailable'
endfunction

function! s:ClipboardMappingStatus() abort
    return s:ClipboardAvailable() ? 'enabled' : 'unavailable'
endfunction

function! s:SearchStatus() abort
    let l:context = getqflist({'context': 1}).context
    let l:q = type(l:context) == v:t_dict ? get(l:context, 'corporate_search', {}) : {}
    return empty(l:q) ? 'no active project search' : printf('%d (truncated: %s)', l:q.count, s:YesNo(l:q.truncated))
endfunction

function! s:CustomCount() abort
    let l:count = len(s:initial) - 1 + (s:active_profile !=# 'default')
    for l:style in values(s:file_styles)
        let l:count += len(l:style)
    endfor
    return l:count
endfunction

function! s:ShowHealth() abort
    let l:session_file = s:CurrentSessionFile()
    let l:vim_version = printf('%d.%02d', v:version / 100, v:version % 100)
    let l:lines = [
        \ 'Corporate-Safe Vim Health',
        \ '',
        \ 'Config',
        \ '  Version: ' . get(g:, 'corporate_safe_vim_version', 'unknown'),
        \ '  Installation: ' . (get(g:, 'corporate_safe_separate_preferences', 0) ? 'separate preferences' : 'standalone'),
        \ '  Configuration: ' . (filereadable(s:distribution_path) ? 'found' : 'missing on disk'),
        \ '  Custom settings in editor scope: ' . s:CustomCount(),
        \ '  Startup profile: ' . s:active_profile,
        \ '  Profile warnings: ' . len(s:profile_warnings),
        \ '  Vim: ' . l:vim_version,
        \ '  Plugins required: no',
        \ '  External tools required: no',
        \ '',
        \ 'Features',
        \ '  Clipboard: ' . s:YesNo(has('clipboard')),
        \ '  SSH session: ' . s:YesNo(s:ssh),
        \ '  Terminal: ' . (empty($TERM) ? 'unspecified' : $TERM),
        \ '  Clipboard access: ' . (s:ClipboardAvailable() ? 'likely available' : 'unavailable or no display'),
        \ '  Clipboard mappings: ' . s:ClipboardMappingStatus(),
        \ '  Automatic clipboard: ' . s:YesNo(s:ClipboardAvailable() && get(g:, 'corporate_safe_auto_clipboard', 0)),
        \ '  Git executable (optional): ' . s:GitExecutableStatus(),
        \ '  Git repository: ' . s:GitRootStatus(),
        \ '  Truecolor requested: ' . s:YesNo(s:want_rgb),
        \ '  Truecolor option: ' . s:YesNo(exists('&termguicolors')),
        \ '  Truecolor enabled: ' . s:OptionStatus('&termguicolors', exists('&termguicolors') && &termguicolors),
        \ '  Netrw Lexplore: ' . s:NetrwStatus(),
        \ '  TextYankPost: ' . s:YesNo(exists('##TextYankPost')),
        \ '  Timers: ' . s:YesNo(exists('*timer_start')),
        \ '  SHA-256: ' . s:YesNo(exists('*sha256')),
        \ '  Modelines enabled: ' . s:YesNo(&modeline),
        \ '  Local vimrc enabled: ' . s:YesNo(&exrc),
        \ '  Deep :find path: ' . s:YesNo(get(g:, 'corporate_safe_deep_find', 1)),
        \ '  Default search glob: ' . get(g:, 'corporate_safe_search_glob', '**/*'),
        \ '  Default legacy glob: ' . get(g:, 'corporate_safe_legacy_glob', get(g:, 'corporate_safe_search_glob', '**/*')),
        \ '  Large file limit bytes: ' . get(g:, 'corporate_safe_large_file_bytes', 2097152),
        \ '  Tags search path: ' . &tags,
        \ '  Local state writes: ' . s:LocalStateStatus(),
        \ '  Vim info file: ' . s:VimInfoStatus(),
        \ '',
        \ 'Runtime Directories',
        \ '  Backup: ' . s:PathStatus(s:backup_dir),
        \ '  Undo: ' . s:PathStatus(s:undo_dir),
        \ '  Swap: ' . s:PathStatus(s:swap_dir),
        \ '  Sessions: ' . s:PathStatus(s:session_dir),
        \ '',
        \ 'Project and Sessions',
        \ '  Auto sessions requested: ' . s:YesNo(get(g:, 'corporate_safe_auto_sessions', 1)),
        \ '  Auto sessions effective: ' . s:YesNo(get(g:, 'corporate_safe_auto_sessions', 1) && !empty(s:session_dir)),
        \ '  Auto session for current launch: ' . s:YesNo(s:ShouldAutoSession()),
        \ '  Project root: ' . fnamemodify(s:ProjectRoot(), ':~'),
        \ '  Startup root: ' . (empty(s:startup_root) ? 'not set yet' : fnamemodify(s:startup_root, ':~')),
        \ '  Auto session root: ' . (empty(s:auto_session_root) ? 'not active' : fnamemodify(s:auto_session_root, ':~')),
        \ '  Current session root: ' . fnamemodify(s:CurrentSessionRoot(), ':~'),
        \ '  Current session file: ' . (empty(l:session_file) ? 'unavailable' : fnamemodify(l:session_file, ':~')),
        \ '  Session file exists: ' . s:YesNo(!empty(l:session_file) && filereadable(l:session_file)),
        \ '  File lookup path: ' . &path,
        \ '  Project search limit (0 = unlimited): ' . get(g:, 'corporate_safe_search_limit', 0),
        \ '  Search history limit: ' . get(g:, 'corporate_safe_search_history_limit', 20),
        \ '  Literal case sensitive: ' . s:YesNo(get(g:, 'corporate_safe_search_case_sensitive', 0)),
        \ '  Preview context lines: ' . get(g:, 'corporate_safe_search_context_lines', 3),
        \ '  Replacement limits (files / matches / bytes): ' . get(g:, 'corporate_safe_replace_max_files', 100)
        \     . ' / ' . get(g:, 'corporate_safe_replace_max_matches', 1000)
        \     . ' / ' . get(g:, 'corporate_safe_replace_max_bytes', 2097152),
        \ '  Replacement input budget (bytes): ' . get(g:, 'corporate_safe_replace_max_total_bytes', 16777216),
        \ '  Automatic replacement writes: disabled',
        \ '  Search history entries: ' . len(s:search_history),
        \ '  Search results: ' . s:SearchStatus(),
        \ '  Picker batch size (0 = full scan): ' . get(g:, 'corporate_safe_picker_batch_size', 0),
        \ '  Cached picker files: ' . len(get(s:picker_cache, 'rows', [])),
        \ '  Picker cache lifetime (seconds): ' . get(g:, 'corporate_safe_picker_cache_seconds', 30),
        \ '  Favourites storage: ' . (empty(s:PinStore()) || empty(get(get(s:pins, s:ProjectRoot(), {}), 'file', 'available')) ? 'memory only' : 'configured'),
        \ '  Indexed files / symbols: ' . len(get(s:index, 'files', [])) . ' / ' . len(get(s:index, 'rows', [])),
        \ '  Analysis limits (files / symbols / bytes per file): ' . get(g:, 'corporate_safe_symbol_file_limit', 2000)
        \     . ' / ' . get(g:, 'corporate_safe_symbol_limit', 5000) . ' / ' . get(g:, 'corporate_safe_analysis_max_bytes', 1048576),
        \ '  Symbol cache lifetime (seconds): ' . get(g:, 'corporate_safe_symbol_cache_seconds', 60),
        \ '  Index partial: ' . s:YesNo(get(s:index, 'limited', 0)),
        \ '  Analysis glob: ' . get(g:, 'corporate_safe_analysis_glob', '**/*'),
        \ '  Investigation history entries: ' . len(s:investigations),
        \ '  Call depth: ' . get(g:, 'corporate_safe_call_depth', 2),
        \ '  Mapping timeout (ms): ' . &timeoutlen,
        \ '  Last session save: ' . s:last_session_save_status,
        \ '  Last session restore: ' . s:last_session_restore_status,
        \ '',
        \ ]
    let l:tips = ['Recommendations']
    if !empty(s:PrivateWarning())
        call add(l:tips, '  ' . s:PrivateWarning())
    endif
    if !empty(s:profile_warnings)
        call add(l:tips, '  Check :CorporateSafeSettings for preference warnings.')
    endif
    if !filereadable(s:distribution_path)
        call add(l:tips, '  Restore the distribution before restarting Vim.')
    endif
    if !s:ClipboardAvailable()
        call add(l:tips, '  Use Vim registers (y and p) when no system clipboard is available.')
    endif
    if !executable('git')
        call add(l:tips, '  Git shortcuts need Git on PATH. Other workflows work offline.')
    endif
    if exists(':Lexplore') != 2
        call add(l:tips, '  Check the bundled netrw runtime or use Space ff to find files.')
    endif
    if s:want_rgb && !has('gui_running') && (!exists('&termguicolors') || !&termguicolors)
        call add(l:tips, '  Vim could not enable RGB on this console. Using standard terminal colors.')
    elseif s:ssh && !s:want_rgb && !s:rgb
        call add(l:tips, '  SSH terminal did not advertise RGB. Check COLORTERM before forcing truecolor.')
    endif
    if g:corporate_safe_no_local_state
        call add(l:tips, '  Recovery is disabled. Write edits frequently.')
    elseif index([s:backup_dir, s:swap_dir, s:undo_dir, s:session_dir], '') >= 0
        call add(l:tips, '  Check write permissions under ' . s:state_root . ' and restart Vim.')
    endif
    if len(l:tips) == 1
        call add(l:tips, '  No setup changes suggested.')
    endif
    call extend(l:lines, l:tips + ['', 'Mappings'] + s:MappingLines())
    call extend(l:lines, [
        \ '',
        \ 'Press q to close this health report.'
        \ ])
    botright new
    setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
    file Corporate-Safe-Vim-Health
    call setline(1, l:lines)
    nnoremap <buffer> q :close<CR>
    setlocal nomodifiable nomodified
endfunction

command! CorporateSafeHealth call <SID>ShowHealth()
