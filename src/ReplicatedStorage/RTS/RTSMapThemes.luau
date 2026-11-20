local C=Color3.fromRGB
-- Map palette definitions shared by the saved-map builder and runtime presentation.
local Themes={}
Themes.Styles={
 Meadow={Grass=C(221,235,215),Rock=C(210,220,225),Leaves=C(218,238,204),Bank=C(187,170,130)},
 Harvest={Grass=C(238,228,199),Rock=C(220,212,191),Leaves=C(244,203,146),Bank=C(191,162,107)},
 Ash={Grass=C(196,210,185),Rock=C(116,124,134),Leaves=C(180,205,169),Bank=C(161,148,123)},
 Marsh={Grass=C(190,216,195),Rock=C(168,190,185),Leaves=C(181,212,180),Bank=C(157,161,128)},
 Redstone={Grass=C(238,222,188),Rock=C(226,173,137),Leaves=C(210,209,165),Bank=C(207,171,119)},
 Lake={Grass=C(213,231,221),Rock=C(202,217,229),Leaves=C(188,220,207),Bank=C(199,190,161)},
 Briar={Grass=C(217,223,196),Rock=C(189,199,203),Leaves=C(194,215,163),Bank=C(166,158,122)},
 Riverstone={Grass=C(219,232,214),Rock=C(215,219,219),Leaves=C(209,231,198),Bank=C(190,178,147)},
 Coast={Grass=C(243,234,208),Rock=C(224,208,183),Leaves=C(208,219,176),Bank=C(224,205,167),Surface="Sand"},
 Forest={Grass=C(200,223,193),Rock=C(185,204,198),Leaves=C(175,208,161),Bank=C(169,157,116)},
 Snow={Grass=C(232,241,242),Rock=C(195,214,225),Leaves=C(180,213,205),Bank=C(197,193,172),Surface="Snow"},
}
Themes.MapStyles={StonewakeFord="Riverstone",Cinderwatch="Ash",HarvestVale="Harvest",KingsRoad="Meadow",Mistfen="Marsh",RedstoneCanyon="Redstone",Silverlake="Lake",BriarHollow="Briar",FourBanners="Meadow",MasonryReach="Riverstone",SaltwindCoast="Coast",OakheartBasin="Forest",Wheatmere="Harvest",AshenDivide="Ash",Frostgate="Snow",CopperGorge="Redstone",AbbeyFields="Briar"}
return Themes
