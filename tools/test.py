# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Checks of Glass HUD, in the phone's simulated WoW. python3 tools/test.py [folder]: with a folder, screenshots go there.
It needs the phone's repository (wow-mobile) beside this one, or its place in WOWMOBILE."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
PHONE = os.environ.get("WOWMOBILE") or os.path.join(ROOT, "..", "wow-mobile")
sys.path.insert(0, os.path.join(PHONE, "tools", "sim"))
import sim
from sim import Sim
sim.PLACES["WoWMobile_HUD"] = ROOT
OUT = sys.argv[1] if len(sys.argv) > 1 else None; done = 0
def check(s, what, code="true"):
    global done
    assert s.lua.eval(code), f"FAILED: {what}   ({code})\nfault: {s.lua.eval('A.db and A.db.fault')}\n" + "\n".join(s.errors())
    assert not s.errors(), f"FAILED: {what}: Lua errors\n" + "\n".join(s.errors())
    done += 1; print("ok  ", what)
# the game's own frames, in the shape this version of the game has them, and what it knows of units and quests
WORLD = r"""WoWMobileDB={phone={welcomed=true,logins=9,minimap=false}}
U={player={name='Black',last='Forces',hp=3412,max=3412,mp=82,mmax=100,kind='ENERGY',level=60,class='ROGUE',person=true},target=nil}
local make=CreateFrame
function hooksecurefunc(o,k,fn) if type(o)=='string' then o,k,fn=_G,o,k end local was=o[k] o[k]=function(...) local r={was(...)} fn(...) return unpack(r) end end
function CreateFrame(kind,...)
  local f=make(kind=='StatusBar' and 'Frame' or kind,...)
  if kind=='StatusBar' then
    function f:SetStatusBarTexture(p) self.fill=self:CreateTexture(nil,'ARTWORK') self.fill:SetTexture(p) self.fill:SetPoint('TOPLEFT') self.fill:SetPoint('BOTTOMLEFT') end
    function f:GetStatusBarTexture() return self.fill end
    function f:SetStatusBarColor(r,g,b) self.fill:SetVertexColor(r,g,b) self.color={r,g,b} end
    local function size(s) if type(s.v)=='number' and type(s.m)=='number' then s.fill:SetWidth(math.max(.01,s:GetWidth()*s.v/math.max(1,s.m))) end end
    function f:SetMinMaxValues(_,m) self.m=m size(self) end function f:SetValue(v) self.v=v size(self) end
  end
  return f
end
local function own(name,x,y,w,h,k) local f=make('Button',name,UIParent) _G[name]=f f:SetSize(w,h) f:SetPoint('TOPLEFT',UIParent,'TOPLEFT',x,-y)
  for _,p in ipairs({'Container','Content'}) do f[name..p]=make('Frame',nil,f) f[name..p]:SetAllPoints(f) end
  local t=f[name..'Container']:CreateTexture() t:SetSize(k,68) t:SetPoint('TOPLEFT',f,'TOPLEFT',18,name=='PlayerFrame' and -16 or -18) f.Selection=make('Frame',nil,f) f.Selection:SetSize(195,69) f.Selection:SetPoint('TOPLEFT',f,'TOPLEFT',18,-16) f.Selection:Hide() f[name..'Container'].FrameTexture=t f:Show() return f end
own('PlayerFrame',400,560,232,100,198) own('TargetFrame',700,560,232,100,194) TargetFrame:Hide()
Minimap:ClearAllPoints() Minimap:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-20,-46) MinimapCluster=make('Frame','MinimapCluster',UIParent) MinimapCluster:SetAllPoints(Minimap)
MinimapCluster.BorderTop=make('Frame',nil,MinimapCluster) MinimapCluster.BorderTop:SetSize(140,17) MinimapCluster.BorderTop:SetPoint('BOTTOM',Minimap,'TOP',0,-2)
ZT=function() MinimapZoneText=MinimapCluster.ZoneTextButton:CreateFontString() MinimapZoneText:SetFont('Fonts\\FRIZQT__.TTF',12,'OUTLINE') MinimapZoneText:SetPoint('LEFT',MinimapCluster.ZoneTextButton,'LEFT',6,0) MinimapZoneText:SetText('Wild Shore') end
MinimapCompassTexture=Minimap:CreateTexture() MinimapCluster.ZoneTextButton=make('Button',nil,MinimapCluster) MinimapCluster.ZoneTextButton:SetSize(152,23) MinimapCluster.ZoneTextButton:SetPoint('BOTTOM',Minimap,'TOP',0,8) MinimapCluster.ZoneTextButton.StateTexture=MinimapCluster.ZoneTextButton:CreateTexture() MinimapCluster.ZoneTextButton.AddTexture=MinimapCluster.ZoneTextButton:CreateTexture()
MinimapCluster.Tracking=make('Frame',nil,MinimapCluster) MinimapCluster.Tracking.Button=make('Button',nil,MinimapCluster.Tracking) MinimapCluster.Tracking.Button:SetSize(23,23) MinimapCluster.Tracking.Button:SetPoint('RIGHT',MinimapCluster.ZoneTextButton,'LEFT',-2,0) MinimapCluster.Tracking.Button.StateTexture=MinimapCluster.Tracking.Button:CreateTexture()
GameTimeFrame=make('Button','GameTimeFrame',MinimapCluster) GameTimeFrame:SetSize(23,23) GameTimeFrame:SetPoint('LEFT',MinimapCluster.ZoneTextButton,'RIGHT',2,0) GameTimeFrame.StateTexture=GameTimeFrame:CreateTexture() ZT()
RIGHT=make('Frame','RIGHT',UIParent) ObjectiveTrackerFrame=make('Frame','ObjectiveTrackerFrame',RIGHT) ObjectiveTrackerFrame:SetSize(235,400) ObjectiveTrackerFrame:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-60,-260)
SECRET={} function issecretvalue(v) return HIDE and v==SECRET or false end
local function g(k) return function(u) local x=U[u] if x and HIDE and u=='target' then return SECRET end return x and x[k] end end
UnitHealth,UnitHealthMax,UnitPower,UnitPowerMax,UnitLevel=g('hp'),g('max'),g('mp'),g('mmax'),g('level')
function UnitPowerType(u) return 0,U[u] and U[u].kind end function UnitExists(u) return U[u]~=nil end function UnitName(u) if U[u] then return U[u].name,U[u].last end end
function UnitIsPlayer(u) return U[u].person or false end function UnitClass(u) return 'x',U[u] and U[u].class or 'ROGUE' end function UnitReaction(u) return U[u].react end
function UnitClassification(u) return U[u].rank or 'normal' end function UnitIsDeadOrGhost(u) return U[u].dead or false end function UnitAffectingCombat() return SIM.combat or false end
function UnitIsTapDenied(u) return U[u].tapped or false end function GetRaidTargetIndex(u) return U[u].mark end function SetRaidTargetIconTexture(t,i) t.icon=i end function SetPortraitTexture(t,u) t.unit=u t:SetTexture('Interface\\Icons\\'..(u=='player' and 'hMe' or 'hHer')) end
CurveConstants={ScaleTo100=1} function UnitHealthPercent() return 64 end function AbbreviateNumbers(v) return '?' end
RAID_CLASS_COLORS={ROGUE={r=1,g=.96,b=.41},MAGE={r=.25,g=.78,b=.92},PRIEST={r=1,g=1,b=1}}
QUESTS={{1,'Zanzil\'s Secret',{{'7/12 Zanzil\'s Mixture',7,12}}},{2,'The Sharpest of Blades',{{'Solid Sharpening Stone: 3/8',3,8}}},{3,'Akiris by the Bundle',{{'Akiris Reed: 10/10',10,10}},true},{4,'Up to Snuff',{{'15/15 Snuff',15,15},{'0/1 Dizzy\'s Eye',0,1}}},{5,'News for Fizzle',{}}}
local function q(id) for _,x in ipairs(QUESTS) do if x[1]==id then return x end end end
C_QuestLog={GetNumQuestWatches=function() return #QUESTS end,GetQuestIDForQuestWatchIndex=function(i) return QUESTS[i][1] end,GetTitleForQuestID=function(id) return q(id)[2] end,IsComplete=function(id) return q(id)[4] or false end,
  GetQuestObjectives=function(id) local o={} for i,l in ipairs(q(id)[3]) do o[i]={text=l[1],numFulfilled=l[2],numRequired=l[3],finished=l[2]>=l[3]} end return o end}
function QuestMapFrame_OpenToQuestDetails(id) OPENED=id end
NUM_CHAT_WINDOWS=1 local function word(f,t,s) local x=f:CreateFontString() x:SetFont('Fonts\\ARIALN.TTF',s,'OUTLINE') x:SetText(t) return x end
MainActionBar=make('Frame','MainActionBar',UIParent) MainActionBar:SetSize(560,45) MainActionBar:SetPoint('BOTTOM',UIParent,'BOTTOM',0,14) MainActionBar.BorderArt=MainActionBar:CreateTexture() MainActionBar.EndCaps=make('Frame',nil,MainActionBar)
for i=1,12 do local b=make('Button','ActionButton'..i,MainActionBar) _G['ActionButton'..i]=b b:SetSize(45,45) b:SetPoint('LEFT',MainActionBar,'LEFT',(i-1)*47,0)
  b.icon=b:CreateTexture(nil,'BACKGROUND') b.icon:SetAllPoints(b) if i<11 then b.icon:SetTexture('Interface\\Icons\\hT'..(i-1)) else b.icon:Hide() end b.IconMask=b:CreateMaskTexture() b.icon:AddMaskTexture(b.IconMask)
  b.NormalTexture=b:CreateTexture() b.NormalTexture:SetAllPoints(b) b.SlotBackground=b:CreateTexture(nil,'BACKGROUND') b.CheckedTexture=b:CreateTexture() b.CheckedTexture.GetAtlas=function() return 'game-checked' end b.CheckedTexture.SetAtlas=function(t,a) t.atlas=a end b.CheckedTexture:SetPoint('CENTER') b.CheckedTexture:SetShown(i==3) b.CooldownFlash=make('Frame',nil,b)
  b.cooldown=make('Frame',nil,b) b.cooldown.SetSwipeTexture=function(c,f) c.swipe=f end b.cooldown.SetSwipeColor=function() end
  b.HotKey=word(b,'s-'..i,12) b.HotKey:SetPoint('TOPRIGHT',b,'TOPRIGHT',-4,-4) end
MicroMenu=make('Frame','MicroMenu',UIParent) MicroMenu:SetSize(303,40) MicroMenu:SetPoint('LEFT',MainActionBar,'RIGHT',14,0)
for i,n in ipairs({'Character','Profession','PlayerSpells','Talent','Achievement','QuestLog','Guild','LFD','Collections','Store','Odd'}) do local b=make('Button',n..'MicroButton',MicroMenu) _G[n..'MicroButton']=b b:SetSize(27,36) b:SetPoint('LEFT',MicroMenu,'LEFT',(i-1)*27.5,0) b.GetName=function() return n..'MicroButton' end b.Background=b:CreateTexture() local t=b:CreateTexture() t:SetAllPoints(b) b.GetNormalTexture=function() return t end b.pic=t end
MainStatusTrackingBarContainer=make('Frame','MainStatusTrackingBarContainer',UIParent) MainStatusTrackingBarContainer:SetSize(840,9) MainStatusTrackingBarContainer:SetPoint('BOTTOMLEFT',MainActionBar,'TOPLEFT',0,10) do local t=MainStatusTrackingBarContainer:CreateTexture() t:SetTexture('Interface\\Buttons\\WHITE8X8') t:SetVertexColor(.1,.6,.2) t:SetPoint('TOPLEFT') t:SetSize(420,9) end
DetailsBaseFrame1=make('Frame','DetailsBaseFrame1',UIParent) DetailsBaseFrame1:SetSize(220,90) DetailsBaseFrame1:SetPoint('BOTTOMRIGHT',UIParent,'BOTTOMRIGHT',-45,60) DetailsBaseFrame1.titleBar=make('Frame',nil,DetailsBaseFrame1) DetailsBaseFrame1.titleBar:SetPoint('BOTTOMLEFT',DetailsBaseFrame1,'TOPLEFT') DetailsBaseFrame1.titleBar:SetPoint('BOTTOMRIGHT',DetailsBaseFrame1,'TOPRIGHT') DetailsBaseFrame1.titleBar:SetHeight(16) word(DetailsBaseFrame1.titleBar,'Damage Done',11):SetPoint('LEFT',DetailsBaseFrame1.titleBar,'LEFT',4,0)
DetailsBaseFrame1.SetBackdropColor=function(f,r,g,b,a) f.dark=a end DetailsBaseFrame1.dark=.7
Details={SetBackgroundAlpha=function(i) i.baseframe:SetBackdropColor(0,0,0,.7) end,SetBackgroundColor=function() end,InstanceRefreshRows=function() end} INST=setmetatable({baseframe=DetailsBaseFrame1},{__index=Details}) DetailsBaseFrame1.instance=INST
for k=1,3 do local n='DetailsBarra_1_'..k local b=make('Button',n,DetailsBaseFrame1) _G[n]=b b:SetSize(216,20) b:SetPoint('TOPLEFT',DetailsBaseFrame1,'TOPLEFT',2,-(k-1)*22-2) b.statusbar=make('Frame',nil,b) b.statusbar:SetAllPoints(b) b.textura=b.statusbar:CreateTexture() b.textura:SetTexture('Interface\\Buttons\\WHITE8X8') b.textura:SetVertexColor(.7-k*.1,.6,.2+k*.1) b.textura:SetPoint('TOPLEFT') b.textura:SetSize(216-k*20,20) b.lineText1=word(b.statusbar,k..'. Somebody',12) b.lineText1:SetPoint('LEFT',b,'LEFT',24,0) end
BuffFrame=make('Frame','BuffFrame',UIParent) BuffFrame:SetSize(150,40) BuffFrame:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-200,-12) BuffFrame.auraFrames={}
for i=1,4 do local b=make('Button',nil,BuffFrame) b:SetSize(30,40) b:SetPoint('RIGHT',BuffFrame,'RIGHT',-(i-1)*36,0) b.Icon=b:CreateTexture() b.Icon:SetTexture('Interface\\Icons\\hF'..(i-1)) b.Icon:SetSize(30,30) b.Icon:SetPoint('TOP') b.Duration=word(b,'24 m',10) b.Duration:SetPoint('TOP',b.Icon,'BOTTOM',0,-2) BuffFrame.auraFrames[i]=b end
ChatFrame1=make('Frame','ChatFrame1',UIParent) ChatFrame1.GetObjectType=function() return 'ScrollingMessageFrame' end ChatFrame1:SetSize(300,130) ChatFrame1:SetPoint('BOTTOMLEFT',UIParent,'BOTTOMLEFT',26,40) ChatFrame1Background=ChatFrame1:CreateTexture() ChatFrame1Background:SetAllPoints(ChatFrame1)
ChatFrame1.lines={} ChatFrame1.FontStringContainer=make('Frame',nil,ChatFrame1) ChatFrame1.ScrollBar=make('Frame',nil,ChatFrame1) ChatFrame1.GetFont=function() return 'Fonts\\ARIALN.TTF',14,'' end
function ChatFrame1:AddMessage(t,r,g,b) self.lines[#self.lines+1]={t,r or 1,g or 1,b or 1} end function ChatFrame1:GetNumMessages() return #self.lines end function ChatFrame1:GetMessageInfo(i) return unpack(self.lines[i]) end function ChatFrame1:Clear() self.lines={} end
for i=1,30 do ChatFrame1:AddMessage(i%3==0 and 'A longer message number '..i..' that somebody wrote about nothing much at all, so that it takes more than one line to read' or 'You receive loot: number '..i,i%3==0 and 1 or .1,i%3==0 and 1 or .8,.2) end
ChatFrameMenuButton=make('Button','ChatFrameMenuButton',UIParent) ChatFrameMenuButton:SetSize(24,24) ChatFrameMenuButton:SetPoint('BOTTOMRIGHT',ChatFrame1,'BOTTOMLEFT',-14,10)
ChatFrame1Tab=make('Button','ChatFrame1Tab',UIParent) ChatFrame1Tab:SetSize(60,20) ChatFrame1Tab.Left=ChatFrame1Tab:CreateTexture() ChatFrame1Tab.Text=word(ChatFrame1Tab,'General',11)
ChatFrame1EditBox=make('EditBox','ChatFrame1EditBox',ChatFrame1) ChatFrame1EditBox:SetSize(300,30) ChatFrame1EditBox:SetPoint('TOPLEFT',ChatFrame1,'BOTTOMLEFT',0,-2) ChatFrame1EditBoxLeft=ChatFrame1EditBox:CreateTexture()
function gone(t) return H.blanks[t]~=nil and H.blanks[t].on==true and t.mask==H.blanks[t].mask end
function target(t) U.target=t TargetFrame:SetShown(t~=nil) SIM.fire('PLAYER_TARGET_CHANGED') end
"""
AD = ("WoWMobile", "WoWMobile_HUD")
class S(Sim):
    def load(self, addon): # the addon's own table is what the checks look into
        if addon != "WoWMobile_HUD": return super().load(addon)
        run = self.lua.eval("function(src, name, addon, ns) assert(loadstring(src, name))(addon, ns) end"); H = self.lua.globals().H = self.lua.table()
        for f in [l.strip() for l in open(f"{ROOT}/{addon}.toc")]:
            if f.endswith(".lua"): run(open(f"{ROOT}/{f}", encoding="utf8").read(), f"@{addon}/{f}", addon, H)
        self.lua.execute(f"SIM.fire('ADDON_LOADED', '{addon}')")
def new(more="", go="SIM.go(3)"): s = S(saved=WORLD + more, addons=AD); s.do("A=P.apps.hud " + go); return s
def shot(s, n):
    if OUT: s.shot(n, OUT, crop=False)
MOB = "target({name='Bloodsail Swashbuckler',hp=1280,max=2000,mp=0,mmax=0,kind='MANA',level=44,react=2,rank='elite'}) "

s = new(); check(s, "all three are on by themselves", "H.running.units and H.running.map and H.running.quests and not A.db.fault")
check(s, "the game's artwork is invisible, its frames are where they were", "PlayerFrame.PlayerFrameContainer:GetAlpha()==0 and PlayerFrame.PlayerFrameContent:GetAlpha()==0 and PlayerFrame:IsVisible() and MinimapCluster.BorderTop:GetAlpha()==0 and not ObjectiveTrackerFrame:IsVisible()")
check(s, "your frame", "SIM.find('Black Forces') and (SIM.find('3,412') or SIM.find('3412'))"); check(s, "with your energy", "H.frames[1].power.v==82 and H.frames[1].power.color[1]==.98 and H.frames[1].badge.t.text=='60'")
check(s, "no target, no frame", "not H.frames[2]:IsVisible()"); s.do(MOB); check(s, "a target: its name, share of health, level and color", "H.frames[2]:IsVisible() and SIM.find('Bloodsail Swashbuckler') and H.frames[2].value.text=='64%' and H.frames[2].badge.t.text=='44+' and H.frames[2].health.color[1]==.9 and not H.frames[2].power:IsShown()"); shot(s, "1-all")
s.do("U.target.hp=1000 SIM.fire('UNIT_HEALTH','target')"); check(s, "it loses health", "H.frames[2].value.text=='50%'"); s.do("target({name='Ana Bell',person=true,class='MAGE',hp=5,max=5,mp=5,mmax=5,kind='MANA',level=20,react=5,mark=8})"); check(s, "a player in the color of the class, with the mark", "H.frames[2].health.color[1]==.25 and H.frames[2].mark:IsShown() and H.frames[2].mark.icon==8 and H.frames[2].power:IsShown()")
s.do("U.target.level=-1 U.target.dead=true target(U.target)"); check(s, "level unknown, and dead", "H.frames[2].badge.t.text=='??' and H.frames[2].value.text=='Dead'")
s.do("HIDE=true target({name='Boss',hp=1,max=1,mp=1,mmax=1,level=1,react=1})"); check(s, "values the game hides reach the bar, and nothing breaks", "H.frames[2].health.v==SECRET and not H.frames[2].badge:IsShown()"); s.do("HIDE=false")
check(s, "quests: what can be handed in first, then in the game's order", "H.Quests()[1].title=='Akiris by the Bundle' and H.Quests()[2].title==\"Zanzil's Secret\" and #H.Quests()==5")
check(s, "the count stands beside what to do, however the game writes it", "H.Quests()[2].lines[1][1]==\"Zanzil's Mixture\" and H.Quests()[2].lines[1][2]=='7/12' and H.Quests()[3].lines[1][1]=='Solid Sharpening Stone' and SIM.find('Ready to turn in')"); check(s, "what is done of it isn't listed", "#H.Quests()[4].lines==1")
s.do("QUESTS[1][3][1]={'8/12 x',8,12} SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5)"); check(s, "it follows", "SIM.find('8/12')"); s.do("SIM.press('The Sharpest of Blades')"); check(s, "a click opens it", "OPENED==2")
s.do("ObjectiveTrackerFrame:SetParent(RIGHT)"); check(s, "the game takes its list back: it is put away again", "not ObjectiveTrackerFrame:IsVisible()"); s.do("SIM.combat=true ObjectiveTrackerFrame:SetParent(RIGHT) ObjectiveTrackerFrame:SetAlpha(1)"); check(s, "in a fight it is only invisible", "ObjectiveTrackerFrame:IsVisible() and ObjectiveTrackerFrame:GetAlpha()==0"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "and gone after it", "not ObjectiveTrackerFrame:IsVisible()")
s.do("QUESTS[4][4]=true QUESTS[5][4]=true SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5)"); check(s, "many ready ones take one place, and the number is that of all", "H.Quests()[1].many and SIM.find('3 ready to turn in') and SIM.find('Akiris by the Bundle, Up to Snuff, News for Fizzle') and H.card.count.text=='5' and #H.Quests()==3")
s.do("for i=6,30 do QUESTS[i]={i,'Quest '..i,{{'0/9 Thing',0,9}}} end SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5)"); check(s, "a long list ends in time", "H.card:GetHeight()<=535 and H.card.more:IsShown() and H.card.left>0"); s.do("for i=1,40 do SIM.run(H.card,'OnMouseWheel',-1) end"); check(s, "the wheel brings the rest", "H.card.from>0 and H.card.left<=0 and SIM.find('Quest 30') and SIM.find('Scroll up for the first ones')"); s.do("for i=1,40 do SIM.run(H.card,'OnMouseWheel',1) end"); check(s, "and back", "H.card.from==0"); shot(s, "2-long"); s.do("QUESTS={} SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5)"); check(s, "none: no card", "H.card:GetAlpha()==0")
# bars, buffs, chat
s = new(); check(s, "the bars: the metal gone, the icon cut round, the button still the game's", "H.running.bars and H.running.damage and gone(ActionButton1.NormalTexture) and ActionButton1.icon.mask==H.skins[ActionButton1].mask and MainActionBar.BorderArt:GetAlpha()==0 and ActionButton1:IsVisible() and H.panes.bars[1]:IsShown()")
check(s, "nothing of ours is written into a button", "(function() for k in pairs(ActionButton1) do if tostring(k):lower():find('glass') or tostring(k)=='edge' then return false end end return true end)()")
check(s, "buffs and chat", "H.running.buffs and H.running.chat and H.skins[BuffFrame.auraFrames[2]].on and not ChatFrame1Background:IsVisible() and gone(ChatFrame1Tab.Left)")
s.do(MOB + "SIM.go(.2)"); shot(s, "5-everything")
s.do("SIM.combat=true MainActionBar.BorderArt:SetAlpha(1) SIM.fire('UPDATE_BONUS_ACTIONBAR') SIM.go(1)"); check(s, "in a fight the bars are left alone", "MainActionBar.BorderArt:GetAlpha()==1"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "and put right after it", "MainActionBar.BorderArt:GetAlpha()==0")
s.do("for _,k in ipairs({'bars','buffs','chat'}) do A.db[k]=false end H.Apply()"); check(s, "off: as the game had them", "not gone(ActionButton1.NormalTexture) and ActionButton1.icon.mask==ActionButton1.IconMask and not H.panes.bars[1]:IsShown() and ChatFrame1Background:IsVisible() and not gone(ChatFrame1Tab.Left)")
s = new(); s.do(MOB); check(s, "both fill the box of Edit Mode, so they are level", "(function() for i,f in ipairs({PlayerFrame,TargetFrame}) do local a,b={f.Selection:Rect()},{H.frames[i]:Rect()} for k=1,4 do if math.abs(a[k]-b[k])>.01 then return false end end end return true end)()")
check(s, "the keys keep the game's letters, which have the dot for the range", "ActionButton1.HotKey:GetFont():find('ARIALN')")
s = new(); C = "H.views[ChatFrame1]"
check(s, "what is chosen, and the cooldown, in the shape of our icons", "ActionButton3.CheckedTexture.file:find('glow') and ActionButton1.cooldown.swipe:find('tile_mask') and ActionButton1.CooldownFlash:GetAlpha()==0")
check(s, "the menu: a symbol for those we know, the others keep their picture", "gone(CharacterMicroButton.pic) and not gone(OddMicroButton.pic) and gone(CharacterMicroButton.Background)")
check(s, "the map's bar and buttons", "(gone(MinimapCluster.ZoneTextButton.StateTexture) or MinimapCluster.ZoneTextButton.StateTexture:GetAlpha()==0) and H.drops[GameTimeFrame]:IsShown() and H.drops[MinimapCluster.Tracking.Button]:IsShown()")
check(s, "Details: no dark box, also when it paints it anew", "H.running.damage and DetailsBaseFrame1.dark==0"); s.do("INST:SetBackgroundAlpha()"); check(s, "again", "DetailsBaseFrame1.dark==0 and DetailsBarra_1_1.textura.mask")
check(s, "the chat: the newest lines of the game's window, whose own are unseen", f"#{C}.list==30 and ChatFrame1.FontStringContainer:GetAlpha()==0 and not ChatFrame1.ScrollBar:IsVisible() and SIM.find('A longer message number 30 that somebody wrote about nothing much at all, so that it takes more than one line to read')")
WHOLE = f"(function() local v={C} local y=0 local ok=false for i=#v.list,1,-1 do for k=0,v.list[i].n do if math.abs(y+k*v.line-(v.at+v.clip:GetHeight()+1.5))<.6 then ok=true end end y=y+v.list[i].h end return ok end)()"
check(s, "it ends above with a whole line", WHOLE); s.do(f"SIM.run({C},'OnMouseWheel',1) SIM.go(.05)"); check(s, "the wheel: on its way, not there at once", f"{C}.at>0 and {C}.at<{C}.to"); s.do("SIM.go(1)"); check(s, "it comes to rest, again with whole lines", f"{C}.at=={C}.to and {C}.to>30 and {C}.to<90 and " + WHOLE); shot(s, "6-chat")
s.do("ChatFrame1:AddMessage('Something new',1,1,1) SIM.go(.6)"); check(s, "what comes meanwhile moves nothing, and is counted", f"{C}.new==1 and {C}.down:IsShown() and {C}.down.t.text=='1 new' and not SIM.find('Something new')"); s.do(f"SIM.click({C}.down) SIM.go(1.5)"); check(s, "one click to the newest", f"{C}.at==0 and not {C}.down:IsShown() and SIM.find('Something new')")
s.do("ChatFrame1:AddMessage('Next',1,1,1) SIM.go(.03)"); check(s, "a new line glides in", f"{C}.at>0"); s.do("SIM.go(1)"); check(s, "and is there", f"{C}.at==0 and SIM.find('Next')"); s.do(f"for i=1,60 do SIM.run({C},'OnMouseWheel',1) end SIM.go(2)"); check(s, "up to the first and no further", f"{C}.at<={C}.all-{C}.high+1 and SIM.find('You receive loot: number 1')")
s.do("local st=getmetatable(H.views[ChatFrame1].ruler).__index local was=st.SetText st.SetText=function(f,x) if x==SECRET then x='hidden words' f.hid=true else f.hid=nil end was(f,x) end local h=st.GetStringHeight st.GetStringHeight=function(f) if f.hid then return SECRET end return h(f) end HIDE=true SIM.run(H.views[ChatFrame1],'OnMouseWheel',-1) for i=1,60 do SIM.run(H.views[ChatFrame1],'OnMouseWheel',-1) end ChatFrame1:AddMessage(SECRET) SIM.go(1.5) HIDE=false"); check(s, "a line the game hides from addons is shown all the same", "SIM.find('hidden words')")
s.do("ChatFrame1:Clear() SIM.go(.5)"); check(s, "cleared", f"#{C}.list==0"); s.do("for i=1,400 do ChatFrame1:AddMessage('m'..i) end SIM.go(1)"); check(s, "it doesn't grow without end", f"#{C}.list==250 and SIM.find('m400')")
s.do("A.db.chat=false H.Apply()"); check(s, "off: the game's own again", f"not {C}:IsShown() and ChatFrame1.FontStringContainer:GetAlpha()==1 and ChatFrame1.ScrollBar:IsVisible()"); s.do("ChatFrame1:AddMessage('unseen') A.db.chat=true H.Apply()"); check(s, "and back, with what came meanwhile", "SIM.find('unseen')")
# the quests small, closed, and so after a /reload
s = new(); s.do("SIM.click(H.card.fold)"); check(s, "small: only the title and how many", "H.QuestView()=='small' and H.card:GetHeight()==38 and H.card.count.text=='5' and not SIM.find('Akiris by the Bundle')"); shot(s, "7-small"); s.do("SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5)"); check(s, "it stays small when something changes", "H.card:GetHeight()==38")
s.do("SIM.click(H.card.shut)"); check(s, "closed", "not H.card:IsShown() and not ObjectiveTrackerFrame:IsVisible()"); s.do("SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5) H.parts.quests.refresh()"); check(s, "and it stays closed", "not H.card:IsShown() and A.db.view=='closed'")
s2 = new("WoWMobileDB.apps={hud={view='closed'}} "); check(s2, "also after a /reload", "H.running.quests and H.card and not H.card:IsShown()"); s2.do("SlashCmdList.WOWMOBILEHUD('')"); check(s2, "/hud brings it back", "H.card:IsShown() and SIM.find('Akiris by the Bundle')")
s2.do("H.QuestView('closed') P.Phone.OpenApp('hud') SIM.go(1) SIM.press('Show the quests')"); check(s2, "the phone too", "H.QuestView()=='open'")
# switches
s = new(); s.do(MOB + "P.Phone.OpenApp('hud') SIM.go(1)"); check(s, "its page", "SIM.find('You and your target') and SIM.find('Minimap') and SIM.find('Quests')"); shot(s, "3-page")
s.do("A.db.units=false A.db.map=false A.db.quests=false H.Apply() SIM.go(.2)"); check(s, "off: everything is the game's again", "PlayerFrame.PlayerFrameContainer:GetAlpha()==1 and not H.frames[1]:IsShown() and MinimapCluster.BorderTop:GetAlpha()==1 and select(2,MinimapZoneText:GetFont())==12 and MinimapZoneText:GetFont():find('FRIZQT') and ObjectiveTrackerFrame:GetParent()==RIGHT and ObjectiveTrackerFrame:IsVisible() and not H.card:IsShown()"); shot(s, "4-off")
s.do("SIM.combat=true A.db.units=true H.Apply()"); check(s, "nothing is touched in a fight", "not H.running.units and PlayerFrame.PlayerFrameContainer:GetAlpha()==1"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "it happens after it", "H.running.units and H.frames[1]:IsShown()")
s.do("A.db.quests=true H.Apply() P.SetEnabled(A,false) SIM.go(.2)"); check(s, "the whole app switched off", "PlayerFrame.PlayerFrameContainer:GetAlpha()==1 and ObjectiveTrackerFrame:GetParent()==RIGHT"); s.do("P.SetEnabled(A,true) SIM.go(2)"); check(s, "and on", "H.running.units and H.running.quests")
s = new("PlayerFrame.PlayerFrameContainer=nil ObjectiveTrackerFrame=nil "); s.do("P.Phone.OpenApp('hud') SIM.go(1)"); check(s, "a game without those frames: it says so and leaves the rest alone", "not H.running.units and not H.running.quests and H.running.map and SIM.find('Not in this version of the game.')")
s = new("SIM.combat=true "); check(s, "logged in during a fight", "not H.running.units"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "then after it", "H.running.units and H.running.quests")
s = new(go="SIM.go(12)"); check(s, "it writes down how the game's frames are built, without texts", "#A.db.look>20 and A.db.lookAt==A.version and table.concat(A.db.look,'|'):find('BorderTop') and not table.concat(A.db.look,'|'):find('Wild Shore')")
# everything where the game puts it by itself, on a screen of 1920 x 1080: nothing may lie over anything else
REAL = r"""SIM.w,SIM.h=1919,1080 local function at(f,x,y,w,h) f:ClearAllPoints() f:SetPoint('TOPLEFT',UIParent,'TOPLEFT',x,-y) if w then f:SetSize(w,h) end end local make=CreateFrame
at(MainActionBar,358,1032,562,45) MainActionBar.ActionBarPageNumber=make('Frame',nil,MainActionBar) at(MainActionBar.ActionBarPageNumber,340,1036,10,36)
local function bar(name,btn,x,y,down) local f=make('Frame',name,UIParent) _G[name]=f at(f,x,y,down and 45 or 562,down and 562 or 45) for i=1,12 do local b=make('Button',btn..i,f) _G[btn..i]=b b:SetSize(43,43) b:SetPoint('TOPLEFT',f,'TOPLEFT',down and 0 or (i-1)*47.2,down and -(i-1)*47.2 or 0) b.icon=b:CreateTexture() b.icon:SetAllPoints(b) b.icon:SetTexture('Interface\\Icons\\hT'..(i%10)) end end
bar('MultiBarBottomLeft','MultiBarBottomLeftButton',382,948) bar('MultiBarBottomRight','MultiBarBottomRightButton',966,948) bar('MultiBarRight','MultiBarRightButton',1871,335,true)
at(MicroMenu,924,1036,302,40) at(MainStatusTrackingBarContainer,358,1010,1192,17) SecondaryStatusTrackingBarContainer=make('Frame','SecondaryStatusTrackingBarContainer',UIParent) at(SecondaryStatusTrackingBarContainer,358,993,1192,17)
BagsBar=make('Frame','BagsBar',UIParent) at(BagsBar,1235,1032,315,45) for i,n in ipairs({'KeyRingButton','CharacterReagentBag0Slot','CharacterBag3Slot','CharacterBag2Slot','CharacterBag1Slot','CharacterBag0Slot','MainMenuBarBackpackButton'}) do local b=make('Button',n,BagsBar) _G[n]=b b:SetSize(45,45) b:SetPoint('LEFT',BagsBar,'LEFT',(i-1)*45,0) b.icon=b:CreateTexture() b.icon:SetAllPoints(b) b.icon:SetTexture('Interface\\Icons\\hF'..(i%4)) end
at(ChatFrame1,36,815,428,120) at(ChatFrame1Tab,38,790,64,22) ChatFrame1Tab.Text:SetPoint('CENTER') ChatFrame1Tab.Text:SetText('General') ChatFrame1Tab.GetID=function() return 1 end at(ChatFrame1EditBox,35,940,445,25) at(ChatFrameMenuButton,-1,905,32,32) ChatFrameChannelButton=make('Button','ChatFrameChannelButton',UIParent) at(ChatFrameChannelButton,1,812,27,26)
at(DetailsBaseFrame1,1597,921,310,158) at(Minimap,1723,85,140,140)
"""
s = new(REAL); s.do(MOB); check(s, "bars, menu, bags and experience are one dock", "#H.panes.bars==2 and H.panes.bars[1]:IsShown() and H.panes.bars[2]:IsShown()")
check(s, "it goes on below the screen, and the column at the side beyond its edge", "(function() local d,c=H.panes.bars[1],H.panes.bars[2] if d:GetWidth()<c:GetWidth() then d,c=c,d end return d:GetBottom()<0 and d:GetLeft()<=335 and d:GetRight()>=1550 and c:GetRight()>1919 end)()")
check(s, "no two panes of glass meet", r"""(function() local l={} for _,p in ipairs(H.panes.bars) do l[#l+1]=p end for _,f in ipairs(SIM.all) do if (f.parent==ChatFrame1 or f.parent==DetailsBaseFrame1) and f:IsVisible() and f~=H.views[ChatFrame1] and f.kind=='Frame' and f:GetWidth()>300 and f~=DetailsBaseFrame1.titleBar and f~=ChatFrame1.FontStringContainer then l[#l+1]=f end end
for d in pairs(H.drops) do l[#l+1]=H.drops[d] end assert(#l>=6,#l) for i=1,#l do for k=i+1,#l do local a,b,c,d=l[i]:Rect() local e,f,g,h=l[k]:Rect() if a<g and e<c and b<h and f<d then error(('%d and %d: %d %d %d %d / %d %d %d %d'):format(i,k,a,b,c,d,e,f,g,h)) end end end return true end)()""")
s.do("for _,b in ipairs({CharacterMicroButton,GuildMicroButton}) do b.pic:SetAlpha(1) SIM.run(b,'OnEnter') end"); check(s, "the mouse over the menu: the game shows its pictures again, and none is seen", "gone(CharacterMicroButton.pic) and gone(GuildMicroButton.pic)"); s.do("SIM.run(CharacterMicroButton,'OnLeave') SIM.run(GuildMicroButton,'OnLeave')")
shot(s, "8-places"); check(s, "the tab's whole name", "SIM.find('General') and ChatFrame1Tab.Text:GetAlpha()==0")
s.do("SIM.run(ChatFrame1EditBox,'OnEditFocusGained') SIM.go(.2)"); check(s, "typing: inside the glass, and the lines make room", "ChatFrame1EditBox:GetTop()<=H.views[ChatFrame1].clip:GetBottom() and ChatFrame1EditBox:GetBottom()>1080-943"); shot(s, "9-typing"); s.do("SIM.run(ChatFrame1EditBox,'OnEditFocusLost') SIM.go(.2)"); check(s, "and come back", "math.abs(H.views[ChatFrame1].clip:GetBottom()-ChatFrame1:GetBottom()-4)<.1")
s.do("MultiBarBottomLeft:Hide() MultiBarBottomRight:Hide() SIM.go(1.2)"); check(s, "bars that go take their glass along", "(function() for _,p in ipairs(H.panes.bars) do if p:IsShown() and p:GetWidth()>500 then return p:GetTop()<1080-985 end end end)()")
s.do("A.db.chat=false A.db.bars=false H.Apply()"); check(s, "off: the box to type in is back in its place, the menu has its pictures", "math.abs(ChatFrame1EditBox:GetTop()-140)<.1 and not gone(CharacterMicroButton.pic) and ChatFrame1Tab.Text:GetAlpha()==1")
print(done, "checks")
