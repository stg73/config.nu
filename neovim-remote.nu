export def --wrapped main [
    ...args:string # nvimに渡す引数
]: nothing -> string {
    let is_child_of_nvim = if $env.NVIM? == null { false } else { true }
    let server = if $is_child_of_nvim { $env.NVIM } else { open ~/nvim_serverlist | lines | last 1 | get 0 }
    ^nvim -u NONE --headless --server $server ...$args
}

# vim scriptを評価する
export def expr [
    expr:string # vimscriptの式
]: nothing -> string {
    main --remote-expr ($expr | str replace '\' '\\' -a)
    | into string
}

# luaを評価する
export def "expr lua" [
    expr:string # luaの式
]: nothing -> string {
    expr ("luaeval('" ++ ($expr | str replace "'" "''" -a) ++ "')")
}

# luaを評価する
# vim.inspect()を使う
export def "expr lua=" [
    expr:string # luaの式
]: nothing -> string {
    expr lua ("vim.inspect(" ++ $expr ++ ")")
}

# vim.call() のようなもの
export def call [
  fn:string, # vimscriptの関数名
  ...arg # なんらかの値
]: nothing -> any {
  let args = $arg | each { to json --raw }
  let args_string = $args | str join ","
  main --remote-expr $"($fn)\(($args_string)\)"
  | into string
}

# feedkeysする
export def send [keys:string]: nothing -> nothing {
    main --remote-send $keys
    | null
}

def get-files []: nothing -> list<string> {
    ls **/* | where type == file | get name | str replace '\' "/" -a
}

# ファイルをneovimで開く
export def edit [path:glob@get-files]: nothing -> nothing {
    let file = glob ($path | into string | str replace '\' "/" -a) | if ($in | is-empty) { $path } else { get 0 }
    main --remote $file
    | null
}

# neovimのカレントディレクトリを移動する
export def "cd nvim" [dir:glob = "."]: nothing -> nothing {
    let wd = (glob $dir).0
    call nvim_set_current_dir $wd
}

# nuのカレントディレクトリを移動する
export def --env "cd nu" [dir:path = "."]: nothing -> nothing {
    let wd = expr "getcwd()"
    [$wd $dir] | path join | str replace '\' "/" -a | cd (glob $in).0
}
