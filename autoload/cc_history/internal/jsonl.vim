scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! cc_history#internal#jsonl#parse_file(filepath, opts) abort
  if !filereadable(a:filepath)
    return []
  endif

  " Skip empty files (0 bytes) silently - normal state for new/aborted sessions
  if getfsize(a:filepath) <= 0
    return []
  endif

  let entries = []
  let max_lines = get(a:opts, 'max_lines', get(g:, 'cc_history_max_lines_per_file', 0))

  " Use tail reading to get RECENT messages (not old ones)
  let lines = cc_history#internal#io#read_tail_lines(a:filepath, max_lines)

  for line in lines
    let entry = s:parse_line(line, a:filepath, a:opts)
    if !empty(entry)
      call add(entries, entry)
    endif
  endfor

  return entries
endfunction

let s:noise_patterns = [
      \ 'Warmup',
      \ 'Warming up',
      \ 'Warm-up',
      \ '[Request interrupted by user]',
      \ '[Request interrupted by user for tool use]',
      \ '[Request cancelled]',
      \ '[Request canceled]',
      \ '[Cancelled by user]',
      \ ]

function! s:parse_line(line, filepath, _opts) abort
  if empty(a:line)
    return {}
  endif

  try
    let obj = json_decode(a:line)
  catch
    return {}
  endtry

  " P0 #1: Type check for obj (must be dict)
  if type(obj) != type({})
    return {}
  endif

  " P0 #1: Check timestamp exists and is string
  if !has_key(obj, 'timestamp') || type(obj.timestamp) != type('')
    return {}
  endif

  " P0 #1: Check message exists and is dict
  if !has_key(obj, 'message') || type(obj.message) != type({})
    return {}
  endif

  " Now safe to access obj.message properties
  if get(obj.message, 'role', '') !=# 'user'
    return {}
  endif

  let content = s:extract_content(obj.message)
  if empty(content)
    return {}
  endif

  let patterns = get(g:, 'cc_history_noise_patterns', s:noise_patterns)
  let trimmed = trim(content)
  for pattern in patterns
    if trimmed ==# pattern
      return {}
    endif
  endfor

  return {
        \ 'timestamp': obj.timestamp,
        \ 'content': content,
        \ 'sessionId': get(obj, 'sessionId', ''),
        \ 'cwd': get(obj, 'cwd', ''),
        \ 'filepath': a:filepath
        \ }
endfunction

function! s:extract_content(message) abort
  " P1 #4: Enhanced extract_content for better coverage
  if !has_key(a:message, 'content')
    return ''
  endif

  let content = a:message.content
  let content_type = type(content)

  " Case 1: String (simple format)
  if content_type == type('')
    return content
  endif

  " Case 2: Dict with 'text' key (e.g., {"text": "..."})
  if content_type == type({}) && has_key(content, 'text') && type(content.text) == type('')
    return content.text
  endif

  " Case 3: Array format (Claude API style)
  if content_type == type([]) && !empty(content)
    let texts = []
    for item in content
      " Each item should be a dict with 'text' key
      if type(item) == type({}) && has_key(item, 'text') && type(item.text) == type('')
        call add(texts, item.text)
      endif
    endfor
    " Join all text elements (handle multi-part messages)
    return join(texts, "\n")
  endif

  return ''
endfunction

function! cc_history#internal#jsonl#parse_line(line, filepath, ...) abort
  let opts = a:0 > 0 ? a:1 : {}
  return s:parse_line(a:line, a:filepath, opts)
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
