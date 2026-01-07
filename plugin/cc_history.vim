scriptencoding utf-8

if exists('g:loaded_cc_history')
  finish
endif
let g:loaded_cc_history = 1

let s:save_cpo = &cpoptions
set cpoptions&vim

if !exists('g:cc_history_projects_root')
  let g:cc_history_projects_root = expand('~/.claude/projects')
endif

if !exists('g:cc_history_use_fzf')
  let g:cc_history_use_fzf = 1
endif

if !exists('g:cc_history_qf_height')
  let g:cc_history_qf_height = 10
endif

if !exists('g:cc_history_no_default_mappings')
  let g:cc_history_no_default_mappings = 0
endif

if !exists('g:cc_history_max_content_length')
  let g:cc_history_max_content_length = 300
endif

if !exists('g:cc_history_default_limit')
  let g:cc_history_default_limit = 500
endif

if !exists('g:cc_history_date_format')
  let g:cc_history_date_format = '%Y-%m-%d %H:%M'
endif

" Default: Unlimited (0). When limited, reads LAST N lines (newest messages)
" See CLAUDE.md for tail reading strategy and performance considerations
if !exists('g:cc_history_max_lines_per_file')
  let g:cc_history_max_lines_per_file = 0
endif

" fzf key bindings (dictionary: key -> action)
if !exists('g:cc_history_fzf_bindings')
  let g:cc_history_fzf_bindings = {'ctrl-q': 'select-all+accept'}
endif

" fzf preview settings (default: ON)
if !exists('g:cc_history_fzf_preview')
  let g:cc_history_fzf_preview = 1
endif

if !exists('g:cc_history_fzf_preview_window')
  let g:cc_history_fzf_preview_window = 'down:50%:wrap'
endif

if !exists('g:cc_history_fzf_preview_max_lines')
  let g:cc_history_fzf_preview_max_lines = 200
endif

" Noise patterns to filter from history (exact match after trim)
if !exists('g:cc_history_noise_patterns')
  let g:cc_history_noise_patterns = [
        \ 'Warmup',
        \ 'Warming up',
        \ 'Warm-up',
        \ '[Request interrupted by user]',
        \ '[Request interrupted by user for tool use]',
        \ '[Request cancelled]',
        \ '[Request canceled]',
        \ '[Cancelled by user]',
        \ ]
endif

" File size threshold for using tail command (bytes)
" Default: 1MB (1048576 bytes)
if !exists('g:cc_history_tail_threshold')
  let g:cc_history_tail_threshold = 1048576
endif

" Cache TTL for project index (seconds)
" Default: 60 seconds
if !exists('g:cc_history_index_cache_ttl')
  let g:cc_history_index_cache_ttl = 60
endif

command! -nargs=* CCHistory call cc_history#command#run(<q-args>)

let &cpoptions = s:save_cpo
unlet s:save_cpo
