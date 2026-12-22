// ブラウザAPIの薄いラッパー。ロジックは Haskell 側に置く。
(() => {
  let pip = null;
  let notification = null;

  const style = `
    body { margin: 0; height: 100vh; display: flex; flex-direction: column;
      align-items: center; justify-content: center; font-family: sans-serif;
      background: #222; color: #fff; text-align: center; }
    #clock { font-size: 32px; font-variant-numeric: tabular-nums; }
    #declaration { font-size: 13px; padding: 0 8px; overflow-wrap: anywhere; }
    body.alert { animation: blink 1s steps(1) infinite; }
    @keyframes blink { 0% { background: #d00; } 50% { background: #fd0; color: #000; } }
  `;

  const show = (clock, declaration, alert) => {
    if (!pip) return;
    const doc = pip.document;
    doc.getElementById("clock").textContent = clock;
    doc.getElementById("declaration").textContent = declaration;
    doc.body.classList.toggle("alert", alert);
  };

  window.pomodoro = {
    // ?seconds=60 で短くして動作確認できる
    duration() {
      const seconds = Number(new URLSearchParams(location.search).get("seconds"));
      return (seconds > 0 ? seconds : 25 * 60) * 1000;
    },

    // クリック直後に呼ぶこと
    async open() {
      if ("documentPictureInPicture" in window) {
        try {
          const opened = await documentPictureInPicture.requestWindow({ width: 240, height: 120 });
          const css = opened.document.createElement("style");
          css.textContent = style;
          opened.document.head.append(css);
          opened.document.body.innerHTML = '<div id="clock"></div><div id="declaration"></div>';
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

    render(clock, declaration) {
      show(clock, declaration, false);
    },

    finish(declaration) {
      show("時間です", declaration, true);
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
