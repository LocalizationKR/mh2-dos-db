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

  // LED 도트 시계: 5×7 도트 숫자(행마다 5비트), 남은 시간 MM:SS 를 그린다
  var FONT = {
    0: [14, 17, 19, 21, 25, 17, 14], 1: [4, 12, 4, 4, 4, 4, 14], 2: [14, 17, 1, 2, 4, 8, 31], 3: [31, 2, 4, 2, 1, 17, 14],
    4: [2, 6, 10, 18, 31, 2, 2], 5: [31, 16, 30, 1, 1, 17, 14], 6: [6, 8, 16, 30, 17, 17, 14], 7: [31, 1, 2, 4, 8, 8, 8],
    8: [14, 17, 17, 14, 17, 17, 14], 9: [14, 17, 17, 15, 1, 2, 12]
  };
  var S_DOTS = 45; // 계절 게이지 45칸(하루 3칸)
  // 낮/밤 게이지: 숫자를 둘러싼 테두리 도트. 위 가운데에서 시작해 시계 방향으로 찬다(바늘 시계처럼)
  // 숫자 칸 250×70 을 16씩 띄우고, 테두리는 안쪽 6 위치(가로 270, 세로 90 → 둘레 720, 10마다 1개 = 72개)
  var RW = 282, RH = 102, RING = (function () {
    var x0 = 6, y0 = 6, x1 = RW - 6, y1 = RH - 6, w = x1 - x0, h = y1 - y0, half = w / 2, pts = [];
    for (var d = 0; d < 2 * (w + h); d += 10) {
      var q = d, x, y;
      if (q < half) { x = x0 + half + q; y = y0; }
      else if ((q -= half) < h) { x = x1; y = y0 + q; }
      else if ((q -= h) < w) { x = x1 - q; y = y1; }
      else if ((q -= w) < h) { x = x0; y = y1 - q; }
      else { x = x0 + q - h; y = y0; }
      pts.push('<circle cx="' + x + '" cy="' + y + '" r="3.2"/>');
    }
    return pts;
  })();
  var SUN = '<svg class="ic sun" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="5" fill="currentColor"/><g stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M12 1.5v3M12 19.5v3M1.5 12h3M19.5 12h3M4.6 4.6l2.1 2.1M17.3 17.3l2.1 2.1M4.6 19.4l2.1-2.1M17.3 6.7l2.1-2.1"/></g></svg>';
  var MOON = '<svg class="ic moon" viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M15.5 2.5a9.5 9.5 0 1 0 6 16.6A8 8 0 0 1 15.5 2.5z"/><circle cx="19" cy="6" r="1" fill="currentColor"/><circle cx="21.5" cy="10.5" r=".7" fill="currentColor"/></svg>';
  function dots(cols, rows, step, r) {
    var s = "";
    for (var c = 0; c < cols; c++) for (var y = 0; y < rows; y++) s += '<circle cx="' + (c * step + step / 2) + '" cy="' + (y * step + step / 2) + '" r="' + r + '"/>';
    return s;
  }
  var D = null, prev = null;
  function buildClock(el) {
    // 숫자 4개(5열) + 콜론(1열), 사이 1열: 0-4 | 6-10 | 12 | 14-18 | 20-24
    el.innerHTML = '<div class="clk2"><div class="dev" id="dev">' +
      '<div class="dev-top"><span class="dev-season" id="dvSeason"></span><span class="dev-day" id="dvDay"></span><span class="dn">' + SUN + MOON + "</span></div>" +
      // 넓은 화면에서는 숫자+테두리 게이지(왼쪽)와 계절 달력+계절 게이지(오른쪽)를 나란히 놓는다. 달력은 넓을 때만 보임
      '<div class="dev-main"><div class="dev-l"><div class="dev-cap" id="dvCap"></div>' +
      '<svg class="dig" viewBox="0 0 ' + RW + " " + RH + '" aria-hidden="true"><g class="ring">' + RING.join("") + '</g><g class="digs"><g transform="translate(16 16)">' + dots(25, 7, 10, 3.7) + "</g></g></svg></div>" +
      '<div class="dev-r"><div class="cal" id="dvCal"></div><svg class="gauge2" viewBox="0 0 ' + S_DOTS * 8 + ' 8" aria-hidden="true">' + dots(S_DOTS, 1, 8, 2.6) + "</svg>" +
      '<div class="dev-row" id="dvS"></div></div></div>' +
      // 뉴스 헤드라인처럼 흐르는 글: 같은 내용 두 벌을 이어 붙여 끊김 없이 돈다
      '<div class="tick"><div class="tick-in"><span class="tick-t"></span><span class="tick-t" aria-hidden="true"></span></div></div></div></div>';
    D = { dev: $("dev"), dig: el.querySelectorAll(".digs circle"), g: el.querySelectorAll(".ring circle"), s: el.querySelectorAll("svg.gauge2 circle"),
      tick: el.querySelector(".tick-in"), tt: el.querySelectorAll(".tick-t"), tw: 0 };
    $("dvCal").addEventListener("click", function (e) {
      var b = e.target.closest("button"); if (!b) return;
      var d = new Date(calView.y, calView.m + (+b.dataset.d), 1); calView = { y: d.getFullYear(), m: d.getMonth() }; renderCal();
    });
  }
  // 계절 달력(한국 날짜): 날짜 칸을 그날의 계절 색으로 칠한다. 계절은 25시간마다 바뀌므로 하루에 많아야 한 번 바뀌고,
  // 바뀌는 날은 바뀌는 시각 비율만큼 왼쪽(전 계절)・오른쪽(새 계절)으로 나눠 칠한다
  var calView = (function () { var d = new Date(); return { y: d.getFullYear(), m: d.getMonth() }; })(), calDay = "";
  function renderCal() {
    var y = calView.y, m = calView.m, first = new Date(y, m, 1).getDay(), days = new Date(y, m + 1, 0).getDate();
    var td = new Date(), today = new Date(td.getFullYear(), td.getMonth(), td.getDate()).getTime();
    var h = '<div class="cal-h"><button type="button" data-d="-1" aria-label="이전 달">‹</button><b>' + y + "년 " + (m + 1) + '월</b><button type="button" data-d="1" aria-label="다음 달">›</button></div><div class="cal-g">' +
      DOW.map(function (w) { return '<span class="cal-w">' + w + "</span>"; }).join("") + new Array(first + 1).join("<span></span>");
    for (var d = 1; d <= days; d++) {
      var t0 = new Date(y, m, d).getTime(), s0 = t0 / 1000, a = seasonAt(s0), bnd = (Math.floor(s0 / SEASON_S) + 1) * SEASON_S, b = a, x = 100, tip = SEASONS[a];
      if (bnd < s0 + 86400) { b = seasonAt(bnd); x = Math.round((bnd - s0) / 864); tip = SEASONS[a] + " → " + tfmt(bnd * 1000, { hour: "2-digit", minute: "2-digit" }) + " " + SEASONS[b]; }
      h += '<span class="cal-d' + (t0 === today ? " now" : t0 < today ? " past" : "") + '" style="--a:var(--k' + a + ");--b:var(--k" + b + ");--x:" + x + '%" title="' + (m + 1) + "/" + d + " " + tip + '">' + d + "</span>";
    }
    $("dvCal").innerHTML = h + '</div><div class="cal-lg">' + SEASONS.map(function (n, i) { return '<span class="s' + i + '"><i></i>' + n + "</span>"; }).join("") + "<span>두 색인 날 = 그날 바뀜</span></div>";
  }
  function setTicker(html) {
    D.tt[0].innerHTML = D.tt[1].innerHTML = html;
    var w = D.tt[0].offsetWidth; // 글 길이가 달라질 때만 속도(초당 45px)를 다시 맞춤
    if (Math.abs(w - D.tw) > 30) { D.tw = w; D.tick.style.animationDuration = Math.round(w / 45) + "s"; }
  }
  function lit(list, i, on) { var c = list[i]; if (c && c.classList.contains("on") !== on) c.classList.toggle("on", on); }
  function drawDigit(n, col0) { var f = FONT[n]; for (var c = 0; c < 5; c++) for (var y = 0; y < 7; y++) lit(D.dig, (col0 + c) * 7 + y, !!(f[y] & (16 >> c))); }
  function renderClock() {
    var el = $("clock"); if (!el) return;
    if (!D) buildClock(el);
    var now = Date.now(), sec = Math.floor(now / 1000), inDay = sec % DAY_S, isDay = inDay < HALF;
    var si = seasonAt(sec), next = (si + 1) % 3, dayNo = Math.floor(sec / DAY_S % 15) + 1;
    var gs = Math.floor(inDay / DAY_S * 86400); // 게임 안 하루(24시간)의 초: 실제 1초 = 게임 14.4초
    var left = HALF - inDay % HALF, nextDN = (sec + left) * 1000;
    var seasonStart = Math.floor(sec / SEASON_S) * SEASON_S, seasonEnd = (seasonStart + SEASON_S) * 1000;
    var when = function (ms) { return tfmt(ms, { month: "numeric", day: "numeric", weekday: "short", hour: "2-digit", minute: "2-digit" }); };

    // 큰 숫자: 낮/밤이 바뀔 때까지 남은 시간
    var mm = Math.floor(left / 60), ss = left % 60;
    drawDigit(Math.floor(mm / 10) % 10, 0); drawDigit(mm % 10, 6); drawDigit(Math.floor(ss / 10), 14); drawDigit(ss % 10, 20);
    var dk = new Date(now).toDateString(); if (dk !== calDay) { calDay = dk; renderCal(); } // 한국 날짜가 바뀌면 달력 '오늘' 갱신
    var blink = sec % 2 === 0; lit(D.dig, 12 * 7 + 2, blink); lit(D.dig, 12 * 7 + 4, blink);
    // 테두리 게이지: 낮/밤 50분 동안 위 가운데부터 시계 방향으로 한 바퀴
    var gOn = Math.floor((inDay % HALF) / HALF * RING.length);
    for (var g = 0; g < RING.length; g++) lit(D.g, g, g < gOn);
    var sOn = Math.floor((sec - seasonStart) / SEASON_S * S_DOTS);
    for (var k = 0; k < S_DOTS; k++) lit(D.s, k, k < sOn);

    // 게이지가 다 차서 낮/밤・계절이 바뀌면 애니메이션(flip, 계절이면 sflip도)을 한 번 다시 튼다
    var base = "dev s" + si + (isDay ? " day" : " night");
    if (!prev) D.dev.className = base;
    else if (prev.isDay !== isDay || prev.si !== si) { D.dev.className = base; void D.dev.offsetWidth; D.dev.className = base + " flip" + (prev.si !== si ? " sflip" : ""); }
    prev = { isDay: isDay, si: si };

    $("dvSeason").textContent = SEASONS[si];
    $("dvDay").textContent = dayNo + "일째 · " + (isDay ? "낮" : "밤");
    $("dvCap").textContent = (isDay ? "밤" : "낮") + "까지";
    $("dvS").innerHTML = "<span>" + SEASONS[si] + " " + dayNo + "/15일</span><span>→ <b>" + SEASONS[next] + "</b> " + leftStr(seasonEnd, now).replace(" 남음", "") + "</span>";
    D.dev.setAttribute("aria-label", SEASONS[si] + " " + dayNo + "일째 " + (isDay ? "낮" : "밤") + ", " + (isDay ? "밤" : "낮") + "까지 " + mm + "분 " + ss + "초");

    var nexts = "";
    for (var k2 = 1; k2 <= 3; k2++) { var t = (seasonStart + k2 * SEASON_S) * 1000, n = seasonAt(seasonStart + k2 * SEASON_S); nexts += ' <span class="s' + n + '"><i></i>' + when(t) + " <b>" + SEASONS[n] + "</b></span>"; }
    setTicker(["지금(한국) <b>" + tfmt(now, { hour: "2-digit", minute: "2-digit", second: "2-digit", hour12: false }) + "</b>",
      "게임 안 시각 <b>" + p2(Math.floor(gs / 3600)) + ":" + p2(Math.floor(gs % 3600 / 60)) + "</b>",
      (isDay ? "밤" : "낮") + "으로 바뀜 <b>" + when(nextDN) + "</b> (" + leftStr(nextDN, now) + ")",
      "다음 계절 <b>" + SEASONS[next] + "</b> " + when(seasonEnd) + " (" + leftStr(seasonEnd, now) + ")",
      "계절 순서" + nexts].join('<em>◆</em>') + "<em>◆</em>");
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
