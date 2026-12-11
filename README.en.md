<p align="center">
  <img src="docs/screenshots/en/quick-add.png" width="420" alt="WordBar">
</p>

<h1 align="center">WordBar</h1>

<p align="center">
  A tiny dictionary that lives in your Mac menu bar or the Windows tray.<br>
  See an unfamiliar word — select it, press a shortcut, and it's in your dictionary with a translation.<br>
  Then WordBar reminds you to review it.
</p>

<p align="center">
  <a href="https://github.com/cathwatch/WordBar/releases/latest/download/WordBar-mac.zip"><b>⬇︎ Download for Mac</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/cathwatch/WordBar/releases/latest/download/WordBar.exe"><b>⬇︎ Download for Windows</b></a>
  &nbsp;·&nbsp;
  <a href="README.md">Українська</a>
</p>

---

## What it does

- **One-keystroke translation.** Select a word or a whole phrase anywhere (browser, PDF, messenger) and press <kbd>⌥ ⌘ E</kbd> (Mac) or <kbd>Ctrl Shift E</kbd> (Windows). A small window shows the translation and other meanings. Press <kbd>Enter</kbd> and the word is saved.
- **Practice that keeps words from slipping away.** WordBar brings each word back right when it's time to review: new words more often, well-known words less often. The icon shows how many words are waiting.
- **Three difficulty levels.** *Easy*: pick the right option out of three. *Medium*: “knew it / didn't know” flashcards. *Hard*: type the translation yourself.
- **Pronunciation.** Press 🔊 to hear the word.
- **Stats.** How many words you've learned, your accuracy, and which words are hardest for you.
- **Languages.** English, Ukrainian, Polish, German, French, Spanish and Italian, in any direction. The app itself is in English or Ukrainian.
- **No account, no ads.** Your words are stored only on your computer.

## Screenshots

| Quick add | Dictionary |
|:---:|:---:|
| <img src="docs/screenshots/en/quick-add.png" width="360"> | <img src="docs/screenshots/en/words.png" width="360"> |
| **Quiz** | **Stats** |
| <img src="docs/screenshots/en/quiz.png" width="360"> | <img src="docs/screenshots/en/stats.png" width="360"> |

<p align="center"><img src="docs/screenshots/en/settings.png" width="360"><br><sub>Settings</sub></p>

## Installing on a Mac

Requires macOS 13 Ventura or later.

1. [Download WordBar-mac.zip](https://github.com/cathwatch/WordBar/releases/latest/download/WordBar-mac.zip) and open it.
2. Drag **WordBar** into your **Applications** folder.
3. Open WordBar. If your Mac says it can't verify the developer, go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only need to do this once.
4. A book icon 📘 appears in the menu bar at the top of the screen. Click it: that's WordBar.

**To grab selected words from any app**, WordBar needs Accessibility access. Open **System Settings → Privacy & Security → Accessibility** and turn WordBar on. Without it the window still opens, but you'll have to type the word yourself.

## Installing on Windows

Requires Windows 10 or 11.

1. [Download WordBar.exe](https://github.com/cathwatch/WordBar/releases/latest/download/WordBar.exe) and run it.
2. If a blue “Windows protected your PC” window appears, click **More info → Run anyway**. The app isn't signed with a paid certificate, so Windows doesn't recognise it yet.
3. WordBar installs itself and appears in the Start menu. You'll see a small widget on the desktop and an icon in the tray (next to the clock).

To remove it, uninstall it like any other app in **Settings → Apps**. Your words are kept, so if you install it again, they come back.

## How to use it

1. **Add a word.** Select it anywhere and press <kbd>⌥ ⌘ E</kbd> / <kbd>Ctrl Shift E</kbd>. Or open WordBar and type the word on the “Add” tab. The translation appears on its own; you can edit it or click other meanings to add them.
2. **Review.** When a number appears on the icon, some words are due. Open the “Quiz” tab.
3. **Make it yours** on the “Settings” tab: the language you're learning, the app language, the shortcut, launch at login, and the voice (on Windows).

## Questions

**Do I need the internet?**
Only to translate new words. Practice, the dictionary and stats work offline.

**Where are my words stored? How do I move them to another computer?**
In a file called `words.json`. The “Data folder” button in Settings opens it. Copy that file into the same folder on the other computer. The format is the same on Mac and Windows.

**How do I update?**
WordBar checks for and downloads updates on its own, and when a new version is ready it shows an **Update** button. Nothing is installed until you click it. To check by hand, go to Settings → Check for updates.

**The shortcut doesn't work.**
Another app may already be using it. Change it in Settings: click the current shortcut and press a new one.

**The voice sounds robotic (Windows).**
In Settings → Voice, choose **Google**, which sounds more natural (needs the internet), or another Windows voice.
