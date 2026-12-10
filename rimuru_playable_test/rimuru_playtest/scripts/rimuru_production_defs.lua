-- Pure, shared definitions. Legacy lumber saves keep their prefab/component/ID.
local M={}
local labour={pigman=true,pigguard=true,merm=true,mermguard=true,bunnyman=true}
M.kinds={"lumber","mining","gathering","apiary","hunting"}
M.sites={
    lumber={title="伐木场",subtitle="松林作业 · 木材与松果",icon="axe.tex",workers=labour,
        products={"log","pinecone"},products_text="木头 · 松果",resource_title="常青树种植区",
        resource_description="常青树分散种植，最多20棵；砍伐次数为原版10倍。",cost={boards=4,rope=2,log=12},colour={.80,.70,.47},action="CHOP"},
    mining={title="采矿场",subtitle="岩层开采 · 石料与矿物",icon="pickaxe.tex",workers=labour,
        products={"rocks","flint","nitre","goldnugget"},products_text="石头 · 燧石 · 硝石 · 金块",resource_title="普通矿脉区",
        resource_description="硝石矿与金矿分散补充，最多20块；开采次数为原版10倍。",cost={boards=4,rope=2,rocks=12,flint=6,goldnugget=2},colour={.62,.66,.70},action="MINE"},
    gathering={title="采集场",subtitle="林地采收 · 草枝与浆果",icon="berries.tex",workers=labour,
        products={"cutgrass","twigs","berries","spoiled_food"},products_text="草 · 树枝 · 浆果",resource_title="草木采集区",
        resource_description="草、树枝、浆果按4:4:2分布，每日限额补充。",cost={boards=4,rope=2,dug_grass=4,dug_sapling=4,dug_berrybush=2},colour={.53,.70,.42},action="PICK"},
    apiary={title="蜂场",subtitle="蜂群作业 · 花圃与蜂蜜",icon="honey.tex",workers={bee=true},
        products={"honey","spoiled_food"},products_text="蜂蜜",resource_title="专属花圃",
        resource_description="每只普通蜜蜂每天产蜜一份，活动与休眠共用计时。",cost={boards=4,rope=2,honeycomb=2,bee=4,petals=8},colour={.90,.72,.33}},
    hunting={title="狩猎场",subtitle="猎群巡游 · 兔洞与浆果丛",icon="smallmeat.tex",workers={hound=true,firehound=true,icehound=true},
        products={"smallmeat","drumstick","spoiled_food"},products_text="小肉 · 鸡腿",resource_title="兔洞 · 浆果丛",
        resource_description="4个兔洞与4处浆果丛分散排布；猎犬就近捕猎兔子和火鸡。",cost={boards=4,rope=2,smallmeat=4,drumstick=4,dug_berrybush=2},colour={.73,.49,.36},action="HUNT"},
}
function M.Get(kind) return M.sites[kind or "lumber"] or M.sites.lumber end
function M.Batch(kind,index,random,winter)
    index=index or 1
    if kind=="mining" then
        local mineral=index%2==1 and "nitre" or "goldnugget"
        local result={rocks=3,flint=1,[mineral]=1}
        random=random or math.random
        if random()<.25 then result[mineral]=result[mineral]+1 end
        if random()<.60 then result.flint=result.flint+1 end
        return result
    elseif kind=="gathering" then
        local i=(index-1)%10+1
        return {[i<=4 and "cutgrass" or i<=8 and "twigs" or "berries"]=1}
    elseif kind=="apiary" then return {honey=1}
    elseif kind=="hunting" then return {smallmeat=1,drumstick=2}
    end
    return {log=3,pinecone=2}
end
-- Stable per-member batch rolls: save/reload and blocked bags cannot reroll ore.
function M.Random(seed,index)
    local n=((seed or 1)+(index or 1)*7919)%2147483647
    return function() n=(n*48271)%2147483647;return n/2147483647 end
end
return M
