// ブラウザAPIの薄いラッパー。ロジックは Haskell 側に置く。
(() => {
  let pip = null;
  let notification = null;

  const style = `
    body { margin: 0; height: 100vh; display: flex; flex-direction: column;
      align-items: center; justify-content: center; font-family: sans-serif;
      background: #222; color: #fff; text-align: center; }
    #dial { width: min(90vw, calc(100vh - 48px)); aspect-ratio: 1; flex: none;
      border-radius: 50%; display: flex; align-items: center; justify-content: center;
      background: conic-gradient(#fff calc(360deg - var(--angle, 0deg)), #d32f2f 0); }
    #clock { width: 62%; aspect-ratio: 1; border-radius: 50%; background: #fff; color: #222;
      display: flex; align-items: center; justify-content: center;
      font-size: min(13vw, 13vh); font-variant-numeric: tabular-nums; }
    #declaration { font-size: 13px; padding: 4px 8px 0; overflow-wrap: anywhere; }
    body.alert { animation: blink 1s steps(1) infinite; }
    @keyframes blink { 0% { background: #d00; } 50% { background: #fd0; color: #000; } }
  `;

  const show = (clock, angle, declaration, alert) => {
    if (!pip) return;
    const doc = pip.document;
    doc.getElementById("clock").textContent = clock;
    doc.getElementById("dial").style.setProperty("--angle", angle);
    doc.getElementById("declaration").textContent = declaration;
    doc.body.classList.toggle("alert", alert);
  };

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

    // クリック直後に呼ぶこと
    async open() {
      if ("documentPictureInPicture" in window) {
        try {
          const opened = await documentPictureInPicture.requestWindow({
            width: 220,
            height: 240,
            // 前回の小窓の大きさを引き継がない
            preferInitialWindowPlacement: true,
          });
          const css = opened.document.createElement("style");
          css.textContent = style;
          opened.document.head.append(css);
          opened.document.body.innerHTML = '<div id="dial"><div id="clock"></div></div><div id="declaration"></div>';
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
      show("時間です", "0deg", declaration, true);
      document.title = "⏰ 時間です";
      if ("Notification" in window && Notification.permission === "granted") {
        notification = new Notification("時間です", {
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
      document.title = "ポモドーロ";
    },

    onTick(callback) {
      new Worker("worker.js").onmessage = () => callback();
    },
  };
})();
