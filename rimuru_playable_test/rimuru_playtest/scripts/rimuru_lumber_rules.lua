-- Pure rules: wall coordinates, live recipe costs, bounded sleep production.
local M = { WIDTH = 36/math.sqrt(2), HEIGHT = 28/math.sqrt(2),
    RADIUS = 23/math.sqrt(2), ACTIVE_RADIUS = 33/math.sqrt(2), MAX_WORKERS = 5 }
M.KINDS = { stone = "wall_stone_item", wood = "wall_wood_item", fence = "fence_item" }
M.WORKERS = { pigman=true, pigguard=true, merm=true, mermguard=true, bunnyman=true }

function M.Layout()
    return {} -- Walls are now independently built by players.
end

function M.Cost(recipes, kind)
    return {boards=4,rope=2,log=12},0
end
function M.LegacyRefund(recipes, kind)
    local wall = recipes[M.KINDS[kind]]
    local gate = recipes.fence_gate_item
    if wall == nil or gate == nil then return {} end
    local cost = {}
    local batches = math.ceil(70 / (wall.numtogive or 1))
    for _, pair in ipairs({{wall,batches}, {gate,2}}) do
        for _, ingredient in ipairs(pair[1].ingredients) do
            cost[ingredient.type] = (cost[ingredient.type] or 0) + ingredient.amount * pair[2]
        end
    end
    return cost
end

function M.FloorScale() return M.WIDTH*150/500,M.HEIGHT*150/400 end
function M.LayoutSeed(id)
    local seed=17
    for i=1,#tostring(id or "site") do seed=(seed*31+tostring(id or "site"):byte(i))%2147483647 end
    return seed
end
function M.Scatter(seed,count,gap)
    local points={}
    local state=math.max(1,(seed or 17)%2147483647)
    local function random() state=(state*48271)%2147483647;return state/2147483647 end
    for i=1,5000 do
        local x=(random()-.5)*(M.WIDTH-4.5)
        local z=(random()-.5)*(M.HEIGHT-4.5)
        local valid=x*x+z*z>2.8^2
        for _,p in ipairs(points) do if (x-p[1])^2+(z-p[2])^2<gap*gap then valid=false;break end end
        if valid then points[#points+1]={x,z};if #points==count then break end end
    end
    return points
end
function M.Plots(seed,count)
    return M.Scatter(seed or 17,count or 20,3)
end
function M.FacilityLayout(seed)
    local points=M.Scatter(seed or 17,8,3.5)
    local result={}
    for i,p in ipairs(points) do
        result[i]={prefab=i<=4 and "rabbithole" or "berrybush",x=p[1],z=p[2]}
    end
    return result
end

function M.Separated(ax, az, bx, bz)
    local dx, dz = math.abs(ax-bx), math.abs(az-bz)
    return dx*dx + dz*dz > (M.RADIUS*2)^2
        and (dx >= M.WIDTH+1 or dz >= M.HEIGHT+1)
end

-- Same footprint check for predicted client placement and server deployment.
function M.PondOverlaps(ent,x,z)
    if not (ent:HasTag("pond") or ent.prefab=="pond" or ent.prefab=="pond_mos" or ent.prefab=="pond_cave") then return false end
    local ex,_,ez=ent.Transform:GetWorldPosition()
    local r=math.max(2,ent:GetPhysicsRadius(0))
    local dx=math.max(0,math.abs(ex-x)-M.WIDTH/2)
    local dz=math.max(0,math.abs(ez-z)-M.HEIGHT/2)
    return dx*dx+dz*dz<=r*r
end
function M.HasNaturalPond(sim,x,z,site)
    for _,ent in ipairs(sim:FindEntities(x,0,z,M.RADIUS+4,nil,{"INLIMBO","FX"})) do
        if ent._rimuru_production_site~=site and M.PondOverlaps(ent,x,z) then return true end
    end
    return false
end
function M.CanPlace(world,sim,x,z,registry)
    -- All production kits use this on both the client and the server.
    if world:HasTag("cave") then return false end
    if registry ~= nil and not registry:CanPlace(x,z) then return false end
    for dx=-M.WIDTH/2,M.WIDTH/2 do
        for dz=-M.HEIGHT/2,M.HEIGHT/2 do
            if not world.Map:IsPassableAtPoint(x+dx,0,z+dz)
                or world.Map:IsPointNearHole(Vector3(x+dx,0,z+dz)) then return false end
        end
    end
    for _,ent in ipairs(sim:FindEntities(x,0,z,M.RADIUS*2+1,nil,{"INLIMBO","FX","player"})) do
        if M.PondOverlaps(ent,x,z) then return false end
        local ex,_,ez=ent.Transform:GetWorldPosition()
        local dx,dz=ex-x,ez-z
        if ent:HasTag("rimuru_lumberyard") and not M.Separated(x,z,ex,ez) then return false end
        local wall=ent:HasTag("wall") or ent:HasTag("fence") or ent.prefab=="fence_gate"
        local solid=ent:HasTag("structure") or ent:HasTag("CHOP_workable")
            or ent:HasTag("MINE_workable") or wall
        if solid and dx*dx+dz*dz < (0.6+ent:GetPhysicsRadius(0))^2 then return false end
        if ent:HasTag("structure") and not wall
            and math.abs(dx)<=M.WIDTH/2 and math.abs(dz)<=M.HEIGHT/2 then return false end
    end
    return true
end

function M.Advance(state, now, sleeping, capacity, interval)
    local last = state.last or now
    if now < last then return 0 end
    local elapsed = (now-last)/(interval or 1)
    state.last = now
    if not sleeping then return 0 end
    if capacity <= 0 then state.progress = 0; return 0 end
    local total = (state.progress or 0) + elapsed
    local due = math.floor(total + 1e-8)
    local count = math.min(due, capacity)
    state.progress = due > capacity and 0 or total-due
    state.batch = (state.batch or 0) + count
    return count
end

function M.Heal(entry, now)
    local last = entry.heal_day or now
    if now < last then return end
    entry.health = math.min(entry.maxhealth, entry.health + (now-last)*entry.maxhealth*.3)
    entry.heal_day = now
end

function M.Copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = M.Copy(item) end
    return result
end

function M.AgeBag(bag,seconds)
    if bag==nil or seconds<=0 then return end
    for _,item in pairs(bag.items or {}) do
        local perish=item.data~=nil and item.data.perishable or nil
        if perish~=nil and perish.time~=nil then
            perish.time=perish.time-seconds
            local ordinary=item.prefab=="berries" or item.prefab=="honey" or item.prefab=="smallmeat"
                or item.prefab=="froglegs" or item.prefab=="drumstick"
            if perish.time<=0 and ordinary then
                local stack=item.data.stackable
                item.prefab="spoiled_food";item.data={stackable=stack}
                item.skinname=nil;item.skin_id=nil
            end
        end
    end
end
function M.AddBatch(bag, limits, templates, products)
    local trial = M.Copy(bag or {items={}})
    trial.items = trial.items or {}
    local ordered={}
    if products~=nil then
        for name,count in pairs(products) do ordered[#ordered+1]={name,count} end
        table.sort(ordered,function(a,b) return a[1]<b[1] end)
    else ordered={{"log",3},{"pinecone",2}} end
    for _, product in ipairs(ordered) do
        local name, remaining = product[1], product[2]
        for slot=1,9 do
            local item = trial.items[slot]
            if item ~= nil and item.prefab == name then
                item.data = item.data or {}
                local stack = item.data.stackable or {stack=1}
                local moved = math.min(remaining, math.max(0, limits[name]-stack.stack))
                local oldperish=item.data.perishable
                local fresh=templates[name].data~=nil and templates[name].data.perishable or nil
                if moved>0 and oldperish~=nil and fresh~=nil and oldperish.time~=nil and fresh.time~=nil then
                    oldperish.time=(oldperish.time*stack.stack+fresh.time*moved)/(stack.stack+moved)
                end
                stack.stack = stack.stack+moved
                item.data.stackable = stack
                remaining = remaining-moved
            end
        end
        for slot=1,9 do
            if remaining > 0 and trial.items[slot] == nil then
                local item = M.Copy(templates[name])
                item.id, item.x, item.y, item.z = nil,nil,nil,nil
                item.data = item.data or {}
                local moved = math.min(remaining, limits[name])
                item.data.stackable = {stack=moved}
                trial.items[slot] = item
                remaining = remaining-moved
            end
        end
        if remaining > 0 then return nil end
    end
    return trial
end

return M
