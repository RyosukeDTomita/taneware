{-# OPTIONS_GHC -Wunused-imports #-}

-- | ポモドーロの状態遷移。ブラウザに依存しない純粋なロジック。
module Timer
  ( Millis,
    Declaration,
    parseDeclaration,
    declarationToString,
    Phase (..),
    start,
    tick,
    defaultMinutes,
    minMinutes,
    maxMinutes,
    parseMinutes,
    minutesToMillis,
    formatRemaining,
    dialDegrees,
  )
where

import Data.Char (isSpace)
import Text.Read (readMaybe)

-- | UNIX時間などのミリ秒
type Millis = Double

-- | 空白だけではない宣言。'parseDeclaration' でしか作れない。
newtype Declaration = Declaration String
  deriving (Show, Eq)

-- | 入力欄の文字列を宣言にする。空白だけなら Nothing。
parseDeclaration :: String -> Maybe Declaration
parseDeclaration input
  | all isSpace input = Nothing
  | otherwise = Just $ Declaration input

-- | Declarationを元のStringに戻す。
declarationToString :: Declaration -> String
declarationToString (Declaration content) = content

-- | 宣言なしでは開始も終了もできないよう、Idle 以外は宣言を持つ。
data Phase
  = Idle
  | -- | 宣言と終了予定時刻
    Running Declaration Millis
  | Finished Declaration
  deriving (Show, Eq)

{-@ inline minMinutes @-}
{-@ inline maxMinutes @-}
{-@ type Minutes = {v:Int | minMinutes <= v && v <= maxMinutes} @-}

{-@ defaultMinutes :: Minutes @-}
defaultMinutes :: Int
defaultMinutes = 25

minMinutes :: Int
minMinutes = 5

maxMinutes :: Int
maxMinutes = 60

-- | 入力欄の文字列をminutesにパース

{-@ parseMinutes :: String -> Maybe Minutes @-}
parseMinutes :: String -> Maybe Int
parseMinutes input = case readMaybe input of
  Just minutes
    | minutes >= minMinutes, minutes <= maxMinutes -> Just minutes
  _ -> Nothing

-- | 結果が正だと分かるので、'dialDegrees' の割り算が0除算にならない。

{-@ minutesToMillis :: Minutes -> {v:Millis | v > 0} @-}
minutesToMillis :: Int -> Millis
minutesToMillis minutes = fromIntegral minutes * 60 * 1000

start :: Declaration -> Millis -> Millis -> Phase
start declaration duration now = Running declaration $ now + duration

-- | 終了予定時刻を過ぎていたら終了にする。
tick :: Millis -> Phase -> Phase
tick now (Running declaration end)
  | now >= end = Finished declaration
tick _ phase = phase

-- | 現在時刻と終了予定時刻から残り時間を求める。過ぎていたら0。
remaining :: Millis -> Millis -> Millis
remaining now end = max 0 $ end - now

-- | 残り時間の画面用の mm:ss 形式。1秒未満は切り上げる(開始直後に 25:00 と表示するため)
formatRemaining :: Millis -> Millis -> String
formatRemaining now end = pad minutes ++ ":" ++ pad seconds
  where
    (minutes, seconds) = (ceiling (remaining now end / 1000) :: Int) `divMod` 60
    pad :: Int -> String
    pad n
      | n < 10 = '0' : show n
      | otherwise = show n

-- | 残り時間を表す扇形の角度。文字盤は一周が 'maxMinutes' 分。
dialDegrees :: Millis -> Millis -> Double
dialDegrees now end =
  min 360 $ remaining now end / minutesToMillis maxMinutes * 360
