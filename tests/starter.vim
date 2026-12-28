set nomore
CorporateSafeHealth
let report = join(getline(1, '$'))
call assert_match('Installation: separate preferences', report)
call assert_match('Configuration: found', report)
call assert_match('Startup profile: default', report)
if !empty(v:errors)
    echom join(v:errors)
    cquit
endif
call writefile(['passed'], 'starter.txt')
qa!
