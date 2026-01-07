scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! cc_history#internal#format#timestamp(iso8601) abort
  let m = matchlist(a:iso8601, '^\(\d\{4}\)-\(\d\{2}\)-\(\d\{2}\)T\(\d\{2}\):\(\d\{2}\)')

  if empty(m)
    return a:iso8601
  endif

  let format = get(g:, 'cc_history_date_format', '%Y-%m-%d %H:%M')

  if exists('*strptime')
    let iso_format = '%Y-%m-%dT%H:%M'
    let iso_str = a:iso8601[0:15]

    try
      let epoch = strptime(iso_format, iso_str)
      return strftime(format, epoch)
    catch
    endtry
  endif

  " Fallback: supports only %Y, %m, %d, %H, %M
  let year = m[1]
  let month = m[2]
  let day = m[3]
  let hour = m[4]
  let minute = m[5]

  let result = format
  let result = substitute(result, '%Y', year, 'g')
  let result = substitute(result, '%m', month, 'g')
  let result = substitute(result, '%d', day, 'g')
  let result = substitute(result, '%H', hour, 'g')
  let result = substitute(result, '%M', minute, 'g')

  return result
endfunction

function! cc_history#internal#format#project_name(filepath) abort
  let parts = split(a:filepath, '/')
  let full_name = get(parts, -2, 'unknown')

  if full_name[0] ==# '-'
    let full_name = full_name[1:]
  endif

  let name_parts = split(full_name, '--')

  if len(name_parts) > 1
    return name_parts[-1]
  elseif len(name_parts) == 1
    let segments = split(name_parts[0], '-')
    return segments[-1]
  endif

  return full_name
endfunction

function! cc_history#internal#format#oneline(text, max_len) abort
  let oneline = substitute(a:text, "\n", ' ', 'g')

  if len(oneline) > a:max_len
    return oneline[:a:max_len-4] . '...'
  endif

  return oneline
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
