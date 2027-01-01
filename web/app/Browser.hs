{-# LANGUAGE OverloadedStrings #-}
{-# OPTIONS_GHC -Wunused-imports #-}

-- | ブラウザAPIの呼び出し。JavaScript の関数名と値の変換はここに閉じ込める。
-- 実体は static/pip.js の window.pomodoro にある。
module Browser
  ( currentTime,
    onTick,
    loadMinutes,
    saveMinutes,
    testDuration,
    toggleTheme,
    open,
    render,
    finish,
    close,
  )
where

import Miso qualified
import Timer qualified

-- | 現在時刻(ミリ秒)
currentTime :: IO Timer.Millis
currentTime = do
  date <- Miso.jsg "Date"
  millis <- date Miso.# "now" $ ()
  Miso.fromJSValUnchecked millis

-- | Web Worker から毎秒呼ばれる処理を登録する。裏タブの setInterval 間引きを避けるため。
onTick :: IO () -> IO ()
onTick action = do
  callback <- Miso.asyncCallback action
  pomodoro <- Miso.jsg "pomodoro"
  _ <- pomodoro Miso.# "onTick" $ [callback]
  pure ()

-- | 前回の時間(分)。保存されていなければ空文字。
loadMinutes :: IO Miso.MisoString
loadMinutes = do
  pomodoro <- Miso.jsg "pomodoro"
  value <- pomodoro Miso.# "loadMinutes" $ ()
  Miso.fromJSValUnchecked value

saveMinutes :: Int -> IO ()
saveMinutes minutes = callPomodoro "saveMinutes" [Miso.ms minutes]

-- | 動作確認用に ?seconds= で指定された長さ
testDuration :: IO (Maybe Timer.Millis)
testDuration = do
  pomodoro <- Miso.jsg "pomodoro"
  value <- pomodoro Miso.# "testDuration" $ ()
  duration <- Miso.fromJSValUnchecked value
  pure $ if duration > 0 then Just duration else Nothing

-- | タブの明暗を切り替えて保存する。表示中の明暗はブラウザが知っているので Model には持たない。
toggleTheme :: IO ()
toggleTheme = callPomodoro "toggleTheme" []

-- | 小窓(PiP)を開く。ユーザー操作の直後でないと開けない。
open :: IO ()
open = callPomodoro "open" []

-- | 小窓の時計、扇形の角度(CSS の値)、宣言を更新する
render :: Miso.MisoString -> Miso.MisoString -> Miso.MisoString -> IO ()
render clock angle declaration =
  callPomodoro "render" [clock, angle, declaration]

-- | 小窓の点滅と通知で、終了した宣言を知らせる
finish :: Miso.MisoString -> IO ()
finish declaration = callPomodoro "finish" [declaration]

-- | 小窓と通知を閉じる
close :: IO ()
close = callPomodoro "close" []

callPomodoro :: Miso.MisoString -> [Miso.MisoString] -> IO ()
callPomodoro method args = do
  pomodoro <- Miso.jsg "pomodoro"
  _ <- pomodoro Miso.# method $ args
  pure ()
