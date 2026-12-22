{-# LANGUAGE LambdaCase #-}
{-# LANGUAGE OverloadedStrings #-}
{-# OPTIONS_GHC -Wunused-imports #-}

-- | miso の画面。ブラウザAPIは static/pip.js の window.pomodoro 経由で呼ぶ。
module Main (main) where

import Miso
import Miso.CSS qualified as CSS
import Miso.Html qualified as Html
import Miso.Html.Property qualified as Property
import Timer qualified

data Model = Model
  { declaration :: MisoString,
    minutesInput :: MisoString,
    phase :: Timer.Phase,
    currentAt :: Timer.Millis
  }
  deriving (Eq)

data Action
  = SetDeclaration MisoString
  | SetMinutes MisoString
  | LoadSettings
  | Start
  | Started Timer.Millis Timer.Millis
  | Tick Timer.Millis
  | Stop

main :: IO ()
main = startApp defaultEvents app

app :: App Model Action
app =
  (component initialModel updateModel viewModel)
    { subs = [ticker],
      mount = Just LoadSettings
    }

initialModel :: Model
initialModel =
  Model
    { declaration = "",
      minutesInput = ms Timer.defaultMinutes,
      phase = Timer.Idle,
      currentAt = 0
    }

parsedMinutes :: Model -> Maybe Int
parsedMinutes m = Timer.parseMinutes $ fromMisoString $ minutesInput m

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
  SetMinutes input -> modify $ \m -> m {minutesInput = input}
  LoadSettings -> withSink $ \sink -> do
    pomodoro <- jsg "pomodoro"
    value <- pomodoro # "loadMinutes" $ ()
    saved <- fromJSValUnchecked value
    case Timer.parseMinutes $ fromMisoString saved of
      Just _ -> sink $ SetMinutes saved
      Nothing -> pure ()
  Start -> do
    m <- get
    case parsedMinutes m of
      Just minutes
        | Timer.canStart $ fromMisoString $ declaration m ->
            withSink $ \sink -> do
              -- PiP はユーザー操作の直後でないと開けないので最初に呼ぶ
              callPomodoro "open" []
              callPomodoro "saveMinutes" [ms minutes]
              pomodoro <- jsg "pomodoro"
              value <- pomodoro # "testDuration" $ ()
              override <- fromJSValUnchecked value
              t <- currentTime
              -- ?seconds= があれば動作確認用にそちらを使う
              let duration =
                    if override > 0
                      then override
                      else Timer.minutesToMillis minutes
              sink $ Started duration t
      _ -> pure ()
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
      callPomodoro
        "render"
        [clock (currentAt m) end, degrees (currentAt m) end, declaration m]
    Timer.Finished -> callPomodoro "finish" [declaration m]
    Timer.Idle -> pure ()

clock :: Timer.Millis -> Timer.Millis -> MisoString
clock t end = ms $ Timer.formatRemaining $ Timer.remaining t end

-- | 残り時間の扇形の角度(CSS の値)
degrees :: Timer.Millis -> Timer.Millis -> MisoString
degrees t end = ms (Timer.dialDegrees $ Timer.remaining t end) <> "deg"

-- | 残り時間の円。中央に数字を表示する。
dial :: Timer.Millis -> Timer.Millis -> View context props Model Action
dial t end =
  Html.div_
    [ Property.class_ "dial",
      CSS.styleInline_ $ "--angle: " <> degrees t end
    ]
    [Html.span_ [] [text $ clock t end]]

viewModel :: Model -> View context props Model Action
viewModel m =
  Html.main_ [] $ case phase m of
    Timer.Idle ->
      [ Html.h1_
          []
          [ text $ case parsedMinutes m of
              Just minutes -> "この" <> ms minutes <> "分でやること"
              Nothing -> "この時間でやること"
          ],
        Html.form_
          [Html.onSubmit Start]
          [ Html.input_
              [ Property.value_ $ declaration m,
                Property.placeholder_ "例: 設計書のレビューを終わらせる",
                Property.autofocus_ True,
                Html.onInput SetDeclaration
              ],
            Html.p_
              []
              [ Html.label_
                  []
                  [ text "時間 ",
                    Html.input_
                      [ Property.type_ "number",
                        Property.class_ "minutes",
                        Property.min_ "1",
                        Property.max_ $ ms Timer.maxMinutes,
                        Property.value_ $ minutesInput m,
                        Html.onInput SetMinutes
                      ],
                    text " 分"
                  ]
              ],
            Html.button_
              [Property.type_ "submit"]
              [text "宣言して開始"]
          ]
      ]
    Timer.Running end ->
      [ Html.h1_ [] [text $ declaration m],
        dial (currentAt m) end,
        Html.button_ [Html.onClick Stop] [text "中止"],
        Html.p_ [] [text "このタブは閉じないでください。"]
      ]
    Timer.Finished ->
      [ Html.h1_ [] [text "時間です"],
        Html.p_ [] [text $ declaration m],
        Html.button_ [Html.onClick Stop] [text "次の宣言へ"]
      ]
