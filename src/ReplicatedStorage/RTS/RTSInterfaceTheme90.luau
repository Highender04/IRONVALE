-- Shared IRONVALE presentation. Gameplay and player appearance palettes stay independent.
-- Pass 190: dark iron panels, parchment type, bronze-gold trim (owner: menus stay dark, world stays bright).
-- Pass 191: game-style finish: chunky display type with ink outlines, bevelled panels, painted icon sheet.
local T={}
T.C={
 Ink=Color3.fromRGB(16,14,12),Panel=Color3.fromRGB(28,25,22),
 Raised=Color3.fromRGB(42,37,31),Hover=Color3.fromRGB(58,50,40),
 Selected=Color3.fromRGB(150,102,38),Accent=Color3.fromRGB(212,166,84),
 Gold=Color3.fromRGB(212,166,84),Bright=Color3.fromRGB(248,234,204),
 Text=Color3.fromRGB(240,229,206),Muted=Color3.fromRGB(176,163,140),
 Edge=Color3.fromRGB(6,5,4),Line=Color3.fromRGB(110,92,66),
 Red=Color3.fromRGB(198,66,52),Green=Color3.fromRGB(120,172,92),
 DarkGold=Color3.fromRGB(138,96,40),DangerSurface=Color3.fromRGB(112,34,30),
 Highlight=Color3.fromRGB(170,146,104),
}
T.Home=table.clone(T.C)
T.Home.Red=Color3.fromRGB(176,48,40)
T.Glass=T.C.Raised
T.PanelRadius=4
T.ButtonRadius=4
T.InputRadius=4
T.PanelTransparency=.06
T.CardTransparency=.08
T.PrimaryTransparency=0
T.OverlayTransparency=.3
T.Body=Enum.Font.BuilderSansBold
-- Menu identity pass (2026-12-14): a book serif for headings and clean bold sans for buttons; the rounded
-- cartoon faces (Luckiest Guy, Fredoka One) made a war game read as a party game.
T.Strong=Enum.Font.BuilderSansBold
T.Heading=Enum.Font.Merriweather
-- Painted icons (tools/icons/make_icons.py): 8x3 cells of 128 px, in this order.
T.IconSheet="rbxassetid://93129888408130"
T.IconCell=128
T.IconOrder={"Gold","Economy","Gem","Crown","House","Army","Sword","Bow","Castle","Tower","Flag","Book","Siege","Horse","Flame","Leaf","Wheat","Magic","Anchor","Wing","Ward","Star","Hourglass","Trophy"}
T.IconAlias={Naval="Anchor",RoyalGold="Economy",XP="Star",Renown="Trophy",Time="Hourglass"}
T.StudTile=""
T.StudTileStuds=8
T.Logo=""
T.LogoAspect=950/125
T.Stud=false
T.War=true
return T
