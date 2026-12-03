# 공략 페이지 「村人との交流」(mh2kaiseki, EUC-JP)를 한글 패치 용어로 옮긴 오프라인 HTML(guide/villagepeople.html)을 만든다.
# 원문 HTML은 work/guide/src/villagepeople.html 에 둔다(EUC-JP 그대로). 아이템 이름은 work/trans/ov0_items_names.tsv(한글 패치)에서 가져온다.
$root = (Resolve-Path "$PSScriptRoot\..\..").Path; [Environment]::CurrentDirectory = $root
Add-Type -Path "$root\work\guide\tools\HtmlGrid.cs"
$u8 = New-Object Text.UTF8Encoding $false
$src = [Text.Encoding]::GetEncoding(51932).GetString([IO.File]::ReadAllBytes("$root\work\guide\src\villagepeople.html"))
$tables = [regex]::Matches($src, '(?is)<table.*?</table>')

# 아이템 이름: 한글 패치 번역 + 원문 표기 차이 보정
$item = @{}; foreach ($l in [IO.File]::ReadAllLines("$root\work\trans\ov0_items_names.tsv", $u8) | Select-Object -Skip 1) { $c = $l -split "`t"; if ($c.Count -ge 3 -and -not $item.ContainsKey($c[1])) { $item[$c[1]] = $c[2] } }
$item['落葉草'] = $item['落陽草']; $item['打ち上げタル爆弾'] = $item['打上げタル爆弾']
function KoItem([string]$ja) {
  $lines = $ja -split "`n"; $name = $lines[0]; $ko = $item[$name]; if (-not $ko) { throw "no Korean name for item: $name" }
  $note = ''; if ($lines.Count -gt 1) { $note = switch -regex ($lines[1]) { '食材' { ' (식재료)' } '薬品' { ' (약품)' } default { " ($($lines[1]))" } } }
  $ko + $note
}
function Esc([string]$s) { [Net.WebUtility]::HtmlEncode($s) }

# 용어(게임 안 표기 기준)
$T = @{ '一般' = '일반'; '工房関係者' = '공방 관계자'; '港関係者' = '항구 관계자'
  '村長' = '촌장'; '工房のばあちゃん' = '공방 할머니'; '船大工の親方' = '조선소 대장'; '教官' = '교관'; '工房の一番弟子' = '공방 수제자'
  '調合屋のあるじ' = '조합점 주인'; '雑貨屋ネコ' = '잡화고양이'; '工房の二番弟子' = '공방 둘째 제자'; '食材屋の女将' = '식재료 상인'
  '修行中女ハンター' = '수행 중인 여자 헌터'; '工房の新弟子' = '공방 새 제자'; '道具屋の主人' = '도구점 주인'; 'ライバルハンター' = '라이벌 헌터'; '竜人族のお姉さま' = '용인족 언니'
  'プレゼント' = '선물'; '食事の誘い' = '식사 초대'; '村特売' = '대형선 입항'; '竜職人' = '용 장인'; '行商' = '행상'; '行商特売' = '행상 특매'; '美容師猫' = '미용사 고양이'
  '村人個別の友好度' = '마을 NPC 개인 친밀도'; '港関係者の友好度合計' = '항구 관계자 친밀도 합계'; '工房関係者の友好度合計' = '공방 관계자 친밀도 합계'; '村全体の友好度合計' = '마을 전체 친밀도 합계'
  '港がレベル３' = '항구 LV3'; '工房がレベル３' = '공방 LV3' }
function Tr([string]$s) { if ($T.ContainsKey($s)) { $T[$s] } elseif ($s -eq '') { '' } else { throw "no term: $s" } }

# 1) 마을 NPC 유형 (표 2: 머리 2행 다음 3열씩)
$g = [HtmlGrid]::Parse($tables[1].Value)
$types = @{ '일반' = @(); '공방 관계자' = @(); '항구 관계자' = @() }; $hdr = $null
foreach ($row in $g) { $all = @($row | ForEach-Object { $_.Trim() }); if (($all -join '') -match '^●') { continue }; $cells = $all; if (-not ($cells -join '')) { continue }
  if (($cells -join ',') -eq '一般,工房関係者,港関係者') { $hdr = $cells; continue }
  if ($hdr) { for ($i = 0; $i -lt $cells.Count -and $i -lt 3; $i++) { $types[(Tr $hdr[$i])] += (Tr $cells[$i]) } } }

# 2) 퀘스트 레벨
$q = [HtmlGrid]::Parse($tables[2].Value) | Select-Object -Skip 1 | ForEach-Object { , @($_[0], $_[1]) }

# 3) 납품 아이템 (표 4: 4묶음 × (이름, 개수, 친밀도))
$g = [HtmlGrid]::Parse($tables[3].Value); $req = [ordered]@{}
foreach ($base in 0, 4, 8, 12) { for ($r = 1; $r -lt $g.Count; $r++) { $row = $g[$r]; if ($row.Length -le $base + 2 -or -not $row[$base]) { continue }
  $k = KoItem $row[$base]; if (-not $req.Contains($k)) { $req[$k] = @{ ja = ($row[$base] -replace "`n", ' '); tiers = @() } }
  $req[$k].tiers += , @(($row[$base + 1] -replace '個', '개'), $row[$base + 2]) } }

# 4) 이벤트
$ev = [HtmlGrid]::Parse($tables[4].Value) | Select-Object -Skip 1 | ForEach-Object { , @((Tr $_[0]), (Tr $_[1]), $_[2], $(if ($_.Length -gt 3) { Tr $_[3] } else { '' })) }

# 5) 선물 (표 6), 누적 인원 (표 7)
$gift = [HtmlGrid]::Parse($tables[5].Value) | Select-Object -Skip 1 | ForEach-Object { $r = $_; , @(($r[0] -replace '１', '1' -replace '２', '2' -replace '３', '3' -replace '４', '4' -replace '５', '5' -replace '回目', '회째'), "$(KoItem $r[1]) $($r[2])", "$(KoItem $r[3]) $($r[4])", "$(KoItem $r[5]) $($r[6])") }
$cum = [HtmlGrid]::Parse($tables[6].Value) | Select-Object -Skip 1 | ForEach-Object { $n = $_[0] -replace '人目', '' ; $n = -join ($n.ToCharArray() | ForEach-Object { if ([int]$_ -ge 0xFF10 -and [int]$_ -le 0xFF19) { [char]([int]$_ - 0xFF10 + 48) } else { $_ } }); , @("${n}번째", ($_[1] -replace '星鉄', '성철 ')) }

# 6) 식사 초대 (표 8)
$meal = [HtmlGrid]::Parse($tables[7].Value); $who = $meal[1] | Select-Object -Skip 1 | ForEach-Object { (($_ -split "`n") | ForEach-Object { Tr $_ }) -join ', ' }
$fx = { param($s) $s -replace '体力', '체력' -replace 'スタミナ', '스태미나' -replace '防御', '방어' -replace '攻撃', '공격' }
$mealRows = $meal | Select-Object -Skip 2 | ForEach-Object { , @((($_[0] -replace 'マイハウスレベル', '마이하우스 LV') -replace '１','1' -replace '２','2' -replace '３','3'), (& $fx $_[1]), (& $fx $_[2]), (& $fx $_[3])) }

# HTML
$sb = New-Object Text.StringBuilder
function A($s) { [void]$sb.AppendLine($s) }
A @'
<!doctype html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'self' file:; script-src 'self' 'unsafe-inline' file:; style-src 'self' 'unsafe-inline' file:; img-src 'self' data: file: https://acropils.goatcounter.com; font-src 'self' data: file:; connect-src 'self' https://hitscounter.dev https://acropils.goatcounter.com; worker-src 'self' blob:; object-src 'none'; base-uri 'self'; form-action 'none'">
<link rel="icon" type="image/png" sizes="32x32" href="images/favicon-32.png"><link rel="icon" type="image/png" sizes="16x16" href="images/favicon-16.png"><link rel="apple-touch-icon" href="images/apple-touch-icon.png">
<title>마을 NPC와의 교류 | 몬스터헌터2 (DOS) DB</title>
<link rel="stylesheet" href="assets/guide.css">
<link rel="stylesheet" href="assets/icons.css">
<style>
@font-face { font-family:"Spoqa Han Sans Neo"; src:url("fonts/SpoqaHanSansNeo-Regular.woff2") format("woff2"); font-weight:400 }
@font-face { font-family:"Spoqa Han Sans Neo"; src:url("fonts/SpoqaHanSansNeo-Medium.woff2") format("woff2"); font-weight:500 700 }
@font-face { font-family:"M PLUS Rounded 1c"; src:url("fonts/MPLUSRounded1c-Regular.woff2") format("woff2"); font-weight:400 }
@font-face { font-family:"Wanted Sans"; src:url("fonts/WantedSans-Regular.woff2") format("woff2"); font-weight:400; unicode-range:U+0020-007E,U+00A0-00FF,U+2010-2027,U+2030-203A }
@font-face { font-family:"Wanted Sans"; src:url("fonts/WantedSans-Medium.woff2") format("woff2"); font-weight:500 700; unicode-range:U+0020-007E,U+00A0-00FF,U+2010-2027,U+2030-203A }
:root { --bg:#f6f1e7; --card:#fffdf8; --ink:#2b2621; --sub:#6f665c; --line:#ddd2c2; --head:#efe4d1; --acc:#8a3b1e; }
:root[data-theme="dark"] { --bg:#1d1a17; --card:#26221e; --ink:#ece5da; --sub:#a59a8c; --line:#3b352f; --head:#302a24; --acc:#e08a5c; }
* { box-sizing:border-box } body { margin:0; background:var(--bg); color:var(--ink); font:14px/1.7 "Wanted Sans","Spoqa Han Sans Neo","Malgun Gothic","Apple SD Gothic Neo",sans-serif }
main { max-width:960px; margin:0 auto; padding:24px 16px 64px }
h1 { font-size:24px; margin:0 0 4px } h2 { font-size:24px; margin:32px 0 10px; color:var(--acc) }
.sub { color:var(--sub) }
table { border-collapse:collapse; width:100%; background:var(--card) }
th, td { border:1px solid var(--line); padding:6px 8px; text-align:left; vertical-align:top } th { background:var(--head); font-weight:700 }
td.n { text-align:right; white-space:nowrap } .ja { color:var(--sub); font-family:"M PLUS Rounded 1c","Wanted Sans","Spoqa Han Sans Neo",sans-serif } .xw { overflow-x:auto }
input[type=search] { width:100%; max-width:360px; padding:8px 10px; border:1px solid var(--line); border-radius:6px; background:var(--card); color:var(--ink); font:inherit; margin:4px 0 10px }
p.note { color:var(--sub); margin:6px 0 } .tips { background:var(--card); border:1px solid var(--line); border-radius:8px; padding:6px 14px } .tips p { margin:8px 0 } .eff { color:var(--sub); font-size:12px } .star { font-size:14px }
:root { --red:#c0201a } :root[data-theme="dark"] { --red:#ff5a4a }
h2.why { color:var(--red); font-weight:700 } .whybox, .whybox b { color:var(--ink); font-weight:700 } u.lv { text-decoration:underline; text-decoration-thickness:2px; text-underline-offset:3px } .whybox { background:var(--card); border:2px solid var(--red); border-radius:8px; padding:4px 14px } ul.why { margin:6px 0 10px; padding-left:20px } ul.why li { margin:4px 0 }
ol.tips { background:var(--card); border:1px solid var(--line); border-radius:8px; padding:8px 14px 8px 34px } ol.tips > li { margin:8px 0 } ol.best { margin:6px 0; padding-left:22px } ol.best li { margin:2px 0 }
footer { margin-top:40px; color:var(--sub) }
ul.sum { margin:6px 0 4px; padding-left:20px; font-size:15px } ul.sum li { margin:2px 0 }
:root { --grn:#1f7a3a } :root[data-theme="dark"] { --grn:#6fd08c }
.redb { color:var(--red); font-weight:700 } .lvup { color:var(--grn); font-weight:700 } .lvnpc { color:var(--grn) } .ptabs button.lvnpc { color:var(--grn); border-color:var(--grn) } .ptabs button.lvnpc.on { background:var(--grn); border-color:var(--grn); color:var(--bg) } .who { font-weight:700 } .pt { color:var(--sub); white-space:nowrap }
.late { display:inline-block; font-size:11px; line-height:1.4; padding:0 6px; border-radius:9px; color:var(--acc); border:1px solid var(--acc); vertical-align:1px }
.reel { background:var(--card); border:1px solid var(--line); border-radius:10px; padding:10px; box-shadow:inset 0 0 0 3px var(--head) }
.reel .cell { display:flex; gap:12px; align-items:center; padding:10px 6px; border-bottom:1px dashed var(--line) }
.reel.js .cell { border-bottom:0; box-sizing:border-box }
.reel .no { flex:none; flex-direction:column; width:58px; height:58px; border-radius:10px; background:var(--head); border:2px solid var(--acc); color:var(--acc); font-size:24px; font-weight:700; display:flex; align-items:center; justify-content:center; line-height:1 } .reel .no small { font-size:11px; color:var(--sub); font-weight:400; margin-bottom:2px }
.reel .tx { flex:1; font-size:15px; line-height:1.75 }
.reel.js .reel-win { overflow:hidden; position:relative; border-radius:8px; background:var(--bg); outline:none; -webkit-mask-image:linear-gradient(transparent 0, #000 10px, #000 calc(100% - 10px), transparent 100%); mask-image:linear-gradient(transparent 0, #000 10px, #000 calc(100% - 10px), transparent 100%) }
.reel.js .reel-win:focus-visible { box-shadow:0 0 0 2px var(--acc) }
.reel.js .reel-strip { transition:transform .5s cubic-bezier(.18,1.25,.4,1); will-change:transform }
.reel.spin .reel-strip { filter:blur(1.5px) }
.reel.end .no { background:var(--acc); color:var(--bg); border-color:var(--acc) } .reel.end .no small { color:var(--bg) }
.reel-nav { display:none } .reel.js .reel-nav { display:flex; align-items:center; gap:6px; margin-top:10px }
.reel-nums { flex:1; display:grid; grid-template-columns:repeat(7, minmax(0, 1fr)); gap:4px } .reel .rn { font-size:13px; white-space:nowrap }
.reel button { font:inherit; cursor:pointer; color:var(--ink); background:var(--bg); border:1px solid var(--line); border-radius:6px; padding:4px 0 }
.reel button:hover:not(:disabled) { border-color:var(--acc) } .reel button:disabled { opacity:.35; cursor:default }
.reel .rv { padding:4px 12px } .reel .rn.done { color:var(--sub); background:var(--head) } .reel .rn.on { background:var(--acc); border-color:var(--acc); color:var(--bg); font-weight:700 }
@media (max-width:600px) { .reel-nums { grid-template-columns:repeat(auto-fill, minmax(58px, 1fr)) } .reel .no { width:48px; height:48px; font-size:20px } .reel .tx { font-size:14px } }
@media (prefers-reduced-motion: reduce) { .reel.js .reel-strip { transition:none } }
ol.story { background:var(--card); border:1px solid var(--line); border-radius:8px; padding:8px 14px 8px 34px } ol.story > li { margin:6px 0 } ol.story > li.sub2 { list-style:none; margin-left:-4px; color:var(--sub); font-size:13px }
.ptabs { display:flex; flex-direction:column; gap:6px; margin:8px 0 12px } .pgrp { display:flex; flex-wrap:wrap; gap:6px; align-items:center } .pk { width:84px; color:var(--sub); font-size:13px }
.ptabs button { font:inherit; padding:4px 12px; border:1px solid var(--line); border-radius:16px; background:var(--card); color:var(--ink); cursor:pointer } .ptabs button:hover { border-color:var(--acc) } .ptabs button.on { background:var(--acc); border-color:var(--acc); color:var(--bg); font-weight:700 }
section.person { background:var(--card); border:1px solid var(--line); border-radius:8px; padding:4px 14px 12px } section.person h3 { font-size:20px; margin:10px 0 2px } section.person h3 .sub { font-size:14px; font-weight:400 } section.person h4 { margin:14px 0 6px; font-size:15px; color:var(--acc) }
ol.fixq { margin:0; padding-left:26px } ol.fixq > li { margin:0 0 8px } ol.fixq .fc { color:var(--sub); font-size:13px } section.person h4 .sub { font-size:12px; font-weight:400 }
img.npcshot { display:block; width:auto; height:auto; max-height:180px; max-width:100%; border-radius:6px; border:1px solid var(--line); margin:6px 0 4px } @media (min-width:760px) { img.npcshot { float:right; max-height:220px; margin:4px 0 8px 16px } section.person::after { content:''; display:block; clear:both } }
details.rep { margin:4px 0 } details.rep > summary { cursor:pointer; list-style:none; display:inline-flex; align-items:center; gap:8px; padding:6px 14px; border:1px solid var(--line); border-radius:16px; background:var(--bg); font-weight:700 } details.rep > summary::-webkit-details-marker { display:none } details.rep > summary::before { content:"▶"; font-size:11px; color:var(--acc); transition:transform .2s } details.rep[open] > summary::before { transform:rotate(90deg) } details.rep > summary:hover { border-color:var(--acc) } details.rep > summary::after { content:"펼치기"; font-weight:400; font-size:12px; color:var(--sub) } details.rep[open] > summary::after { content:"접기" } details.rep .cnt { color:var(--sub); font-weight:400 } details.rep[open] > .xw { margin-top:8px }
table.rp { max-width:560px } table.rp td { padding:4px 8px }
details.sec { margin:6px 0; background:var(--card); border:1px solid var(--line); border-radius:8px; padding:0 14px } details.sec > summary { cursor:pointer; font-size:16px; font-weight:700; padding:10px 0; list-style:none } details.sec > summary::-webkit-details-marker { display:none } details.sec > summary::before { content:"▶"; display:inline-block; font-size:11px; color:var(--acc); margin-right:8px; transition:transform .2s } details.sec[open] > summary::before { transform:rotate(90deg) } details.sec[open] { padding-bottom:12px } details.sec h2 { display:none }
@media (max-width:600px) { .pk { width:100% } }
#themebtn { font:inherit; display:inline-flex; align-items:center; gap:6px; padding:3px 10px; cursor:pointer; color:var(--ink); background:var(--card); border:1px solid var(--line); border-radius:6px } #themebtn.floating { position:fixed; top:12px; right:16px; z-index:30 } #themebtn .ti { color:var(--acc) }
</style><script src="assets/theme.js"></script></head><body>
<header class="top"><div class="wrap"><a class="logo" href="index.html">몬스터헌터2 (DOS) DB</a><nav><a href="index.html">홈</a><a href="weapons.html">무기</a><a href="armor.html">방어구</a><a href="armor-skills.html">스킬</a><a href="items.html">아이템</a><a href="bestiary.html">몬스터</a><a href="quests.html">퀘스트</a><a href="maps.html">지역</a><a href="meals.html">식사</a><a href="miscellany.html">기타</a><a href="villagepeople.html" class="on">⭐의뢰⭐</a><a href="simulator.html">장비 시뮬</a></nav></div></header>
<main>
<h1>마을 NPC와의 교류</h1>
'@
# 효율: 1개당 친밀도(요구 수 단계 중 가장 좋은 값). 상위 15%에 ⭐
$eff = @{}; $bestTier = @{}; foreach ($k in $req.Keys) { $best = 0.0; foreach ($t in $req[$k].tiers) { $c = [double](($t[0] -replace '[^0-9]', '')); $pt = [double](($t[1] -replace '[^0-9]', '')); if ($c -gt 0 -and $pt / $c -gt $best) { $best = $pt / $c; $bestTier[$k] = "$($t[0]) → $($t[1])" } }; $eff[$k] = $best }
$sorted = @($eff.Values | Sort-Object -Descending); $cut = $sorted[[Math]::Min($sorted.Count - 1, [Math]::Ceiling($sorted.Count * 0.15) - 1)]
$starKeys = @($eff.Keys | Where-Object { $eff[$_] -ge $cut } | Sort-Object @{ e = { $eff[$_] }; Descending = $true }, @{ e = { $_ } })


# 1-2) 마을 진행 순서 + 마을 NPC별 의뢰 (게임 데이터 ov3에서 직접 읽음, tools/VillageReq.cs)
. "$PSScriptRoot\villagepeople_offers.ps1"

# 2) 효율적으로 올리는 팁 (순서대로) — 아래 참고 표와 함께 접어 둔다
A '<h2>참고 표</h2><p class="note">필요한 표만 눌러 펼치세요.</p>'
# 대형선 입항 조건 (2026-12-03, docs/analysis-14-port-ship.md: mh2-decomp Village_CheckMilestone·Shop_BuildStock, ov3 0x7E8350 확인)
A '<details class="sec"><summary>대형선 입항</summary><p class="note">대형선이 완성된 뒤 가끔 점보 마을 항구에 배가 들어와, 도구점과 식재료점 상품이 늘어납니다. 확률·날짜·계절과는 관계없고 아래 조건으로만 정해집니다.</p><ol class="tips">'
A '<li><b><u class=lv>항구 LV3</u></b> 상태에서 <b>항구 관계자</b>(조선소 대장・조합점 주인・도구점 주인・식재료 상인) 의뢰로 얻은 친밀도 누적이 <b>50pt 단위</b>(50・100・150…)를 넘을 때마다 입항이 예약됩니다. 납품 의뢰와 <b>의뢰 퀘스트</b>(아래 「퀘스트 레벨별 친밀도」 ★1 6pt ~ ★4 12pt) 둘 다 셉니다.</li>'
A '<li>납품으로 넘겼으면 <b>다음 퀘스트를 마치고 마을로 돌아올 때</b>(성공・실패와 관계없음), 항구 관계자의 의뢰 퀘스트를 클리어해서 넘겼으면 <b>그 퀘스트에서 돌아오자마자</b> 배가 들어와 있습니다.</li>'
A '<li>입항 상태는 <b>퀘스트를 하나 더 마칠 때까지</b> 이어집니다. 그 사이에 장을 보세요.</li></ol>'
A '<div class="xw"><table><tr><th>가게</th><th>입항 때 바뀌는 상품</th></tr>'
A '<tr><td>도구점 주인<div class=ja>「방금 항구의 대형선이 돌아왔어요!」</div></td><td>추가: 낚시반딧불, 낚시용파리미끼, 벌꿀, 마비함정, 개축달인・장인술, 개축달인・금전술<br>빠짐: 회복약</td></tr>'
A '<tr><td>식재료 상인<div class=ja>「오늘은 특별한 날이야!」</div></td><td>추가: 하얀반점토마토, 은쌀풀, 민물장어, 스파이스웜</td></tr>'
A '</table></div></details>'
$qpt = ($q | ForEach-Object { "{0} {1}" -f ($_[0] -replace '１','1' -replace '２','2' -replace '３','3' -replace '４','4'), $_[1] }) -join ', '
A '<details class="sec"><summary>친밀도를 효율적으로 올리는 순서</summary><ol class="tips">'
A '<li><b>공방부터 노리기:</b> <b><u class=lv>공방 LV3</u></b>이고 공방 관계자 친밀도 합계가 <b>20pt</b>면 「용 장인」, <b><u class=lv>항구 LV3</u></b>이고 항구 관계자 합계가 <b>50pt</b>마다 「대형선 입항」이 생깁니다. 공방 쪽 필요량이 적으니 먼저 노리기 좋습니다.</li>'
A '<li><b>납품은 아래 순서의 아이템부터:</b> 1개당 친밀도가 높은 순서입니다. 요구 수가 여러 단계면 적힌 단계로 납품할 때 가장 효율이 좋습니다.<ol class="best">'
foreach ($k in $starKeys) { A ("<li><b>{0}</b> <span class=eff>{1:0.##}pt/개 ({2})</span></li>" -f (Esc $k), $eff[$k], (Esc $bestTier[$k])) }
A '</ol></li></ol></details>'

A '<details class="sec"><summary>퀘스트 레벨별 친밀도</summary><div class="xw"><table style="max-width:320px"><tr><th>퀘스트 레벨</th><th>친밀도</th></tr>'
foreach ($r in $q) { A ("<tr><td>{0}</td><td class=n>{1}</td></tr>" -f (Esc ($r[0] -replace '１', '1' -replace '２', '2' -replace '３', '3' -replace '４', '4')), (Esc $r[1])) }
A '</table></div></details>'
A '<details class="sec"><summary>납품 아이템별 친밀도</summary><p class="note">같은 아이템도 요구 수가 많으면 친밀도가 더 오릅니다. 이름으로 찾을 수 있습니다. <b>⭐ = 1개당 친밀도가 높은 효율 좋은 납품</b>(상위 15%).</p>'
A '<input type="search" id="q" placeholder="아이템 이름 검색 (예: 버섯)" oninput="f()"><div class="xw"><table id="items"><tr><th>아이템</th><th>요구 수 → 친밀도</th></tr>'
# 아이템 페이지(items.html) 링크: 일본어 이름 → item-번호 (없으면 한글 이름으로)
$itemJa = @{}; $itemKo = @{}
$ih = [IO.File]::ReadAllText("$root\guide\items.html", (New-Object Text.UTF8Encoding $false))
foreach ($m in [regex]::Matches($ih, '<tr id="item-(\d+)"><td>.*?<b>((?:[^<]|<wbr>)+?) <span class="ja">([^<]+)</span>')) { $id = $m.Groups[1].Value; if (-not $itemJa[$m.Groups[3].Value]) { $itemJa[$m.Groups[3].Value] = $id }; if (-not $itemKo[($m.Groups[2].Value -replace '<wbr>','').Trim()]) { $itemKo[($m.Groups[2].Value -replace '<wbr>','').Trim()] = $id } }
$linked = 0; $unlinked = @()
foreach ($k in ($req.Keys | Sort-Object)) { $v = $req[$k]; $tiers = ($v.tiers | ForEach-Object { "$($_[0]) → $($_[1])" }) -join '<br>'
  $star = if ($eff[$k] -ge $cut) { '<span class="star" title="1개당 친밀도가 높은 납품">⭐</span> ' } else { '' }
  $jaBase = ($v.ja -replace '\s*（[^）]*）\s*$', '').Trim()
  $iid = if ($itemJa[$v.ja]) { $itemJa[$v.ja] } elseif ($itemJa[$jaBase]) { $itemJa[$jaBase] } else { $itemKo[$k] }
  $nm = if ($iid) { $linked++; "<a class=""xlink"" href=""items.html#item-$iid"">$(Esc $k)</a>" } else { $unlinked += $k; (Esc $k) }
  A ("<tr><td>{0}{1}<div class=ja>{2}</div></td><td>{3}<div class=eff>1개당 최대 {4:0.##}pt</div></td></tr>" -f $star, $nm, (Esc $v.ja), $tiers, $eff[$k]) }
"item links: $linked, no link: $($unlinked -join ", ")"
A '</table></div></details>'
A '<details class="sec"><summary>이벤트 발생 조건</summary><div class="xw"><table><tr><th>이벤트</th><th>필요한 친밀도</th><th>필요량</th><th>추가 조건</th></tr>'
foreach ($r in $ev) { A ("<tr><td>{0}</td><td>{1}</td><td class=n>{2}</td><td>{3}</td></tr>" -f (Esc $r[0]), (Esc $r[1]), (Esc $r[2]), (Esc $r[3])) }
A '</table></div></details>'
A '<details class="sec"><summary>마을 NPC에게 받는 선물</summary><p class="note">선물은 마을 NPC 유형마다 다릅니다. 1~5회째는 아래 순서이고, 6회째부터는 같은 유형의 선물 중 무작위입니다.</p>'
A '<div class="xw"><table><tr><th></th><th>일반</th><th>공방 관계자</th><th>항구 관계자</th></tr>'
foreach ($r in $gift) { A ("<tr><td>{0}</td><td>{1}</td><td>{2}</td><td>{3}</td></tr>" -f (Esc $r[0]), (Esc $r[1]), (Esc $r[2]), (Esc $r[3])) }
A '</table></div>'
A '<p class="note">선물을 준 마을 NPC가 누적으로 아래 인원이 되면 유형과 관계없이 성철을 받습니다. 21번째부터는 다시 1부터 셉니다.</p>'
A '<div class="xw"><table style="max-width:320px"><tr><th>누적 인원</th><th>받는 아이템</th></tr>'
foreach ($r in $cum) { A ("<tr><td>{0}</td><td>{1}</td></tr>" -f (Esc $r[0]), (Esc $r[1])) }
A '</table></div></details>'
A '<details class="sec"><summary>식사 초대</summary><p class="note">식사 효과는 초대한 사람의 유형(A·B·C)과 마이하우스 레벨에 따라 정해집니다.</p>'
A '<div class="xw"><table><tr><th></th><th>A 유형</th><th>B 유형</th><th>C 유형</th></tr>'
A ("<tr><td>초대하는 사람</td><td>{0}</td><td>{1}</td><td>{2}</td></tr>" -f (Esc $who[0]), (Esc $who[1]), (Esc $who[2]))
foreach ($r in $mealRows) { A ("<tr><td>{0}</td><td>{1}</td><td>{2}</td><td>{3}</td></tr>" -f (Esc $r[0]), (Esc $r[1]), (Esc $r[2]), (Esc $r[3])) }
A '</table></div></details>'
A @'
<footer>자료: <a href="https://wiki.mholdschool.com/mh2/">Monster Hunter Oldschool MH2 Wiki</a>, mmPotato 「モンスターハンター２解析情報」<br>조합법: <a href="https://w.atwiki.jp/alter2/pages/32.html">ＭＨ２@Wiki 「調合」</a><br>용어는 몬스터헌터 2 (도스) 한글 패치 표기를 따랐습니다. 지도・아이콘・몬스터 그림은 같은 위키의 것입니다.<br>
글꼴: <a href="fonts/LICENSE_SpoqaHanSansNeo.txt">Spoqa Han Sans Neo</a>, 영문 <a href="fonts/LICENSE_WantedSans.txt">Wanted Sans</a>, 일본어 <a href="fonts/LICENSE_MPLUSRounded1c.txt">M PLUS Rounded 1c</a> (SIL Open Font License 1.1), 제목 G마켓 산스.</footer>
</main>
<script>
function f(){ var q=document.getElementById('q').value.trim(); var rows=document.querySelectorAll('#items tr'); for (var i=1;i<rows.length;i++){ rows[i].style.display = (!q || rows[i].textContent.indexOf(q)>=0) ? '' : 'none'; } }
</script>
<script src="assets/guide.js"></script>
</body></html>
'@
New-Item -ItemType Directory -Force "$root\guide" | Out-Null
[IO.File]::WriteAllText("$root\guide\villagepeople.html", $sb.ToString(), $u8)
"items $($req.Count), events $($ev.Count), gifts $($gift.Count), meal rows $($mealRows.Count), types " + (($types.Keys | ForEach-Object { "$_=$($types[$_].Count)" }) -join ' ')
