# build_villagepeople.ps1 안에서 점(.)으로 불러 쓴다: 「마을 진행 순서」와 「마을 사람별 의뢰」(버튼 탭) 부분.
# 자료: ov3 원본(work/img_backup/ov3_iso.bin)의 의뢰 표(tools/VillageReq.cs), 진행 조건은 mh2-decomp(CC0)의
#   src/lobby/village_progress.c(Village_UpdateProgress), offer_menu.c(OfferMenu_BuildList, OfferMenu_Deliver), village_offers.c(Offer_Generate, Offer_AddPoints)
Add-Type -Path "$root\work\guide\tools\VillageReq.cs"
$ov3 = [IO.File]::ReadAllBytes("$root\work\img_backup\ov3_iso.bin")
$vNpc = [VillageReq]::Npcs($ov3); $vDef = [VillageReq]::Defs($ov3); $vSt = [VillageReq]::Stories($ov3); $vMile = [VillageReq]::Milestones($ov3)

# 아이템 번호 → 한글 이름(세이브 에디터의 이름 표, ov0 원본에서 만든 것), 의뢰 제목 일본어 → 한글(ov3 번역 사전)
$idName = @{}; foreach ($l in [IO.File]::ReadAllLines("$root\work\saveeditor\Core\Data\items.tsv", $u8) | Select-Object -Skip 1) { $c = $l -split "`t"; $idName[[int]$c[0]] = $c[1] }
$ttl = @{}; foreach ($l in [IO.File]::ReadAllLines("$root\work\trans\dict_ov3_b14.tsv", $u8) | Select-Object -Skip 1) { $c = $l -split "`t"; if ($c.Count -ge 2 -and -not $ttl.ContainsKey($c[0])) { $ttl[$c[0]] = $c[1] } }
function VName([int]$id) { $n = $idName[$id]; if (-not $n) { throw "no item name: $id" }; $n }
function VTitle([string]$ja) { $k = $ttl[$ja]; if (-not $k) { throw "no title: $ja" }; ($k -replace '^[◆◇]', '' -replace '[◆◇]$', '') }
# 아이템 페이지 링크(한글 이름 → items.html#item-N)
$vLink = @{}; $ihv = [IO.File]::ReadAllText("$root\guide\items.html", $u8)
foreach ($m in [regex]::Matches($ihv, '<tr id="item-(\d+)"><td>.*?<b>((?:[^<]|<wbr>)+?) <span class="ja">')) { $k = ($m.Groups[2].Value -replace '<wbr>', '').Trim(); if (-not $vLink[$k]) { $vLink[$k] = $m.Groups[1].Value } }
function VItem([int]$id) { $n = VName $id; $i = $vLink[$n]; if ($i) { "<a class=""xlink"" href=""items.html#item-$i"">$(Esc $n)</a>" } else { Esc $n } }
function VWants($st) { ($st.Wants | ForEach-Object { "$(VItem $_.Item) ×$($_.Count)" }) -join ', ' }
function S([int]$i) { "「$(Esc (VTitle $vSt[$i].Title))」" }
function Lv([string]$s) { "<span class=""lvup"">$s</span>" }
$lvNpc = @("촌장", "공방 할머니", "조선소 대장")   # 주점・공방・항구 LV을 올리는 의뢰를 주는 사람(초록 이름)
function LvC([string]$s) { if ($lvNpc -contains $s) { " lvnpc" } else { "" } }
function Who([string]$s) { "<span class=""who$(LvC $s)"">$s</span>" }

$kindName = '일반', '공방 관계자', '항구 관계자'
$people = '촌장', '교관', '라이벌 헌터', '잡화고양이', '용인족 언니', '수행 중인 여자 헌터', '공방 할머니', '공방 둘째 제자', '공방 새 제자', '공방 수제자', '조선소 대장', '조합점 주인', '도구점 주인', '식재료 상인'
$QN = @{ 1001 = '밀림 환경을 익혀라!'; 5001 = '방패게 수렵 작전!'; 5002 = '밀림을 가르는 폭우'; 5003 = '모래폭풍의 용'; 5004 = '눈보라의 소환자'; 5005 = '홍염 왕비'; 5006 = '모래에 진 태양'; 5007 = '염비룡이 깃든 탑'; 6001 = '흑랑조의 역습!'; 6002 = '노산룡을 격퇴하라!'; 1076 = '하늘의 왕의 땅'; 1029 = '고고한 일각룡'; 5008 = '고고한 일각룡을 수렵하라!'; 1019 = '짙은 숲의 환영'; 1052 = '사일런트'; 1079 = '정적의 용' }
# 퀘스트 페이지(quests.html) 앵커: 점보 마을 긴급・이야기 퀘스트. 빌드 때 앵커와 제목이 맞는지 확인한다
$QA = @{ 1001 = "q-jumbo-0-0-0"; 5001 = "q-jumbo-2-1-0"; 5002 = "q-jumbo-2-0-1"; 5003 = "q-jumbo-2-1-1"; 5004 = "q-jumbo-2-2-0"; 5005 = "q-jumbo-2-3-0"; 5006 = "q-jumbo-2-1-2"; 5007 = "q-jumbo-2-4-0"; 6001 = "q-jumbo-2-0-0"; 6002 = "q-jumbo-1-0-0"; 1076 = "q-kokoto-0-3-0"; 1029 = "q-kokoto-0-1-1"; 5008 = "q-kokoto-1-0-0"; 1019 = "q-kokoto-0-0-0"; 1052 = "q-kokoto-0-2-0"; 1079 = "q-kokoto-0-3-1" }
$qh = [IO.File]::ReadAllText("$root\guide\quests.html", $u8)
foreach ($k in $QA.Keys) { if ($qh -notmatch ('id="' + $QA[$k] + '"><summary>[^\n]*?<b>' + [regex]::Escape($QN[$k]) + '</b>')) { throw "quest anchor mismatch: $k $($QA[$k])" } }
function Qn([int]$id) { "「<a class=""xlink"" href=""quests.html#$($QA[$id])"">$(Esc $QN[$id])</a>」" }
$m1 = $vMile[0]; $m2 = $vMile[1]
if (($m1 -join ',') -ne ($m2 -join ',')) { throw "공방・항구 단계 pt가 다름: $($m1 -join ',') / $($m2 -join ',')" }

# ── 마을 진행 순서 ──
A '<h2>점보마을 진행 순서</h2>'
A '<p class="note">점보마을 스토리 순서입니다. ◀ ▶나 번호 칸을 누르거나 [자동 진행]으로 넘겨 확인할 수 있습니다. <span class="lvup">초록 글씨</span>는 시설 LV이 오르는 단계입니다. 시설 LV은 조건을 채운 뒤 <b>마을로 돌아오거나 날이 바뀔 때 한 번에 한 단계씩</b> 오릅니다. 사냥 = 마을의 <b>프리 퀘스트</b>에서 그 몬스터를 토벌 또는 포획.</p>'
$steps = @()
$steps += ("첫 퀘스트 {0} 클리어 → {1} 납품 {2}" -f (Qn 1001), (Who '촌장'), (S 10))
$steps += ("프리 퀘스트에서 도스람포스 사냥 → {0} 납품 {1} → 조합점이 열림" -f (Who '조합점 주인'), (S 11))
$steps += ("프리 퀘스트에서 도스팡고 사냥 → {0} 납품 {1} → <b>마을 사람 반복 의뢰가 생기기 시작</b>" -f (Who '촌장'), (S 12))
$steps += ("{0} 납품 {1} → 프리 퀘스트에서 도스가레오스 사냥 → {0} 긴급 퀘스트 {2} 클리어 → {3}, 공방 할머니・조선소 대장의 고정 납품이 열림" -f (Who '촌장'), (S 13), (Qn 5001), (Lv '주점 LV2'))
$steps += ("{0} 고정 납품 5개(아래 「공방 할머니」 버튼) → 2번째 {1} 완료 {2}, 5번째 {3} 완료 {4}" -f (Who '공방 할머니'), (S 1), (Lv '공방 LV2'), (S 4), (Lv '공방 LV3'))
$steps += ("{0} 고정 납품 5개(아래 「조선소 대장」 버튼) → 2번째 {1} 완료 {2}, 5번째 {3} 완료 {4}" -f (Who '조선소 대장'), (S 6), (Lv '항구 LV2'), (S 9), (Lv '항구 LV3'))
$steps += ('<b>공방・항구 다음 납품 열기:</b> ' + '공방・항구 고정 납품은 앞 납품을 끝내고, 그쪽 관계자(공방 4명 / 항구 4명)의 <b>반복 의뢰(납품・퀘스트)로 친밀도를 쌓아야</b> 다음 것이 나옵니다. 1번째를 끝낸 뒤부터 센 누적 pt: 2번째 {0}pt, 3번째 {1}pt, 4번째 {2}pt, 5번째 {3}pt (다음 납품이 나와 기다리는 동안 쌓은 pt는 세지 않음). 8번 이후 이야기와 함께 진행됩니다.' -f $m1[1], $m1[2], $m1[3], $m1[4])
$steps += ("프리 퀘스트에서 게리오스 사냥 → 바바콩가 사냥 → {0} 납품 {1}" -f (Who '행상 할머니'), (S 14))
$steps += ("{0} 퀘스트 {1} → {2} 클리어 → 주점(오후)의 용인족 언니에게 말 걸기" -f (Who '용인족 언니'), (Qn 5002), (Qn 5003))
$steps += ("프리 퀘스트에서 도도블랑고・리오레이아 사냥 → {0} 납품 {1} → 용인족 언니에게 다시 말 걸기" -f (Who '잡화고양이'), (S 15))
$steps += ("{0} 퀘스트 {1}(풍상룡 토벌) 클리어 → <b>반복 의뢰에 후반 목록이 추가됨</b>" -f (Who '촌장'), (Qn 5004))
$steps += ("프리 퀘스트에서 쇼군기자미・그라비모스 사냥 → {0} 납품 {1} → {2}" -f (Who '촌장'), (S 16), (Lv '주점 LV3'))
$steps += ("{0} 납품 {1} → {2} 퀘스트 {3} → {4} → {5}(염비룡)" -f (Who '용인족 언니'), (S 17), (Who '촌장'), (Qn 5005), (Qn 5006), (Qn 5007))
$steps += '그 뒤로는 반복 의뢰만 계속 나옵니다(끝 없음). 고정 의뢰는 한 번씩만 나옵니다.'
# 슬롯머신 릴: 한 칸에 한 단계. ▶/◀・번호 칸・자동 진행으로 굴리고, 마지막 칸에서 멈춘다(처음으로 돌아가지 않음).
# 스크립트가 없으면 모든 칸이 차례로 보인다(.reel.js 일 때만 창을 한 칸 높이로 자름).
function Reel([string]$id, $st) {
  $cols = if ($st.Count -ne 14) { " style=""grid-template-columns:repeat($($st.Count), 1fr)""" } else { '' }
  A "<div class=""reel"" id=""$id""><div class=""reel-win""><div class=""reel-strip"">"
  for ($i = 0; $i -lt $st.Count; $i++) { A ("<div class=""cell"" data-n=""{0}""><div class=""no"">{0}<small>/{1}</small></div><div class=""tx"">{2}</div></div>" -f ($i + 1), $st.Count, $st[$i]) }
  A "</div></div><div class=""reel-nav""><button type=""button"" class=""rv prev"" aria-label=""이전 단계"">◀</button><div class=""reel-nums""$cols>"
  for ($i = 0; $i -lt $st.Count; $i++) { A ("<button type=""button"" class=""rn"" data-i=""{0}"">{1}</button>" -f $i, ($i + 1)) }
  A '</div><button type="button" class="rv next" aria-label="다음 단계">▶</button></div><div class="reel-ctl"><button type="button" class="rv play">▶ 1번부터 자동 진행</button></div></div>' }
Reel 'reel' $steps

# ── 코코트 마을 진행 순서 (점보 마을 엔딩 뒤) ──
# mh2-decomp: ship_mine_menus.c ShipMenu_IsOffered(조건 26 + 항구 LV3), talk_scripts.c Talk_Check69(코코트 촌장 = NPC 105),
#   town_input.c Town_SleepEventPending(조건 81), quest_desk_draw.c Monster_IsAvailableOffline(리오레우스 = 조건 79 + 코코트, 모노블로스 = 조건 82, 오나즈치 = 조건 84)
$ks = @()
$ks += ("{0} 퀘스트 {1} 클리어 + {2} → {3}에게 말 걸어 대형선을 타고 코코트 마을로" -f (Who '촌장'), (Qn 5007), (Lv '항구 LV3'), (Who '조선소 대장'))
$ks += ("<b>코코트 촌장</b>에게 말 걸기 → 리오레우스 퀘스트가 열림({0} 등, 코코트에 있을 때만)" -f (Qn 1076))
$ks += '프리 퀘스트에서 리오레우스 사냥 → <b>코코트 촌장</b>에게 다시 말 걸기'
$ks += '코코트의 <b>마이하우스 침대에서 자기</b> → 이벤트 + 태도 1개를 장비 상자에 받음(<b class="redb">장비 상자에 빈칸이 있어야 함</b>)'
$ks += ("모노블로스 퀘스트({0} 등)와 <b>코코트 촌장</b> 긴급 퀘스트 {1}이 열림" -f (Qn 1029), (Qn 5008))
$ks += ("다른 몬스터를 모두 사냥(오나즈치・얀가루루가 제외) → 오나즈치 퀘스트 {0}・{1}・{2}가 열림" -f (Qn 1019), (Qn 1052), (Qn 1079))
$ks += '프리 퀘스트에서 오나즈치 사냥 → <b>코코트 촌장</b>에게 말 걸면 마지막 이벤트'
A '<h2>코코트 마을 진행 순서</h2>'
A '<p class="note">점보 마을 엔딩(「염비룡이 깃든 탑」) 뒤에 열리는 코코트 마을 순서입니다. 코코트 마을에는 납품 의뢰가 없고 퀘스트는 모두 토벌・수렵입니다.</p>'
Reel 'reel-kokoto' $ks
A @'
<script>
(function(){ function initReel(R){ R.classList.add('js');
 var win=R.querySelector('.reel-win'), strip=R.querySelector('.reel-strip'), cells=strip.querySelectorAll('.cell'), nums=R.querySelectorAll('.rn'),
   prev=R.querySelector('.prev'), next=R.querySelector('.next'), play=R.querySelector('.play'), N=cells.length, cur=0, H=0, timer=null,
   still=window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches;
 function size(){ H=0; for(var i=0;i<N;i++){ cells[i].style.height=''; H=Math.max(H, cells[i].offsetHeight); } for(var j=0;j<N;j++) cells[j].style.height=H+'px'; win.style.height=H+'px'; place(false); }
 function place(anim){ strip.style.transition = anim && !still ? '' : 'none'; strip.style.transform='translateY('+(-cur*H)+'px)'; if(!anim) void strip.offsetHeight; }
 function go(i, anim){ i=Math.max(0, Math.min(N-1, i)); if(i===cur && anim) return; var far=Math.abs(i-cur); cur=i;
   R.classList.toggle('spin', anim && !still && far>1); strip.style.transitionDuration = (anim ? Math.min(1.4, 0.35+0.09*far) : 0)+'s';
   place(anim); prev.disabled = cur===0; next.disabled = cur===N-1; R.classList.toggle('end', cur===N-1);
   for(var k=0;k<N;k++){ nums[k].classList.toggle('on', k===cur); nums[k].classList.toggle('done', k<cur); cells[k].setAttribute('aria-hidden', k===cur?'false':'true'); } }
 strip.addEventListener('transitionend', function(){ R.classList.remove('spin'); });
 function stop(){ if(timer){ clearInterval(timer); timer=null; play.textContent='▶ 1번부터 자동 진행'; } }
 prev.onclick=function(){ stop(); go(cur-1, true); }; next.onclick=function(){ stop(); go(cur+1, true); };
 for(var k=0;k<N;k++) nums[k].onclick=function(){ stop(); go(+this.getAttribute('data-i'), true); };
 play.onclick=function(){ if(timer){ stop(); return; } go(0, cur!==0); play.textContent='■ 멈춤';
   timer=setInterval(function(){ if(cur>=N-1){ stop(); return; } go(cur+1, true); if(cur>=N-1) stop(); }, 2600); };
 win.addEventListener('keydown', function(e){ if(e.key==='ArrowDown'||e.key==='ArrowRight'){ stop(); go(cur+1,true); e.preventDefault(); } if(e.key==='ArrowUp'||e.key==='ArrowLeft'){ stop(); go(cur-1,true); e.preventDefault(); } });
 win.tabIndex=0; window.addEventListener('resize', size); size(); go(0, false);
 if(document.fonts && document.fonts.ready) document.fonts.ready.then(size); }
 var all=document.querySelectorAll('.reel'); for(var r=0;r<all.length;r++) initReel(all[r]); })();
</script>
'@

# ── 마을 사람별 의뢰 (버튼 탭) ──
# 고정 의뢰: 사람 → (열리는 조건, 의뢰, 끝내면)
$fixed = @{}
$fixed['촌장'] = @(
  @("첫 퀘스트 $(Qn 1001) 클리어", "납품 $(S 10) — $(VWants $vSt[10]) <span class=pt>$($vSt[10].Points)pt</span>", '조합점 주인 납품으로 이어짐'),
  @('프리 퀘스트에서 도스팡고 사냥', "납품 $(S 12) — $(VWants $vSt[12]) <span class=pt>$($vSt[12].Points)pt</span>", '<b>반복 의뢰 시작</b>'),
  @("$(S 12) 완료", "납품 $(S 13) — $(VWants $vSt[13]) <span class=pt>$($vSt[13].Points)pt</span>", '프리 퀘스트에서 도스가레오스 사냥으로 이어짐'),
  @('프리 퀘스트에서 도스가레오스 사냥', "긴급 퀘스트 $(Qn 5001)", "$(Lv '주점 LV2'), 공방・항구 고정 납품 시작"),
  @("$(S 15) 완료 뒤 용인족 언니와 대화", "퀘스트 $(Qn 5004)(풍상룡 토벌)", '<b>반복 의뢰 후반 목록 추가</b>'),
  @('프리 퀘스트에서 쇼군기자미・그라비모스 사냥', "납품 $(S 16) — $(VWants $vSt[16]) <span class=pt>$($vSt[16].Points)pt</span>", (Lv '주점 LV3')),
  @("용인족 언니의 $(S 17) 완료", "퀘스트 $(Qn 5005) → $(Qn 5006) → $(Qn 5007)", '엔딩'))
$fixed['조합점 주인'] = @(, @("촌장의 $(S 10) 완료 뒤 프리 퀘스트에서 도스람포스 사냥", "납품 $(S 11) — $(VWants $vSt[11]) <span class=pt>$($vSt[11].Points)pt</span>", '조합점이 열림'))
$fixed['잡화고양이'] = @(, @('프리 퀘스트에서 도도블랑고・리오레이아 사냥', "납품 $(S 15) — $(VWants $vSt[15]) <span class=pt>$($vSt[15].Points)pt</span>", '용인족 언니와 대화하면 촌장 풍상룡 토벌로 이어짐'))
$fixed['용인족 언니'] = @(
  @("행상 할머니의 $(S 14) 완료", "퀘스트 $(Qn 5002) → $(Qn 5003)(풍상룡 격퇴)", '주점(오후)에서 말 걸기 → 도도블랑고・리오레이아로 이어짐'),
  @("촌장의 $(S 16) 완료", "납품 $(S 17) — $(VWants $vSt[17]) <span class=pt>$($vSt[17].Points)pt</span>", '촌장 염비룡 퀘스트로 이어짐'))
$fixed['라이벌 헌터'] = @(, @('조건 확인 못 함', "퀘스트 $(Qn 6001)", ''))
$fixed['행상 할머니'] = @(, @('프리 퀘스트에서 게리오스・바바콩가 사냥', "납품 $(S 14) — $(VWants $vSt[14]) <span class=pt>$($vSt[14].Points)pt</span>", '용인족 언니 풍상룡 퀘스트로 이어짐'))
$fixed['용 장인'] = @(, @("공방 LV3일 때 공방 관계자 친밀도 합계가 20pt 단위를 넘으면, 다음 퀘스트 뒤 마을에 와서 <b>퀘스트 3번 동안</b> 머묾", "퀘스트 $(Qn 6002)(요새 방어전, 라오샨룽 격퇴)", "클리어 뒤 용 장인에게 말 걸면 이벤트"))
foreach ($g in @(@('공방 할머니', 0, '공방', '공방'), @('조선소 대장', 5, '항구', '항구'))) {
  $rows = @(); for ($k = 0; $k -lt 5; $k++) { $si = $g[1] + $k
    $cond = if ($k -eq 0) { "촌장 긴급 퀘스트 $(Qn 5001) 클리어" } else { "앞 납품 완료 + $($g[2]) 관계자 반복 의뢰 누적 $($m1[$k])pt" }
    $fxEff = switch ($k) { 1 { Lv "$($g[3]) LV2" } 4 { Lv "$($g[3]) LV3" } default { '' } }
    $rows += , @($cond, "납품 $(S $si) — $(VWants $vSt[$si]) <span class=pt>$($vSt[$si].Points)pt</span>", $fxEff) }
  $fixed[$g[0]] = $rows }

A '<h2>마을 사람별 의뢰</h2>'
A '<p class="note"><span class="lvnpc"><b>초록 이름</b></span>은 주점・공방・항구 LV을 올려 주는 NPC입니다.</p>'
$order = @(); foreach ($kd in 0, 1, 2) { for ($i = 0; $i -lt 14; $i++) { if ($vNpc[$i].Kind -eq $kd) { $order += $i } } }
A '<div class="ptabs">'
foreach ($kd in 0, 1, 2) { A "<div class=""pgrp""><span class=""pk"">$($kindName[$kd])</span>"; foreach ($i in $order | Where-Object { $vNpc[$_].Kind -eq $kd }) { A "<button type=""button"" class=""$((LvC $people[$i]).Trim())"" data-p=""p$i"">$(Esc $people[$i])</button>" }; A '</div>' }
A '<div class="pgrp"><span class="pk">기타</span><button type="button" data-p="p14">행상 할머니</button><button type="button" data-p="p16">용 장인</button><button type="button" data-p="p15">발굴 마니아 (갱도)</button></div></div>'

function FixedTable([string]$who) {
  $rows = $fixed[$who]; if (-not $rows) { return '<p class="note">고정 의뢰 없음.</p>' }
  $s = '<ol class="fixq">'
  foreach ($r in $rows) { $s += "<li><div class=""fq"">$($r[1])</div><div class=""fc"">열리는 조건: $($r[0])</div>"; if ($r[2]) { $s += "<div class=""fe"">끝내면 → $($r[2])</div>" }; $s += '</li>' }
  $s + '</ol>' }
function RepTable($early, $late) {
  $seen = @{}; $cnt = 0; $s = '<div class="xw"><table class="rp"><tr><th>아이템</th><th>요구 수 → 친밀도</th></tr>'
  foreach ($set in @(@($early, $false), @($late, $true))) { foreach ($d in $set[0]) { foreach ($it in $vDef[$d].Items) {
    $key = "$($it.Item)/$($it.C1)/$($it.C2)"; if ($seen[$key]) { continue }; $seen[$key] = 1
    $opt = if ($it.C1 -eq $it.C2) { "$($it.C1)개 → $($it.P1)pt" } else { "$($it.C1)개 → $($it.P1)pt <span class=pt>/</span> $($it.C2)개 → $($it.P2)pt" }
    $best = [Math]::Max($it.P1 / [double]$it.C1, $it.P2 / [double]$it.C2)
    $star = if ($best -ge $cut) { '<span class="star" title="1개당 친밀도가 높은 납품">⭐</span> ' } else { '' }
    $tag = if ($set[1]) { ' <span class="late">후반</span>' } else { '' }
    $cnt++; $s += "<tr><td>$star$(VItem $it.Item)$tag</td><td>$opt</td></tr>" } } }
  "<details class=""rep""><summary>아이템 목록 <span class=""cnt"">${cnt}개</span></summary>" + $s + '</table></div></details>' }

for ($i = 0; $i -lt 14; $i++) { $n = $vNpc[$i]; $pw = $people[$i]
  $early = @($n.Defs[0], $n.Defs[1] | Select-Object -Unique); $late = @($n.Defs[2], $n.Defs[3] | Select-Object -Unique | Where-Object { $early -notcontains $_ })
  A "<section class=""person"" id=""p$i"" hidden><h3><span class=""$((LvC $pw).Trim())"">$(Esc $pw)</span> <span class=""sub"">$($kindName[$n.Kind])</span></h3>"
  A '<h4>고정 의뢰 (순서대로 한 번씩)</h4>'; A (FixedTable $pw)
  A '<h4>반복 의뢰</h4>'
  A '<p class="note"><b class="redb">아래 목록에서 아이템 1~3종이 무작위로 뽑히고,</b> 아이템마다 두 요구 수 중 하나가 나옵니다. 친밀도 = 뽑힌 아이템 pt의 합. 납품 의뢰와 퀘스트 의뢰(그때 받을 수 있는 마을 퀘스트 중 무작위, ★1 6pt ~ ★4 12pt)가 번갈아 나옵니다.'
  if ($late.Count) { A (' <span class="late">후반</span> = 촌장 퀘스트 ' + (Qn 5004) + '(풍상룡 토벌) 클리어 뒤 추가되는 아이템(그 뒤 의뢰의 절반이 후반 목록에서 나옴).</p>') } else { A ' 후반에도 목록이 바뀌지 않습니다.</p>' }
  A (RepTable $early $late)
  A '</section>' }
A '<section class="person" id="p14" hidden><h3>행상 할머니 <span class="sub">기타</span></h3><h4>고정 의뢰</h4>'
A (FixedTable '행상 할머니'); A '<p class="note">반복 의뢰는 없습니다.</p></section>'
A '<section class="person" id="p16" hidden><h3>용 장인 <span class="sub">기타</span></h3><p class="note">무기・방어구를 다루는 용인족 장인. 늘 마을에 있지 않고 가끔 찾아옵니다.</p><h4>고정 의뢰</h4>'
A (FixedTable '용 장인'); A '<p class="note">반복 의뢰는 없습니다. 다시 오게 하려면 공방 관계자 반복 의뢰로 친밀도를 20pt 더 쌓으면 됩니다.</p></section>'
# 갱도: 마을 의뢰와 관계없음. 발굴 마니아에게 곡괭이를 맡기고 퀘스트를 다녀온 캔 횟수로 LV이 오른다
# (mh2-decomp mine_model_objects.c Mine_Dig, village_records.c Village_QuestTick, place_info.c: 화면 LV = 내부 단계 / 3 + 1)
$mb = @(); for ($k = 0; $k -lt 8; $k++) { $mb += [BitConverter]::ToInt16($ov3, 0x7DBF40 - 0x6AF200 + 2 * $k) }
if (($mb -join ',') -ne '7,8,10,10,10,15,15,15') { throw "mine bonus table changed: $($mb -join ',')" }
$mLv2 = $mb[0] + $mb[1] + $mb[2]; $mLv3 = $mLv2 + $mb[3] + $mb[4] + $mb[5]; $mTop = $mLv3 + $mb[6] + $mb[7]
A '<section class="person" id="p15" hidden><h3>발굴 마니아 <span class="sub">기타 ・ 갱도</span></h3>'
A '<p><b class="redb">갱도 LV은 마을 의뢰・친밀도와 관계없습니다.</b> 갱도의 발굴 마니아에게 곡괭이를 맡기고 퀘스트를 다녀오면(리타이어 제외) 캔 횟수가 쌓이고, 쌓인 횟수로 LV이 오릅니다. 한 번 맡기면 퀘스트 1번 다녀오는 동안 캡니다.</p>'
A '<h4>곡괭이별 한 번에 캐는 횟수</h4><div class="xw"><table class="rp"><tr><th>곡괭이</th><th>캐는 횟수</th></tr>'
A ("<tr><td>{0}</td><td>1~2번</td></tr><tr><td>{1}</td><td>1~4번</td></tr><tr><td>{2}</td><td>2~6번</td></tr></table></div>" -f (VItem 150), (VItem 151), (VItem 152))
A '<h4>갱도 LV에 필요한 누적 캔 횟수</h4><div class="xw"><table class="rp"><tr><th>갱도 LV</th><th>누적 캔 횟수</th></tr>'
A ("<tr><td>LV1 → <span class=""lvup"">LV2</span></td><td>{0}번</td></tr><tr><td>LV2 → <span class=""lvup"">LV3</span></td><td>{1}번</td></tr><tr><td>LV3 (최고)</td><td>{2}번에서 더 오르지 않음</td></tr></table></div>" -f $mLv2, $mLv3, $mTop)
A '<p class="note">캐 오는 아이템은 맡긴 곡괭이 종류에 따라 정해집니다. 곡괭이G를 쓰면 가장 빨리 오릅니다.</p></section>'
A @'
<script>
(function(){ var bs=document.querySelectorAll('.ptabs button'), ps=document.querySelectorAll('section.person');
 function show(id){ for(var i=0;i<ps.length;i++) ps[i].hidden=(ps[i].id!==id); for(var j=0;j<bs.length;j++) bs[j].classList.toggle('on', bs[j].getAttribute('data-p')===id); try{ history.replaceState(null,'','#'+id); }catch(e){} }
 for(var k=0;k<bs.length;k++) bs[k].addEventListener('click', function(){ show(this.getAttribute('data-p')); });
 var h=(location.hash||'').slice(1); show(document.getElementById(h) && /^p\d+$/.test(h) ? h : 'p0'); })();
</script>
'@
"village offers: npcs $($vNpc.Count), defs $($vDef.Count), stories $($vSt.Count), milestones $($m1 -join '/')"
