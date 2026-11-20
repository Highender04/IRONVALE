-- Shared presentation/input policy. Gameplay costs and limits remain in Constants.
local R={}
R.Bindings={QOLIdleBuilderKey="Period",QOLIdleArmyKey="Comma",QOLProductionKey="F2"}
R.Keys={Period=true,Comma=true,F2=true,F3=true,F4=true,F6=true,F7=true,F8=true,Insert=true,PageUp=true,PageDown=true}
function R.validBindings(settings)
 local seen={}
 for key,default in R.Bindings do local value=settings[key]or default;if not R.Keys[value]or seen[value]then return false end;seen[value]=true end
 return true
end
function R.decode(value)
 local ok,list=pcall(game.HttpService.JSONDecode,game.HttpService,value or"[]")
 return ok and typeof(list)=="table"and list or{}
end
function R.orderLabel(order,C)
 local name=({AttackMove="Attack-move",AssistBuild="Build",Repair="Repair",Move="Move",Follow="Follow",Heal="Heal",Attack="Attack"})[order.Command]or order.Command or"Order"
 local p=order.Position
 return name..(p and string.format(" · %.0f, %.0f",p[1],p[3])or"")
end
return R
