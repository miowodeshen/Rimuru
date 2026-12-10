local Screen = require "widgets/screen"
local Widget = require "widgets/widget"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"
local Text = require "widgets/text"
local TextEdit = require "widgets/textedit"
local Model = require "rimuru_oath_ui_model"
local L = require "rimuru_locale"
local INK, MUTED = {.24,.18,.11,1}, {.43,.34,.23,1}
local KINDS = {lumber="伐木场",mining="采矿场",gathering="采集场",apiary="养蜂场",hunting="狩猎场"}
local CATEGORIES = {{"all","全部"},{"idle","空闲"},{"stay","驻守"},{"production","生产"},
    {"lumber","  伐木场"},{"mining","  采矿场"},{"gathering","  采集场"},{"apiary","  养蜂场"},{"hunting","  狩猎场"}}
local STATUS = {following="跟随中",stay="驻守中",production="生产中",stored="空间待命",healing="疗伤中"}
local Panel = Class(Screen, function(self, owner)
    Screen._ctor(self, "RimuruOathManagement")
    self.owner, self.state = owner, Model.New()
    owner._rimuru_oath_management_screen = self
    self:SetHAnchor(ANCHOR_MIDDLE);self:SetVAnchor(ANCHOR_MIDDLE)
    self:SetScaleMode(SCALEMODE_PROPORTIONAL)
    require("widgets/rimuru_ui_layout").Install(self, 1200 * .9, 700 * .9)
    -- Fill the Screen's hit region, including outside the ledger.
    self.shade = self:AddChild(Image("images/global.xml","square.tex"))
    self.shade:ScaleToSize(4000,4000);self.shade:SetTint(0,0,0,.62)
    self.root = self:AddChild(Widget("oath_ledger"))
    self.root:SetScale(.9)
    self.paper = self.root:AddChild(Image("images/rimuru_ui/production_panel.xml","production_panel.tex"))
    self.paper:ScaleToSize(1200,700)
    self:Label(self.root,L("利姆鲁 · 誓约魔物名册"),-550,298,820,32)
    self.close_button=self:Button(self.root,L("关闭"),505,298,92,function() self:Close() end)
    self.summary = self:Label(self.root,"",-550,255,1090,23,MUTED)
    local searchbg=self.root:AddChild(Image("images/global.xml","square.tex"))
    searchbg:ScaleToSize(322,34);searchbg:SetPosition(-156,212);searchbg:SetTint(.85,.78,.63,.65)
    self.search=self.root:AddChild(TextEdit(BODYTEXTFONT,23,"",INK))
    self.search:SetRegionSize(302,32);self.search:SetPosition(-156,212)
    self.search:SetTextLengthLimit(80);self.search:SetForceEdit(false)
    self.search:SetIdleTextColour(unpack(INK));self.search:SetEditTextColour(unpack(INK))
    self.search.OnTextEntered = function() self:Search() end
    self:Button(self.root,L("搜索"),75,212,86,function() self:Search() end)
    self:Label(self.root,L("姓名 / 种类"),-550,212,220,22,MUTED)
    self:Line(-382,-17,2,432);self:Line(157,-17,2,432)
    self:Line(0,186,1100,2);self:Line(0,-258,1100,2)
    self.category_buttons={}
    for i, category in ipairs(CATEGORIES) do
        self.category_buttons[category[1]]=self:Button(self.root,L(category[2]),-474,147-(i-1)*44,170,
            function() self:SetFilter(category[1]) end)
    end
    self.message=self:Label(self.root,L("告。正在读取名册。"),-550,-290,955,22,MUTED,58)
    self:Button(self.root,L("刷新"),506,-289,92,function() if not self.pending then self:Request() end end)
    self.default_focus=self.close_button
    self:Refresh();self:Request()
end)
function Panel:Label(parent,text,x,y,width,size,colour,height)
    local label=parent:AddChild(Text(BODYTEXTFONT,size,text,colour or INK))
    label:SetRegionSize(width,height or 32);label:SetHAlign(ANCHOR_LEFT)
    label:EnableWordWrap(true);label:SetPosition(x+width/2,y);label:SetClickable(false)
    return label
end
function Panel:Name(parent,text,x,y,width,size,colour)
    local label=parent:AddChild(Text(BODYTEXTFONT,size,"",colour or INK))
    label:EnableWordWrap(false);label:SetTruncatedString(text or "?",width,nil,true)
    label:SetRegionSize(width,32);label:SetHAlign(ANCHOR_LEFT);label:SetPosition(x+width/2,y)
    label:SetClickable(false)
    return label
end
function Panel:Line(x,y,width,height)
    local line=self.root:AddChild(Image("images/global.xml","square.tex"))
    line:ScaleToSize(width,height);line:SetTint(.39,.30,.19,.6);line:SetPosition(x,y);line:SetClickable(false)
end
function Panel:Button(parent,text,x,y,width,fn,enabled)
    local b=parent:AddChild(ImageButton("images/global_redux.xml","button_carny_long_normal.tex",
        "button_carny_long_hover.tex","button_carny_long_disabled.tex","button_carny_long_down.tex"))
    b:ForceImageSize(width,34);b:SetText(text);b:SetTextSize(23);b:SetFont(BODYTEXTFONT)
    b:SetTextColour(unpack(INK));b:SetTextFocusColour(.15,.10,.06,1);b:SetTextDisabledColour(unpack(MUTED))
    b.scale_on_focus=false;b.move_on_click=false;b:SetPosition(x,y);b:SetOnClick(fn)
    if enabled==false then b:Disable() end
    return b
end
function Panel:Species(entry)
    return STRINGS.NAMES[string.upper(entry.prefab or "")] or entry.prefab or "?"
end
function Panel:Status(entry)
    return Model.Production(entry) and entry.healing and L("工作休养中")
        or L(STATUS[entry.status] or "状态未知")
end
function Panel:Request()
    if not self.state.alive then return end
    local state=self.state
    self.query_pending=true
    local token=Model.Request(state)
    SendModRPCToServer(MOD_RPC.rimuru_playtest.management_query,token,state.page,state.filter,state.site_id,state.search)
    self.owner:DoTaskInTime(8,function()
        if state.alive and self.query_pending and state.token==token then
            self.query_pending=false
            self.message:SetString(L("告。名册读取超时，请点击刷新重试。"))
            self:Refresh()
        end
    end)
    self:Refresh()
end
function Panel:Search()
    self.state.search=self.search:GetLineEditString() or ""
    self.search:SetEditing(false);self.state.page=1;self.state.selected_id=nil
    self:Request()
end
function Panel:SetFilter(filter,site_id)
    if self.pending then return end
    self.state.filter,self.state.site_id,self.state.page=filter,site_id or "",1
    self.site_page=1
    self.state.selected_id=nil;self.confirm_site=nil
    self:Refresh();self:Request()
end
function Panel:ReceiveData(token,payload)
    local data=payload
    if type(payload)=="string" then
        local ok,decoded=pcall(require("json").decode,payload)
        if not ok then return false end
        data=decoded
    end
    if not Model.Receive(self.state,token,data) then return false end
    self.query_pending=false
    self:Refresh()
    return true
end
function Panel:SendAction(action)
    local entry=Model.Selected(self.state)
    if self.pending or self.query_pending or not Model.CanAction(entry,action) then return end
    self:BeginAction(action)
    self.message:SetString(L("告。正在等待服务器结果。"));self:Refresh()
    SendModRPCToServer(MOD_RPC.rimuru_playtest.management_action,action,entry.id,self.pending_token)
end
function Panel:BeginAction(action)
    self.pending,self.pending_action,self.pending_token=true,action,Model.NextToken()
    local token=self.pending_token
    self.owner:DoTaskInTime(8,function()
        if self.state.alive and self.pending and self.pending_token==token then
            self:ActionResult(false,L("告。请求超时，请刷新名册确认实际状态。"),token)
        end
    end)
end
function Panel:ActionResult(success,message,token)
    if not self.state.alive or not self.pending or token~=self.pending_token then return end
    local action=self.pending_action
    self.pending,self.pending_action,self.pending_token=false,nil,nil
    self.message:SetString(message or L(success and "告。操作完成。" or "告。操作失败。"))
    if success and action=="openbag" then self:Close();return end
    self:Refresh();self:Request()
end
function Panel:ConfirmTeleport(site)
    if self.pending or self.query_pending then return end
    if not self.state.data.teleport_unlocked then
        self.message:SetString(L("告。须先解锁传送魔法。"));return
    end
    self.search:SetEditing(false)
    self.confirm_site=site;self:Refresh()
end
function Panel:Teleport()
    local site=self.confirm_site
    if self.pending or not site or not self.state.data.teleport_unlocked then return end
    self:BeginAction("teleport");self.confirm_site=nil
    self.message:SetString(L("告。正在请求场地传送。"));self:Refresh()
    SendModRPCToServer(MOD_RPC.rimuru_playtest.management_teleport,site.id,self.pending_token)
end
function Panel:Refresh()
    if self.content then self.content:Kill() end
    self.content=self.root:AddChild(Widget("oath_content"))
    local content,state,data=self.content,self.state,self.state.data
    local counts=data.counts or {}
    self.summary:SetString(string.format(L("全部 %d　空闲 %d　驻守 %d　生产 %d　·　跟随、空间待命与疗伤均属空闲"),
        counts.all or 0,counts.idle or 0,counts.stay or 0,counts.production or 0))
    for filter,button in pairs(self.category_buttons) do
        -- Enable/Disable only on a state transition: no sound from repeated refresh.
        local enabled=filter~=state.filter and not self.pending
        if button._management_enabled~=enabled then
            if enabled then button:Enable() else button:Disable() end
            button._management_enabled=enabled
        end
    end
    if KINDS[state.filter] and state.site_id=="" then
        self:Sites(content)
    else
        self:Members(content)
    end
    self:Details(content)
    if self.confirm_site then self:TeleportConfirmation(content) end
end
function Panel:Members(content)
    local state,data=self.state,self.state.data
    local title=L("成员名册")
    if state.site_id~="" then
        for _,site in ipairs(data.sites or {}) do if site.id==state.site_id then title=site.name;break end end
        self:Button(content,L("场地列表"),74,160,130,function() self:SetFilter(state.filter) end,not self.pending)
    end
    self:Name(content,title,-356,159,320,25)
    for index,entry in ipairs(data.entries or {}) do
        if index>5 then break end
        local y=112-(index-1)*76
        local hit=self:Button(content,"",-107,y-7,491,function()
            if not self.pending then state.selected_id=entry.id;self:Refresh() end
        end,not self.pending)
        hit:ForceImageSize(491,70);hit:SetHoverText(entry.name or "?")
        if state.selected_id==entry.id then hit.image:SetTint(.78,.89,.72,1) end
        local atlas,texture=Model.Icon(entry.prefab)
        local icon=hit:AddChild(Image(atlas,texture));icon:ScaleToSize(38,38);icon:SetPosition(-218,0);icon:SetClickable(false)
        local colours=require("rimuru_oath_defs").COLORS
        local color=Model.LedgerColour(colours[entry.color])
        self:Name(hit,entry.name,-192,19,265,24,color)
        self:Name(hit,self:Species(entry),-192,-4,152,19,MUTED)
        self:Name(hit,self:Status(entry),78,19,154,20)
        self:Name(hit,(entry.site_name or "")~="" and entry.site_name or L("无生产绑定"),-33,-25,265,19,MUTED)
        self:Name(hit,L("生命 ")..Model.Health(entry),-192,-25,152,19,MUTED)
    end
    if #(data.entries or {})==0 then self:Label(content,L("当前分类暂无成员。"),-355,93,480,25,MUTED,56) end
    local total=math.max(1,math.ceil((data.total or 0)/5))
    self:Button(content,"<",-323,-226,48,function() state.page=math.max(1,state.page-1);self:Request() end,state.page>1 and not self.pending)
    self:Label(content,string.format(L("第 %d / %d 页"),state.page,total),-274,-226,260,22,MUTED)
    self:Button(content,">",101,-226,48,function() state.page=math.min(total,state.page+1);self:Request() end,state.page<total and not self.pending)
end
function Panel:Sites(content)
    local data,state=self.state.data,self.state
    self:Label(content,L(KINDS[state.filter])..L(" · 具体场地"),-355,159,480,25)
    local sites={}
    for _,site in ipairs(data.sites or {}) do if site.kind==state.filter then sites[#sites+1]=site end end
    self.site_page=math.max(1,math.min(self.site_page or 1,math.max(1,math.ceil(#sites/5))))
    for index=1,5 do
        local site=sites[(self.site_page-1)*5+index]
        if site then
            local y=106-(index-1)*66
            local name=self:Button(content,"",-173,y,358,function() self:ConfirmTeleport(site) end,not self.pending)
            self:Name(name,(site.name or site.id).." ↗",-165,0,330,24)
            name:SetHoverText((site.name or site.id)..L(" · 点击确认传送"))
            self:Label(content,string.format(L("成员 %d　编号 %s　分片 %s"),site.count or 0,site.id,tostring(site.shard or "—")),-351,y-26,488,19,MUTED)
            self:Button(content,L("查看名册"),80,y,114,function() self:SetFilter(state.filter,site.id) end,not self.pending)
        end
    end
    if #sites==0 then self:Label(content,L("此类尚无场地；空场地也会列出。"),-355,93,480,25,MUTED,66) end
    local total=math.max(1,math.ceil(#sites/5))
    self:Button(content,"<",-323,-226,48,function() self.site_page=self.site_page-1;self:Refresh() end,self.site_page>1 and not self.pending)
    self:Label(content,string.format(L("场地 %d / %d 页"),self.site_page,total),-274,-226,260,22,MUTED)
    self:Button(content,">",101,-226,48,function() self.site_page=self.site_page+1;self:Refresh() end,self.site_page<total and not self.pending)
end
function Panel:Details(content)
    local entry=Model.Selected(self.state)
    self:Label(content,L("成员详情"),184,159,355,25)
    if not entry then self:Label(content,L("选择成员查看详情。\n点场地名称确认传送；查看名册按钮只筛选。"),184,60,355,24,MUTED,140);return end
    local colors=require("rimuru_oath_defs").COLORS
    self:Label(content,entry.name or "?",184,105,355,27,Model.LedgerColour(colors[entry.color]),74)
    self:Label(content,self:Species(entry).."\n"..L("生命 ")..Model.Health(entry).."\n"..self:Status(entry),184,13,355,24,INK,108)
    if (entry.site_name or "")~="" then
        local target
        for _,site in ipairs(self.state.data.sites or {}) do if site.id==entry.site_id then target=site;break end end
        local name=self:Button(content,"",361,-73,350,function() if target then self:ConfirmTeleport(target) end end,
            target~=nil and not self.pending and not self.query_pending)
        self:Name(name,entry.site_name.." ↗",-164,0,328,22)
        name:SetHoverText(entry.site_name..L(" · 点击确认传送"))
        self:Name(content,L("场地编号 ")..tostring(entry.site_id),184,-111,355,20,MUTED)
    else self:Label(content,L("未绑定生产场地"),184,-81,355,22,MUTED,68) end
    if Model.Production(entry) then
        self:Label(content,L("告。该成员正在生产场工作。请先到场地木牌解除工作，再进行召唤或收回。"),184,-165,355,21,MUTED,98)
    else
        self:Label(content,L("跟随与驻守请使用现场右键指挥。"),184,-154,355,21,MUTED,56)
    end
    for i,action in ipairs({{"summon","召唤"},{"recall","收回"},{"openbag","背包"}}) do
        self:Button(content,L(action[2]),231+(i-1)*126,-227,104,function() self:SendAction(action[1]) end,
            not self.pending and not self.query_pending and Model.CanAction(entry,action[1]))
    end
end
function Panel:TeleportConfirmation(content)
    local site,data=self.confirm_site,self.state.data
    local blocker=content:AddChild(Image("images/global.xml","square.tex"));blocker:ScaleToSize(1200,700);blocker:SetTint(0,0,0,.7)
    local paper=content:AddChild(Image("images/rimuru_ui/production_panel.xml","production_panel.tex"));paper:ScaleToSize(650,330)
    self:Label(content,L("确认场地传送"),-264,95,530,28)
    self:Label(content,(site.name or site.id).."\n"..L("编号 ")..tostring(site.id).."\n"..L("当前消耗魔素 ")..tostring(data.teleport_cost or "—")..L("（执行时由服务器确认）"),-264,12,530,24,INK,118)
    self:Button(content,L("确认传送"),-142,-107,172,function() self:Teleport() end,not self.pending and data.teleport_cost~=nil)
    self:Button(content,L("取消"),142,-107,140,function() self.confirm_site=nil;self:Refresh() end)
end
function Panel:Close()
    if self.state.alive then Model.Close(self.state);TheFrontEnd:PopScreen(self) end
end
function Panel:OnControl(control,down)
    if control==CONTROL_CANCEL then
        if not down then
            if self.confirm_site then self.confirm_site=nil;self:Refresh()
            elseif self.search.editing then self.search:SetEditing(false)
            else self:Close() end
        end
        return true
    end
    if Panel._base.OnControl(self,control,down) then return true end
    -- Screen is modal: clicks never become world attack/movement controls.
    if control==CONTROL_PRIMARY or control==CONTROL_SECONDARY then return true end
    return true
end
function Panel:OnDestroy()
    Model.Close(self.state)
    self.search:SetEditing(false)
    if self.owner and self.owner._rimuru_oath_management_screen==self then self.owner._rimuru_oath_management_screen=nil end
    Panel._base.OnDestroy(self)
end
return Panel
