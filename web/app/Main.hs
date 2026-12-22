{-# LANGUAGE LambdaCase #-}
{-# LANGUAGE OverloadedStrings #-}
{-# OPTIONS_GHC -Wunused-imports #-}

-- | miso の画面。ブラウザAPIは static/pip.js の window.pomodoro 経由で呼ぶ。
module Main (main) where

import Control.Monad (when)
import Miso
import Miso.Html qualified as Html
import Miso.Html.Property qualified as Property
import Timer qualified

data Model = Model
  { declaration :: MisoString,
    phase :: Timer.Phase,
    currentAt :: Timer.Millis
  }
  deriving (Eq)

data Action
  = SetDeclaration MisoString
  | Start
  | Started Timer.Millis Timer.Millis
  | Tick Timer.Millis
  | Stop

main :: IO ()
main = startApp defaultEvents app

app :: App Model Action
app = (component initialModel updateModel viewModel) {subs = [ticker]}

initialModel :: Model
initialModel = Model {declaration = "", phase = Timer.Idle, currentAt = 0}

-- | 現在時刻(ミリ秒)
currentTime :: IO Timer.Millis
currentTime = do
  date <- jsg "Date"
  millis <- date # "now" $ ()
  fromJSValUnchecked millis

-- | Web Worker の tick を受け取る。裏タブの setInterval 間引きを避けるため。
ticker :: Sub Model Action
ticker sink _ = do
  callback <- asyncCallback $ currentTime >>= sink . Tick
  pomodoro <- jsg "pomodoro"
  _ <- pomodoro # "onTick" $ [callback]
  pure ()

callPomodoro :: MisoString -> [MisoString] -> IO ()
callPomodoro method args = do
  pomodoro <- jsg "pomodoro"
  _ <- pomodoro # method $ args
  pure ()

updateModel :: Action -> Effect context props Model Action
updateModel = \case
  SetDeclaration input -> modify $ \m -> m {declaration = input}
  Start -> do
    m <- get
    when (Timer.canStart $ fromMisoString $ declaration m) $
      withSink $ \sink -> do
        -- PiP はユーザー操作の直後でないと開けないので最初に呼ぶ
        callPomodoro "open" []
        pomodoro <- jsg "pomodoro"
        value <- pomodoro # "duration" $ ()
        duration <- fromJSValUnchecked value
        t <- currentTime
        sink $ Started duration t
  Started duration t -> do
    modify $ \m -> m {phase = Timer.start duration t, currentAt = t}
    render
  Tick t -> do
    before <- gets phase
    modify $ \m -> m {phase = Timer.tick t before, currentAt = t}
    case before of
      Timer.Running _ -> render
      _ -> pure ()
  Stop -> do
    modify $ \m -> m {phase = Timer.Idle}
    io_ $ callPomodoro "close" []

-- | 現在の状態を PiP に反映する
render :: Effect context props Model Action
render = do
  m <- get
  io_ $ case phase m of
    Timer.Running end ->
      callPomodoro "render" [clock (currentAt m) end, declaration m]
    Timer.Finished -> callPomodoro "finish" [declaration m]
    Timer.Idle -> pure ()

clock :: Timer.Millis -> Timer.Millis -> MisoString
clock t end = ms $ Timer.formatRemaining $ Timer.remaining t end

viewModel :: Model -> View context props Model Action
viewModel m =
  Html.main_ [] $ case phase m of
    Timer.Idle ->
      [ Html.h1_ [] [text "この25分でやること"],
        Html.form_
          [Html.onSubmit Start]
          [ Html.input_
              [ Property.value_ $ declaration m,
                Property.placeholder_ "例: 設計書のレビューを終わらせる",
                Property.autofocus_ True,
                Html.onInput SetDeclaration
              ],
            Html.button_
              [Property.type_ "submit"]
              [text "宣言して開始"]
          ]
      ]
    Timer.Running end ->
      [ Html.h1_ [] [text $ declaration m],
        Html.p_ [Property.class_ "clock"] [text $ clock (currentAt m) end],
        Html.button_ [Html.onClick Stop] [text "中止"],
        Html.p_ [] [text "このタブは閉じないでください。"]
      ]
    Timer.Finished ->
      [ Html.h1_ [] [text "時間です"],
        Html.p_ [] [text $ declaration m],
        Html.button_ [Html.onClick Stop] [text "次の宣言へ"]
      ]
