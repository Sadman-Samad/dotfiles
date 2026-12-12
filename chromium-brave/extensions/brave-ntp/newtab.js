// Default shortcuts — edit this list to customize.
const DEFAULTS = [
  { label: "Brave",     url: "https://search.brave.com",           letter: "B", color: "#fb542b" },
  { label: "GitHub",    url: "https://github.com",                 letter: "G", color: "#8b949e" },
  { label: "YouTube",   url: "https://youtube.com",                letter: "Y", color: "#ff0000" },
  { label: "Wikipedia", url: "https://wikipedia.org",              letter: "W", color: "#50d0c8" },
  { label: "Reddit",    url: "https://reddit.com",                 letter: "R", color: "#ff4500" },
  { label: "HN",        url: "https://news.ycombinator.com",       letter: "H", color: "#ff6600" },
  { label: "MDN",       url: "https://developer.mozilla.org",      letter: "M", color: "#a8b1bd" },
  { label: "Gmail",     url: "https://mail.google.com",            letter: "G", color: "#ea4335" }
];

const KEY = "brave_ntp_shortcuts";

function load() {
  try {
    const stored = JSON.parse(localStorage.getItem(KEY) || "null");
    if (Array.isArray(stored) && stored.length) return stored;
  } catch (_) {}
  return DEFAULTS;
}

function render() {
  const el = document.getElementById("shortcuts");
  el.innerHTML = "";
  for (const s of load()) {
    const a = document.createElement("a");
    a.className = "shortcut";
    a.href = s.url;
    const icon = document.createElement("div");
    icon.className = "icon";
    icon.textContent = s.letter;
    if (s.color) icon.style.color = s.color;
    const label = document.createElement("div");
    label.className = "label";
    label.textContent = s.label;
    a.appendChild(icon);
    a.appendChild(label);
    el.appendChild(a);
  }
}

function tick() {
  const d = new Date();
  const h = d.getHours() % 12 || 12;
  const m = d.getMinutes().toString().padStart(2, "0");
  const ampm = d.getHours() < 12 ? "AM" : "PM";
  const days = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"];
  const months = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"];
  const txt = `${days[d.getDay()]}, ${months[d.getMonth()]} ${d.getDate()} · ${h}:${m} ${ampm}`;
  document.getElementById("clock").textContent = txt;
}

render();
tick();
setInterval(tick, 1000 * 30);
