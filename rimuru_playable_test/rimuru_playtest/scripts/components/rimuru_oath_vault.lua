local L = require "rimuru_locale"

local RimuruOathVault = Class(function(self, inst)
    self.inst = inst
    self.pages = {}
    self.pending_records = nil
    self.failed_records = {}
end)

local function CanFit(container, item)
    if container == nil or item == nil or item.components.inventoryitem == nil then
        return false
    end
    for slot = 1, container:GetNumSlots() do
        local existing = container.slots[slot]
        if existing == nil and container:CanTakeItemInSlot(item, slot) then
            return true
        end
        if existing ~= nil and item.components.stackable ~= nil
            and existing.components.stackable ~= nil
            and item.components.stackable:CanStackWith(existing)
            and not existing.components.stackable:IsFull() then
            return true
        end
    end
    return false
end

function RimuruOathVault:EnsurePages()
    if self.pages[1] ~= nil then return end
    for index = 1, 10 do
        local page = SpawnPrefab("rimuru_oath_vault_page")
        if page == nil then return end
        page.entity:SetParent(self.inst.entity)
        page._rimuru_vault_owner = self.inst
        page.vault_index = index
        page._rimuru_vault_index:set(index)
        self.pages[index] = page
        if self.pending_records ~= nil and self.pending_records[index] ~= nil then
            local ok = pcall(function()
                page.components.container:OnLoad(self.pending_records[index],
                    self.pending_newents)
            end)
            if not ok then
                self.failed_records[index] = self.pending_records[index]
                for slot = 1, page.components.container:GetNumSlots() do
                    local item = page.components.container:RemoveItemBySlot(slot)
                    if item ~= nil then item:Remove() end
                end
            end
        end
    end
    self.pending_records = nil
    self.pending_newents = nil
end

function RimuruOathVault:GetPage(index)
    if type(index) ~= "number" or index < 1 or index > 10
        or index ~= math.floor(index) then return nil end
    self:EnsurePages()
    return self.pages[index]
end

function RimuruOathVault:CanStore(item)
    self:EnsurePages()
    for _, page in ipairs(self.pages) do
        if CanFit(page.components.container, item) then return true end
    end
    return false
end

function RimuruOathVault:HasEmptySlot()
    self:EnsurePages()
    for _, page in ipairs(self.pages) do
        local container = page.components.container
        for slot = 1, container:GetNumSlots() do
            if container.slots[slot] == nil then return true end
        end
    end
    return false
end

function RimuruOathVault:StoreItem(item)
    if item == nil or not item:IsValid() or not self:CanStore(item) then
        return false
    end
    local old_owner = item.components.inventoryitem.owner
    for _, page in ipairs(self.pages) do
        local container = page.components.container
        if CanFit(container, item) then
            item.components.inventoryitem:RemoveFromOwner(true)
            if container:GiveItem(item) then return true end
            if old_owner ~= nil and old_owner:IsValid() then
                if old_owner.components.container ~= nil then
                    old_owner.components.container:GiveItem(item)
                elseif old_owner.components.inventory ~= nil then
                    old_owner.components.inventory:GiveItem(item)
                end
            end
        end
    end
    return false
end

function RimuruOathVault:OpenPage(doer, index)
    if doer ~= self.inst then return false, L("《告。此箱只属于主人。》") end
    local traveller = doer.components.rimuru_void_traveller
    if traveller == nil or not traveller.inside then
        return false, L("《告。只能在虚数空间打开虚空宝箱。》")
    end
    local page = self:GetPage(index)
    if page == nil then return false, L("《告。宝箱页面不存在。》") end
    for _, other in ipairs(self.pages) do
        if other ~= page and other.components.container:IsOpen() then
            other.components.container:Close(doer)
        end
    end
    page.components.container:Open(doer)
    return true
end

function RimuruOathVault:CloseAll()
    for _, page in ipairs(self.pages) do
        if page:IsValid() and page.components.container:IsOpen() then
            page.components.container:Close(self.inst)
        end
    end
end

function RimuruOathVault:OnSave()
    local records, references = {}, {}
    self:EnsurePages()
    for index = 1, 10 do
        if self.failed_records[index] ~= nil then
            records[index] = self.failed_records[index]
        elseif self.pages[index] ~= nil then
            local saved, refs = self.pages[index].components.container:OnSave()
            records[index] = saved
            if refs ~= nil then
                for _, ref in ipairs(refs) do references[#references + 1] = ref end
            end
        end
    end
    return {pages = records}, references
end

function RimuruOathVault:OnLoad(data, newents)
    self.pending_records = data ~= nil and type(data.pages) == "table"
        and data.pages or {}
    self.pending_newents = newents
    self.inst:DoTaskInTime(0, function()
        if self.inst:IsValid() then self:EnsurePages() end
    end)
end

function RimuruOathVault:OnRemoveFromEntity()
    for _, page in ipairs(self.pages) do
        if page:IsValid() then page:Remove() end
    end
    self.pages = {}
end

return RimuruOathVault
