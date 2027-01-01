{-# LANGUAGE LambdaCase #-}
{-# LANGUAGE OverloadedStrings #-}
{-# OPTIONS_GHC -Wunused-imports #-}

-- | miso の画面と状態遷移。ブラウザAPIは "Browser" 経由で呼ぶ。
module Main (main) where

import Browser qualified
import Data.Maybe (fromMaybe)
import Miso qualified
import Miso.CSS qualified as CSS
import Miso.Html qualified as Html
import Miso.Html.Property qualified as Property
import Timer qualified

data Model = Model
  { declarationInput :: Miso.MisoString, -- このタイマーでやること
    minutesInput :: Miso.MisoString, -- タイマーの時間
    phase :: Timer.Phase,
    currentAt :: Timer.Millis
  }
  deriving (Eq)

-- | 起こりうる出来事の一覧
data Action
  = SetDeclaration Miso.MisoString
  | SetMinutes Miso.MisoString
  | LoadSettings
  | ToggleTheme
  | Start
  | Started Timer.Declaration Timer.Millis Timer.Millis
  | Tick Timer.Millis
  | Stop

-- 親の部品から受け取る値(props)も、全体で共有する値(context)もないので () で固定する。
type Effect = Miso.Effect () () Model Action

type View = Miso.View () () Model Action

main :: IO ()
main = Miso.startApp Miso.defaultEvents app

app :: Miso.App Model Action
app =
  (Miso.component initialModel updateModel viewModel)
    { Miso.subs = [ticker],
      Miso.mount = Just LoadSettings
    }

initialModel :: Model
initialModel =
  Model
    { declarationInput = "",
      minutesInput = Miso.ms Timer.defaultMinutes,
      phase = Timer.Idle,
      currentAt = 0
    }

-- | Actionに対応するEffectを返す
updateModel :: Action -> Effect
updateModel = \case
  SetDeclaration input -> Miso.modify $ \m -> m {declarationInput = input}
  SetMinutes input -> Miso.modify $ \m -> m {minutesInput = input}
  LoadSettings -> Miso.withSink $ \sink -> do
    saved <- Browser.loadMinutes
    case Timer.parseMinutes $ Miso.fromMisoString saved of
      Just _ -> sink $ SetMinutes saved
      Nothing -> pure ()
  ToggleTheme -> Miso.io_ Browser.toggleTheme
  Start -> do
    m <- Miso.get
    case (parsedDeclaration m, parsedMinutes m) of
      (Just declaration, Just minutes) ->
        Miso.withSink $ \sink -> do
          -- PiP はユーザー操作の直後でないと開けないので最初に呼ぶ
          Browser.open
          Browser.saveMinutes minutes
          override <- Browser.testDuration
          t <- Browser.currentTime
          -- ?seconds= があれば動作確認用にそちらを使う
          let duration = fromMaybe (Timer.minutesToMillis minutes) override
          sink $ Started declaration duration t
      _ -> pure ()
  Started declaration duration t -> do
    Miso.modify $ \m -> m {phase = Timer.start declaration duration t, currentAt = t}
    render
  Tick t -> do
    before <- Miso.gets phase
    Miso.modify $ \m -> m {phase = Timer.tick t before, currentAt = t}
    case before of
      Timer.Running _ _ -> render
      _ -> pure ()
  Stop -> do
    Miso.modify $ \m -> m {phase = Timer.Idle}
    Miso.io_ Browser.close

-- | 今の状態=モデルで見える画面を返す
viewModel :: Model -> View
viewModel m =
  Html.main_ [] $ case phase m of
    Timer.Idle ->
      [ Html.h1_
          []
          [ Miso.text $ case parsedMinutes m of
              Just minutes -> "What will you do in " <> Miso.ms minutes <> " minutes?"
              Nothing -> "What will you do?"
          ],
        Html.form_
          [Html.onSubmit Start]
          [ Html.input_
              [ Property.value_ $ declarationInput m,
                Property.placeholder_ "e.g. Finish reviewing the design doc",
                Property.autofocus_ True,
                Html.onInput SetDeclaration
              ],
            Html.p_
              []
              [ Html.label_
                  []
                  [ Miso.text "Duration ",
                    Html.input_
                      [ Property.type_ "number",
                        Property.class_ "minutes",
                        Property.min_ $ Miso.ms Timer.minMinutes,
                        Property.max_ $ Miso.ms Timer.maxMinutes,
                        Property.value_ $ minutesInput m,
                        Html.onInput SetMinutes
                      ],
                    Miso.text " min"
                  ]
              ],
            Html.button_
              [Property.type_ "submit"]
              [Miso.text "Commit & Start"]
          ],
        Html.a_
          [ Property.class_ "star",
            Property.href_ "https://github.com/RyosukeDTomita/taneware",
            Property.target_ "_blank",
            Property.rel_ "noopener"
          ]
          [Miso.text "★ Star on GitHub"],
        Html.button_
          [ Property.class_ "theme",
            Property.type_ "button",
            Property.title_ "Toggle dark mode",
            Html.onClick ToggleTheme
          ]
          [Miso.text "◐"]
      ]
    Timer.Running declaration end ->
      [ dial declaration (currentAt m) end,
        Html.button_ [Html.onClick Stop] [Miso.text "Stop"],
        Html.p_ [] [Miso.text "Keep this tab open."]
      ]
    Timer.Finished declaration ->
      [ Html.h1_ [] [Miso.text "Time's up!"],
        Html.p_ [] [Miso.text $ declarationToMisoString declaration],
        Html.button_ [Html.onClick Stop] [Miso.text "Next"]
      ]

-- | 毎秒 Tick を送る
ticker :: Miso.Sub Model Action
ticker sink _ = Browser.onTick $ Browser.currentTime >>= sink . Tick

-- | 現在の状態を PiP に反映する
render :: Effect
render = do
  m <- Miso.get
  Miso.io_ $ case phase m of
    Timer.Running declaration end ->
      Browser.render
        (clock (currentAt m) end)
        (degrees (currentAt m) end)
        (declarationToMisoString declaration)
    Timer.Finished declaration ->
      Browser.finish $ declarationToMisoString declaration
    Timer.Idle -> pure ()

-- | Modelから取り出したこれやります宣言の文字列をパース
parsedDeclaration :: Model -> Maybe Timer.Declaration
parsedDeclaration m = Timer.parseDeclaration $ Miso.fromMisoString $ declarationInput m

declarationToMisoString :: Timer.Declaration -> Miso.MisoString
declarationToMisoString declaration = Miso.ms $ Timer.declarationToString declaration

-- | Modelから取り出したタイマーの時間の文字列をパース
parsedMinutes :: Model -> Maybe Int
parsedMinutes m = Timer.parseMinutes $ Miso.fromMisoString $ minutesInput m

-- | 残り時間をmm:ssにしてMisoが使える形にする
clock :: Timer.Millis -> Timer.Millis -> Miso.MisoString
clock t end = Miso.ms $ Timer.formatRemaining t end

-- | 残り時間の扇形の角度(CSS の値)
degrees :: Timer.Millis -> Timer.Millis -> Miso.MisoString
degrees t end = Miso.ms (Timer.dialDegrees t end) <> "deg"

-- | 残り時間の計器。中央に数字、上部の帯に宣言を表示する。見た目は static/dial.css にある。
dial :: Timer.Declaration -> Timer.Millis -> Timer.Millis -> View
dial declaration t end =
  Html.div_
    [ Property.class_ "dial",
      CSS.styleInline_ $ "--angle: " <> degrees t end
    ]
    [ Html.div_ [Property.class_ "dial-clock"] [Miso.text $ clock t end],
      Html.h1_
        [ Property.class_ "dial-banner",
          Property.title_ $ declarationToMisoString declaration
        ]
        [Html.span_ [] [Miso.text $ declarationToMisoString declaration]]
    ]
