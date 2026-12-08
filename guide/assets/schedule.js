/* 온라인 일정 — schedule-data.js(위키 자료, GitHub Actions가 1시간마다 갱신) + schedule-quests.js(한글 패치 용어 퀘스트)로 한국 시간 일정을 그린다.
 * 규칙(위키와 같은 계산을 새로 작성):
 *  - 서버 하루 = 서버 시간대(CAL_META.tz, 기본 Europe/Berlin)의 날짜. startHour 시에 바뀐다.
 *  - 그날의 이벤트 = eventsRotation[(일 - 1) % 길이] 에 적힌 퀘스트들
 *  - 그날의 특매 = shopSpecials[ shopSpecialRotation[(1월 1일부터 지난 날 수) % 길이] ]
 */
(function () {
  "use strict";
  var C = window.CAL, M = window.CAL_META || { tz: "Europe/Berlin", startHour: 0 }, Q = window.QKO || {};
  var $ = function (id) { return document.getElementById(id); };
  var esc = function (s) { return String(s).replace(/[&<>"]/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]; }); };
  var GUIDE = "";
  if (!C) { $("now").textContent = "일정 자료를 불러오지 못했습니다."; return; }

  // 특매 한글 (한글 패치 아이템 이름). 위키에 새 특매가 생기면 일본어 그대로 보인다
  var SHOP_KO = {
    "なし": ["특매 없음", ""],
    "調合屋の日": ["조합점의 날", "조합점: 담쟁이잎, 니트로버섯, 마비버섯, 독버섯, 용이빨, 용발톱, 벌꿀, 만드라고라"],
    "道具屋の日": ["도구점의 날", "도구점: 소재옥, 낚시반딧불, 낚시용파리미끼, 곡괭이Ｇ, 곤충망Ｇ, 폭약, 마비함정, 아가씨 구이세트"],
    "食材屋の日": ["식재료점의 날", "식재료점: 희귀한양파, 불사충, 장수잼, 로열치즈, 황금우주"],
    "半額の日": ["반값의 날", "모든 시장 상인이 평소의 반값에 판다"]
  };
  var DOW = ["일", "월", "화", "수", "목", "금", "토"];

  var fmt = new Intl.DateTimeFormat("en-US", { timeZone: M.tz, year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", hourCycle: "h23" });
  function srvParts(ms) {
    var o = {}; fmt.formatToParts(new Date(ms - (M.startHour || 0) * 3600000)).forEach(function (p) { o[p.type] = p.value; });
    return { y: +o.year, m: +o.month, d: +o.day };
  }
  function dayKey(p) { return p.y + "-" + p.m + "-" + p.d; }
  function eventsOf(p) {
    var r = C.eventsRotation, row = r[(p.d - 1) % r.length] || [];
    return row.map(function (k) { var e = C.events[k]; return e ? { key: k, e: e } : null; }).filter(Boolean);
  }
  function shopOf(p) {
    var days = Math.round((Date.UTC(p.y, p.m - 1, p.d) - Date.UTC(p.y, 0, 1)) / 86400000);
    var rot = C.shopSpecialRotation; return C.shopSpecials[rot[days % rot.length]] || C.shopSpecials[0];
  }
  function shopKo(s) { var t = SHOP_KO[s.japanese]; return t ? { n: t[0], d: t[1] } : { n: s.japanese, d: s.descriptionJapanese }; }
  function qLink(e) {
    var q = Q[e.japanese], st = '<span class="stars">★' + e.stars + "</span> ";
    return q ? '<a class="xlink" href="' + GUIDE + "quests.html#" + q[0] + '" title="' + esc(e.japanese) + '">' + st + esc(q[1]) + "</a>" : "<span>" + st + esc(e.japanese) + "</span>";
  }
  function tqItem(e) { // 시계 아래 흐르는 글용 (별점 클래스를 따로 씀)
    var q = Q[e.japanese], st = '<span class="tq-st">★' + e.stars + "</span>";
    return q ? '<a class="xlink" href="' + GUIDE + "quests.html#" + q[0] + '" title="' + esc(e.japanese) + '">' + st + esc(q[1]) + "</a>" : "<span>" + st + esc(e.japanese) + "</span>";
  }
  function nextChange(now) {
    var cur = dayKey(srvParts(now)), t = Math.floor(now / 3600000) * 3600000;
    for (var i = 1; i <= 30; i++) { var x = t + i * 3600000; if (dayKey(srvParts(x)) !== cur) return x; }
    return null;
  }
  var tfmt = function (ms, opt) { return new Date(ms).toLocaleString("ko-KR", opt); };
  var p2 = function (n) { return String(n).padStart(2, "0"); };
  // 남은 시간 "3시간 05분 09초 남음" (1초마다 갱신)
  var leftStr = function (ms, now) { var l = Math.max(0, Math.floor((ms - now) / 1000)), h = Math.floor(l / 3600); return (h ? h + "시간 " : "") + p2(Math.floor(l % 3600 / 60)) + "분 " + p2(l % 60) + "초 남음"; };
  var nc = null; // 다음 서버 날짜 변경 시각

  function render() {
    var now = Date.now(), sp = srvParts(now), shop = shopKo(shopOf(sp));
    nc = nextChange(now);
    $("now").innerHTML = '<div class="sch-now"><span class="big">서버 날짜 ' + sp.m + "월 " + sp.d + "일</span>" +
      "<span>오늘의 특매: <span class=\"shop" + (shop.d ? "" : " none") + "\">" + esc(shop.n) + "</span></span>" +
      (nc ? "<span>다음 변경: <b>" + tfmt(nc, { month: "numeric", day: "numeric", weekday: "short", hour: "2-digit", minute: "2-digit" }) + '</b> (<span id="ncleft" class="tnum">' + leftStr(nc, now) + "</span>)</span>" : "") + "</div>" +
      (shop.d ? '<div class="shopd">' + esc(shop.d) + "</div>" : "");

    // 오늘의 이벤트: 한글 패치 용어 퀘스트 상세(공략 사이트와 같은 모양)
    $("today").innerHTML = eventsOf(sp).map(function (x) {
      var q = Q[x.e.japanese];
      if (!q) return '<p class="note">' + esc(x.e.japanese) + " (한글 자료 없음)</p>";
      return q[3].replace(/href="([a-z0-9-]+\.html)/g, 'href="' + GUIDE + "$1");
    }).join("") || '<p class="note">이벤트 퀘스트 없음</p>';

    // 이번 주: 오늘(한국 날짜)부터 7일, 하루를 서버 날짜 구간으로 나눔
    var d0 = new Date(); d0.setHours(0, 0, 0, 0);
    var html = "";
    for (var i = 0; i < 7; i++) {
      var start = d0.getTime() + i * 86400000, segs = [];
      for (var h = 0; h < 24; h++) {
        var t = start + h * 3600000, p = srvParts(t), k = dayKey(p);
        if (!segs.length || segs[segs.length - 1].k !== k) segs.push({ k: k, p: p, from: h, to: h + 1 }); else segs[segs.length - 1].to = h + 1;
      }
      var dd = new Date(start);
      html += '<div class="day' + (i === 0 ? " today" : "") + '"><h3>' + (dd.getMonth() + 1) + "/" + dd.getDate() + " (" + DOW[dd.getDay()] + ")</h3>" +
        segs.map(function (s) {
          var isCur = s.k === dayKey(sp) && i === 0, sh = shopKo(shopOf(s.p));
          return '<div class="seg' + (isCur ? " cur" : "") + '"><div class="tm">' + String(s.from).padStart(2, "0") + ":00 – " + String(s.to).padStart(2, "0") + ":00</div>" +
            eventsOf(s.p).map(function (x) { return qLink(x.e); }).join("") +
            (sh.d ? '<div class="sp">🛒 ' + esc(sh.n) + "</div>" : "") + "</div>";
        }).join("") + "</div>";
    }
    $("week").innerHTML = html;
    $("meta").textContent = "일정 시간마다 위키에서 자동으로 확인합니다. 마지막으로 바뀐 시각: " + (M.updated ? tfmt(Date.parse(M.updated), { year: "numeric", month: "numeric", day: "numeric", hour: "2-digit", minute: "2-digit" }) : "?") + " · 서버 시간대: " + M.tz;
  }
  // 돈도르마 시간・계절: 위키(wiki.mholdschool.com/mh2) 돈도르마 시계와 같은 식.
  // 실제 1970-01-01 0시(UTC)부터 지난 초로 정해진다. 하루 6000초(낮 3000 + 밤 3000), 계절 = 15일, 온난기→한랭기→번식기.
  var DAY_S = 6000, HALF = DAY_S / 2, SEASON_S = DAY_S * 15, SEASONS = ["온난기", "한랭기", "번식기"];
  function seasonAt(sec) { return Math.floor(sec / SEASON_S) % 3; }

  // 하늘 카드 시계: 낮은 파란 하늘+해+구름, 밤은 남색 하늘+달+별. 큰 숫자 = 낮/밤이 바뀔 때까지 남은 시간(분:초)
  var D = null, prev = null;
  function buildClock(el) {
    var stars = ""; for (var i = 0; i < 14; i++) stars += '<i style="left:' + (7 + i * 37 % 86) + "%;top:" + (8 + i * 23 % 70) + "%;animation-delay:" + (i % 5) * .6 + 's"></i>';
    el.innerHTML = '<div class="clk2"><div class="dev" id="dev"><div class="sky" aria-hidden="true"><div class="sky-d"></div><div class="sky-n"></div>' +
      '<div class="sky-st">' + stars + '</div><div class="orb sun"></div><div class="orb moon"></div><div class="cloud c1"></div><div class="cloud c2"></div></div>' +
      '<div class="dev-top"><span class="dev-season" id="dvSeason"></span><span class="dev-day" id="dvDay"></span><span class="dev-shop" id="dvShop"></span></div>' +
      // 넓은 화면에서는 시계(왼쪽)와 이번 주 계절 띠(오른쪽)를 나란히 놓는다. 계절 띠는 넓을 때만 보임
      '<div class="dev-main"><div class="dev-l"><div class="dev-cap" id="dvCap"></div>' +
      '<div class="big tnum"><span id="dvMM"></span><span class="colon">:</span><span id="dvSS"></span></div>' +
      '<div class="pills">' + SEASONS.map(function (n, i) { return '<span class="pill s' + i + '" id="dvP' + i + '">' + n + "</span>"; }).join("") + "</div>" +
      '<div class="bar-r"><span id="dvB1l"></span><span class="bar"><i id="dvB1"></i></span><span class="tnum" id="dvB1v"></span></div>' +
      '<div class="bar-r"><span id="dvB2l"></span><span class="bar b2"><i id="dvB2"></i></span><span class="tnum" id="dvB2v"></span></div></div>' +
      '<div class="dev-r"><div class="cal" id="dvCal"></div></div></div>' +
      // 뉴스 헤드라인처럼 흐르는 글: 같은 내용 두 벌을 이어 붙여 끊김 없이 돈다
      '<div class="tick"><div class="tick-in"><span class="tick-t"></span><span class="tick-t" aria-hidden="true"></span></div></div></div></div>';
    D = { dev: $("dev"), tick: el.querySelector(".tick-in"), tt: el.querySelectorAll(".tick-t"), tw: 0 };
  }
  // 이번 주 계절 띠(한국 날짜, 오늘부터 7일): 날짜 줄 + 계절 색 띠(실제 시간 비율) + 바뀌는 시각 표시 + 지금 위치.
  // 계절은 25시간마다 바뀌므로 거의 매일 한 번씩 바뀐다
  var calDay = "", WEEK_MS = 7 * 86400000;
  function renderCal() {
    var td = new Date(), t0 = new Date(td.getFullYear(), td.getMonth(), td.getDate()).getTime(), t1 = t0 + WEEK_MS;
    var pct = function (ms) { return ((ms - t0) / WEEK_MS * 100).toFixed(2) + "%"; };
    var days = "", ticks = "", stops = [], labels = "";
    for (var i = 0; i < 7; i++) {
      var dt = new Date(t0 + i * 86400000);
      days += '<span class="wk-c' + (i ? "" : " now s" + seasonAt(Date.now() / 1000)) + '"><small>' + DOW[dt.getDay()] + "</small><b>" + (dt.getDate() === 1 || !i ? (dt.getMonth() + 1) + "/" : "") + dt.getDate() + "</b></span>";
      if (i) ticks += '<i class="wk-t" style="left:' + pct(t0 + i * 86400000) + '"></i>';
    }
    for (var s = t0 / 1000; s * 1000 < t1;) {
      var si = seasonAt(s), nb = (Math.floor(s / SEASON_S) + 1) * SEASON_S, e = Math.min(nb * 1000, t1);
      stops.push("var(--k" + si + ") " + pct(s * 1000) + " " + pct(e));
      if (nb * 1000 < t1) { var p = (nb * 1000 - t0) / WEEK_MS; labels += '<span class="wk-l s' + seasonAt(nb) + (nb * 1000 < Date.now() ? " past" : "") + (p < .06 ? " lft" : p > .94 ? " rgt" : "") + '" style="left:' + pct(nb * 1000) + '">' + tfmt(nb * 1000, { hour: "2-digit", minute: "2-digit", hour12: false }) + "<b>" + SEASONS[seasonAt(nb)] + "</b></span>"; }
      s = nb;
    }
    $("dvCal").innerHTML = '<div class="wk-h">이번 주 계절</div><div class="wk-d">' + days + '</div><div class="wk-bar" style="background:linear-gradient(90deg,' + stops.join(",") + ')">' + ticks + '<i class="wk-past" id="wkPast"></i><i class="wk-now" id="wkNow"></i></div><div class="wk-lb">' + labels + "</div>";
    moveNow();
  }
  function moveNow() { // 지금 위치 점 + 지난 부분 어둡게
    var n = $("wkNow"); if (!n) return;
    var td = new Date(), t0 = new Date(td.getFullYear(), td.getMonth(), td.getDate()).getTime(), p = ((Date.now() - t0) / WEEK_MS * 100).toFixed(2) + "%";
    n.style.left = p; $("wkPast").style.width = p;
  }
  function setTicker(html) {
    D.tt[0].innerHTML = D.tt[1].innerHTML = html;
    var w = D.tt[0].offsetWidth; // 글 길이가 달라질 때만 속도(초당 45px)를 다시 맞춤
    if (Math.abs(w - D.tw) > 30) { D.tw = w; D.tick.style.animationDuration = Math.round(w / 45) + "s"; }
  }
  function renderClock() {
    var el = $("clock"); if (!el) return;
    if (!D) buildClock(el);
    var now = Date.now(), sec = Math.floor(now / 1000), inDay = sec % DAY_S, isDay = inDay < HALF;
    var si = seasonAt(sec), next = (si + 1) % 3, dayNo = Math.floor(sec / DAY_S % 15) + 1;
    var left = HALF - inDay % HALF;
    var seasonStart = Math.floor(sec / SEASON_S) * SEASON_S, seasonEnd = (seasonStart + SEASON_S) * 1000;
    var when = function (ms) { return tfmt(ms, { month: "numeric", day: "numeric", weekday: "short", hour: "2-digit", minute: "2-digit" }); };

    // 큰 숫자: 낮/밤이 바뀔 때까지 남은 시간
    var mm = Math.floor(left / 60), ss = left % 60;
    $("dvMM").textContent = p2(mm); $("dvSS").textContent = p2(ss);
    var dk = new Date(now).toDateString(); if (dk !== calDay) { calDay = dk; renderCal(); } else if (sec % 60 === 0) moveNow(); // 날짜가 바뀌면 다시 그림, 지금 위치는 1분마다
    // 진행 막대: 낮/밤 50분, 계절 25시간
    var p1 = (inDay % HALF) / HALF, p2s = (sec - seasonStart) / SEASON_S;
    $("dvB1").style.width = (p1 * 100).toFixed(1) + "%"; $("dvB1v").textContent = Math.floor(p1 * 100) + "%";
    $("dvB2").style.width = (p2s * 100).toFixed(1) + "%";
    for (var k = 0; k < 3; k++) $("dvP" + k).classList.toggle("on", k === si);

    // 게이지가 다 차서 낮/밤・계절이 바뀌면 애니메이션(flip, 계절이면 sflip도)을 한 번 다시 튼다
    var base = "dev s" + si + (isDay ? " day" : " night");
    if (!prev) D.dev.className = base;
    else if (prev.isDay !== isDay || prev.si !== si) { D.dev.className = base; void D.dev.offsetWidth; D.dev.className = base + " flip" + (prev.si !== si ? " sflip" : ""); }
    prev = { isDay: isDay, si: si };

    $("dvSeason").textContent = SEASONS[si];
    $("dvDay").textContent = dayNo + "일째 · " + (isDay ? "☀️ 낮" : "🌙 밤");
    var shop = shopKo(shopOf(srvParts(now))), sh = "🛒 특매 <b>" + esc(shop.n) + "</b>"; // 오늘의 특매 (없는 날은 흐리게)
    if (D.sh !== sh) { D.sh = sh; var se = $("dvShop"); se.innerHTML = sh; se.title = shop.d; se.classList.toggle("none", !shop.d); }
    $("dvCap").textContent = (isDay ? "밤" : "낮") + "까지";
    $("dvB1l").textContent = isDay ? "낮" : "밤";
    $("dvB2l").textContent = SEASONS[si] + " " + dayNo + "/15";
    $("dvB2v").innerHTML = "→ <b>" + SEASONS[next] + "</b> " + leftStr(seasonEnd, now).replace(" 남음", "");
    D.dev.setAttribute("aria-label", SEASONS[si] + " " + dayNo + "일째 " + (isDay ? "낮" : "밤") + ", " + (isDay ? "밤" : "낮") + "까지 " + mm + "분 " + ss + "초");

    // 흐르는 글: 오늘의 이벤트 퀘스트(누르면 공략 페이지). 내용이 바뀔 때만 다시 넣어야 링크가 눌린다
    var evs = eventsOf(srvParts(now));
    var tk = '<span class="tk-h">오늘의 이벤트 퀘스트</span>' +
      (evs.length ? evs.map(function (x) { return tqItem(x.e); }).join("<em>◆</em>") : "없음") +
      (nc ? "<em>◆</em>다음 교체 <b>" + when(nc) + "</b>" : "") + "<em>◆</em>";
    if (tk !== D.th) { D.th = tk; setTicker(tk); }
  }
  render(); renderClock();
  // 1초마다: 돈도르마 시계와 남은 시간. 서버 날짜가 바뀌면 일정 전체를 다시 그림
  var lastMin = Math.floor(Date.now() / 60000);
  setInterval(function () {
    var now = Date.now(), min = Math.floor(now / 60000);
    if ((nc && now >= nc) || min !== lastMin) { lastMin = min; render(); } // 1분마다 현재 구간도 갱신
    else if (nc && $("ncleft")) $("ncleft").textContent = leftStr(nc, now);
    renderClock();
  }, 1000);
})();
