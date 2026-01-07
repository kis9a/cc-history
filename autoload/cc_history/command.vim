scriptencoding utf-8

let s:save_cpo = &cpoptions
set cpoptions&vim

function! cc_history#command#run(args) abort
  let opts = s:parse_args(a:args)

  if has_key(opts, 'use_quickfix') || !get(g:, 'cc_history_use_fzf', 1)
    let opts.use_fzf = 0
  else
    let opts.use_fzf = 1
  endif

  if !has_key(opts, 'all_projects') && !has_key(opts, 'project')
    let current_project = s:guess_current_project()
    if !empty(current_project)
      let opts.project = current_project
    endif
  endif

  if !has_key(opts, 'limit')
    let opts.limit = get(g:, 'cc_history_default_limit', 500)
  endif

  call cc_history#core#run(opts)
endfunction

function! s:parse_quoted_args(args) abort
  " Check if strcharpart is available (Vim 8.0.1517+ / Neovim 0.2.0+)
  if exists('*strcharpart')
    return s:parse_quoted_args_multibyte(a:args)
  else
    " Fallback to byte-based parsing for older Vim
    return s:parse_quoted_args_legacy(a:args)
  endif
endfunction

" Multibyte-safe parsing (Vim 8.0.1517+ / Neovim 0.2.0+)
function! s:parse_quoted_args_multibyte(args) abort
  let result = []
  let current = ''
  let in_single_quote = 0
  let in_double_quote = 0
  let escaped = 0
  let char_idx = 0
  let byte_idx = 0
  let args_len = strlen(a:args)

  while byte_idx < args_len
    let char = strcharpart(a:args, char_idx, 1)
    let char_bytes = strlen(char)

    if escaped
      let current .= char
      let escaped = 0
    elseif in_double_quote && char ==# '\'
      " Only treat backslash as escape character inside double quotes
      " Single quotes preserve everything literally (like shell)
      let escaped = 1
    elseif char ==# "'" && !in_double_quote
      let in_single_quote = !in_single_quote
    elseif char ==# '"' && !in_single_quote
      let in_double_quote = !in_double_quote
    elseif (char ==# ' ' || char ==# "\t") && !in_single_quote && !in_double_quote
      if !empty(current)
        call add(result, current)
        let current = ''
      endif
    else
      let current .= char
    endif

    let char_idx += 1
    let byte_idx += char_bytes
  endwhile

  if !empty(current)
    call add(result, current)
  endif

  return result
endfunction

" Legacy byte-based parsing (Vim < 8.0.1517)
function! s:parse_quoted_args_legacy(args) abort
  let result = []
  let current = ''
  let in_single_quote = 0
  let in_double_quote = 0
  let escaped = 0
  let i = 0
  let len = len(a:args)

  while i < len
    let char = a:args[i]

    if escaped
      let current .= char
      let escaped = 0
    elseif in_double_quote && char ==# '\'
      " Only treat backslash as escape character inside double quotes
      " Single quotes preserve everything literally (like shell)
      let escaped = 1
    elseif char ==# "'" && !in_double_quote
      let in_single_quote = !in_single_quote
    elseif char ==# '"' && !in_single_quote
      let in_double_quote = !in_double_quote
    elseif (char ==# ' ' || char ==# "\t") && !in_single_quote && !in_double_quote
      if !empty(current)
        call add(result, current)
        let current = ''
      endif
    else
      let current .= char
    endif

    let i += 1
  endwhile

  if !empty(current)
    call add(result, current)
  endif

  return result
endfunction

function! s:parse_args(args) abort
  let opts = {}
  let keywords = []

  if empty(a:args)
    return opts
  endif

  let args_list = s:parse_quoted_args(a:args)
  let i = 0
  
  while i < len(args_list)
    let arg = args_list[i]

    if arg ==# '-qf'
      let opts.use_quickfix = 1

    elseif arg ==# '--all'
      let opts.all_projects = 1

    elseif arg ==# '--project'
      if i + 1 < len(args_list) && args_list[i + 1] !~# '^-'
        let opts.project = args_list[i + 1]
        let opts.project_explicit = 1
        let i += 1
      else
        let current_project = s:guess_current_project()
        if !empty(current_project)
          let opts.project = current_project
        else
          call cc_history#compat#warn('cc_history: Could not detect current project. Use --project <name> to specify explicitly, or --all to search all projects.')
        endif
      endif

    elseif arg ==# '--limit'
      if i + 1 < len(args_list)
        let limit_str = args_list[i + 1]
        " Validate: must be digits only
        if limit_str =~# '^\d\+$'
          let limit_val = str2nr(limit_str)
          if limit_val > 0
            let opts.limit = limit_val
            let i += 1
          else
            call cc_history#compat#error('cc_history: --limit requires a positive number')
            return {}
          endif
        else
          call cc_history#compat#error('cc_history: --limit requires a valid number (got: ' . limit_str . ')')
          return {}
        endif
      else
        call cc_history#compat#error('cc_history: --limit requires a number')
        return {}
      endif

    else
      call add(keywords, arg)
    endif

    let i += 1
  endwhile
  
  if !empty(keywords)
    let opts.keyword = join(keywords, ' ')
  endif
  
  return opts
endfunction

function! s:guess_current_project() abort
  return cc_history#index#get_project()
endfunction

function! cc_history#command#parse_args_for_test(args) abort
  return s:parse_args(a:args)
endfunction

let &cpoptions = s:save_cpo
unlet s:save_cpo
