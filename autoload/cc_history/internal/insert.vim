scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! cc_history#internal#insert#at_cursor(content) abort
  if !&modifiable
    call cc_history#compat#error('Buffer is not modifiable')
    return v:false
  endif

  let save_cursor = getpos('.')
  let line = save_cursor[1]
  let col = save_cursor[2]

  let lines = split(a:content, "\n", 1)
  if len(lines) == 1
    " Handle column 1 specially to avoid [:col-2] = [:-1] bug
    if col <= 1
      let before = ''
      let after = getline(line)
    else
      let before = getline(line)[:col-2]
      let after = getline(line)[col-1:]
    endif
    let new_line = before . a:content . after
    call setline(line, new_line)
    call cursor(line, col + len(a:content))
  else
    " Handle column 1 specially to avoid [:col-2] = [:-1] bug
    if col <= 1
      let before = ''
      let after = getline(line)
    else
      let before = getline(line)[:col-2]
      let after = getline(line)[col-1:]
    endif
    let lines[0] = before . lines[0]
    let lines[-1] = lines[-1] . after
    call setline(line, lines[0])
    call append(line, lines[1:])
    call cursor(line + len(lines) - 1, len(lines[-1]) - len(after) + 1)
  endif

  return v:true
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
