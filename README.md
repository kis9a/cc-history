# cc-history

[![test](https://img.shields.io/github/actions/workflow/status/kis9a/cc-history/test.yml?branch=main)](https://github.com/kis9a/cc-history/actions/workflows/test.yml)

Claude Code conversation history viewer for Vim/Neovim

![DEMO](./DEMO.gif)

## Installation

### Requirements

- Vim 8.0+ or Neovim 0.5+
- fzf (optional, for fuzzy search)

### vim-plug
```vim
Plug 'kis9a/cc-history'
```

## Features

### Commands

**`:CCHistory [args]`**

Browse and search Claude Code chat history.

By default, shows current project's history (inferred from working directory).

**Options:**
- `--all` - Disable automatic project detection. Shows history from all projects instead of inferring the current project from your working directory
- `--project [name]` - Filter by project. If name is omitted, attempts to infer from working directory (same as default behavior)
- `--limit <n>` - Limit results to most recent N entries (time-ordered)
- `-qf` - Use Quickfix instead of fzf

### fzf Preview Settings

- `g:cc_history_fzf_preview` (default: `1`) - Enable/disable preview window (0 = disable, 1 = enable)
- `g:cc_history_fzf_preview_window` (default: `'down:50%:wrap'`) - Preview window layout (fzf syntax)
- `g:cc_history_fzf_preview_max_lines` (default: `200`) - Maximum lines to display in preview

Example:
```vim
" Disable preview
let g:cc_history_fzf_preview = 0

" Change preview window position and size
let g:cc_history_fzf_preview_window = 'right:60%:wrap'

" Increase preview size
let g:cc_history_fzf_preview_max_lines = 500
```

**Quoted Arguments:**
- Arguments containing spaces can be quoted: `:CCHistory "foo bar"`
- Works with options: `:CCHistory --project "my project"`
- Supports both single and double quotes

**Note:** System noise/events are automatically filtered out:
- `Warmup`, `Warming up`, `Warm-up` - Internal initialization messages
- `[Request interrupted by user]` - Cancellation event
- `[Request interrupted by user for tool use]` - Tool use interruption event
- `[Request cancelled]`, `[Request canceled]` - Cancellation event (variant spellings)
- `[Cancelled by user]` - Cancellation event (alternative format)

These are filtered using exact match (after trimming whitespace) to avoid false positives.

**Examples:**
```vim
" Current project's history (default)
:CCHistory

" Search by keyword in current project
:CCHistory vim plugin

" Search with quoted phrase (spaces in keyword)
:CCHistory "vim plugin development"

" Show all projects
:CCHistory --all

" Filter by specific project
:CCHistory --project cc-history

" Project name with spaces (quoted)
:CCHistory --project "my project name"

" Limit to 10 most recent entries (current project)
:CCHistory --limit 10

" All projects with limit
:CCHistory --all --limit 20

" Combined filters
:CCHistory --project myproject --limit 20 keyword

" Without fzf
:CCHistory -qf
```

### Functions

**`cc_history#run(args)`**

Execute CCHistory programmatically.

```vim
" Example: Run CCHistory with arguments
:call cc_history#run('--limit 10')
```

### Options

**`g:cc_history_use_fzf`** (default: `1`)

Enable/disable fzf integration. Set to `0` to use quickfix list only.

```vim
let g:cc_history_use_fzf = 1
```

**`g:cc_history_projects_root`** (default: `~/.claude/projects`)

Root directory where Claude Code projects are stored.

```vim
let g:cc_history_projects_root = expand('~/.claude/projects')
```

**`g:cc_history_qf_height`** (default: `10`)

Height of the quickfix window.

```vim
let g:cc_history_qf_height = 10
```

**`g:cc_history_no_default_mappings`** (default: `0`)

Disable default key mappings in Quickfix window. Set to `1` if you want to define custom mappings.

Default mappings:
- `<CR>` - Insert entry to buffer
- `yy` - Yank to clipboard
- `p` - Preview full content

```vim
" Disable default mappings
let g:cc_history_no_default_mappings = 1
```

**`g:cc_history_default_limit`** (default: `500`)

Default number of entries to display when `--limit` flag is not specified.

```vim
let g:cc_history_default_limit = 100
```

**`g:cc_history_max_content_length`** (default: `300`)

Maximum length of content displayed in history entries. Content longer than this will be truncated with `...`.

```vim
let g:cc_history_max_content_length = 500
```

**`g:cc_history_noise_patterns`** (default: see below)

Customize which system messages are filtered out from history. By default, filters:
- `Warmup`, `Warming up`, `Warm-up`
- `[Request interrupted by user]`, `[Request interrupted by user for tool use]`
- `[Request cancelled]`, `[Request canceled]`, `[Cancelled by user]`

```vim
" Example: Only filter custom patterns
let g:cc_history_noise_patterns = ['CustomNoise', 'AnotherPattern']

" Example: Disable all noise filtering
let g:cc_history_noise_patterns = []
```

**`g:cc_history_date_format`** (default: `'%Y-%m-%d %H:%M'`)

Customize timestamp display format. Uses strftime-like format tokens.

**Full compatibility** (Vim 8.2.0114+, Neovim 0.5+):
- All strftime tokens supported (e.g., `%y`, `%S`, `%A`, `%%`, etc.)
- Uses built-in strptime/strftime for accurate conversion

**Limited compatibility** (older Vim):
- **Only supports:** `%Y` (4-digit year), `%m` (month), `%d` (day), `%H` (hour), `%M` (minute)
- **Other tokens are NOT supported:** `%y`, `%S`, `%A`, `%%`, etc. will be passed through literally
- If you need other tokens, upgrade to Vim 8.2.0114+ or Neovim 0.5+

```vim
" ISO format (default)
let g:cc_history_date_format = '%Y-%m-%d %H:%M'

" US format (works on all versions)
let g:cc_history_date_format = '%m/%d %H:%M'

" Full format (Vim 8.2.0114+ / Neovim 0.5+ only)
let g:cc_history_date_format = '%Y/%m/%d (%a) %H:%M:%S'
```

**`g:cc_history_fzf_bindings`** (default: `{'ctrl-q': 'select-all+accept'}`)

Customize fzf key bindings. The value is a dictionary where keys are key combinations and values are fzf actions.

Currently supported bindings:
- `'ctrl-q': 'select-all+accept'` - Select all entries and open in Quickfix list (default)

You can customize the key or add additional fzf bindings:

```vim
" Change select-all key to Ctrl+a
let g:cc_history_fzf_bindings = {
      \ 'ctrl-a': 'select-all+accept'
      \ }

" Add multiple custom bindings
let g:cc_history_fzf_bindings = {
      \ 'ctrl-q': 'select-all+accept',
      \ 'ctrl-j': 'down',
      \ 'ctrl-k': 'up'
      \ }
```

For available fzf actions, see `fzf --help` or [fzf documentation](https://github.com/junegunn/fzf#key-bindings-for-git-objects).

## Implementation Notes

### Quickfix Behavior

The plugin uses Vim's Quickfix list to display history entries. Note that:
- **Filename field is intentionally empty**: History entries are for viewing and inserting, not for jumping to files
- Use the custom mappings (`<CR>` to insert, `yy` to yank, `p` to preview) instead of standard Quickfix jump commands
- This design keeps the plugin simple and focused on history browsing

### Clipboard Fallback

When yanking history entries (`yy` in Quickfix):
- First tries to copy to system clipboard (if `+clipboard` feature is available)
- Falls back to unnamed register (`"`) if clipboard is unavailable
- You'll see a message indicating which register was used

## Configuration

### Key Mappings (Example)

fzf Key Bindings (when using fzf):

- **Enter**: Insert selected entry to current buffer
- **Ctrl-Q**: Automatically select all filtered results and open in Quickfix list
- **Tab/Shift-Tab**: Select/deselect individual entries

Custom mapping example:

```vim
" Quick access to recent history
nnoremap <leader>cr :CCHistory --limit 10<CR>

" Search history
nnoremap <leader>ch :CCHistory<CR>
```

### Performance Options

```vim
" Limit JSONL file reading (reads LAST N lines from each file, not first)
" Default: 0 (unlimited, recommended for accuracy)
" JSONL files are append-only: newest messages at END of file
" Set to positive number only if files are extremely large (>100k lines)
let g:cc_history_max_lines_per_file = 0

" File size threshold for using external tail command (bytes)
" Default: 1048576 (1MB)
" Files smaller than this use VimScript readfile() (faster for small files)
" Files larger use external tail command (avoids loading entire file)
let g:cc_history_tail_threshold = 1048576

" Cache TTL for project index (seconds)
" Default: 60
let g:cc_history_index_cache_ttl = 60
```

## LICENSE

MIT
