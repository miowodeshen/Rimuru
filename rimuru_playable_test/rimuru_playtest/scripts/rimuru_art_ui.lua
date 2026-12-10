local M = {}

function M.InstallPuppet(puppet, get_style, get_modes)
    local SetSkins = puppet.SetSkins
    puppet.SetSkins = function(self, prefab, base, clothing, skip, mode, curse)
        local use_new = prefab == "rimuru_playtest" and get_style() == "newart"
        local bank = clothing and clothing.body and clothing.body ~= "" and "rimuru_newart_clothed" or "rimuru_newart"
        if use_new then
            mode = mode or (get_modes and get_modes(prefab)[1]) or { type = "normal_skin" }
            if mode.type ~= "ghost_skin" then
                local copy = {}
                for key, value in pairs(mode) do copy[key] = value end
                copy.anim_bank = bank
                mode = copy
            end
        end
        SetSkins(self, prefab, base, clothing, skip, mode, curse)
        if use_new and mode.type ~= "ghost_skin" then
            self.currentanimbank = bank
            self._rimuru_position_bank = bank
            self.animstate:SetSkin("rimuru_newart", "rimuru_newart")
            self.animstate:ClearOverrideBuild("player_emote_extra")
            self.animstate:SetBank(bank)
            self.animstate:SetBuild("rimuru_newart")
        else
            self.animstate:AddOverrideBuild("player_emote_extra")
        end
    end
    local DoEmote = puppet.DoEmote
    puppet.DoEmote = function(self, emote, loop, force, do_push)
        local mode = self.current_skinmode
        if self.prefabname ~= "rimuru_playtest" or get_style() ~= "newart"
            or (mode and mode.type == "ghost_skin") then
            return DoEmote(self, emote, loop, force, do_push)
        end
        if not self.sitting and (force or self.animstate:IsCurrentAnimation("idle_loop")) then
            self.animstate:SetBank(self._rimuru_position_bank or "rimuru_newart")
            if type(emote) == "table" then
                self.animstate:PlayAnimation(emote[1])
                for i=2,#emote do self.animstate:PushAnimation(emote[i], loop) end
                self.looping=loop
            else
                if do_push then self.animstate:PushAnimation(emote) else self.animstate:PlayAnimation(emote) end
                self.looping=false
            end
        end
    end
end

function M.InstallHead(widget, get_style)
    local SetCharacter=widget.SetCharacter
    widget.SetCharacter=function(self, hero, ...)
        SetCharacter(self, hero, ...)
        if hero == "rimuru_playtest" and get_style() == "newart" then
            -- The character grid is a UIAnim, not a static portrait Image.
            self.head_animstate:SetSkin("rimuru_newart", "rimuru_newart")
            self.head_animstate:SetBuild("rimuru_newart")
            self.head_animstate:SetBank("rimuru_newart")
            self.head_animstate:PlayAnimation("idle_loop_ui", true)
        end
    end
    widget:SetCharacter(widget.herocharacter)
end

function M.NameSetter(original, get_language)
    return function(image, character, ...)
        if character == "rimuru_playtest" and get_language() ~= "en" then
            image:SetTexture("images/rimuru_name_zh.xml", "rimuru_playtest.tex")
            return true
        end
        return original(image, character, ...)
    end
end

local portraits={
    ["images/selectscreen_portraits/rimuru_playtest.xml"]="images/selectscreen_portraits/rimuru_newart",
    ["images/selectscreen_portraits/rimuru_playtest_silho.xml"]="images/selectscreen_portraits/rimuru_newart_silho",
    ["bigportraits/rimuru_playtest.xml"]="bigportraits/rimuru_newart",
    ["images/saveslot_portraits/rimuru_playtest.xml"]="images/saveslot_portraits/rimuru_newart",
    ["images/avatars/avatar_rimuru_playtest.xml"]="images/avatars/avatar_rimuru_newart",
    ["images/avatars/self_inspect_rimuru_playtest.xml"]="images/avatars/self_inspect_rimuru_newart",
}
function M.PortraitSetter(original,get_style)
    return function(widget,atlas,texture,default,...)
        if get_style()=="newart" and type(atlas)=="string" then
            local path=atlas:gsub("\\","/")
            for old,new in pairs(portraits) do
                if path==old or path:sub(-#old-1)=="/"..old then
                    local name=new:match("([^/]+)$")..".tex"
                    return original(widget,new..".xml",name,name,...)
                end
            end
        end
        return original(widget,atlas,texture,default,...)
    end
end

return M
