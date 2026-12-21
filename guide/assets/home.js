/* 홈 첫 화면: 온라인 돈도르마의 지금 계절・낮밤에 맞춰 풍경 색을 바꾼다. 계산식은 schedule.js의 돈도르마 시계와 같다
   (1970-01-01 0시 UTC부터, 하루 6000초 = 낮 3000 + 밤 3000, 계절 15일, 온난기→한랭기→번식기) */
(function () {
  "use strict";
  var DAY = 6000, HALF = 3000, SEASON = DAY * 15, NAMES = ["온난기", "한랭기", "번식기"];
  var $ = function (id) { return document.getElementById(id); }, hero = $("hero"), key = "";
  function tick() {
    var s = Math.floor(Date.now() / 1000), si = Math.floor(s / SEASON) % 3, inDay = s % DAY, day = inDay < HALF, left = HALF - inDay % HALF;
    var k = "s" + si + (day ? " day" : " night");
    if (k !== key) { key = k; hero.className = "hero " + k; $("now").hidden = false; }
    $("nwSeason").textContent = NAMES[si];
    $("nwDay").textContent = (Math.floor(s / DAY) % 15 + 1) + "일째 " + (day ? "낮" : "밤");
    $("nwCap").textContent = (day ? "밤" : "낮") + "까지";
    $("nwLeft").textContent = String(Math.floor(left / 60)).padStart(2, "0") + ":" + String(left % 60).padStart(2, "0");
  }
  tick(); setInterval(tick, 1000);
})();
