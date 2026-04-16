# google検索
export def google []: string -> string { "https://google.com/search?q=" ++ $in }

export def main [...querys:string]: nothing -> nothing {
  $querys | each { start ($in | google) } | ignore
}
