" Shared task shortcuts, labels and commands for the dashboard, palette and workspace.
function! s:ProjectTasks() abort
    let l:tasks = [
                \ ['B', 'Resume playbooks', 'CorporateSafePlaybooks'],
                \ ['M', 'Dependency map', 'CorporateSafeMap'],
                \ ['H', 'Repository assessment', 'CorporateSafeAssessment']]
    if s:NoteLimit() > 0
        call extend(l:tasks, [
                    \ ['n', 'Annotate source', 'CorporateSafeNote'],
                    \ ['N', 'Investigation notebook', 'CorporateSafeNotebook'],
                    \ ['X', 'Draft findings report', 'CorporateSafeExportNotebook']])
    endif
    if exists('*job_start') && executable('git')
        call extend(l:tasks, [
                    \ ['i', 'Review unstaged changes', 'CorporateSafeReview'],
                    \ ['I', 'Review staged changes', 'CorporateSafeReviewStaged']])
    endif
    return l:tasks
endfunction
