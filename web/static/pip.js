// ブラウザAPIの薄いラッパー。ロジックは Haskell 側に置く。
(() => {
  let pip = null;
  let notification = null;

  // 計器の見た目は dial.css でタブと共有する
  const style = `
    body { margin: 0; height: 100vh; display: flex; flex-direction: column;
      align-items: center; justify-content: center; font-family: sans-serif;
      background: #222; color: #fff; text-align: center; }
    .dial { width: min(96vw, 96vh); flex: none; }
    body.alert { animation: blink 1s steps(1) 5, power-down 2s 5s forwards; }
    @keyframes blink { 0% { background: #d00; } 50% { background: #fd0; } }
    @keyframes power-down {
      0%, 15% { background: #d00; } 16%, 32% { background: #444; }
      33%, 45% { background: #d00; } 46%, 62% { background: #444; }
      63%, 70% { background: #d00; } 100% { background: #555; }
    }
  `;

  const show = (clock, angle, declaration, alert) => {
    if (!pip) return;
    const doc = pip.document;
    doc.getElementById("clock").textContent = clock;
    doc.getElementById("dial").style.setProperty("--angle", angle);
    doc.getElementById("declaration").textContent = declaration;
    doc.body.classList.toggle("alert", alert);
    doc.getElementById("dial").classList.toggle("alert", alert);
  };

  // 明暗の切り替え。theme は "light" か "dark"。空文字なら OS の設定に従う
  const darkQuery = matchMedia("(prefers-color-scheme: dark)");
  const applyTheme = (theme) => {
    document.documentElement.style.colorScheme = theme;
  };
  // 描画前に反映して、読み込み時のちらつきを防ぐ
  try {
    applyTheme(localStorage.getItem("pomodoro.theme") ?? "");
  } catch {
    // ストレージが使えなければ OS の設定に従う
  }

  window.pomodoro = {
    // ?seconds=60 で短くして動作確認できる。指定がなければ 0
    testDuration() {
      const seconds = Number(new URLSearchParams(location.search).get("seconds"));
      return seconds > 0 ? seconds * 1000 : 0;
    },

    // ストレージが使えない設定でもタイマーは動かす
    loadMinutes() {
      try {
        return localStorage.getItem("pomodoro.minutes") ?? "";
      } catch {
        return "";
      }
    },

    saveMinutes(minutes) {
      try {
        localStorage.setItem("pomodoro.minutes", minutes);
      } catch (e) {
        console.warn("時間を保存できませんでした", e);
      }
    },

    toggleTheme() {
      const system = darkQuery.matches ? "dark" : "light";
      const current = document.documentElement.style.colorScheme || system;
      const next = current === "dark" ? "light" : "dark";
      // OS の設定と同じに戻したら、保存を消して OS に従う状態へ戻す
      const theme = next === system ? "" : next;
      applyTheme(theme);
      try {
        if (theme) localStorage.setItem("pomodoro.theme", theme);
        else localStorage.removeItem("pomodoro.theme");
      } catch (e) {
        console.warn("テーマを保存できませんでした", e);
      }
    },

    // クリック直後に呼ぶこと
    async open() {
      if ("documentPictureInPicture" in window) {
        try {
          const opened = await documentPictureInPicture.requestWindow({
            width: 240,
            height: 240,
            // 前回の小窓の大きさを引き継がない
            preferInitialWindowPlacement: true,
          });
          const css = opened.document.createElement("style");
          css.textContent = style;
          const dialCss = opened.document.createElement("link");
          dialCss.rel = "stylesheet";
          dialCss.href = new URL("dial.css", location.href).href;
          opened.document.head.append(dialCss, css);
          opened.document.body.innerHTML = '<div id="dial" class="dial"><div id="clock" class="dial-clock"></div><div class="dial-banner"><span id="declaration"></span></div></div>';
          opened.addEventListener("pagehide", () => { if (pip === opened) pip = null; });
          pip = opened;
        } catch (e) {
          console.warn("PiPを開けませんでした", e);
        }
      }
      if ("Notification" in window && Notification.permission === "default") {
        await Notification.requestPermission();
      }
    },

    render(clock, angle, declaration) {
      show(clock, angle, declaration, false);
    },

    finish(declaration) {
      show("Time's up!", "0deg", declaration, true);
      document.title = "⏰ Time's up!";
      if ("Notification" in window && Notification.permission === "granted") {
        notification = new Notification("Time's up!", {
          body: declaration,
          requireInteraction: true,
          silent: true,
        });
      }
    },

    close() {
      pip?.close();
      pip = null;
      notification?.close();
      notification = null;
      document.title = "Pomodoro";
    },

    onTick(callback) {
      new Worker("worker.js").onmessage = () => callback();
    },
  };
})();
