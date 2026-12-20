function initTheme(){
  var t = "neondark";
  try { t = localStorage.getItem("mxc_theme") || t; } catch(e){}
  document.documentElement.setAttribute("data-theme", t);
}
function toggleTheme(){
  var t = document.documentElement.getAttribute("data-theme");
  t = (t === "neonday") ? "neondark" : "neonday";
  try { localStorage.setItem("mxc_theme", t); } catch(e){}
  initTheme();
}
function cp(btn){
  var pre = btn.parentElement.querySelector("pre");
  navigator.clipboard.writeText(pre.innerText).then(function(){
    btn.textContent = "скопировано \u2713";
    setTimeout(function(){ btn.textContent = "копировать"; }, 1500);
  });
}
function allState(){
  try { return JSON.parse(localStorage.getItem("mxp") || "{}"); }
  catch(e){ return {}; }
}
function toggleDone(btn){
  var s = allState(), id = btn.getAttribute("data-lid");
  s[id] = !s[id];
  localStorage.setItem("mxp", JSON.stringify(s));
  paint();
}
function paint(){
  var s = allState();
  document.querySelectorAll(".card .st").forEach(function(el){
    el.textContent = s[el.getAttribute("data-lid")]
      ? "пройдено \u2713" : "";
  });
  var b = document.querySelector(".db");
  if(b) b.classList.toggle("on", !!s[b.getAttribute("data-lid")]);
  var cards = document.querySelectorAll(".card .st");
  if(cards.length){
    var done = 0;
    cards.forEach(function(el){
      if(s[el.getAttribute("data-lid")]) done++;
    });
    var pb = document.getElementById("pbf");
    var tx = document.getElementById("ptx");
    if(pb) pb.style.width = Math.round(done*100/cards.length) + "%";
    if(tx) tx.textContent = "Пройдено: " + done + " из " + cards.length;
  }
}
initTheme();
paint();
