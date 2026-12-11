"use strict";

const api = () => window.go.main.App;

const LANGS = ["en", "uk", "pl", "de", "fr", "es", "it"];
const LANG_NAME = {
  en: "Англійська", uk: "Українська", pl: "Польська", de: "Німецька",
  fr: "Французька", es: "Іспанська", it: "Італійська",
};
const LANG_IN = {
  en: "англійською", uk: "українською", pl: "польською", de: "німецькою",
  fr: "французькою", es: "іспанською", it: "італійською",
};
const UI_LANGS = [["uk", "Українська"], ["en", "English"]];
const VOICE_SAMPLE = {
  en: "Hello! This is how I sound.", uk: "Привіт! Ось так я звучу.", pl: "Cześć! Tak brzmię.", de: "Hallo! So klinge ich.",
  fr: "Bonjour ! Voilà ma voix.", es: "¡Hola! Así sueno.", it: "Ciao! Ecco come suono.",
};

const EN = {
  "Англійська": "English", "Українська": "Ukrainian", "Польська": "Polish", "Німецька": "German",
  "Французька": "French", "Іспанська": "Spanish", "Італійська": "Italian",
  "англійською": "in English", "українською": "in Ukrainian", "польською": "in Polish", "німецькою": "in German",
  "французькою": "in French", "іспанською": "in Spanish", "італійською": "in Italian",
  "Рівень засвоєння: %s": "Learning level: %s",
  "Відкрити WordBar": "Open WordBar",
  "Сховати віджет (повернути — з трею)": "Hide widget (bring it back from the tray)",
  "Додати": "Add", "Слова": "Words", "Тест": "Quiz", "Статистика": "Stats", "Налаштування": "Settings", "Вийти": "Quit",
  "Згорнути у віджет (Esc)": "Collapse to widget (Esc)",
  "Enter — зберегти, Esc — закрити": "Enter — save, Esc — close",
  "Перекладаю…": "Translating…",
  "«%s» збережено": "“%s” saved",
  "Додати слово": "Add word",
  "Закрити (Esc)": "Close (Esc)",
  "Слово або фраза": "Word or phrase",
  "Вставити з буфера": "Paste from clipboard",
  "Нове слово": "New word",
  "Слово або фраза — переклад підтягнеться сам": "A word or phrase — the translation appears automatically",
  "наприклад: serendipity": "e.g. serendipity",
  "Останні": "Recent",
  "Переклад": "Translation",
  "Інші значення (клік — додати)": "Other meanings (click to add)",
  "Вже є у словнику — оновиться": "Already in your dictionary — it will be updated",
  "Зберегти": "Save",
  "Помилка мережі": "Network error",
  "Не вдалося отримати переклад": "Couldn't get a translation",
  "Словник: %s": "Dictionary: %s",
  "Вивчено %s": "Learned %s",
  "Пошук": "Search",
  "Нічого не знайдено": "Nothing found",
  "Поки порожньо — додай перше слово": "Nothing here yet — add your first word",
  "Озвучити": "Speak", "Редагувати переклад": "Edit translation", "Скинути прогрес": "Reset progress", "Видалити": "Delete",
  "Легко": "Easy", "Середньо": "Medium", "Важко": "Hard",
  "Вільне тренування": "Free practice",
  "На повторення: %s": "To review: %s",
  "Легко — вибір з трьох, Середньо — картки, Важко — ввести відповідь": "Easy — pick one of three, Medium — flashcards, Hard — type the answer",
  "Напрям: що показувати і що відповідати": "Direction: what is shown and what you answer",
  "Змішано": "Mixed",
  "Сесія: %s з %s": "Session: %s of %s",
  "Спочатку додай кілька слів": "Add a few words first",
  "Все повторено на сьогодні 🎉": "All done for today 🎉",
  "Потренуватись ще": "Keep practicing",
  "Що означає": "What does it mean",
  "Як буде %s": "How do you say it %s",
  "Показати переклад": "Show translation",
  "пробіл — показати": "space — show",
  "Не знав": "Didn't know", "Знав": "Knew it",
  "← / → на клавіатурі": "← / → on the keyboard",
  "Далі": "Next",
  "1 / 2 / 3 на клавіатурі": "1 / 2 / 3 on the keyboard",
  "Твоя відповідь": "Your answer",
  "Правильно!": "Correct!", "Не зовсім": "Not quite",
  "Не знаю": "Don't know", "Перевірити": "Check",
  "Всього слів": "Total words", "Вивчено": "Learned", "На повторення": "To review", "Точність": "Accuracy",
  "За тиждень": "This week", "Відповідей": "Answers", "Рівні засвоєння": "Learning levels", "Найважчі": "Hardest",
  "Мова програми": "App language",
  "Вивчаю": "I'm learning", "Перекладати на": "Translate into", "Напрям тесту": "Quiz direction",
  "Слово → переклад": "Word → translation", "Переклад → слово": "Translation → word",
  "Голос": "Voice", "Прослухати": "Listen", "Швидкість": "Speed",
  "Повільно": "Slow", "Трохи повільніше": "A bit slower", "Звичайно": "Normal", "Швидше": "Faster",
  "Запускати автоматично": "Launch at login",
  "Показувати віджет на робочому столі": "Show the desktop widget",
  "Папка з даними": "Data folder",
  "words.json — можна бекапити чи перенести з Mac": "words.json — back it up or move it from a Mac",
  "Перевірити оновлення": "Check for updates",
  "%s (немає для цієї мови)": "%s (not for this language)",
  "Голоси Windows — офлайн; Google — потрібен інтернет": "Windows voices work offline; Google needs the internet",
  "Системний (автоматично)": "System (automatic)",
  "Google (онлайн)": "Google (online)",
  "Натисни нову комбінацію з Ctrl, Alt або Win. Esc — скасувати": "Press a new shortcut with Ctrl, Alt or Win. Esc — cancel",
  "Виділи слово будь-де (браузер, PDF, месенджер) і натисни цю комбінацію": "Select a word anywhere (browser, PDF, messenger) and press this shortcut",
  "Швидке додавання": "Quick add",
  "Натисни…": "Press keys…",
  "Скинути на %s": "Reset to %s",
  "Цю клавішу не можна використати": "This key can't be used",
  "Додай Ctrl, Alt або Win — інакше клавіша заважатиме друкувати": "Add Ctrl, Alt or Win — otherwise the key would get in the way of typing",
  "Не вдалось: %s": "Failed: %s",
  // messages that come from the Go side
  "оновлено до %s": "updated to %s",
  "збірка для розробки — оновлення вимкнені": "development build — updates are off",
  "перевіряю оновлення…": "checking for updates…",
  "не вдалося перевірити оновлення": "couldn't check for updates",
  "остання версія": "up to date",
  "доступна версія %s": "version %s is available",
  "Оновити": "Update",
  "Встановити %s": "Install %s",
  "Встановити оновлення %s — WordBar перезапуститься": "Install update %s — WordBar will restart",
  "не вдалося встановити оновлення": "couldn't install the update",
  "оновлення недоступні": "updates are unavailable",
  "%s вже зайняте іншою програмою — вибери іншу комбінацію": "%s is already used by another app — pick another shortcut",
  "гарячі клавіші недоступні": "hotkeys are unavailable",
  "Потрібна хоча б одна з клавіш Ctrl, Alt або Win": "At least one of Ctrl, Alt or Win is needed",
  "%s зайняте іншою програмою або Windows": "%s is used by another app or Windows",
  "Не вдалося отримати озвучку": "Couldn't get speech audio",
};

// Go sends already-formatted Ukrainian text, so templates with %s are matched back to recover the arguments
const EN_PATTERNS = Object.keys(EN).filter((k) => k.includes("%s")).map((k) => [
  new RegExp("^" + k.split("%s").map((p) => p.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("(.*)") + "$", "s"), EN[k],
]);

function t(key, ...args) {
  key = String(key ?? "");
  const fill = (tpl, vals) => { let i = 0; return tpl.replace(/%s/g, () => String(vals[i++] ?? "")); };
  if (uiLang() === "uk") return args.length ? fill(key, args) : key;
  if (EN[key] !== undefined) return fill(EN[key], args);
  for (const [re, tpl] of EN_PATTERNS) {
    const m = re.exec(key);
    if (m) return fill(tpl, m.slice(1));
  }
  return args.length ? fill(key, args) : key;
}
const BOXES = 7;
const LEARNED = 4;

const p = (d) => `<svg viewBox="0 0 24 24">${d}</svg>`;
const I = {
  book: p('<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V2H6.5A2.5 2.5 0 0 0 4 4.5v15z"/><path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>'),
  add: p('<circle cx="12" cy="12" r="10"/><path d="M12 8v8M8 12h8"/>'),
  list: p('<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M7 9h10M7 13h10M7 17h6"/>'),
  quiz: p('<path d="M9 18h6M10 22h4"/><path d="M12 2a7 7 0 0 0-4 12.7V17h8v-2.3A7 7 0 0 0 12 2z"/>'),
  stats: p('<path d="M3 3v18h18"/><path d="M7 16v-5M12 16V8M17 16V5"/>'),
  gear: p('<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.9 4.9 7 7M17 17l2.1 2.1M2 12h3M19 12h3M4.9 19.1 7 17M17 7l2.1-2.1"/>'),
  power: p('<path d="M12 2v10"/><path d="M18.4 6.6a9 9 0 1 1-12.8 0"/>'),
  speak: p('<path d="M11 5 6 9H2v6h4l5 4V5z"/><path d="M15.5 8.5a5 5 0 0 1 0 7M19 5a10 10 0 0 1 0 14"/>'),
  paste: p('<rect x="8" y="2" width="8" height="4" rx="1"/><path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2"/>'),
  more: p('<circle cx="12" cy="12" r="10"/><path d="M8 12h.01M12 12h.01M16 12h.01"/>'),
  check: p('<path d="M20 6 9 17l-5-5"/>'),
  x: p('<path d="M18 6 6 18M6 6l12 12"/>'),
  okCircle: p('<circle cx="12" cy="12" r="10"/><path d="m8 12 3 3 5-6"/>'),
  xCircle: p('<circle cx="12" cy="12" r="10"/><path d="m15 9-6 6M9 9l6 6"/>'),
  expand: p('<path d="M15 3h6v6M9 21H3v-6M21 3l-7 7M3 21l7-7"/>'),
  collapse: p('<path d="M4 14h6v6M20 10h-6V4M14 10l7-7M3 21l7-7"/>'),
  tray: p('<path d="M22 12h-6l-2 3h-4l-2-3H2"/><path d="M5.5 5.1 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6l-3.5-6.9A2 2 0 0 0 16.8 4H7.2a2 2 0 0 0-1.7 1.1z"/>'),
  warn: p('<path d="M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/><path d="M12 9v4M12 17h.01"/>'),
};

const S = {
  st: {
    words: [], due: 0, expanded: false, quick: false, launchAtLogin: false, hotkeyError: "",
    settings: { foreignLang: "en", nativeLang: "uk", quizMode: "cards", quizDirection: "toNative", widgetHidden: false, voice: "", speechRate: 0.9 },
  },
  tab: "add",
  focusId: null,
  loginError: null,
  add: { input: "", result: null, translation: "", loading: false, error: null, saved: null, seq: 0, timer: null },
  list: { search: "", editing: null, editText: "", menu: null },
  hk: { recording: false, error: null },
  quiz: { current: null, askForeign: true, revealed: false, answer: "", verdict: null, options: [], picked: null, practice: false, right: 0, total: 0, busy: false },
};

const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const key = (s) => String(s ?? "").trim().toLowerCase();
const shuffle = (a) => {
  a = a.slice();
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
};
const words = () => S.st.words || [];
const settings = () => S.st.settings;
const uiLang = () => settings().appLang || (navigator.language.toLowerCase().startsWith("uk") ? "uk" : "en");

let audio = null;
let speakSeq = 0;

function systemVoices() {
  return window.speechSynthesis ? window.speechSynthesis.getVoices() : [];
}

function speakSystem(text, lang, rate) {
  const synth = window.speechSynthesis;
  if (!synth) return;
  const u = new SpeechSynthesisUtterance(text);
  const tag = lang === "en" ? "en-US" : lang;
  u.lang = tag;
  const voices = systemVoices();
  const chosen = voices.find((v) => v.voiceURI === settings().voice);
  // a voice picked for one language would mangle words of another, so it only applies to its own language
  u.voice = (chosen && chosen.lang.toLowerCase().startsWith(lang) && chosen)
    || voices.find((v) => v.lang === tag) || voices.find((v) => v.lang.toLowerCase().startsWith(lang)) || null;
  u.rate = rate;
  synth.speak(u);
}

async function speak(text, lang) {
  const seq = ++speakSeq;
  window.speechSynthesis && window.speechSynthesis.cancel();
  if (audio) { audio.pause(); audio = null; }
  const rate = settings().speechRate || 0.9;
  if (settings().voice !== "google") return speakSystem(text, lang, rate);
  try {
    const b64 = await api().Speech(text, lang);
    if (seq !== speakSeq) return;
    audio = new Audio(`data:audio/mpeg;base64,${b64}`);
    audio.playbackRate = rate;
    await audio.play();
  } catch {
    if (seq === speakSeq) speakSystem(text, lang, rate);
  }
}

const dots = (box) => `<span class="dots" title="${t("Рівень засвоєння: %s", box)}">${
  Array.from({ length: BOXES - 1 }, (_, i) => `<i class="${i < box ? "on" : ""}"></i>`).join("")
}</span>`;

const header = (icon, title, subtitle) => `
  <div class="sh">${icon}<div><div class="t">${esc(title)}</div>${subtitle ? `<div class="small muted">${esc(subtitle)}</div>` : ""}</div></div>`;

// ---------- render ----------

function render() {
  const active = document.activeElement;
  const focus = S.focusId
    ? { id: S.focusId, end: true }
    : active && active.id ? { id: active.id, start: active.selectionStart, end: active.selectionEnd } : null;
  S.focusId = null;
  const scrolls = ["settings", "list"].map((c) => [c, document.querySelector(`.${c}`)?.scrollTop || 0]);

  document.body.className = S.st.quick ? "quick" : S.st.expanded ? "full" : "widget";
  document.getElementById("app").innerHTML = S.st.quick ? quickView() : S.st.expanded ? fullView() : widgetView();
  for (const [c, top] of scrolls) {
    const el = document.querySelector(`.${c}`);
    if (el) el.scrollTop = top;
  }

  if (focus) {
    const el = document.getElementById(focus.id);
    if (el && !el.disabled) {
      el.focus();
      if (el.type === "text") {
        if (focus.end === true) el.setSelectionRange(el.value.length, el.value.length);
        else if (focus.start != null) el.setSelectionRange(focus.start, focus.end);
      }
    }
  }
}

function updateButton() {
  const v = S.st.updateReady;
  return v ? `<button class="upd nodrag" data-act="installUpdate" title="${esc(t("Встановити оновлення %s — WordBar перезапуститься", v))}">${t("Оновити")}</button>` : "";
}

function widgetView() {
  const due = S.st.due;
  return `
  <header class="bar drag">
    <span class="logo">${I.book}</span><b>WordBar</b>
    ${due > 0 ? `<span class="badge">${due}</span>` : ""}
    <span class="sp"></span>
    ${updateButton()}
    <button class="ib nodrag" data-act="expand" title="${t("Відкрити WordBar")}">${I.expand}</button>
    <button class="ib nodrag" data-act="hideWidget" title="${t("Сховати віджет (повернути — з трею)")}">${I.x}</button>
  </header>
  <div class="w-body">${quizBody(true)}</div>`;
}

function fullView() {
  const tiles = [
    ["add", I.add, t("Додати")], ["words", I.list, t("Слова")], ["quiz", I.quiz, t("Тест")],
    ["stats", I.stats, t("Статистика")], ["settings", I.gear, t("Налаштування")],
  ];
  const views = { add: addView, words: wordsView, quiz: quizView, stats: statsView, settings: settingsView };
  return `
  <header class="bar drag">
    <span class="logo">${I.book}</span><b>WordBar</b>
    <span class="sp"></span>
    ${updateButton()}
    <button class="ib nodrag" data-act="collapse" title="${t("Згорнути у віджет (Esc)")}">${I.collapse}</button>
  </header>
  <div class="f-main">
    <section class="panel">${views[S.tab]()}</section>
    <nav class="tiles">
      ${tiles.map(([id, icon, title]) => `
        <button class="tile ${S.tab === id ? "sel" : ""}" data-act="tab" data-arg="${id}">
          ${icon}<span>${title}</span>
          ${id === "quiz" && S.st.due > 0 ? `<span class="badge">${S.st.due}</span>` : ""}
        </button>`).join("")}
      <button class="tile" data-act="quit">${I.power}<span>${t("Вийти")}</span></button>
    </nav>
  </div>`;
}

// ---------- quick add (global hotkey popup) ----------

function quickView() {
  const a = S.add;
  let status = `<div class="tiny faint">${t("Enter — зберегти, Esc — закрити")}</div>`;
  if (a.loading) status = `<div class="row muted"><span class="spinner"></span>${t("Перекладаю…")}</div>`;
  else if (a.error) status = `<div class="row warn">${I.warn}${esc(a.error)}</div>`;
  else if (a.result) status = resultCard(a.result);
  else if (a.saved) status = `<div class="row ok">${I.okCircle}${esc(t("«%s» збережено", a.saved))}</div>`;
  return `
  <header class="bar drag">
    <span class="logo">${I.book}</span><b>${t("Додати слово")}</b>
    <span class="sp"></span>
    <button class="ib nodrag" data-act="closeQuick" title="${t("Закрити (Esc)")}">${I.x}</button>
  </header>
  <div class="q-body">
    <div class="row">
      <input type="text" class="big" id="add-input" data-bind="addInput" placeholder="${t("Слово або фраза")}" value="${esc(a.input)}">
      <button class="big" data-act="paste" title="${t("Вставити з буфера")}">${I.paste}</button>
    </div>
    ${status}
  </div>`;
}

function startQuickAdd(text) {
  const a = S.add;
  clearTimeout(a.timer);
  a.seq++;
  Object.assign(a, { input: text || "", result: null, translation: "", loading: false, error: null, saved: null });
  S.st.quick = true;
  S.focusId = "add-input";
  if (text) translate();
  else render();
}

// ---------- add ----------

function addView() {
  const a = S.add;
  let status = "";
  if (a.loading) status = `<div class="row muted"><span class="spinner"></span>${t("Перекладаю…")}</div>`;
  else if (a.error) status = `<div class="row warn">${I.warn}${esc(a.error)}</div>`;
  else if (a.result) status = resultCard(a.result);
  else if (a.saved) status = `<div class="row ok">${I.okCircle}${esc(t("«%s» збережено", a.saved))}</div>`;

  const recent = words().slice(0, 3);
  return `
    ${header(I.add, t("Нове слово"), t("Слово або фраза — переклад підтягнеться сам"))}
    <div class="row">
      <input type="text" class="big" id="add-input" data-bind="addInput" placeholder="${t("наприклад: serendipity")}" value="${esc(a.input)}">
      <button class="big" data-act="paste" title="${t("Вставити з буфера")}">${I.paste}</button>
    </div>
    <hr>
    <div>${status}</div>
    <div class="sp"></div>
    ${recent.length ? `<div class="col" style="gap:4px">
      <div class="small muted">${t("Останні")}</div>
      ${recent.map((w) => `<div class="small" style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis"><b>${esc(w.text)}</b> <span class="muted">— ${esc(w.translation)}</span></div>`).join("")}
    </div>` : ""}`;
}

function resultCard(r) {
  const a = S.add;
  const exists = words().some((w) => key(w.text) === key(r.original));
  return `<div class="col">
    <div class="row">
      <span class="selectable" style="font-size:17px;font-weight:600">${esc(r.original)}</span>
      <button class="ib" data-act="speak" data-arg="${esc(r.original)}" data-lang="${esc(r.sourceLang)}">${I.speak}</button>
      <span class="sp"></span>
      <span class="tiny muted">${esc(r.sourceLang.toUpperCase())} → ${esc(settings().nativeLang.toUpperCase())}</span>
    </div>
    <input type="text" id="add-translation" data-bind="addTranslation" placeholder="${t("Переклад")}" value="${esc(a.translation)}">
    ${r.alternatives && r.alternatives.length ? `
      <div class="tiny muted">${t("Інші значення (клік — додати)")}</div>
      <div class="chips">${r.alternatives.map((alt, i) => `<button class="chip" data-act="alt" data-arg="${i}">${esc(alt)}</button>`).join("")}</div>` : ""}
    <div class="row">
      ${exists ? `<span class="tiny muted">${t("Вже є у словнику — оновиться")}</span>` : ""}
      <span class="sp"></span>
      <button class="primary" data-act="save" ${a.translation.trim() ? "" : "disabled"}>${t("Зберегти")}</button>
    </div>
  </div>`;
}

function scheduleTranslate() {
  const a = S.add;
  clearTimeout(a.timer);
  a.error = null;
  const text = a.input.trim();
  a.seq++;
  if (!text) {
    a.result = null;
    a.loading = false;
    render();
    return;
  }
  a.saved = null;
  a.timer = setTimeout(translate, 600);
}

async function translate() {
  const a = S.add;
  clearTimeout(a.timer);
  const text = a.input.trim();
  if (!text) return;
  const seq = ++a.seq;
  a.loading = true;
  render();
  try {
    const r = await api().Translate(text);
    if (seq !== a.seq) return;
    a.result = r;
    a.translation = r.translation;
    a.error = null;
  } catch (e) {
    if (seq !== a.seq || String(e) === "cancelled") return;
    a.result = null;
    a.error = t(String(e || "Помилка мережі"));
  }
  a.loading = false;
  render();
}

function submitAdd() {
  const a = S.add;
  const r = a.result;
  if (r && !a.loading && (key(r.original) === key(a.input) || key(r.translation) === key(a.input))) saveWord();
  else translate();
}

async function saveWord() {
  const a = S.add;
  const r = a.result;
  if (!r) return;
  const t = a.translation.trim();
  if (!t) return;
  const alts = (r.alternatives || []).filter((x) => !key(t).includes(key(x)));
  clearTimeout(a.timer);
  a.seq++;
  Object.assign(a, { saved: r.original, result: null, input: "", translation: "", loading: false, error: null });
  S.focusId = "add-input";
  await api().AddWord(r.original, t, alts, r.sourceLang);
  render();
  if (S.st.quick) setTimeout(() => S.st.quick && !S.add.input && api().CloseQuick(), 700);
}

function appendAlternative(alt) {
  const a = S.add;
  const parts = a.translation.split(",").map((s) => s.trim());
  if (parts.some((x) => key(x) === key(alt))) return;
  a.translation = a.translation ? `${a.translation}, ${alt}` : alt;
  render();
}

// ---------- words ----------

function wordsView() {
  const l = S.list;
  const all = words();
  const q = key(l.search);
  const filtered = q ? all.filter((w) => w.text.toLowerCase().includes(q) || w.translation.toLowerCase().includes(q)) : all;
  const learned = all.filter((w) => w.box >= LEARNED).length;
  return `
    ${header(I.list, t("Словник: %s", all.length), t("Вивчено %s", learned))}
    <input type="text" id="search" data-bind="search" placeholder="${t("Пошук")}" value="${esc(l.search)}">
    ${filtered.length === 0
      ? `<div class="empty muted">${all.length ? t("Нічого не знайдено") : t("Поки порожньо — додай перше слово")}</div>`
      : `<div class="list">${filtered.map(wordRow).join("")}</div>`}`;
}

function wordRow(w) {
  const l = S.list;
  return `<div class="item" data-dbl="speak" data-id="${w.id}">
    <div class="txt">
      <div class="w1">${esc(w.text)}</div>
      ${l.editing === w.id
        ? `<input type="text" id="edit-${w.id}" data-bind="editText" value="${esc(l.editText)}">`
        : `<div class="w2">${esc(w.translation)}</div>`}
    </div>
    ${dots(w.box)}
    <button class="ib" data-act="menu" data-arg="${w.id}">${I.more}</button>
    ${l.menu === w.id ? `<div class="menu">
      <button data-act="wspeak" data-arg="${w.id}">${t("Озвучити")}</button>
      <button data-act="wedit" data-arg="${w.id}">${t("Редагувати переклад")}</button>
      <button data-act="wreset" data-arg="${w.id}">${t("Скинути прогрес")}</button>
      <hr>
      <button class="danger" data-act="wdelete" data-arg="${w.id}">${t("Видалити")}</button>
    </div>` : ""}
  </div>`;
}

async function commitEdit() {
  const l = S.list;
  const id = l.editing;
  const t = l.editText.trim();
  l.editing = null;
  if (id && t) await api().SetTranslation(id, t);
  render();
}

// ---------- quiz ----------

function quizView() {
  const q = S.quiz;
  const s = settings();
  const f = s.foreignLang.toUpperCase();
  const n = s.nativeLang.toUpperCase();
  const modes = [["choice", t("Легко")], ["cards", t("Середньо")], ["type", t("Важко")]];
  return `
    ${header(I.quiz, t("Тест"), q.practice ? t("Вільне тренування") : t("На повторення: %s", S.st.due))}
    <div class="row">
      <div class="seg" title="${t("Легко — вибір з трьох, Середньо — картки, Важко — ввести відповідь")}">
        ${modes.map(([id, t]) => `<button class="${s.quizMode === id ? "sel" : ""}" data-act="mode" data-arg="${id}">${t}</button>`).join("")}
      </div>
      <select id="direction" data-change="direction" title="${t("Напрям: що показувати і що відповідати")}">
        <option value="toNative" ${s.quizDirection === "toNative" ? "selected" : ""}>${f} → ${n}</option>
        <option value="toForeign" ${s.quizDirection === "toForeign" ? "selected" : ""}>${n} → ${f}</option>
        <option value="mixed" ${s.quizDirection === "mixed" ? "selected" : ""}>${t("Змішано")}</option>
      </select>
    </div>
    ${quizBody(false)}`;
}

function quizBody(compact) {
  const q = S.quiz;
  const w = q.current;
  let out = w ? quizCard(w, compact) : quizEmpty(compact);
  out += `<div class="sp"></div>`;
  if (q.total > 0) {
    out += `<div class="row tiny muted">
      <span>${t("Сесія: %s з %s", q.right, q.total)}</span><span class="sp"></span>
      <span class="progress"><b style="width:${(q.right / q.total) * 100}%"></b></span>
    </div>`;
  }
  return out;
}

function quizEmpty(compact) {
  const empty = words().length === 0;
  return `<div class="empty">
    <span class="${empty ? "muted" : "ok"}">${empty ? I.tray : I.okCircle}</span>
    <div style="font-size:14px;font-weight:500">${empty ? t("Спочатку додай кілька слів") : t("Все повторено на сьогодні 🎉")}</div>
    ${empty
      ? (compact ? `<button data-act="openAdd">${t("Додати слово")}</button>` : "")
      : `<button data-act="practice">${t("Потренуватись ще")}</button>`}
  </div>`;
}

function quizCard(w, compact) {
  const q = S.quiz;
  const s = settings();
  const prompt = q.askForeign ? w.text : w.translation;
  const expected = q.askForeign ? w.translation : w.text;
  let controls;
  if (s.quizMode === "choice" && q.options.length >= 2) controls = choiceControls(w);
  else if (s.quizMode === "type") controls = typeControls(expected);
  else controls = cardControls(w, expected, compact);

  return `
    <div class="card">
      <div class="tiny muted">${q.askForeign ? t("Що означає") : t("Як буде %s", t(LANG_IN[s.foreignLang] || s.foreignLang))}</div>
      <div class="prompt">
        <span>${esc(prompt)}</span>
        ${q.askForeign ? `<button class="ib" data-act="speak" data-arg="${esc(w.text)}" data-lang="${esc(w.sourceLang)}">${I.speak}</button>` : ""}
      </div>
      ${dots(w.box)}
    </div>
    ${controls}`;
}

function cardControls(w, expected, compact) {
  const q = S.quiz;
  if (!q.revealed) {
    return `<button class="big wide" data-act="reveal">${t("Показати переклад")}</button>
      <div class="tiny faint center">${t("пробіл — показати")}</div>`;
  }
  const alts = q.askForeign && w.alternatives && w.alternatives.length
    ? `<div class="small muted center">${esc(w.alternatives.slice(0, compact ? 3 : 4).join(", "))}</div>` : "";
  return `<div class="col" style="gap:3px"><div class="answer selectable">${esc(expected)}</div>${alts}</div>
    <div class="row">
      <button class="bad big wide" data-act="grade" data-arg="0">${I.x}${t("Не знав")}</button>
      <button class="good big wide" data-act="grade" data-arg="1">${I.check}${t("Знав")}</button>
    </div>
    <div class="tiny faint center">${t("← / → на клавіатурі")}</div>`;
}

function choiceControls(w) {
  const q = S.quiz;
  const correct = q.askForeign ? w.translation : w.text;
  const rows = q.options.map((o, i) => {
    let cls = "";
    let mark = "";
    if (q.picked !== null) {
      if (o === correct) { cls = "right"; mark = `<span class="ok">${I.okCircle}</span>`; }
      else if (q.picked === i) { cls = "wrong"; mark = `<span class="err">${I.xCircle}</span>`; }
    }
    return `<button class="opt ${cls}" data-act="pick" data-arg="${i}" ${q.picked !== null ? "disabled" : ""} style="opacity:1">
      <span class="n">${i + 1}</span><span class="tx">${esc(o)}</span>${mark}</button>`;
  }).join("");
  return `<div class="col" style="gap:6px">${rows}
    ${q.picked !== null
      ? `<button class="primary big wide" data-act="next">${t("Далі")}</button>`
      : `<div class="tiny faint center">${t("1 / 2 / 3 на клавіатурі")}</div>`}
  </div>`;
}

function typeControls(expected) {
  const q = S.quiz;
  const input = `<input type="text" class="big" id="quiz-answer" data-bind="answer" placeholder="${t("Твоя відповідь")}" value="${esc(q.answer)}" ${q.verdict !== null ? "disabled" : ""}>`;
  if (q.verdict !== null) {
    return `${input}
      <div class="col center" style="gap:3px;align-items:center">
        <div class="row ${q.verdict ? "ok" : "err"}" style="font-weight:600;font-size:14px">${q.verdict ? I.okCircle + t("Правильно!") : I.xCircle + t("Не зовсім")}</div>
        <div class="selectable" style="font-size:15px">${esc(expected)}</div>
      </div>
      <button class="primary big wide" data-act="next">${t("Далі")}</button>`;
  }
  return `${input}
    <div class="row">
      <button data-act="dontKnow">${t("Не знаю")}</button><span class="sp"></span>
      <button class="primary" data-act="check" ${q.answer.trim() ? "" : "disabled"}>${t("Перевірити")}</button>
    </div>`;
}

function makeOptions(w) {
  const value = (x) => (S.quiz.askForeign ? x.translation : x.text);
  const correct = value(w);
  const seen = new Set([key(correct)]);
  const distractors = [];
  for (const other of shuffle(words())) {
    if (other.id === w.id) continue;
    const v = value(other);
    if (!seen.has(key(v))) {
      seen.add(key(v));
      distractors.push(v);
    }
    if (distractors.length === 2) break;
  }
  return shuffle([...distractors, correct]);
}

function resetCard() {
  Object.assign(S.quiz, { revealed: false, answer: "", verdict: null, picked: null });
}

async function quizNext(keepWord = false) {
  const q = S.quiz;
  if (q.busy) return;
  q.busy = true;
  try {
    resetCard();
    if (keepWord && q.current) {
      q.current = words().find((w) => w.id === q.current.id) || null;
    } else {
      q.current = await api().NextQuizWord(q.current ? q.current.id : "", q.practice);
    }
    const d = settings().quizDirection;
    q.askForeign = d === "toForeign" ? false : d === "mixed" ? Math.random() < 0.5 : true;
    q.options = q.current ? makeOptions(q.current) : [];
    if (settings().quizMode === "type") S.focusId = "quiz-answer";
  } finally {
    q.busy = false;
  }
  render();
}

async function record(w, ok) {
  const q = S.quiz;
  q.total++;
  if (ok) q.right++;
  await api().Record(w.id, ok);
}

async function grade(ok) {
  const w = S.quiz.current;
  if (!w) return;
  await record(w, ok);
  quizNext();
}

async function pick(i) {
  const q = S.quiz;
  const w = q.current;
  if (!w || q.picked !== null) return;
  q.picked = i;
  const ok = q.options[i] === (q.askForeign ? w.translation : w.text);
  render();
  await record(w, ok);
  render();
  if (ok) {
    const id = w.id;
    setTimeout(() => {
      if (q.current && q.current.id === id && q.picked !== null) quizNext();
    }, 700);
  }
}

async function checkAnswer() {
  const q = S.quiz;
  const w = q.current;
  if (!w) return;
  if (q.verdict !== null) return quizNext();
  if (!q.answer.trim()) return;
  const expected = q.askForeign ? [w.translation, ...(w.alternatives || [])] : [w.text];
  const ok = await api().CheckAnswer(q.answer, expected);
  q.verdict = ok;
  await record(w, ok);
  render();
}

function quizVisible() {
  return !S.st.quick && (!S.st.expanded || S.tab === "quiz");
}

// ---------- stats ----------

function statsView() {
  const all = words();
  const right = all.reduce((s, w) => s + w.correct, 0);
  const total = right + all.reduce((s, w) => s + w.wrong, 0);
  const accuracy = total ? `${Math.round((right / total) * 100)}%` : "—";
  const weekAgo = Date.now() - 7 * 86400000;
  const week = all.filter((w) => new Date(w.added).getTime() >= weekAgo).length;
  const hardest = all.filter((w) => w.wrong > 0).sort((a, b) => (b.wrong - b.correct) - (a.wrong - a.correct)).slice(0, 3);
  const counts = Array.from({ length: BOXES }, (_, b) => all.filter((w) => w.box === b).length);
  const maxCount = Math.max(1, ...counts);
  const stat = (l, v) => `<div class="stat"><div class="v">${v}</div><div class="l">${l}</div></div>`;
  return `
    ${header(I.stats, t("Статистика"))}
    <div class="stats">
      ${stat(t("Всього слів"), all.length)}
      ${stat(t("Вивчено"), all.filter((w) => w.box >= LEARNED).length)}
      ${stat(t("На повторення"), S.st.due)}
      ${stat(t("Точність"), accuracy)}
      ${stat(t("За тиждень"), `+${week}`)}
      ${stat(t("Відповідей"), total)}
    </div>
    <div class="tiny muted">${t("Рівні засвоєння")}</div>
    <div class="boxes">${counts.map((c, i) => `<div><span>${c}</span>
      <b class="${i >= LEARNED ? "done" : ""}" style="height:${Math.max(2, (c / maxCount) * 50)}px"></b><span>${i}</span></div>`).join("")}</div>
    ${hardest.length ? `<div class="tiny muted">${t("Найважчі")}</div>
      ${hardest.map((w) => `<div class="row small"><b>${esc(w.text)}</b>
        <span class="muted" style="flex:1;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">— ${esc(w.translation)}</span>
        <span class="err">✗${w.wrong}</span></div>`).join("")}` : ""}`;
}

// ---------- settings ----------

function settingsView() {
  const s = settings();
  const select = (id, value, items) => `<select id="${id}" data-change="${id}">${items.map(([c, n]) => `<option value="${c}" ${c === value ? "selected" : ""}>${esc(n)}</option>`).join("")}</select>`;
  const langSelect = (id, value) => select(id, value, LANGS.map((c) => [c, t(LANG_NAME[c])]));
  return `
    ${header(I.gear, t("Налаштування"))}
    <div class="settings">
    <div class="form">
      <label class="r">${t("Мова програми")}</label>${select("appLang", uiLang(), UI_LANGS)}
      <label class="r">${t("Вивчаю")}</label>${langSelect("foreignLang", s.foreignLang)}
      <label class="r">${t("Перекладати на")}</label>${langSelect("nativeLang", s.nativeLang)}
      <label class="r">${t("Напрям тесту")}</label>
      <select id="direction2" data-change="direction">
        <option value="toNative" ${s.quizDirection === "toNative" ? "selected" : ""}>${t("Слово → переклад")}</option>
        <option value="toForeign" ${s.quizDirection === "toForeign" ? "selected" : ""}>${t("Переклад → слово")}</option>
        <option value="mixed" ${s.quizDirection === "mixed" ? "selected" : ""}>${t("Змішано")}</option>
      </select>
      <label class="r">${t("Голос")}</label>
      <div class="row">${voiceSelect(s.voice)}<button class="ib" data-act="testVoice" title="${t("Прослухати")}">${I.speak}</button></div>
      <label class="r">${t("Швидкість")}</label>
      <select data-change="speechRate">
        ${[[0.7, t("Повільно")], [0.9, t("Трохи повільніше")], [1, t("Звичайно")], [1.2, t("Швидше")]]
          .map(([r, n]) => `<option value="${r}" ${r === (s.speechRate || 0.9) ? "selected" : ""}>${n}</option>`).join("")}
      </select>
    </div>
    <label class="check"><input type="checkbox" data-change="login" ${S.st.launchAtLogin ? "checked" : ""}>${t("Запускати автоматично")}</label>
    ${S.loginError ? `<div class="tiny warn">${esc(S.loginError)}</div>` : ""}
    ${hotkeyRow()}
    <label class="check"><input type="checkbox" data-change="widget" ${s.widgetHidden ? "" : "checked"}>${t("Показувати віджет на робочому столі")}</label>
    <hr>
    <div class="row"><button data-act="openData">${t("Папка з даними")}</button>
      <span class="tiny muted">${t("words.json — можна бекапити чи перенести з Mac")}</span></div>
    <div class="sp"></div>
    <div class="row tiny faint">
      <span>WordBar ${esc(S.st.version || "")}${S.st.updateStatus ? ` · ${esc(t(S.st.updateStatus))}` : ""}</span>
      <span class="sp"></span>
      ${S.st.updateReady
        ? `<button class="tiny primary" style="padding:2px 8px" data-act="installUpdate">${t("Встановити %s", esc(S.st.updateReady))}</button>`
        : `<button class="tiny" style="padding:2px 8px" data-act="checkUpdates">${t("Перевірити оновлення")}</button>`}
    </div>
    </div>`;
}

function voiceSelect(value) {
  const voices = systemVoices().filter((v) => v.lang.toLowerCase().startsWith(settings().foreignLang));
  const opt = (v, n) => `<option value="${esc(v)}" ${v === (value || "") ? "selected" : ""}>${esc(n)}</option>`;
  const saved = value && value !== "google" && !voices.some((v) => v.voiceURI === value)
    ? opt(value, t("%s (немає для цієї мови)", value)) : "";
  return `<select data-change="voice" style="flex:1;min-width:0" title="${t("Голоси Windows — офлайн; Google — потрібен інтернет")}">
    ${opt("", t("Системний (автоматично)"))}
    ${opt("google", t("Google (онлайн)"))}
    ${voices.map((v) => opt(v.voiceURI, v.name)).join("")}${saved}
  </select>`;
}

const DEFAULT_HOTKEY = "Ctrl+Shift+E";
const VK = {
  Space: 0x20, Enter: 0x0d, Tab: 0x09, Backspace: 0x08, Insert: 0x2d, Delete: 0x2e, Home: 0x24, End: 0x23,
  PageUp: 0x21, PageDown: 0x22, ArrowLeft: 0x25, ArrowUp: 0x26, ArrowRight: 0x27, ArrowDown: 0x28,
  Backquote: 0xc0, Minus: 0xbd, Equal: 0xbb, BracketLeft: 0xdb, BracketRight: 0xdd, Backslash: 0xdc,
  Semicolon: 0xba, Quote: 0xde, Comma: 0xbc, Period: 0xbe, Slash: 0xbf,
};
const KEY_NAMES = {
  ArrowLeft: "←", ArrowUp: "↑", ArrowRight: "→", ArrowDown: "↓", Backquote: "`", Minus: "-", Equal: "=",
  BracketLeft: "[", BracketRight: "]", Backslash: "\\", Semicolon: ";", Quote: "'", Comma: ",", Period: ".", Slash: "/",
};

// e.code is layout-independent, so Ctrl+Shift+E stays the same key on the Ukrainian layout
function codeToVk(code) {
  let m;
  if ((m = /^Key([A-Z])$/.exec(code))) return m[1].charCodeAt(0);
  if ((m = /^Digit(\d)$/.exec(code))) return 48 + +m[1];
  if ((m = /^Numpad(\d)$/.exec(code))) return 0x60 + +m[1];
  if ((m = /^F(\d{1,2})$/.exec(code)) && +m[1] >= 1 && +m[1] <= 24) return 0x6f + +m[1];
  return VK[code] || 0;
}

function keyName(code) {
  let m;
  if ((m = /^(?:Key|Digit)(.)$/.exec(code))) return m[1];
  if ((m = /^Numpad(\d)$/.exec(code))) return `Num${m[1]}`;
  return KEY_NAMES[code] || code;
}

function hotkeyRow() {
  const h = S.hk;
  const label = settings().hotkeyLabel || DEFAULT_HOTKEY;
  const err = h.error || (!h.recording && S.st.hotkeyError && t(S.st.hotkeyError));
  const hint = h.recording
    ? t("Натисни нову комбінацію з Ctrl, Alt або Win. Esc — скасувати")
    : t("Виділи слово будь-де (браузер, PDF, месенджер) і натисни цю комбінацію");
  return `<div class="row">
      <span>${t("Швидке додавання")}</span><span class="sp"></span>
      <button class="kbd ${h.recording ? "rec" : ""}" data-act="recordHotkey">${h.recording ? t("Натисни…") : esc(label)}</button>
      ${!h.recording && label !== DEFAULT_HOTKEY ? `<button class="ib" data-act="resetHotkey" title="${t("Скинути на %s", DEFAULT_HOTKEY)}">↺</button>` : ""}
    </div>
    <div class="tiny ${err ? "warn" : "muted"}">${esc(err || hint)}</div>`;
}

function startRecording() {
  Object.assign(S.hk, { recording: true, error: null });
  api().SuspendHotkey(true);
  render();
}

function stopRecording() {
  if (!S.hk.recording) return;
  S.hk.recording = false;
  api().SuspendHotkey(false);
  render();
}

async function applyHotkey(mods, vk, label) {
  S.hk.recording = false;
  try {
    await api().SetHotkey(mods, vk, label);
    S.hk.error = null;
  } catch (err) {
    S.hk.error = t(String(err));
  }
  render();
}

function recordKey(e) {
  e.preventDefault();
  e.stopPropagation();
  if (["Control", "Shift", "Alt", "Meta", "OS"].includes(e.key)) return;
  const anyMod = e.ctrlKey || e.altKey || e.shiftKey || e.metaKey;
  if (e.code === "Escape" && !anyMod) return stopRecording();
  const vk = codeToVk(e.code);
  if (!vk) {
    S.hk.error = t("Цю клавішу не можна використати");
    return render();
  }
  if (!e.ctrlKey && !e.altKey && !e.metaKey) {
    S.hk.error = t("Додай Ctrl, Alt або Win — інакше клавіша заважатиме друкувати");
    return render();
  }
  const mods = (e.altKey ? 1 : 0) | (e.ctrlKey ? 2 : 0) | (e.shiftKey ? 4 : 0) | (e.metaKey ? 8 : 0);
  const label = [e.ctrlKey && "Ctrl", e.altKey && "Alt", e.shiftKey && "Shift", e.metaKey && "Win", keyName(e.code)]
    .filter(Boolean).join("+");
  applyHotkey(mods, vk, label);
}

async function saveSettings(patch) {
  Object.assign(S.st.settings, patch);
  await api().SaveSettings(S.st.settings);
}

// ---------- events ----------

const actions = {
  testVoice: () => speak(VOICE_SAMPLE[settings().foreignLang] || "Hello", settings().foreignLang),
  expand: () => api().SetExpanded(true),
  closeQuick: () => api().CloseQuick(),
  collapse: () => api().SetExpanded(false),
  hideWidget: () => api().SetWidgetVisible(false),
  quit: () => api().Quit(),
  tab: (id) => {
    S.tab = id;
    S.list.menu = null;
    if (id === "add") S.focusId = "add-input";
    if (id === "quiz" && !S.quiz.current) quizNext();
    render();
  },
  openAdd: async () => {
    S.tab = "add";
    S.focusId = "add-input";
    await api().SetExpanded(true);
  },
  speak: (text, el) => speak(text, el.dataset.lang),
  paste: async () => {
    const t = await window.runtime.ClipboardGetText();
    if (t) {
      S.add.input = t.trim();
      S.focusId = "add-input";
      render();
      scheduleTranslate();
    }
  },
  alt: (i) => appendAlternative(S.add.result.alternatives[+i]),
  save: saveWord,
  menu: (id) => {
    S.list.menu = S.list.menu === id ? null : id;
    render();
  },
  wspeak: (id) => {
    const w = words().find((x) => x.id === id);
    S.list.menu = null;
    render();
    if (w) speak(w.text, w.sourceLang);
  },
  wedit: (id) => {
    const w = words().find((x) => x.id === id);
    Object.assign(S.list, { menu: null, editing: id, editText: w ? w.translation : "" });
    S.focusId = `edit-${id}`;
    render();
  },
  wreset: (id) => {
    S.list.menu = null;
    api().ResetProgress(id);
  },
  wdelete: (id) => {
    S.list.menu = null;
    api().DeleteWord(id);
  },
  mode: (m) => {
    saveSettings({ quizMode: m });
    quizNext(true);
  },
  practice: () => {
    S.quiz.practice = true;
    quizNext();
  },
  reveal: () => {
    S.quiz.revealed = true;
    render();
  },
  grade: (v) => grade(v === "1"),
  pick: (i) => pick(+i),
  next: () => quizNext(),
  check: checkAnswer,
  dontKnow: async () => {
    const q = S.quiz;
    if (!q.current || q.verdict !== null) return;
    q.verdict = false;
    await record(q.current, false);
    render();
  },
  openData: () => api().OpenDataDir(),
  checkUpdates: () => api().CheckUpdates(),
  installUpdate: () => api().InstallUpdate(),
  recordHotkey: () => (S.hk.recording ? stopRecording() : startRecording()),
  resetHotkey: () => applyHotkey(2 | 4, "E".charCodeAt(0), DEFAULT_HOTKEY),
};

document.addEventListener("click", (e) => {
  const el = e.target.closest("[data-act]");
  if (!el) {
    if (S.hk.recording) stopRecording();
    if (S.list.menu && !e.target.closest(".menu")) {
      S.list.menu = null;
      render();
    }
    return;
  }
  if (S.list.menu && !["menu", "wspeak", "wedit", "wreset", "wdelete"].includes(el.dataset.act)) S.list.menu = null;
  if (S.hk.recording && el.dataset.act !== "recordHotkey") stopRecording();
  const fn = actions[el.dataset.act];
  if (fn) fn(el.dataset.arg, el, e);
});

document.addEventListener("dblclick", (e) => {
  const row = e.target.closest("[data-dbl]");
  if (!row || e.target.closest("button, input")) return;
  const w = words().find((x) => x.id === row.dataset.id);
  if (w) speak(w.text, w.sourceLang);
});

document.addEventListener("input", (e) => {
  const b = e.target.dataset.bind;
  const v = e.target.value;
  switch (b) {
    case "addInput":
      S.add.input = v;
      scheduleTranslate();
      break;
    case "addTranslation": {
      const was = !!S.add.translation.trim();
      S.add.translation = v;
      if (was !== !!v.trim()) render();
      break;
    }
    case "search":
      S.list.search = v;
      render();
      break;
    case "editText":
      S.list.editText = v;
      break;
    case "answer": {
      const was = !!S.quiz.answer.trim();
      S.quiz.answer = v;
      if (was !== !!v.trim()) render();
      break;
    }
  }
});

document.addEventListener("change", async (e) => {
  const c = e.target.dataset.change;
  const v = e.target.value;
  switch (c) {
    case "direction":
      await saveSettings({ quizDirection: v });
      quizNext(true);
      break;
    case "appLang":
      await saveSettings({ appLang: v });
      render();
      break;
    case "foreignLang":
    case "nativeLang":
      await saveSettings({ [c]: v });
      if (c === "foreignLang") render();
      break;
    case "voice":
      await saveSettings({ voice: v });
      speak(VOICE_SAMPLE[settings().foreignLang] || "Hello", settings().foreignLang);
      break;
    case "speechRate":
      await saveSettings({ speechRate: +v });
      break;
    case "login":
      try {
        await api().SetLaunchAtLogin(e.target.checked);
        S.loginError = null;
      } catch (err) {
        S.loginError = t("Не вдалось: %s", err);
      }
      render();
      break;
    case "widget":
      api().SetWidgetVisible(e.target.checked);
      break;
  }
});

document.addEventListener("keydown", (e) => {
  if (S.hk.recording) return recordKey(e);
  const t = e.target;
  const inField = t.tagName === "INPUT" || t.tagName === "SELECT";
  const q = S.quiz;

  if (e.key === "Enter" && t.tagName === "INPUT") {
    e.preventDefault();
    if (t.id === "add-input") submitAdd();
    else if (t.id === "add-translation") saveWord();
    else if (t.id === "quiz-answer") checkAnswer();
    else if (t.id.startsWith("edit-")) commitEdit();
    return;
  }
  if (e.key === "Escape") {
    if (S.st.quick) {
      api().CloseQuick();
    } else if (S.list.editing) {
      S.list.editing = null;
      render();
    } else if (S.list.menu) {
      S.list.menu = null;
      render();
    } else if (S.st.expanded) {
      api().SetExpanded(false);
    }
    return;
  }
  if (inField || S.st.quick || !quizVisible() || !q.current) return;

  const mode = settings().quizMode;
  if (mode === "choice" && q.options.length >= 2) {
    const n = parseInt(e.key, 10);
    if (n >= 1 && n <= q.options.length && q.picked === null) pick(n - 1);
    else if (e.key === "Enter" && q.picked !== null) quizNext();
  } else if (mode === "type") {
    if (e.key === "Enter" && q.verdict !== null) quizNext();
  } else if (!q.revealed && e.key === " ") {
    e.preventDefault();
    q.revealed = true;
    render();
  } else if (q.revealed && e.key === "ArrowLeft") grade(false);
  else if (q.revealed && e.key === "ArrowRight") grade(true);
});

function applyState(st) {
  const wasExpanded = S.st.expanded;
  S.st = st;
  const q = S.quiz;
  if (q.current) {
    const fresh = words().find((w) => w.id === q.current.id);
    if (fresh) q.current = fresh;
    else {
      q.current = null;
      quizNext();
      return;
    }
  } else if (!q.practice && st.due > 0 && !q.busy && quizVisible()) {
    quizNext();
    return;
  }
  if (st.expanded && !wasExpanded && S.tab === "add") S.focusId = "add-input";
  render();
}

window.addEventListener("load", async () => {
  if (window.speechSynthesis) {
    window.speechSynthesis.getVoices();
    window.speechSynthesis.addEventListener("voiceschanged", () => { if (S.tab === "settings") render(); });
  }
  window.runtime.EventsOn("state", applyState);
  window.runtime.EventsOn("quickAdd", startQuickAdd);
  applyState(await api().State());
  document.addEventListener("contextmenu", (e) => {
    if (!e.target.closest("input")) e.preventDefault();
  });
});
