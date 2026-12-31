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
MinimapCluster=make('Frame','MinimapCluster',UIParent) MinimapCluster:SetAllPoints(Minimap)
MinimapCluster.BorderTop=make('Frame',nil,MinimapCluster) MinimapCluster.BorderTop:SetSize(140,17) MinimapCluster.BorderTop:SetPoint('BOTTOM',Minimap,'TOP',0,-2)
MinimapZoneText=MinimapCluster:CreateFontString() MinimapZoneText:SetFont('Fonts\\FRIZQT__.TTF',12,'OUTLINE') MinimapZoneText:SetPoint('LEFT',MinimapCluster.BorderTop,'LEFT',6,0) MinimapZoneText:SetText('Wild Shore')
MinimapCompassTexture=Minimap:CreateTexture()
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
  b.NormalTexture=b:CreateTexture() b.NormalTexture:SetAllPoints(b) b.SlotBackground=b:CreateTexture(nil,'BACKGROUND') b.HotKey=word(b,'s-'..i,12) b.HotKey:SetPoint('TOPRIGHT',b,'TOPRIGHT',-4,-4) end
BuffFrame=make('Frame','BuffFrame',UIParent) BuffFrame:SetSize(150,40) BuffFrame:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-200,-12) BuffFrame.auraFrames={}
for i=1,4 do local b=make('Button',nil,BuffFrame) b:SetSize(30,40) b:SetPoint('RIGHT',BuffFrame,'RIGHT',-(i-1)*36,0) b.Icon=b:CreateTexture() b.Icon:SetTexture('Interface\\Icons\\hF'..(i-1)) b.Icon:SetSize(30,30) b.Icon:SetPoint('TOP') b.Duration=word(b,'24 m',10) b.Duration:SetPoint('TOP',b.Icon,'BOTTOM',0,-2) BuffFrame.auraFrames[i]=b end
ChatFrame1=make('Frame','ChatFrame1',UIParent) ChatFrame1.GetObjectType=function() return 'ScrollingMessageFrame' end ChatFrame1:SetSize(300,130) ChatFrame1:SetPoint('BOTTOMLEFT',UIParent,'BOTTOMLEFT',26,40) ChatFrame1Background=ChatFrame1:CreateTexture() ChatFrame1Background:SetAllPoints(ChatFrame1)
for i,t in ipairs({'You receive loot: [Red Wolf Meat]','Quest accepted: Zanzil\'s Secret','Welcome to Booty Bay'}) do word(ChatFrame1,t,14):SetPoint('BOTTOMLEFT',ChatFrame1,'BOTTOMLEFT',2,(3-i)*18+4) end
ChatFrame1Tab=make('Button','ChatFrame1Tab',UIParent) ChatFrame1Tab:SetSize(60,20) ChatFrame1Tab.Left=ChatFrame1Tab:CreateTexture() ChatFrame1Tab.Text=word(ChatFrame1Tab,'General',11)
ChatFrame1EditBox=make('EditBox','ChatFrame1EditBox',ChatFrame1) ChatFrame1EditBox:SetSize(300,30) ChatFrame1EditBox:SetPoint('TOPLEFT',ChatFrame1,'BOTTOMLEFT',0,-2) ChatFrame1EditBoxLeft=ChatFrame1EditBox:CreateTexture()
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
s = new(); check(s, "the bars: the metal gone, the icon cut round, the button still the game's", "H.running.bars and ActionButton1.NormalTexture:GetAlpha()==0 and ActionButton1.icon.mask==H.skins[ActionButton1].mask and MainActionBar.BorderArt:GetAlpha()==0 and ActionButton1:IsVisible() and H.panes.MainActionBar:IsShown()")
check(s, "nothing of ours is written into a button", "(function() for k in pairs(ActionButton1) do if tostring(k):lower():find('glass') or tostring(k)=='edge' then return false end end return true end)()")
check(s, "buffs and chat", "H.running.buffs and H.running.chat and H.skins[BuffFrame.auraFrames[2]].on and not ChatFrame1Background:IsVisible() and ChatFrame1Tab.Left:GetAlpha()==0")
s.do(MOB + "SIM.go(.2)"); shot(s, "5-everything")
s.do("SIM.combat=true ActionButton1.NormalTexture:SetAlpha(1) SIM.fire('UPDATE_BONUS_ACTIONBAR') SIM.go(1)"); check(s, "in a fight the bars are left alone", "ActionButton1.NormalTexture:GetAlpha()==1"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "and put right after it", "ActionButton1.NormalTexture:GetAlpha()==0")
s.do("for _,k in ipairs({'bars','buffs','chat'}) do A.db[k]=false end H.Apply()"); check(s, "off: as the game had them", "ActionButton1.NormalTexture:GetAlpha()==1 and ActionButton1.icon.mask==ActionButton1.IconMask and not H.panes.MainActionBar:IsShown() and ChatFrame1Background:IsVisible() and ChatFrame1Tab.Left:GetAlpha()==1")
s = new(); s.do(MOB); check(s, "both fill the box of Edit Mode, so they are level", "(function() for i,f in ipairs({PlayerFrame,TargetFrame}) do local a,b={f.Selection:Rect()},{H.frames[i]:Rect()} for k=1,4 do if math.abs(a[k]-b[k])>.01 then return false end end end return true end)()")
check(s, "the keys keep the game's letters, which have the dot for the range", "ActionButton1.HotKey:GetFont():find('ARIALN')")
# switches
s = new(); s.do(MOB + "P.Phone.OpenApp('hud') SIM.go(1)"); check(s, "its page", "SIM.find('You and your target') and SIM.find('Minimap') and SIM.find('Quests')"); shot(s, "3-page")
s.do("A.db.units=false A.db.map=false A.db.quests=false H.Apply() SIM.go(.2)"); check(s, "off: everything is the game's again", "PlayerFrame.PlayerFrameContainer:GetAlpha()==1 and not H.frames[1]:IsShown() and MinimapCluster.BorderTop:GetAlpha()==1 and select(2,MinimapZoneText:GetFont())==12 and MinimapZoneText:GetFont():find('FRIZQT') and ObjectiveTrackerFrame:GetParent()==RIGHT and ObjectiveTrackerFrame:IsVisible() and not H.card:IsShown()"); shot(s, "4-off")
s.do("SIM.combat=true A.db.units=true H.Apply()"); check(s, "nothing is touched in a fight", "not H.running.units and PlayerFrame.PlayerFrameContainer:GetAlpha()==1"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "it happens after it", "H.running.units and H.frames[1]:IsShown()")
s.do("A.db.quests=true H.Apply() P.SetEnabled(A,false) SIM.go(.2)"); check(s, "the whole app switched off", "PlayerFrame.PlayerFrameContainer:GetAlpha()==1 and ObjectiveTrackerFrame:GetParent()==RIGHT"); s.do("P.SetEnabled(A,true) SIM.go(2)"); check(s, "and on", "H.running.units and H.running.quests")
s = new("PlayerFrame.PlayerFrameContainer=nil ObjectiveTrackerFrame=nil "); s.do("P.Phone.OpenApp('hud') SIM.go(1)"); check(s, "a game without those frames: it says so and leaves the rest alone", "not H.running.units and not H.running.quests and H.running.map and SIM.find('Not in this version of the game.')")
s = new("SIM.combat=true "); check(s, "logged in during a fight", "not H.running.units"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "then after it", "H.running.units and H.running.quests")
s = new(go="SIM.go(12)"); check(s, "it writes down how the game's frames are built, without texts", "#A.db.look>20 and A.db.lookAt==A.version and table.concat(A.db.look,'|'):find('BorderTop') and not table.concat(A.db.look,'|'):find('Wild Shore')")
print(done, "checks")
