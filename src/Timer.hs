{-# OPTIONS_GHC -Wunused-imports #-}

-- | ポモドーロの状態遷移。ブラウザに依存しない純粋なロジック。
module Timer
  ( Millis,
    Phase (..),
    start,
    tick,
    canStart,
    defaultMinutes,
    maxMinutes,
    parseMinutes,
    minutesToMillis,
    remaining,
    formatRemaining,
    dialDegrees,
  )
where

import Data.Char (isSpace)
import Text.Read (readMaybe)

-- | UNIX時間などのミリ秒
type Millis = Double

data Phase
  = Idle
  | -- | 終了予定時刻
    Running Millis
  | Finished
  deriving (Show, Eq)

-- | 宣言が空白だけなら開始させない
canStart :: String -> Bool
canStart declaration = not $ all isSpace declaration

defaultMinutes :: Int
defaultMinutes = 25

maxMinutes :: Int
maxMinutes = 60

-- | 入力欄の文字列を分にする。1〜'maxMinutes' の整数以外は Nothing。
parseMinutes :: String -> Maybe Int
parseMinutes input = case readMaybe input of
  Just minutes
    | minutes >= 1, minutes <= maxMinutes -> Just minutes
  _ -> Nothing

minutesToMillis :: Int -> Millis
minutesToMillis minutes = fromIntegral minutes * 60 * 1000

start :: Millis -> Millis -> Phase
start duration now = Running $ now + duration

-- | 終了予定時刻を過ぎていたら終了にする。
-- 残り時間は毎回現在時刻との差で出すので、tick が間引かれてもずれない。
tick :: Millis -> Phase -> Phase
tick now (Running end)
  | now >= end = Finished
tick _ phase = phase

remaining :: Millis -> Millis -> Millis
remaining now end = max 0 $ end - now

-- | mm:ss 形式。秒は切り上げる(開始直後に 25:00 と表示するため)
formatRemaining :: Millis -> String
formatRemaining millis = pad minutes ++ ":" ++ pad seconds
  where
    (minutes, seconds) = (ceiling (millis / 1000) :: Int) `divMod` 60
    pad :: Int -> String
    pad n
      | n < 10 = '0' : show n
      | otherwise = show n

-- | 残り時間を表す扇形の角度。文字盤は一周が 'maxMinutes' 分。
dialDegrees :: Millis -> Double
dialDegrees millis = min 360 $ millis / minutesToMillis maxMinutes * 360
