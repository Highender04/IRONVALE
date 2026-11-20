-- Pure sizing policy for contextual building actions; no empty secondary panel.
local Layout={}
function Layout.forActions(count,viewportWidth)
 count=math.max(1,count or 1)
 local columns=count<=3 and count or(count==4 and 2 or 3)
 local preferred=count==1 and 252 or count==2 and 292 or 336
 local width=math.min(preferred,math.max(220,viewportWidth-24))
 local rows=math.ceil(count/columns)
 local actions=rows*44+(rows-1)*6
 return{Width=width,Height=124+actions,Columns=columns,Rows=rows,ActionHeight=actions,ActionY=112}
end
return Layout
