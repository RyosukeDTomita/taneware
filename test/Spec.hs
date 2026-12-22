{-# LANGUAGE OverloadedStrings #-}
{-# OPTIONS_GHC -Wunused-imports #-}

import MyApp (greet)
import Test.Hspec
import Timer qualified

main :: IO ()
main = hspec $ do
  describe "greet" $ do
    it "greets the given name" $
      greet "Haskell" `shouldBe` "Hello, Haskell!"

    it "strips surrounding whitespace" $
      greet "  Haskell  " `shouldBe` "Hello, Haskell!"

    it "falls back to World for a blank name" $
      greet "   " `shouldBe` "Hello, World!"

  describe "Timer" $ do
    it "cannot start with a blank declaration" $
      Timer.canStart "  " `shouldBe` False

    it "starts with a declaration" $
      Timer.canStart "write the design doc" `shouldBe` True

    it "sets the end time on start" $
      Timer.start 1500000 10 `shouldBe` Timer.Running 1500010

    it "keeps running before the end time" $
      Timer.tick 999 (Timer.Running 1000) `shouldBe` Timer.Running 1000

    it "finishes even if a tick is delayed" $
      Timer.tick 999999 (Timer.Running 1000) `shouldBe` Timer.Finished

    it "never returns a negative remaining time" $
      Timer.remaining 2000 1000 `shouldBe` 0

    it "formats as mm:ss, rounding seconds up" $
      map Timer.formatRemaining [1500000, 59001, 0]
        `shouldBe` ["25:00", "01:00", "00:00"]

    it "accepts whole minutes within the range" $
      map Timer.parseMinutes ["1", "25", "60"]
        `shouldBe` [Just 1, Just 25, Just 60]

    it "rejects minutes out of range or not a whole number" $
      map Timer.parseMinutes ["", "0", "-5", "61", "1.5", "abc"]
        `shouldBe` replicate 6 Nothing

    it "converts minutes to milliseconds" $
      Timer.minutesToMillis 25 `shouldBe` 1500000

    it "maps the remaining time to a 60 minute dial" $
      map Timer.dialDegrees [0, 900000, 3600000, 7200000]
        `shouldBe` [0, 90, 360, 360]
