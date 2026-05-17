$env.config.edit_mode = "vi"
$env.config.buffer_editor = ["nvr","-cc","split","-c","set bufhidden=delete","--remote-wait"]
$env.config.history.file_format = "sqlite"
$env.config.history.path = ($env.XDG_STATE_HOME)/nushell/history.sqlite3

$env.config.cursor_shape = {
    vi_normal: "underscore",
    vi_insert: "line",
}

mut color_scheme = {}
$color_scheme.tokyonight = {
    separator: "dark_gray",
    shape_int: "yellow",
    shape_float: "yellow",
    row_index: "yellow",
    shape_variable: "white",
    shape_bool: "yellow",
    bool: "yellow",
    shape_operator: "light_cyan",
    shape_garbage: {
        bg: "default",
        fg: "red",
    },
}

$color_scheme.default = $env.config.color_config

$env.config.color_config = $color_scheme.tokyonight
$env.config.highlight_resolved_externals = true

$env.config.show_banner = false
$env.config.ls.clickable_links = false

# ディレクトリ構造を取得する
def ls-tree [dir:path]: nothing -> table {
    cd $dir
    ls | each {
            let name = $in.name
            $in | if $in.type == dir {
                { name: $name, child: (ls-tree $name) }
            } else {
                { name: $name }
            }
        }
}

# vimdoc のハイライトされないリンクを探す
def grep-vimdoc-errors [] {
    ls **/* | grep -r '[^ \t.(`]\|[!-~]+?\|' --all
}

# カレントディレクトリのリポジトリの prやissueをブラウザで見る
def view-pr [
  id:int, # issue や PR のID
] {
  start $"(git config remote.origin.url)/pull/($id)"
}

# grep みたいなもの
def grep [
    ...rest:string, # 検索する文字列
    --regex(-r):string, # 正規表現を使う
    --all(-a), # 一致した行をすべて返す
]: list<path> -> table<name:path,line:string>,table<name:string,type:string> -> table<name:path,line:string> {
    if $in.type? != null { where type == file | get name } else { $in } # 2つの形式に対応する
    | each {|file|
        {
            name: $file,
            line: (try { open $file --raw | lines } catch {[]}),
        }
    }
    | flatten
    | if $regex != null { find --columns [line] --regex $regex ...$rest } else { find --columns [line] ...$rest } # 検索
    | if $all { $in } else { uniq-by name } # 1つのファイルにつき何行列挙するか
    | metadata set --path-columns [ls] # 色を付ける
}

$env.PROMPT_COMMAND = {
    def make [x:string,y:string]: string -> string {
        if $in != "" {
            $x ++ $in ++ $y
        }
    }

    let path = pwd
        | str replace '\' "/" -a # windows用
        | str replace $env.home "~"
    let branch = git rev-parse --abbrev-ref @ | complete | $in.stdout | str trim # エラーを無視する
    let time = date now | format date "%H:%M:%S"

    [$path,($branch | make ((ansi cyan) ++ '(') ')'),$"(ansi dark_gray)($time)(ansi reset)"]
    | compact
    | str join " "
    | "\n" ++ $in ++ "\n"
}

$env.PROMPT_COMMAND_RIGHT = {
    date now | format date "%Y/%m/%d-%a"
}

$env.PROMPT_MULTILINE_INDICATOR = " "
$env.PROMPT_INDICATOR_VI_INSERT = ":"
$env.PROMPT_INDICATOR_VI_NORMAL = ";"

use neovim-remote.nu
use web-search.nu
$env.NU_LIB_DIRS = [$nu.default-config-dir]

alias g = git
alias . = get

alias n = neovim-remote edit
alias cnvim = neovim-remote cd nvim
alias cnu = neovim-remote cd nu

# 文字列をNvimで閲覧する
def read [extension:string = "eml"]: string -> nothing {
  let file = mktemp --suffix ("." ++ $extension) --tmpdir
  $in | save $file --force
  neovim-remote edit $file
}

# 受け取ったディレクトリでgitを実行する
def --wrapped git-ex [
    ...args:string # gitに渡す引数
]: list<string> -> string {
    each {|dir|
      git -C $dir ...$args | complete | $in.stdout ++ $in.stderr
      | $"(ansi cyan)($dir)(ansi reset)\n($in)"
    }
    | str join "\n"
}

# glob を使ってディレクトリ移動
def --env d [path:glob,--all(-a)]: nothing -> nothing {
    let ls = if $all {ls $path --directory --all} else {ls $path --directory}
    cd ($ls | where type == dir | get name.0)
}

extern nvim [
    --cmd:string,          # Execute <cmd> before any config
    -c:string,             # Execute <cmd> after config and first file
    -l:path,               # Execute Lua <script> (with optional args)
    -S:string,             # Source <session> after loading the first file
    -s:path,               # Read Normal mode commands from <scriptin>
    -u:string,             # Use this config file

    -d,                    # Diff mode
    -e,                    # Silent (batch) mode
    -i:path,               # Use this shada file
    -n,                    # No swap file, use memory only
    -o:int,                # Open N windows (default: one per file)
    -O:int,                # Open N vertical windows (default: one per file)
    -p:int,                # Open N tab pages (default: one per file)
    -R,                    # Read-only (view) mode
    --version(-v),         # Print version information
    -V:int,                # Verbose [level][file]

    --api-info,            # Write msgpack-encoded API metadata to stdout
    --clean,               # "Factory defaults" (skip user config and plugins, shada)
    --embed,               # Use stdin/stdout as a msgpack-rpc channel
    --headless,            # Don't start a user interface
    --listen:string,       # Serve RPC API from this address
    --remote:string,       # Execute commands remotely on a server
    --remote-expr:string,  # Evaluate vim script in server and print the resulton stdout.
    --remote-send:string,  # Send keys to server

    --server:string,       # Connect to this Nvim server
    --startuptime:path,    # Write startup timing messages to <file>
    ...args:string,
    ]

# See https://www.nushell.sh/book/configuration.html
