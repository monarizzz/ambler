# codex review の出力を、PR のコメントの形にする。指摘を表に並べ、説明は折りたたむ。
# 使い方: awk -v sha=<コミット> -v base=<比べた相手> -v repo_url=<リポジトリの URL> -f format-review.awk <codex review の出力>
# 指摘の行は「- [P2] 見出し — パス:開始-終了」、説明はその下に字下げして続く

# 「パス:開始-終了」を、そのコミットの該当行へのリンクにする
function link(place, path, lines, from, to, file) {
  path = place
  sub(/:[0-9]+-[0-9]+$/, "", path)
  lines = substr(place, length(path) + 2)
  from = to = lines
  sub(/-.*/, "", from)
  sub(/.*-/, "", to)
  file = path
  sub(/.*\//, "", file)
  return "[`" file ":" from "`](" repo_url "/blob/" sha "/" path "#L" from (to == from ? "" : "-L" to) ")"
}

/^(Full review comments|Review comment):$/ { next }

/^- \[P[0-9]\] / {
  count++
  level = substr($0, 4, 2)
  title = substr($0, 8)
  place = ""
  if (match(title, / — [^ ]+:[0-9]+-[0-9]+$/)) {
    place = substr(title, RSTART)
    sub(/^ — /, "", place)
    title = substr(title, 1, RSTART - 1)
    place = link(place)
  }
  details = details "\n#### " level " " title "\n\n" (place == "" ? "" : place "\n\n")
  gsub(/\|/, "\\|", title)
  rows = rows "| **" level "** | " title " | " place " |\n"
  next
}

count { sub(/^  /, ""); details = details $0 "\n"; next }
{ summary = summary $0 "\n" }

END {
  gsub(/^\n+|\n+$/, "", summary)
  print "### Codex のレビュー: " (count ? "指摘 " count " 件" : "指摘なし") "\n"
  if (count) {
    print "| 重要度 | 指摘 | 場所 |\n| --- | --- | --- |"
    print rows
    print "<details>\n<summary>詳しい内容</summary>"
    print details
    print "#### 総評\n\n" summary "\n\n</details>"
  } else {
    print summary
  }
  print "\nコミット: " sha " ・ 比べた相手: `" base "`"
  print "\n🤖 Codex（ローカル）"
}
