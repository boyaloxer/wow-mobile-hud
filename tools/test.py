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
U={player={name='Black Forces',hp=3412,max=3412,mp=82,mmax=100,kind='ENERGY',level=60,class='ROGUE',person=true},target=nil}
local make=CreateFrame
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
  local t=f[name..'Container']:CreateTexture() t:SetSize(k,68) t:SetPoint('TOPLEFT',f,'TOPLEFT',18,-16) f[name..'Container'].FrameTexture=t f:Show() return f end
own('PlayerFrame',400,560,232,100,198) own('TargetFrame',700,560,232,100,194) TargetFrame:Hide()
MinimapCluster=make('Frame','MinimapCluster',UIParent) MinimapCluster:SetAllPoints(Minimap)
MinimapCluster.BorderTop=make('Frame',nil,MinimapCluster) MinimapCluster.BorderTop:SetSize(140,17) MinimapCluster.BorderTop:SetPoint('BOTTOM',Minimap,'TOP',0,-2)
MinimapZoneText=MinimapCluster:CreateFontString() MinimapZoneText:SetFont('Fonts\\FRIZQT__.TTF',12,'OUTLINE') MinimapZoneText:SetPoint('LEFT',MinimapCluster.BorderTop,'LEFT',6,0) MinimapZoneText:SetText('Wild Shore')
MinimapCompassTexture=Minimap:CreateTexture()
RIGHT=make('Frame','RIGHT',UIParent) ObjectiveTrackerFrame=make('Frame','ObjectiveTrackerFrame',RIGHT) ObjectiveTrackerFrame:SetSize(235,400) ObjectiveTrackerFrame:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-60,-260)
SECRET={} function issecretvalue(v) return HIDE and v==SECRET or false end
local function g(k) return function(u) local x=U[u] if x and HIDE and u=='target' then return SECRET end return x and x[k] end end
UnitHealth,UnitHealthMax,UnitPower,UnitPowerMax,UnitLevel=g('hp'),g('max'),g('mp'),g('mmax'),g('level')
function UnitPowerType(u) return 0,U[u] and U[u].kind end function UnitExists(u) return U[u]~=nil end function UnitName(u) return U[u] and U[u].name end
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
check(s, "your frame", "SIM.find('3,412') or SIM.find('3412')"); check(s, "with your energy", "H.frames[1].power.v==82 and H.frames[1].power.color[1]==.98 and H.frames[1].badge.t.text=='60'")
check(s, "no target, no frame", "not H.frames[2]:IsVisible()"); s.do(MOB); check(s, "a target: its name, share of health, level and color", "H.frames[2]:IsVisible() and SIM.find('Bloodsail Swashbuckler') and H.frames[2].value.text=='64%' and H.frames[2].badge.t.text=='44+' and H.frames[2].health.color[1]==.9 and not H.frames[2].power:IsShown()"); shot(s, "1-all")
s.do("U.target.hp=1000 SIM.fire('UNIT_HEALTH','target')"); check(s, "it loses health", "H.frames[2].value.text=='50%'"); s.do("target({name='Ana Bell',person=true,class='MAGE',hp=5,max=5,mp=5,mmax=5,kind='MANA',level=20,react=5,mark=8})"); check(s, "a player in the color of the class, with the mark", "H.frames[2].health.color[1]==.25 and H.frames[2].mark:IsShown() and H.frames[2].mark.icon==8 and H.frames[2].power:IsShown()")
s.do("U.target.level=-1 U.target.dead=true target(U.target)"); check(s, "level unknown, and dead", "H.frames[2].badge.t.text=='??' and H.frames[2].value.text=='Dead'")
s.do("HIDE=true target({name='Boss',hp=1,max=1,mp=1,mmax=1,level=1,react=1})"); check(s, "values the game hides reach the bar, and nothing breaks", "H.frames[2].health.v==SECRET and not H.frames[2].badge:IsShown()"); s.do("HIDE=false")
check(s, "quests: what can be handed in first, then in the game's order", "H.Quests()[1].title=='Akiris by the Bundle' and H.Quests()[2].title==\"Zanzil's Secret\" and #H.Quests()==5")
check(s, "the count stands beside what to do, however the game writes it", "H.Quests()[2].lines[1][1]==\"Zanzil's Mixture\" and H.Quests()[2].lines[1][2]=='7/12' and H.Quests()[3].lines[1][1]=='Solid Sharpening Stone' and SIM.find('Ready to turn in')"); check(s, "what is done of it isn't listed", "#H.Quests()[4].lines==1")
s.do("QUESTS[1][3][1]={'8/12 x',8,12} SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5)"); check(s, "it follows", "SIM.find('8/12')"); s.do("SIM.press('The Sharpest of Blades')"); check(s, "a click opens it", "OPENED==2")
s.do("for i=6,30 do QUESTS[i]={i,'Quest '..i,{{'0/9 Thing',0,9}}} end SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5)"); check(s, "a long list ends in time", "H.card:GetHeight()<=505 and H.card.more:IsShown()"); shot(s, "2-long"); s.do("QUESTS={} SIM.fire('QUEST_LOG_UPDATE') SIM.go(.5)"); check(s, "none: no card", "H.card:GetAlpha()==0")
# switches
s = new(); s.do(MOB + "P.Phone.OpenApp('hud') SIM.go(1)"); check(s, "its page", "SIM.find('You and your target') and SIM.find('Minimap') and SIM.find('Quests')"); shot(s, "3-page")
s.do("A.db.units=false A.db.map=false A.db.quests=false H.Apply() SIM.go(.2)"); check(s, "off: everything is the game's again", "PlayerFrame.PlayerFrameContainer:GetAlpha()==1 and not H.frames[1]:IsShown() and MinimapCluster.BorderTop:GetAlpha()==1 and select(2,MinimapZoneText:GetFont())==12 and MinimapZoneText:GetFont():find('FRIZQT') and ObjectiveTrackerFrame:GetParent()==RIGHT and ObjectiveTrackerFrame:IsVisible() and not H.card:IsShown()"); shot(s, "4-off")
s.do("SIM.combat=true A.db.units=true H.Apply()"); check(s, "nothing is touched in a fight", "not H.running.units and PlayerFrame.PlayerFrameContainer:GetAlpha()==1"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "it happens after it", "H.running.units and H.frames[1]:IsShown()")
s.do("A.db.quests=true H.Apply() P.SetEnabled(A,false) SIM.go(.2)"); check(s, "the whole app switched off", "PlayerFrame.PlayerFrameContainer:GetAlpha()==1 and ObjectiveTrackerFrame:GetParent()==RIGHT"); s.do("P.SetEnabled(A,true) SIM.go(2)"); check(s, "and on", "H.running.units and H.running.quests")
s = new("PlayerFrame.PlayerFrameContainer=nil ObjectiveTrackerFrame=nil "); s.do("P.Phone.OpenApp('hud') SIM.go(1)"); check(s, "a game without those frames: it says so and leaves the rest alone", "not H.running.units and not H.running.quests and H.running.map and SIM.find('Not in this version of the game.')")
s = new("SIM.combat=true "); check(s, "logged in during a fight", "not H.running.units"); s.do("SIM.combat=false SIM.fire('PLAYER_REGEN_ENABLED')"); check(s, "then after it", "H.running.units and H.running.quests")
print(done, "checks")
