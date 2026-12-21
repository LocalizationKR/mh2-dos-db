/* 홈 첫 화면: 온라인 돈도르마 시계로 로딩 화면 그림의 용을 움직인다. 계산식은 schedule.js의 돈도르마 시계와 같다
   (1970-01-01 0시 UTC부터, 하루 6000초 = 낮 3000 + 밤 3000, 계절 15일, 온난기→한랭기→번식기) */
(function () {
  "use strict";
  var DAY = 6000, HALF = 3000, SEASON = DAY * 15, NAMES = ["온난기", "한랭기", "번식기"];
  var $ = function (id) { return document.getElementById(id); }, paint = $("paint"), now = null, x = 1.3, from = 0;
  var still = window.matchMedia("(prefers-reduced-motion:reduce)").matches;
  function put(v) { paint.style.setProperty("--x", v.toFixed(4)); }
  function tick() {
    var s = Math.floor(Date.now() / 1000), si = Math.floor(s / SEASON) % 3, inDay = s % DAY, day = inDay < HALF, gone = inDay % HALF, left = HALF - gone;
    if (now !== day) { // 용의 왼쪽(p-new)이 지금, 오른쪽(p-old)이 다음
      now = day; $("now").hidden = false;
      paint.querySelector(".p-new").src = "images/theme/" + (day ? "day" : "night") + ".webp";
      paint.querySelector(".p-old").src = "images/theme/" + (day ? "night" : "day") + ".webp";
      from = 0; if (!still) requestAnimationFrame(fly);
    }
    x = 1 - gone / HALF; if (still) put(x); else if (!from) put(x);
    $("nwSeason").textContent = NAMES[si];
    $("nwDay").textContent = (Math.floor(s / DAY) % 15 + 1) + "일째 " + (day ? "낮" : "밤");
    $("nwCap").textContent = (day ? "밤" : "낮") + "까지";
    $("nwLeft").textContent = String(Math.floor(left / 60)).padStart(2, "0") + ":" + String(left % 60).padStart(2, "0");
  }
  // 처음 열면 용이 오른쪽 밖에서 지금 자리까지 날아온다
  function fly(t) {
    if (!from) from = t;
    var k = Math.min(1, (t - from) / 2200), e = 1 - Math.pow(1 - k, 3);
    put(1.3 + (x - 1.3) * e);
    if (k < 1) requestAnimationFrame(fly); else from = 0;
  }
  tick(); setInterval(tick, 1000);
})();
