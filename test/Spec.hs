{-# OPTIONS_GHC -Wunused-imports #-}

import Test.Hspec (describe, hspec, it, shouldBe)
import Timer qualified

-- | Declaration は parseDeclaration でしか作れないので Maybe のまま比較する
declaration :: Maybe Timer.Declaration
declaration = Timer.parseDeclaration "write the design doc"

running :: Timer.Millis -> Maybe Timer.Phase
running end = Timer.Running <$> declaration <*> pure end

main :: IO ()
main = hspec $ do
  describe "Timer" $ do
    it "rejects a blank declaration" $
      map Timer.parseDeclaration ["", "  ", "\t\n", "\12288"]
        `shouldBe` replicate 4 Nothing

    it "parses a declaration, keeping its text" $
      fmap Timer.declarationToString declaration
        `shouldBe` Just "write the design doc"

    it "sets the end time on start" $
      fmap (\d -> Timer.start d 1500000 10) declaration
        `shouldBe` running 1500010

    it "keeps running before the end time" $
      fmap (Timer.tick 999) (running 1000) `shouldBe` running 1000

    it "finishes even if a tick is delayed" $
      fmap (Timer.tick 999999) (running 1000)
        `shouldBe` fmap Timer.Finished declaration

    it "shows zero after the end time" $
      (Timer.formatRemaining 2000 1000, Timer.dialDegrees 2000 1000)
        `shouldBe` ("00:00", 0)

    it "measures the remaining time from now" $
      (Timer.formatRemaining 600000 1500000, Timer.dialDegrees 600000 1500000)
        `shouldBe` ("15:00", 90)

    it "formats as mm:ss, rounding seconds up" $
      map (Timer.formatRemaining 0) [1500000, 59001, 0]
        `shouldBe` ["25:00", "01:00", "00:00"]

    it "accepts whole minutes within the range" $
      map Timer.parseMinutes ["5", "25", "60"]
        `shouldBe` [Just 5, Just 25, Just 60]

    it "rejects minutes out of range or not a whole number" $
      map Timer.parseMinutes ["", "0", "-5", "4", "61", "1.5", "abc"]
        `shouldBe` replicate 7 Nothing

    it "converts minutes to milliseconds" $
      Timer.minutesToMillis 25 `shouldBe` 1500000

    it "maps the remaining time to a 60 minute dial" $
      map (Timer.dialDegrees 0) [0, 900000, 3600000, 7200000]
        `shouldBe` [0, 90, 360, 360]
