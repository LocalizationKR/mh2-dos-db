// 라이트/다크 모드 전환 (기본: 다크). <head> 에서 먼저 적용해 깜빡임을 막고, 버튼은 오른쪽 위에 둔다.
// 저장: localStorage 가 막힌 환경(파일로 열기, 공유 링크의 격리된 화면)에서도 유지되도록
//       ① localStorage ② 창 이름(window.name, 같은 탭에서 페이지를 옮겨도 남음) ③ 주소의 ?theme= 를 함께 쓴다.
(function () {
  var root = document.documentElement, KEY = "mh2-theme";
  function fromUrl() { var m = /[?&]theme=(light|dark)/.exec(location.search); return m ? m[1] : null; }
  function fromName() { var m = /(?:^|;)mh2theme=(light|dark)/.exec(window.name || ""); return m ? m[1] : null; }
  function fromStore() { try { return localStorage.getItem(KEY); } catch (e) { return null; } }
  function save(v) {
    try { localStorage.setItem(KEY, v); } catch (e) {}
    try { window.name = (window.name || "").replace(/(?:^|;)mh2theme=(light|dark)/, "") + ";mh2theme=" + v; } catch (e) {}
  }
  var cur = fromName() || fromUrl() || fromStore() || "dark";
  if (cur !== "light") cur = "dark";
  root.setAttribute("data-theme", cur); save(cur);
  root.setAttribute("data-page", (location.pathname.split("/").pop() || "index").replace(/\.html$/, "")); // 페이지 머리 그림(guide.css)용

  // 배경(guide.css): 온라인 돈도르마 시계로 용을 옮긴다. 계산식은 schedule.js 와 같다(하루 6000초 = 낮 3000 + 밤 3000, 계절 15일).
  //  낮과 밤이 바뀌는 순간 용이 화면 한가운데를 지나고, 낮 한가운데는 화면 전체가 낮, 밤 한가운데는 전체가 밤이다
  //  용과 낮/밤 경계(#veil)는 브라우저 애니메이션으로 50분 동안 함께 미끄러진다. 1초에 1픽셀도 안 되는 속도라 픽셀에 딱 맞춰 그리면 뚝뚝 끊겨 보인다.
  //  그래서 용을 0.02도 기울여 픽셀 사이에도 그려지게 하고, 용 그림(drake.svg)의 테두리도 살짝 번지게 했다
  var SPAN = 3000000, anims = [], sun = "", busy = false, veil = document.createElement("div");
  veil.id = "veil"; veil.setAttribute("aria-hidden", "true"); veil.appendChild(document.createElement("i")); root.appendChild(veil);
  function sky(force) {
    var t = Date.now(), h = t / 6000000 % 1 + .25, now = Math.floor(h * 2) % 2 ? "pm" : "am", at = (t + SPAN / 2) % SPAN; // am 한밤→한낮, pm 한낮→한밤. at: 이 구간에서 지난 시간
    if (now !== sun || force === true) {
      if (busy) return;
      var flip = sun && now !== sun && document.startViewTransition && !document.hidden;
      sun = now;
      if (flip) { busy = true; var v = document.startViewTransition(function () { lay(at); }), end = function () { busy = false; }; v.finished.then(end, end); } // 그림이 좌우로 바뀔 때만 부드럽게 겹친다
      else lay(at);
      return;
    }
    if (anims.length < 3 && document.body) lay(at);
    anims.forEach(function (a) { if (Math.abs(a.currentTime - at) > 1500) a.currentTime = at; }); // 절전 뒤에 어긋난 시간 맞추기
  }
  function lay(at) {
    var tall = window.innerHeight / window.innerWidth, o = .42 * tall, e = .016 * tall, s = (o - e) / (1 + 2 * o); // o 용이, e 톱니가 화면 밖으로 다 나가는 거리. s 경계가 화면에 들어오는 때
    root.setAttribute("data-sun", sun); root.setAttribute("data-season", String(Math.floor(Date.now() / 90000000) % 3));
    root.style.setProperty("--x", (1 + o - (1 + 2 * o) * at / SPAN).toFixed(4));
    if (!root.animate) return;
    anims.forEach(function (a) { a.cancel(); }); anims = [];
    var run = function (el, frames, pseudo) {
      var a = el.animate(frames, { duration: SPAN, fill: "both", pseudoElement: pseudo }); a.currentTime = at; anims.push(a);
    };
    var slide = function (sign, tail) { // 경계가 화면 밖에 있는 동안은 끝에서 기다린다
      var on = "translateX(0px)" + tail, off = "translateX(calc(" + sign * 100 + "vw + " + sign * 3.2 + "vh))" + tail;
      return [{ transform: on, offset: 0 }, { transform: on, offset: s }, { transform: off, offset: 1 - s }, { transform: off, offset: 1 }];
    };
    run(veil, slide(-1, "")); run(veil.firstChild, slide(1, " scaleX(" + (sun === "am" ? -1 : 1) + ")"));
    var to = function (x) { return { transform: "translateX(calc(" + (x * 100).toFixed(4) + "vw - 39.1%)) rotate(.02deg)" }; };
    if (document.body) run(document.body, [to(1 + o), to(-o)], "::before");
  }
  sky(); setInterval(function () { sky(); }, 1000);
  document.addEventListener("DOMContentLoaded", function () { sky(); });
  window.addEventListener("resize", function () { clearTimeout(sky.t); sky.t = setTimeout(function () { sky(true); }, 200); });

  // 안쪽 링크로 옮길 때 주소에 현재 모드를 붙인다 (저장소가 전혀 안 되는 환경 대비)
  document.addEventListener("click", function (e) {
    var a = e.target.closest ? e.target.closest("a[href]") : null; if (!a) return;
    var href = a.getAttribute("href");
    if (!/^[\w.-]+\.html(\?[^#]*)?(#.*)?$/.test(href)) return; // 같은 폴더의 공략 페이지만
    var t = root.getAttribute("data-theme"), hash = "", i = href.indexOf("#");
    if (i >= 0) { hash = href.slice(i); href = href.slice(0, i); }
    href = href.replace(/([?&])theme=(light|dark)&?/, "$1").replace(/[?&]$/, "");
    a.setAttribute("href", href + (href.indexOf("?") >= 0 ? "&" : "?") + "theme=" + t + hash);
  }, true);

  function mount() {
    var btn = document.createElement("button");
    btn.type = "button"; btn.id = "themebtn";
    var paint = function () {
      var dark = root.getAttribute("data-theme") === "dark";
      btn.innerHTML = dark ? '<img class="ti" src="images/theme_airou.png" alt="라이트">' : '<img class="ti" src="images/theme_melynx.png" alt="다크">'; // 라이트 버튼=아이루, 다크 버튼=메라루
      btn.title = dark ? "라이트 모드로 바꾸기" : "다크 모드로 바꾸기";
      btn.setAttribute("aria-label", btn.title);
    };
    btn.addEventListener("click", function () {
      var next = root.getAttribute("data-theme") === "dark" ? "light" : "dark";
      root.setAttribute("data-theme", next); save(next); paint();
      // 주소에 남은 ?theme= 도 맞춰 둔다 (새로고침해도 유지)
      if (fromUrl() && history.replaceState) try { history.replaceState(null, "", location.href.replace(/theme=(light|dark)/, "theme=" + next)); } catch (e) {}
    });
    paint();
    var bar = document.querySelector("header.top .wrap");
    var on = document.querySelector("header.top nav a.on"), nv = document.querySelector("header.top nav"); if (on) nv.scrollLeft = on.offsetLeft - nv.offsetLeft - 60; // 좁은 화면: 지금 탭이 보이게
    if (bar) bar.appendChild(btn); else { btn.classList.add("floating"); document.body.appendChild(btn); }
    if (bar) menu(bar);
    phone();
    visits();
  }

  // 폰: 메뉴 버튼을 누르면 모든 메뉴가 한 번에 펼쳐진다 (보이는 것은 guide.css 의 900px 이하에서만)
  function menu(bar) {
    var b = document.createElement("button"), head = bar.parentNode;
    b.type = "button"; b.id = "menubtn"; b.innerHTML = "<i></i>메뉴";
    var set = function (open) { head.classList.toggle("open", open); b.setAttribute("aria-expanded", String(open)); };
    set(false);
    b.addEventListener("click", function () { set(!head.classList.contains("open")); });
    document.addEventListener("click", function (e) { if (!head.contains(e.target)) set(false); });
    document.addEventListener("keydown", function (e) { if (e.key === "Escape") set(false); });
    bar.appendChild(b);
  }

  // 폰: 넓은 표를 카드로 쌓을 수 있게 칸마다 제목을 붙이고, 긴 목록은 접어 둔다. 모양은 guide.css 의 900px 이하에만 있다.
  var SHORT = /^(레어|최대|매입|매각|구분|가격|공격력|속성|회심|슬롯|속사|방어력|장전 \/ 반동)$/;
  function phone() {
    var mq = window.matchMedia("(max-width:900px)"), done = false;
    var run = function () {
      if (done || !mq.matches) return; done = true;
      Array.prototype.forEach.call(document.querySelectorAll("table.items, table.wpn, table.armor, table.meals"), function (t) {
        var names = Array.prototype.map.call(t.tHead.rows[0].cells, function (c) { return c.textContent.trim(); });
        Array.prototype.forEach.call(t.tBodies[0].rows, function (r) {
          for (var i = 1; i < r.cells.length; i++) {
            var c = r.cells[i], v = c.textContent.trim();
            c.setAttribute("data-l", names[i] || "");
            if (SHORT.test(names[i])) c.classList.add("sc");
            if ((v === "-" || v === "") && !c.firstElementChild) c.classList.add("nil"); // 값이 없는 칸은 카드에서 뺀다
          }
        });
        if (t.classList.contains("items")) Array.prototype.forEach.call(t.tBodies[0].rows, function (r) { // 입수처가 긴 아이템은 접어 둔다
          var c = r.cells[r.cells.length - 1]; var qd = c.querySelector(".qdrop"); if (c.querySelectorAll(".drop").length + (qd ? +qd.getAttribute("data-n") : 0) < 5) return;
          var w = document.createElement("div"); while (c.firstChild) w.appendChild(c.firstChild); c.appendChild(w); w.className = "long"; fold(w, "입수 방법 모두 보기");
        });
        t.classList.add("stack");
      });
      Array.prototype.forEach.call(document.querySelectorAll(".toc"), function (el) { if (el.scrollHeight > 200) fold(el, "목록 모두 보기"); });
      var mf = document.querySelector(".mfilter"), k = mf && mf.querySelector(".kgrp");
      if (k) { mf.classList.add("fold"); toggle(mf, "채집 종류 고르기", k.previousElementSibling); }
    };
    run(); if (mq.addEventListener) mq.addEventListener("change", run);
  }
  function fold(el, label) { el.classList.add("fold"); toggle(el, label, null); }
  function toggle(el, label, into) {
    var b = document.createElement("button"); b.type = "button"; b.className = "foldbtn"; b.textContent = label + " ▾";
    b.setAttribute("aria-expanded", "false");
    b.addEventListener("click", function () {
      var open = el.classList.toggle("open"); b.textContent = open ? "접기 ▴" : label + " ▾"; b.setAttribute("aria-expanded", String(open));
    });
    if (into) into.appendChild(b); else el.parentNode.insertBefore(b, el.nextSibling);
  }

  // 접속 수: GitHub Pages 사이트에서만 센다(hitscounter.dev, 계정 불필요). 위치는 맨 아래 칸(footer)의 마지막 줄, 배경 그림 출처 밑.
  //  Total = 사이트 주소의 누적 수, Today = 한국 시간(UTC+9) 날짜별 주소의 수 → 한국 시간 자정에 0부터 다시 센다.
  //  같은 탭(세션)에서는 하루에 한 번만 올리고, 다른 페이지에서는 저장해 둔 값을 보여 준다.
  function visits() {
    if (!/(^|\.)github\.io$/.test(location.hostname)) return;
    // 방문 통계(GoatCounter, 사이트 주인만 대시보드를 봄): 유입처・페이지별 조회. 스크립트는 사이트 안 사본(assets/count.js)
    if (!document.querySelector("script[data-goatcounter]")) { var gc = document.createElement("script"); gc.async = true; gc.src = "assets/count.js"; gc.setAttribute("data-goatcounter", "https://acropils.goatcounter.com/count"); document.head.appendChild(gc); }
    var st = document.createElement("style");
    st.textContent = "#visits{font:12px/1.4 \"Wanted Sans\",\"Spoqa Han Sans Neo\",sans-serif;color:var(--sub);white-space:nowrap}" +
      "#visits span{display:inline-block;margin:10px 10px 0 0}#visits b{color:var(--acc);font-weight:700}";
    document.head.appendChild(st);
    var el = document.createElement("div"); el.id = "visits";
    var fmt = function (n) { return String(Number(n) || 0).replace(/\B(?=(\d{3})+(?!\d))/g, ","); };
    var show = function (t, a) { el.innerHTML = "<span title=\"오늘(한국 시간) 방문\">[ Today : <b>" + fmt(t) + "</b> ]</span><span title=\"누적 방문\">[ Total : <b>" + fmt(a) + "</b> ]</span>"; };
    el.innerHTML = "<span>[ Today : … ]</span><span>[ Total : … ]</span>";
    var ft = document.querySelector("main footer") || document.querySelector("footer");
    if (ft) { ft.classList.add("counted"); ft.appendChild(el); } else document.body.appendChild(el);
    var day = new Date(Date.now() + 9 * 3600 * 1000).toISOString().slice(0, 10); // 한국 시간 날짜
    var KEYS = "mh2-visits3", cached = null;
    try { cached = JSON.parse(sessionStorage.getItem(KEYS) || "null"); } catch (e) {}
    if (cached && cached.day === day) { show(cached.t, cached.a); return; }
    var site = "https://xofldla.github.io/mh2-dos-db/?c=2026-11-21"; // 2026-11-21 사용자 요청으로 초기화: 카운터 키를 새로 만들어 0부터 다시 센다. 2026-12-06 계정 이름이 LocalizationKR로 바뀌었지만 이 문자열은 카운터 키일 뿐이라 그대로 둔다(바꾸면 방문 수가 0이 됨)
    var hit = function (u) { return fetch("https://hitscounter.dev/api/hit?output=json&url=" + encodeURIComponent(u)).then(function (r) { return r.json(); }); };
    Promise.all([hit(site + "&day=" + day), hit(site)]).then(function (r) {
      var t = r[0] && r[0].total_hits, a = r[1] && r[1].total_hits; if (a == null) throw 0;
      show(t, a); try { sessionStorage.setItem(KEYS, JSON.stringify({ day: day, t: t, a: a })); } catch (e) {}
    }).catch(function () { el.textContent = ""; });
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", mount); else mount();
})();
