local Defs=require "rimuru_production_defs"
local L=require "rimuru_locale"
for _,kind in ipairs({"mining","gathering","apiary","hunting"}) do
    local definition=Defs.Get(kind)
    local name="rimuru_"..kind.."_kit"
    local ingredients={}
    local names={}
    for prefab in pairs(definition.cost) do names[#names+1]=prefab end
    table.sort(names)
    for _,prefab in ipairs(names) do ingredients[#ingredients+1]=Ingredient(prefab,definition.cost[prefab]) end
    AddRecipe2(name,ingredients,TECH.NONE,{builder_tag="rimuru_lumber_builder",
        atlas=GetInventoryItemAtlas(definition.icon),image=definition.icon},{"RIMURU"})
    STRINGS.NAMES[string.upper(name)]=L(definition.title)..L("施工包")
    STRINGS.NAMES[string.upper("rimuru_"..kind.."_site")]=L(definition.title)
    STRINGS.RECIPE_DESC[string.upper(name)]=L(definition.subtitle)
    STRINGS.CHARACTERS.GENERIC.DESCRIBE[string.upper(name)]=L("放置后右键标牌安排魔物，围墙可自行选择。")
    STRINGS.CHARACTERS.GENERIC.DESCRIBE[string.upper("rimuru_"..kind.."_site")]=L(definition.resource_description)
end
-- Existing pig/bunny MINE/PICK adapters perform BufferedAction at native hit frames.
-- Merms already have native MINE but need PICK, confined to assigned workers.
AddStategraphActionHandler("merm",ActionHandler(ACTIONS.PICK,function(inst)
    return inst._rimuru_oath_site~=nil and "pickup" or nil
end))
