-- Safe cosmetic profile appearance. No arbitrary assets, text or gameplay effects.
local A={}
A.Palettes={
 {Id="Ironvale",Name="Ironvale",Accent="#97BBBF",Base="#122028"},
 {Id="Royal",Name="Royal blue",Accent="#91B8F1",Base="#142038"},
 {Id="Verdant",Name="Verdant",Accent="#97C8AD",Base="#14271F"},
 {Id="Ember",Name="Ember",Accent="#E8AB90",Base="#30201C"},
 {Id="Violet",Name="Amethyst",Accent="#BEACE8",Base="#241D34"},
 {Id="Rose",Name="Rose",Accent="#E3AEC2",Base="#2E1D29"},
 {Id="Silver",Name="Silver",Accent="#C9D6E1",Base="#1A242D"},
 {Id="Gold",Name="Antique gold",Accent="#DAC48F",Base="#2E291A"}
}
A.Patterns={"Plain","Split","Chevron","Stripes"}
A.Frames={"Circle","Rounded","Square"}
function A.palette(id)for _,p in A.Palettes do if p.Id==id then return p end end;return A.Palettes[1]end
function A.color(hex)
 return Color3.fromRGB(tonumber(hex:sub(2,3),16)or 151,tonumber(hex:sub(4,5),16)or 187,tonumber(hex:sub(6,7),16)or 191)
end
function A.hex(value)
 if typeof(value)~="string"or #value>12 then return nil end
 local hex=value:gsub("%s",""):upper();if hex:sub(1,1)~="#"then hex="#"..hex end
 if not hex:match("^#%x%x%x%x%x%x$")then return nil end
 local c=A.color(hex);local l=.2126*c.R+.7152*c.G+.0722*c.B
 if l<.3 then return nil end
 return hex
end
function A.normalize(raw)
 raw=typeof(raw)=="table"and raw or{}
 local palette=A.palette(raw.Palette)
 return {Palette=palette.Id,Accent=A.hex(raw.Accent)or palette.Accent,Pattern=table.find(A.Patterns,raw.Pattern)and raw.Pattern or"Chevron",Frame=table.find(A.Frames,raw.Frame)and raw.Frame or"Circle"}
end
function A.validate(value,old)
 if typeof(value)~="table"then return nil,"Choose a profile appearance."end
 local next=A.normalize(old)
 for k,v in value do
  if k=="Palette"then
   if typeof(v)~="string"or A.palette(v).Id~=v then return nil,"Unknown colour palette."end
   next.Palette=v;next.Accent=A.palette(v).Accent
  elseif k=="Accent"then
   local hex=A.hex(v);if not hex then return nil,"Use a six-digit hex colour, such as #97BBBF. Choose a bright accent so your profile stays readable."end
   next.Accent=hex
  elseif k=="Pattern"then if not table.find(A.Patterns,v)then return nil,"Unknown banner pattern."end;next.Pattern=v
  elseif k=="Frame"then if not table.find(A.Frames,v)then return nil,"Unknown portrait frame."end;next.Frame=v
  else return nil,"Unknown appearance field."end
 end
 -- A custom accent takes precedence when both fields are supplied.
 if value.Accent then next.Accent=A.hex(value.Accent)end
 return next
end
return A
