module BetterMetadataField
(metadataField'
) where

import Hakyll
import Control.Applicative ((<|>))
import qualified Data.Aeson as Aeson
import Data.Aeson.Types (parseMaybe)
import qualified Data.Aeson.KeyMap as KeyMap
import qualified Data.Aeson.Key as AK
import qualified Data.Text as T
import Data.Foldable (toList)

yamlObject :: Aeson.Value -> Maybe (KeyMap.KeyMap Aeson.Value)
yamlObject = parseMaybe (Aeson.withObject "object" pure)

yamlField :: Identifier -> KeyMap.KeyMap Aeson.Value -> String -> Maybe ContextField
yamlField identifier metadata key = do
    value <- KeyMap.lookup (AK.fromString key) metadata
    case value of 
        Aeson.String v -> Just . StringField . T.unpack $ v
        Aeson.Number v -> Just . StringField . show $ v
        Aeson.Bool v -> Just . StringField . show $ v
        Aeson.Array values -> 
            let childContext = Context $ \k _ i -> 
                    let empty' = 
                            noResult $ "No '" ++ k ++ "' field in metadata " ++
                                "of item " ++ show i
                    in maybe empty' pure $ do
                            nestedMetadata <- itemBody i
                            yamlField identifier nestedMetadata k
                childItems = Item identifier . yamlObject <$> toList values
            in Just $ ListField childContext childItems
        _ -> Nothing


getMetadataField'' :: MonadMetadata m => Identifier -> String -> m (Maybe ContextField)
getMetadataField'' identifier key = do
    metadata <- getMetadata identifier
    return $ yamlField identifier metadata key

-- | version of `metadataField` from Hakyll that supports lists of objects
--
-- we should possibly consider upstreaming this
metadataField' :: Context a 
metadataField' = Context $ \k _ i -> do
    let ident = itemIdentifier i
        empty' = noResult $ "No '" ++ k ++ "' field in metadata " ++
            "of item " ++ show ident
    value <- getMetadataField'' ident k
    maybe empty' pure value