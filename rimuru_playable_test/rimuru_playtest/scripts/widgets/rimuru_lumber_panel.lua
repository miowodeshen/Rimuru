local Screen=require "widgets/screen"
local Widget=require "widgets/widget"
local Image=require "widgets/image"
local Text=require "widgets/text"
local ImageButton=require "widgets/imagebutton"
local L=require "rimuru_locale"
local Model=require "rimuru_production_panel_model"
local Definitions=require "rimuru_production_defs"
local INK={.24,.18,.11,1}
local MUTED={.43,.34,.23,1}
local STATUS={working="工作中",dormant="休眠结算",full="满包暂停",recovering="休养中",failed="恢复失败",terrain="需迁移场地"}
local Panel=Class(Screen,function(self,site_id,data)
    Screen._ctor(self,"RimuruLumberPanel")
    self.site_id=site_id;self.member_page=1;self.candidate_page=1
    self.rows={};self.buttons={}
    self:SetHAnchor(ANCHOR_MIDDLE);self:SetVAnchor(ANCHOR_MIDDLE)
    self:SetScaleMode(SCALEMODE_PROPORTIONAL)
    require("widgets/rimuru_ui_layout").Install(self, 980 * .72, 780 * .72)
    self.root=self:AddChild(Widget("production_ledger"))
    -- Compact ledger: 706x562 in the game's 1280x720 UI space.
    self.root:SetScale(.72)
    self.background=self.root:AddChild(Image("images/rimuru_ui/production_panel.xml","production_panel.tex"))
    self.background:ScaleToSize(980,780);self.background:SetPosition(0,0)
    self.background:SetClickable(false)
    self:Label(self.root,L("利姆鲁 · 魔物契约"),-348,324,560,28,MUTED)
    self.title=self:Label(self.root,"",-348,280,560,42)
    self.subtitle=self:Label(self.root,"",-348,241,760,28,MUTED)
    self.icon=self.root:AddChild(Image(GetInventoryItemAtlas("axe.tex"),"axe.tex"))
    self.icon:ScaleToSize(76,76);self.icon:SetPosition(-406,282);self.icon:SetClickable(false)
    self:Label(self.root,L("账号专属"),306,283,140,28,MUTED)
    self.summary=self:Label(self.root,"",-418,202,852,28)
    self:Line(self.root,0,222,868);self:Line(self.root,0,180,868)
    self:Label(self.root,L("场内成员"),-418,158,240,30)
    self:Label(self.root,L("可入驻名册"),88,158,200,30)
    self:Line(self.root,-187,137,462);self:Line(self.root,261,137,346)
    self:Line(self.root,65,-65,2,404)
    self.resource_title=self:Label(self.root,"",88,-229,346,30)
    self.resource_description=self:Label(self.root,"",88,-266,346,28,MUTED,66)
    self:Line(self.root,0,-301,868)
    self:Label(self.root,L("中央木牌管理"),-418,-330,270,28,MUTED)
    self.name_status=self:Label(self.root,"",-418,-366,760,24,MUTED)
    self:UpdateData(data)
end)
function Panel:Label(parent,text,x,y,width,size,colour,height)
    local label=parent:AddChild(Text(BODYTEXTFONT,size,text,colour or INK))
    label:SetRegionSize(width,height or 48);label:SetHAlign(ANCHOR_LEFT)
    label:EnableWordWrap(true);label:SetPosition(x+width/2,y);label:SetClickable(false)
    return label
end
function Panel:Name(parent,text,x,y,width,size)
    local label=parent:AddChild(Text(BODYTEXTFONT,size,"",INK))
    label:EnableWordWrap(false)
    local fits=label:SetTruncatedString(text or "?",width,nil,true)
    label:SetRegionSize(width,48);label:SetHAlign(ANCHOR_LEFT)
    label:SetPosition(x+width/2,y);label:SetClickable(false)
    if not fits then label:SetClickable(true);label:SetHoverText(text or "?") end
    return label
end
function Panel:Line(parent,x,y,width,height)
    local line=parent:AddChild(Image("images/global.xml","square.tex"))
    line:ScaleToSize(width,height or 1.5);line:SetTint(.39,.30,.19,.6)
    line:SetPosition(x,y);line:SetClickable(false);return line
end
function Panel:Button(parent,text,x,y,width,fn,key,enabled,help)
    local b=parent:AddChild(ImageButton("images/global_redux.xml","button_carny_long_normal.tex",
        "button_carny_long_hover.tex","button_carny_long_disabled.tex","button_carny_long_down.tex"))
    b:ForceImageSize(width,40);b:SetText(text);b:SetTextSize(28);b:SetFont(BODYTEXTFONT)
    b:SetTextColour(unpack(INK));b:SetTextFocusColour(.15,.10,.06,1);b:SetTextDisabledColour(unpack(MUTED))
    b.scale_on_focus=false;b.move_on_click=false;b:SetPosition(x,y);b:SetOnClick(fn)
    if help~=nil then b:SetHoverText(help) end
    if enabled==false then b:Disable() end
    self.buttons[#self.buttons+1]={widget=b,x=x,y=y,key=key,enabled=enabled~=false}
    return b
end
function Panel:Send(action,id)
    SendModRPCToServer(MOD_RPC.rimuru_playtest.lumber_action,self.site_id,action,id or 0)
end
function Panel:OpenBag(id)
    local player,site_id=ThePlayer,self.site_id
    TheFrontEnd:PopScreen(self)
    if player~=nil then player:DoTaskInTime(0,function()
        if player:IsValid() then SendModRPCToServer(MOD_RPC.rimuru_playtest.lumber_action,site_id,"bag",id) end
    end) end
end
function Panel:NameResult(ok,reason)
    self.name_status:SetString(reason or "")
end
function Panel:OpenName()
    local ledger=self
    local TextEdit=require "widgets/textedit"
    local Modal=Class(Screen,function(screen)
        Screen._ctor(screen,"RimuruSiteNaming")
        screen:SetHAnchor(ANCHOR_MIDDLE);screen:SetVAnchor(ANCHOR_MIDDLE)
        screen:SetScaleMode(SCALEMODE_PROPORTIONAL)
        require("widgets/rimuru_ui_layout").Install(screen, 600, 360)
        local background=screen:AddChild(Image("images/rimuru_ui/production_panel.xml","production_panel.tex"))
        background:ScaleToSize(600,360);background:SetClickable(false)
        ledger:Label(screen,L("场地命名"),-245,120,490,34)
        ledger:Label(screen,L("最多20个字符；留空恢复默认名称。"),-245,76,490,24,MUTED)
        local input=screen:AddChild(Image("images/global.xml","square.tex"))
        input:ScaleToSize(480,52);input:SetPosition(0,16);input:SetTint(.92,.86,.72,1)
        screen.edit=screen:AddChild(TextEdit(BODYTEXTFONT,28,ledger.data.display_name or ""))
        screen.edit:SetPosition(0,16);screen.edit:SetRegionSize(454,48)
        -- Server counts Unicode characters; allow their full UTF-8 input here.
        screen.edit:SetTextLengthLimit(80);screen.edit:SetForceEdit(true)
        screen.edit:SetIdleTextColour(unpack(INK));screen.edit:SetEditTextColour(unpack(INK))
        screen.edit:SetEditCursorColour(unpack(INK))
        screen.default_focus=screen.edit
        screen.status=ledger:Label(screen,"",-245,-34,490,22,MUTED)
        local function Button(text,x,fn)
            local button=screen:AddChild(ImageButton("images/global_redux.xml","button_carny_long_normal.tex",
                "button_carny_long_hover.tex","button_carny_long_disabled.tex","button_carny_long_down.tex"))
            button:ForceImageSize(160,42);button:SetText(text);button:SetTextSize(26)
            button:SetFont(BODYTEXTFONT);button:SetTextColour(unpack(INK));button:SetPosition(x,-105)
            button:SetOnClick(fn);return button
        end
        screen.confirm=Button(L("确定"),-106,function()
            local cleaned=require("rimuru_site_management").CleanName(screen.edit:GetLineEditString())
            if cleaned==nil then
                screen.status:SetString(L("告。名称无效，请使用最多20个字符。"));return
            end
            SendModRPCToServer(MOD_RPC.rimuru_playtest.site_rename,ledger.site_id,cleaned)
            TheFrontEnd:PopScreen(screen)
        end)
        screen.cancel=Button(L("取消"),106,function() TheFrontEnd:PopScreen(screen) end)
        screen.edit:SetFocusChangeDir(MOVE_DOWN,screen.confirm)
        screen.confirm:SetFocusChangeDir(MOVE_RIGHT,screen.cancel)
        screen.cancel:SetFocusChangeDir(MOVE_LEFT,screen.confirm)
        screen.confirm:SetFocusChangeDir(MOVE_UP,screen.edit);screen.cancel:SetFocusChangeDir(MOVE_UP,screen.edit)
    end)
    function Modal:OnBecomeActive()
        Modal._base.OnBecomeActive(self);self.edit:SetEditing(true)
    end
    function Modal:OnControl(control,down)
        if not down and control==CONTROL_CANCEL then TheFrontEnd:PopScreen(self);return true end
        return Modal._base.OnControl(self,control,down)
    end
    TheFrontEnd:PushScreen(Modal())
end
function Panel:UpdateData(data)
    local definition=Definitions.Get(data.site_kind)
    local function SingleLine(label,text,width)
        label:EnableWordWrap(false);label:ResetRegionSize()
        label:SetTruncatedString(text,width,nil,true);label:SetRegionSize(width,48)
        label:SetClickable(true);label:SetHoverText(text)
    end
    SingleLine(self.title,data.site_name or L(definition.title),560)
    SingleLine(self.subtitle,L(definition.subtitle),760)
    SingleLine(self.resource_title,L(definition.resource_title),346)
    local description=L(definition.resource_description)
    -- Truncation measures autosized text; reset the fixed region first to avoid
    -- Text:SetTruncatedString's documented infinite loop with SetRegionSize.
    self.resource_description:ResetRegionSize()
    self.resource_description:SetMultilineTruncatedString(description,2,346,nil,true)
    self.resource_description:SetRegionSize(346,66)
    self.resource_description:SetClickable(true);self.resource_description:SetHoverText(description)
    self.icon:SetTexture(GetInventoryItemAtlas(definition.icon),definition.icon)
    self.products_text=L(definition.products_text)
    self.data=data;self.members,self.candidates=Model.Partition(data);self:Refresh()
end
function Panel:Refresh()
    local focuskey
    for _,b in ipairs(self.buttons) do if b.widget.focus then focuskey=b.key end end
    for _,child in ipairs(self.rows) do child:Kill() end
    self.rows,self.buttons={},{}
    local content=self.root:AddChild(Widget("ledger_rows"));self.rows[1]=content
    local members,member_total,candidates,candidate_total
    members,self.member_page,member_total=Model.Page(self.members,self.member_page,3)
    candidates,self.candidate_page,candidate_total=Model.Page(self.candidates,self.candidate_page,6)
    self.summary:SetString(string.format(L("入驻 %d/5　%s　产物 %s"),
        self.data.count or #self.members,L(self.data.sleeping and "休眠结算" or "工作中"),self.products_text or ""))
    for index,entry in ipairs(members) do
        local y=102-(index-1)*138
        local slot=content:AddChild(Image("images/hud.xml","inv_slot.tex"))
        slot:ScaleToSize(42,42);slot:SetPosition(-397,y);slot:SetClickable(false)
        self:Label(content,tostring((self.member_page-1)*3+index),-412,y,30,28)
        self:Name(content,entry.name,-365,y+12,272,30)
        local species=STRINGS.NAMES[string.upper(entry.prefab or "")] or entry.prefab or "?"
        self:Name(content,species,-365,y-16,272,28):SetColour(unpack(MUTED))
        self:Name(content,L(STATUS[Model.Status(entry,self.data.sleeping)]),-83,y,128,28):SetColour(unpack(MUTED))
        local health,maximum=entry.health or 0,entry.maxhealth or 0
        self:Label(content,string.format(L("生命 %d/%d"),health,maximum),-418,y-46,222,28,MUTED)
        self:Line(content,-156,y-46,70,7)
        local ratio=maximum>0 and math.max(0,math.min(1,health/maximum)) or 0
        if ratio>0 then local bar=self:Line(content,-191+35*ratio,y-46,70*ratio,7);bar:SetTint(.32,.45,.29,1) end
        self:Label(content,string.format(L("背包 %d/9"),entry.bag_used or 0),-109,y-46,154,28,MUTED)
        local access=Model.CanOpenBag(entry)
        self:Button(content,L("背包"),-376,y-85,84,function() self:OpenBag(entry.id) end,"bag:"..entry.id,access,
            not access and L("休养或恢复失败时暂不可访问背包。") or nil)
        self:Button(content,L("收回"),-282,y-85,84,function() self:Send("take",entry.id) end,"take:"..entry.id,
            not entry.recovering,entry.recovering and L("满血后可收回。") or nil)
        if entry.recovering or entry.blocked or entry.failed then
            self:Name(content,L(entry.recovering and "满血恢复" or entry.failed and "记录保留，稍后重试" or "腾出空间继续生产"),
                -228,y-85,273,28):SetColour(unpack(MUTED))
        end
        self:Line(content,-187,y-113,462)
    end
    if #members==0 then self:Label(content,L("暂无入驻成员，请从右侧名册选择。"),-418,100,462,30,MUTED,80) end
    for index,entry in ipairs(candidates) do
        local y=105-(index-1)*58
        self:Name(content,entry.name,88,y+12,244,30)
        self:Label(content,entry.assigned and L("其他场地") or entry.recovering and L("休养中") or L("可入驻"),88,y-15,244,28,MUTED)
        self:Button(content,L("入驻"),390,y,84,function() self:Send("assign",entry.id) end,"assign:"..entry.id,
            Model.CanAssign(entry,self.data.count),L("每座场地最多入驻五只魔物。"))
        self:Line(content,261,y-30,346)
    end
    if #candidates==0 then self:Label(content,L("暂无可入驻成员。"),88,100,346,30,MUTED) end
    local function Pager(x,page,total,field)
        self:Label(content,string.format("%d/%d",page,total),x-48,158,68,28,MUTED)
        self:Button(content,"<",x+42,158,38,function() self[field]=self[field]-1;self:Refresh() end,field..":prev",page>1)
        self:Button(content,">",x+88,158,38,function() self[field]=self[field]+1;self:Refresh() end,field..":next",page<total)
    end
    Pager(-63,self.member_page,member_total,"member_page");Pager(325,self.candidate_page,candidate_total,"candidate_page")
    self.collect=self:Button(content,L("领取到虚空宝箱"),225,-330,238,function() self:Send("collect",0) end,"collect")
    self:Button(content,L("场地命名"),-44,-330,170,function() self:OpenName() end,"name")
    self.close=self:Button(content,L("关闭"),390,-330,84,function() TheFrontEnd:PopScreen(self) end,"close")
    self.default_focus=self.collect
    local restored=false
    for _,from in ipairs(self.buttons) do if from.enabled then
        for _,dir in ipairs({MOVE_LEFT,MOVE_RIGHT,MOVE_UP,MOVE_DOWN}) do
            local best,score
            for _,to in ipairs(self.buttons) do if to.enabled and to~=from then
                local dx,dy=to.x-from.x,to.y-from.y
                if dir==MOVE_LEFT and dx<0 or dir==MOVE_RIGHT and dx>0 or dir==MOVE_UP and dy>0 or dir==MOVE_DOWN and dy<0 then
                    local distance=dx*dx+dy*dy
                    if score==nil or distance<score then best,score=to.widget,distance end
                end
            end end
            if best~=nil then from.widget:SetFocusChangeDir(dir,best) end
        end
        if from.key==focuskey then from.widget:SetFocus();restored=true end
    end end
    if focuskey~=nil and not restored then self.default_focus:SetFocus() end
end
function Panel:OnUpdate(dt)
    self.refresh_elapsed=(self.refresh_elapsed or 0)+dt
    if self.refresh_elapsed>=2 then self.refresh_elapsed=0;self:Send("refresh",0) end
    return true
end
function Panel:OnControl(control,down)
    if Panel._base.OnControl(self,control,down) then return true end
    if not down and control==CONTROL_CANCEL then TheFrontEnd:PopScreen(self);return true end
end
return Panel
