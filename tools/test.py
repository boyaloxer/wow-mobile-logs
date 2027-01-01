# Copyright (C) 2026 boyaloxer
# SPDX-License-Identifier: GPL-2.0-only
"""Checks of Logs, in the phone's simulated WoW. python3 tools/test.py [folder]: with a folder, screenshots go there.
It needs the phone's repository (wow-mobile) beside this one, or its place in WOWMOBILE."""
import os, sys, tempfile, time as T
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
PHONE = os.environ.get("WOWMOBILE") or os.path.join(ROOT, "..", "wow-mobile")
sys.path.insert(0, os.path.join(PHONE, "tools", "sim"))
import sim
from sim import Sim
from PIL import Image, ImageDraw
ICONS = tempfile.mkdtemp(); os.makedirs(ICONS + "/Icons") # one stand-in for all: the game's own pictures aren't here
i = Image.new("RGBA", (64, 64), "#8d1f1c"); ImageDraw.Draw(i).polygon([(14, 52), (46, 10), (54, 18), (22, 58)], fill="#f4e6c8"); i.save(f"{ICONS}/Icons/INV_Misc_QuestionMark.tga")
sim.PLACES.update({"WoWMobile_Logs": ROOT, "Interface": ICONS})
OUT = sys.argv[1] if len(sys.argv) > 1 else None; done = 0; CUT = set()
def shot(s, n):
    for w in s.lua.eval("(function() local o={} for _,f in ipairs(SIM.all) do if f:IsVisible() then for _,r in ipairs(f.regions) do if r.kind=='FontString' and r.shown then r.cut=nil r:Lines() if r.cut then o[#o+1]=r.text end end end end end return o end)()").values(): CUT.add((n, w))
    if OUT: s.shot(n, OUT)
def check(s, what, code=None):
    global done
    if code is not None: assert s.lua.eval(code), f"FAILED: {what}   ({code})\n" + "\n".join(s.errors())
    assert not s.errors(), f"FAILED: {what}: Lua errors\n" + "\n".join(s.errors())
    done += 1; print("ok  ", what)
AD = ("WoWMobile", "WoWMobile_Logs"); ON = "WoWMobileDB={phone={welcomed=true,logins=9}%s} IsShiftKeyDown=function() return SIM.sh end IsControlKeyDown=function() return SIM.ct end "
s = Sim(saved=ON % "", addons=AD); s.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs"); check(s, "with nothing from the dock it says so", "SIM.find('Nothing here yet')"); shot(s, "0-empty")
s.do("SIM.press('You') SIM.go(.6)"); check(s, "it knows who plays, without the dock", "SIM.find('Jaina') and SIM.find('Get it')"); s.do("SIM.press('Your guild') SIM.go(.6)"); check(s, "no guild yet", "A:CurrentScreen()=='mine'")

# invented people, in the shape of the real thing
now = int(T.time()); names = ["Ana Bell", "Bo Crow", "Cy Dune", "Éloi Fay", "전사 하나", "黑暗之刃"]; cls = ["Rogue", "Mage", "Warrior", "Priest", "Hunter", "Warlock"]
DATA = """SIM.name={'Ana','Bell'} WoWMobile_LogsData={v=3,at=%d,me='ana bell@pvp-us',abilities={[1]={'Melee','x'},[10]={'Stab','a'},[11]={'Poison','b'},[12]={'Odd','../bad'},[20]={'Roar','c'},[21]={'Bite','d'},[30]={'Haste','e'},[31]={'Haste','e'},[32]={'Blessing','f'}},
zones={{id=1,name='Barrow',bosses={{101,'First'},{102,'Second'}}},{id=2,name='Summit',bosses={{201,'Big Boss'},{202,'Other Boss'}}}},
rankings={['201:dps']={%s},['201:speed']={{g='Quick Ones',gid=9,server='PvP',region='EU',s=80,t=%d,deaths=1,code='Z',f=1}}},
characters={['ana bell@pvp-us']={name='Ana Bell',class='Rogue',spec='Combat',server='PvP',region='us',g='Oak',gid=5,zones={[2]={best=88.5,med=70.2,points=1369,rank=719,regionrank=362,serverrank=295,bosses={[201]={best=99.4,med=79,kills=3,v=964,fast=170,spec='Combat'}}}},
 bosses={[201]={{p=79,t=%d,v=800,s=200,code='A',f=1,ilvl=60},{p=99.4,t=%d,v=964,s=171,code='R',f=11,ilvl=62},{p=30,t=%d,v=700,s=180,code='B',f=2}}}}},
guilds={[5]={name='Oak',server='PvP',region='us',faction='Alliance',size=162,ranks={[2]={progress={{3010,'uncommon'},{1260,'uncommon'},{759,'rare'}}}},rankings={[201]={dps={{'Ana Bell','Rogue','Combat',99,964,'R',11},{'Bo Crow','Mage','Frost',40,520,'R',11}},hps={{'Cy Dune','Priest','Holy',61,400,'R',11}}},[202]={dps={{'Ana Bell','Rogue','Combat',81,900,'A',1}},hps={{'Dee Elm','Priest','Holy',98.46,1000,'',0}}}},members={{'Ana Bell','Rogue',1},{'Bo Crow','Mage',2}},reports={'R','A','gone'}}},
reports={R={title='Friday',t=%d,zone=2,zname='Summit',owner='bo',g='Oak',gid=5,fights={{id=10,b=201,name='Big Boss',kill=false,t=%d,s=90,left=40.2},{id=11,b=201,name='Big Boss',kill=true,t=%d,s=171}}},A={title='Older',t=%d,zname='Summit',fights={{id=1,b=201,name='Big Boss',kill=true,t=%d,s=200}}}},
fights={['R:11']={b=201,name='Big Boss',code='R',f=11,kill=true,t=%d,s=171,g='Oak',gid=5,deaths=0,players={{id=14,name='Ana Bell',class='Rogue',spec='Combat',ilvl=62,p=99,dmg=164700,heal=20,taken=900,ab={{10,90000},{1,74700}}},{id=2,name='Bo Crow',class='Mage',spec='Frost',ilvl=60,p=40,dmg=90000,heal=0,taken=9000,ab={{12,90000}}}}}},
logs={['R:11:14']={casts={{2.3,10,'Big Boss'},{4,11,'Big Boss'},{60.5,10,'Big Boss'},{61,12,'Environment'},{170,10}},boss={{12,20,'Ana Bell'},{30,21},{50,20}},damage={{a=10,v=90000,uses=3,n=3,crit=1},{a=1,v=74700,uses=100,n=100,crit=0},{a=11,v=1,n=0,up=80}},
 auras={{a=30,kind='buff',own=true,up=50,n=2,on={{0,40},{100,145}}},{a=31,kind='buff',own=true,up=10,n=1,on={{50,60}}},{a=32,kind='buff',up=100,n=1,on={{0,171}}},{a=21,kind='debuff',up=5,n=1,on={{30,38}}}},dots={[11]={{4,44},{60,90}}}}}} """
d = 86400; rows = ",".join(f"{{name='{names[i % 6]}{'' if i < 6 else ' ' + str(i)}',class='{cls[i % 6]}',spec='x',v={1800 - i * 5},s=170,t={now},g='{'Oak' if i == 0 else 'Guild ' + str(i)}',gid={5 if i == 0 else 100 + i},server='PvP',region='US',code='Q{i}',f=3}}" for i in range(100))
DATA %= (now - 7200, rows, now, now - 9 * d, now - d, now - 5 * d, now - d, now - d, now - d + 200, now - 9 * d, now - 9 * d, now - d)
BOX = "local function g(f) if f.kind=='EditBox' and f:IsVisible() then box=f end for _,c in ipairs(f.children) do g(c) end end g(A.screens.main) "
s = Sim(saved=ON % "" + DATA, addons=AD); s.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs L=A.logs B=function(n) return A.screens[n].body end")
check(s, "home: the rankings of the first boss that has them", "SIM.find('Big Boss') and SIM.find('1,800') and SIM.find('Data by Warcraft Logs, 2 hours ago.')"); shot(s, "1-home")
check(s, "names in other letters get a font that has them", "SIM.find('전사 하나') and (function() local f=SIM.find('전사 하나') for _,r in ipairs(f.regions) do if r.text=='전사 하나' then return r.font=='Fonts\\\\2002.TTF' end end end)()")
s.do("SIM.press('Show more') SIM.go(.4)"); check(s, "all hundred of them", "SIM.find('1,305') and not SIM.find('Show more')")
s.do("SIM.press('Speed') SIM.go(.4)"); check(s, "guilds by speed", "SIM.find('Quick Ones') and (function() for _,x in ipairs(SIM.find('Quick Ones').regions) do if x==SIM.find('Quick Ones').icon then return not x.shown end end end)() and SIM.find('1:20') and not SIM.find('1,800')"); s.do("SIM.press('Healing') SIM.go(.4)"); check(s, "what isn't here can be asked for", "SIM.find('Get it')")
s.do("SIM.press('Get it') SIM.press('Damage') SIM.press('Healing') SIM.go(.4)"); check(s, "and that is remembered for the dock", "#A.db.ask==1 and A.db.ask[1].kind=='rankings' and A.db.ask[1].key=='201:hps' and not SIM.find('Get it')")
s.do("SIM.press('Damage') SIM.press('Big Boss') SIM.go(.6)"); check(s, "choosing a boss", "A:CurrentScreen()=='bosses' and SIM.find('Other Boss')"); s.do("SIM.press('Other Boss') SIM.go(.8)"); check(s, "goes back with it", "A:CurrentScreen()=='main' and SIM.find('Other Boss, damage')"); s.do("SIM.press('Barrow') SIM.go(.3)"); check(s, "another raid", "SIM.find('First')"); s.do("SIM.press('Summit') SIM.go(.3)")
s.do(BOX + "box:SetText('oa') SIM.go(.2)"); check(s, "search finds a guild", "SIM.find('Oak') and not SIM.find('1,800')"); s.do("box:SetText('BO CR') SIM.go(.2)"); check(s, "and a player, however it is typed", "SIM.find('Bo Crow')"); shot(s, "2-search")
s.do("SIM.click(box.clear) SIM.go(.2)"); check(s, "the cross empties it, and is gone then", "box:GetText()=='' and not box.clear:IsShown() and SIM.focus==box and SIM.find('1,800')")
s.do("box:SetText('nobody') SIM.go(.2)"); check(s, "somebody unknown can be asked for", "SIM.find('Player: nobody') and SIM.find('Guild: nobody')"); s.do("box:SetText('oak') SIM.go(.2) SIM.press('Oak') SIM.go(.8)")
check(s, "the guild: where it stands, and its members' rankings", "A:CurrentScreen()=='guild' and SIM.find('3,010') and SIM.find('All bosses') and B('guild').best.data[1][4]==90 and SIM.find('2 of 2') and SIM.find('1 of 2')"); shot(s, "3-guild")
s.do("SIM.press('Healing') SIM.go(.2)"); check(s, "healers have their own", "SIM.find('Cy Dune') and SIM.find('98.5') and #B('guild').best.data==2"); s.do("SIM.press('Damage') SIM.press('All bosses') SIM.go(.6) SIM.press('Big Boss') SIM.go(.6)"); check(s, "on one boss", "A:CurrentScreen()=='guild' and SIM.find('964') and SIM.find('99') and A.db.gboss==201"); shot(s, "3-guildboss")
s.do("A.db.gboss=202 B('guild').metric='hps' B('guild').Part() SIM.go(.2) SIM.press('Dee Elm') SIM.go(.6)"); check(s, "a best from outside the guild's logs opens the player's own page of it", "A:CurrentScreen()=='parses'"); s.do("A:Back() SIM.go(.6) A.db.gboss=201 B('guild').metric='dps' B('guild').Part() SIM.go(.2)")
s.do("SIM.press('Ana Bell') SIM.go(.6)"); check(s, "which opens that kill, with whose it is", "A:CurrentScreen()=='fight' and A.screens.fight.body.arg.who=='Ana Bell'"); s.do("A:Back() SIM.go(.6) SIM.press('Barrow') SIM.go(.2)"); check(s, "another raid, without a kill", "SIM.find(\"No kill in this guild's newest logs.\") and SIM.find('All bosses')"); s.do("SIM.press('Summit') SIM.press('Bosses') SIM.go(.2)")
check(s, "its bosses", " SIM.find('2 kills, last '..L.Day(%d))" % (now - d)); shot(s, "3-guild")
s.do("SIM.press('Members') SIM.go(.3)"); check(s, "its members", "SIM.find('Ana Bell') and SIM.find('Bo Crow')"); s.do("SIM.press('Logs') SIM.go(.3)"); check(s, "its logs, without the ones that aren't here", "SIM.find('Friday') and SIM.find('Older')"); s.do("SIM.press('Friday') SIM.go(.6)"); check(s, "a log: every pull", "A:CurrentScreen()=='report' and SIM.find('41% left') and SIM.find('Kill')")
s.do("A:Back() SIM.go(.5) SIM.press('Bosses') SIM.go(.2) A:Open('guildboss',{5,201}) SIM.go(.6)"); check(s, "a guild's history on a boss", "SIM.find('2 kills, 1 wipe')")
s.do("A:Open('char',{L.Key('Ana Bell','PvP','US')}) SIM.go(.6)"); check(s, "a character", "SIM.find('88.5') and SIM.find('1,369') and SIM.find('3 kills, fastest 2:50') and SIM.find('No kill')"); shot(s, "4-character")
s.do("SIM.press('Big Boss') SIM.go(.6)"); check(s, "the parses on that boss, the newest first", "A:CurrentScreen()=='parses' and B('parses').list.data[1].p==99.4 and B('parses').list.data[3].p==79"); shot(s, "5-parses")
s.do("SIM.press(L.Day(%d)) SIM.go(.6)" % (now - d)); check(s, "one of them opens the fight, with everybody", "A:CurrentScreen()=='fight' and SIM.find('Ana Bell') and SIM.find('Bo Crow') and SIM.find('963')"); shot(s, "6-fight")
s.do("SIM.press('Taken') SIM.go(.2)"); check(s, "who took the most", "B('fight').list.data[1].name=='Bo Crow'"); s.do("SIM.press('Healing') SIM.go(.2)"); check(s, "nobody with nothing", "#B('fight').list.data==1"); s.do("SIM.press('Damage') SIM.go(.2) SIM.press('Ana Bell') SIM.go(.6)")
check(s, "one player: the damage", "A:CurrentScreen()=='player' and SIM.find('3 uses, 30,000 avg., 33% crit') and SIM.find('54.6%')"); shot(s, "7-player"); s.do("SIM.press('Buffs') SIM.go(.2)"); check(s, "the buffs", "SIM.find('Blessing') and SIM.find('100%')"); s.do("SIM.press('Casts') SIM.go(.2)"); check(s, "the casts", "B('player').list.data[1].k==3")
s.do("SIM.press('Timeline') SIM.go(.8) t=B('timeline').t"); check(s, "the timeline", "A:CurrentScreen()=='timeline' and t:IsVisible() and t.rows[1].group=='boss' and #t.rows[1].casts==3 and #t.rows[2].casts==3"); shot(s, "8-timeline")
check(s, "what a cast left running is on its row; buffs of one name share one; what never ends is left out", "(function() local h,p for _,r in ipairs(t.rows) do if r.a==11 then p=#r.on elseif r.a==30 then h=#r.on elseif r.a==32 then return false end end return h==3 and p==2 end)()")
s.do("r=t.rows[2] t.GoTo(t,60.5) t.Look(8+60.5*t.sec-t.x,r.y+14-t.y)"); check(s, "pointing at a cast reads it", "t.reading=='1:00.5   Stab  >  Big Boss'"); s.do("r=t.rows[1] t.Place(0,0) t.Look(8+12*t.sec,r.y+14)"); check(s, "the boss's too", "t.reading=='0:12.0   Roar  >  Ana Bell'")
s.do("a=t.sec t:Zoom(1)"); check(s, "closer", "t.sec>a"); s.do("for i=1,9 do t:Zoom(-1) end"); check(s, "further, and it stops", "t.sec==4 and t.x>=0"); s.do("SIM.run(t.view,'OnMouseWheel',-1) for i=1,99 do SIM.run(t.view,'OnMouseWheel',1) end"); check(s, "the wheel goes along it and stops at the start", "t.x==0")
s.do("SIM.click(SIM.find('Buffs', A.screens.timeline.body.seg)) SIM.go(.2)"); check(s, "only the buffs", "t.rows[1].group=='own' and #t.rows==3"); s.do("SIM.press('Wide') SIM.go(1) w=A.Wide()"); check(s, "wide: the phone makes room, the whole fight is in view", "w:IsVisible() and not P.Phone.IsShown() and w.t.sec*171<650 and SIM.find('Poison')"); shot(s, "9-wide")
s.do("SIM.click(w.close) SIM.go(1)"); check(s, "and the phone is back where it was", "not w:IsVisible() and P.Phone.IsShown() and A:CurrentScreen()=='timeline'")
s.do("A:Open('player',{'R:11',2}) SIM.go(.6) SIM.press('Damage') SIM.go(.2)"); check(s, "somebody whose log isn't here: the biggest hits are", "SIM.find('Odd') and SIM.find('100.0%')"); s.do("SIM.press('Timeline') SIM.go(.6)"); check(s, "their timeline can be asked for", "SIM.find('The timeline of Bo Crow') and SIM.find('Get it')")
s.do("A:Open('fight',{code='A',f=1,name='Big Boss'}) SIM.go(.6)"); check(s, "so can a fight", "SIM.find('Get it')"); s.do("A:Open('char',{'x@y-z',{name='Xe',class='Odd'}}) SIM.go(.6) A:Open('parses',{'x@y-z',201,{name='Xe'}}) SIM.go(.6) A:Open('guild',{77,{g='Far'}}) SIM.go(.6) A:Open('report',{'nope'}) SIM.go(.6)"); check(s, "nothing breaks on what isn't here")
s.do("SIM.press('You') SIM.go(.6)"); check(s, "you", "SIM.find('88.5')"); s.do("SIM.press('Your guild') SIM.go(.6)"); check(s, "your guild", "SIM.find('3,010')")
s.do("P.Set('theme','light') SIM.go(.2) A:Open('fight',{code='R',f=11}) SIM.go(.8)"); check(s, "in the light theme"); shot(s, "a-light")
# asking the dock: Check, the /reload, and what came in by then
SER = "(function() local function w(v) local t=type(v) if t=='table' then local o={} for k,x in pairs(v) do o[#o+1]='['..w(k)..']='..w(x) end return '{'..table.concat(o,',')..'}' elseif t=='string' then return ('%q'):format(v) else return tostring(v) end end return w(WoWMobileDB) end)()"
LOAD = "LOADS={} C_AddOns={LoadAddOn=function(n) LOADS[n]=(LOADS[n] or 0)+1 if n=='WoWMobile_LogsNew' and NEW then WoWMobile_LogsNew=NEW() end return true end} "
def again(s, extra=""): # after a /reload: the saved settings, and nothing else
    db = s.lua.eval(SER); s = Sim(saved=f"WoWMobileDB={db} " + LOAD + DATA + extra, addons=AD); s.do("SIM.go(.3) A=P.apps.logs L=A.logs"); return s
s = Sim(saved=ON % "" + LOAD + DATA, addons=AD); s.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs L=A.logs A:Open('fight',{code='B',f=2,name='Big Boss',who='Ana Bell'}) SIM.go(.6) SIM.press('Get it') SIM.go(.2)")
check(s, "Get it puts it on the list, with whom it was opened for", "A.db.ask[1].key=='B:2' and A.db.ask[1].who=='Ana Bell' and SIM.find('1 thing to get. Check reloads the screen.') and not SIM.find('Get it')"); shot(s, "b-asked")
s.do("SIM.combat=true SIM.press('Check')"); check(s, "not in a fight", "not SIM.reloaded"); s.do("SIM.combat=false SIM.press('Check')"); check(s, "Check reloads", "SIM.reloaded and A.db.back.n=='fight'")
u = Sim(saved=ON % "" + LOAD + DATA, addons=AD); u.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs L=A.logs A:Open('guild',{9}) SIM.go(.6) A:Open('fight',{code='B',f=2,name='Big Boss',who='Ana Bell'}) SIM.go(.6)")
u.do("SIM.fire('PLAYER_LOGOUT')"); u = again(u); u.do("SIM.fire('PLAYER_ENTERING_WORLD',false,true) SIM.go(.4)"); check(u, "a /reload typed by hand: the same page, and the way back", "A:CurrentScreen()=='fight' and #A.stack==3 and A.stack[2][1]=='guild' and P.Phone.IsShown()")
u.do("SIM.press('Get it') SIM.press('Check') SIM.fire('PLAYER_LOGOUT')"); u = again(u); u.do("SIM.fire('PLAYER_ENTERING_WORLD',false,true) SIM.go(.4)"); check(u, "Check keeps the way back as well", "A:CurrentScreen()=='fight' and #A.stack==3 and SIM.find('Getting 1 thing...')")
u.do("A:Open('main') SIM.go(.6) A.screens.main.body.box:SetText('ana') SIM.go(.2) SIM.fire('PLAYER_LOGOUT')"); u = again(u); u.do("SIM.fire('PLAYER_ENTERING_WORLD',false,true) SIM.go(.4)"); check(u, "and a search", "A.screens.main.body.box:GetText()=='ana'")
z = Sim(saved=ON % "" + DATA + " SIM.name={'Bo','Crow'} WoWMobile_LogsData.characters['bo crow@pvp-us']={name='Bo Crow',class='Mage',spec='Frost',server='PvP',region='us',g='Far',gid=8,zones={}} ", addons=AD)
z.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs SIM.press('You') SIM.go(.6)"); check(z, "You is the character that is played, not the one the dock saw last", "SIM.find('Bo Crow') and not SIM.find('Ana Bell') and SIM.find('Far')")
NEW = "NEW=function() return {v=3,at=time()+60,done={['fight:B:2']={time()+60,false}},fights={['B:2']={b=201,name='Big Boss',code='B',f=2,kill=true,t=time(),s=180,players={{id=1,name='Ana Bell',class='Rogue',p=30,dmg=1800}}}},abilities={}} end "
s = again(s, NEW); check(s, "and the phone is back on that page at once, not flying in, and waits", "P.Phone.out==1 and P.Phone.parts.k==1 and not P.Phone.parts.card:IsShown() and SIM.find('The Charging Dock is getting it.') and P.Phone.IsShown() and A:CurrentScreen()=='fight' and SIM.find('Getting 1 thing...') and not SIM.find('Check')")
s.do("L.start=L.start-30 SIM.go(2)"); check(s, "it comes in by itself, without another /reload", "LOADS.WoWMobile_LogsNew==1 and SIM.find('Ana Bell') and not SIM.find('Get it') and #L.Waiting(A)==0 and not SIM.reloaded")
s.do("A:Open('main') SIM.go(.5) " + BOX + "box:SetText('nobody') SIM.go(.2) SIM.press('Get it') SIM.press('Check')"); s = again(s); check(s, "a search is still there too", "A:CurrentScreen()=='main' and A.screens.main.body.box:GetText()=='nobody'")
s.do("L.start=L.start-30 SIM.go(2)"); check(s, "nothing came", "SIM.find('Nothing yet. Is the Charging Dock open?')"); s.do("SIM.press('Check')"); check(s, "then Check is a /reload", "SIM.reloaded")
s = again(s, "local k k=next({}) WoWMobile_LogsData.done={['guild:nobody']={time()+5,'Nothing public on Warcraft Logs'},['player:nobody']={time()+5,'Nothing public on Warcraft Logs'}} "); check(s, "nobody by that name", "SIM.find('Nothing public on Warcraft Logs.') and SIM.find('Try again') and #L.Waiting(A)==0")
s = Sim(saved=ON % ",apps={logs={tried=time(),back={n='main',at=time()},ask={{kind='guild',key='oak',label='x',at=time()-60}}}}" + LOAD + DATA + "WoWMobile_LogsData.done={['guild:oak']={time()-30,false}} ", addons=AD); s.do("SIM.go(3)"); check(s, "a game that reads the small file only once is found out: from then on Check always reloads", "P.apps.logs.db.old==true")
# Update: on the pages that go stale
GO = "SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs L=A.logs "
UP = "(function() local n=A:CurrentScreen() local b=A.screens[n].body.up return b and b:IsShown() end)()"
TIMES = "WoWMobile_LogsData.times={['characters:ana bell@pvp-us']=time()-7200} "
u = Sim(saved=ON % "" + LOAD + DATA + TIMES, addons=AD); u.do(GO); check(u, "the rankings can be updated", UP); shot(u, "c-update")
u.do("SIM.press('You') SIM.go(.6)"); check(u, "so can you, and the page says how old it is", UP + " and SIM.find('Data by Warcraft Logs, 2 hours ago.')"); shot(u, "d-update-you")
u.do("SIM.press('Update') SIM.go(.6)"); check(u, "the first time it says what happens", "SIM.find('Update this page?') and not SIM.reloaded and #A.db.ask==0"); shot(u, "e-update-asks")
u.do("SIM.press('Not now') SIM.go(.6)"); check(u, "Not now asks for nothing", "not SIM.reloaded and #A.db.ask==0 and " + UP)
u.do("SIM.press('Update') SIM.go(.6) SIM.press('Update') SIM.go(.2)"); check(u, "yes: it asks for this page and comes back to it", "SIM.reloaded and A.db.ask[1].kind=='character' and A.db.ask[1].key=='ana bell@pvp-us' and A.db.back.n=='me'")
NEW2 = "NEW=function() return {v=3,at=time()+60,done={['character:ana bell@pvp-us']={time()+60,false}},times={['characters:ana bell@pvp-us']=time()},characters={['ana bell@pvp-us']=WoWMobile_LogsData.characters['ana bell@pvp-us']}} end "
u = again(u, TIMES + NEW2); u.do("SIM.fire('PLAYER_ENTERING_WORLD',false,true) SIM.go(.4)"); check(u, "meanwhile there is no second Update", "A:CurrentScreen()=='me' and not " + UP); shot(u, "f-updating")
u.do("L.start=L.start-30 SIM.go(2)"); check(u, "then it is new", "SIM.find('Data by Warcraft Logs, a minute ago.') and " + UP + " and not SIM.reloaded")
u.do("L.D.done={} A.db.ask={} SIM.combat=true SIM.press('Update') SIM.go(.4)"); check(u, "it explains itself once; in a fight it waits", "not SIM.reloaded and #L.Waiting(A)==1 and SIM.find('1 thing to get. Check reloads the screen.')")
u = Sim(saved=ON % "" + LOAD + DATA + TIMES + NEW2, addons=AD); u.do(GO + "SIM.press('You') SIM.go(.6) SIM.press('Update') SIM.go(.4)"); check(u, "what the dock brought already comes in without a /reload", "not SIM.reloaded and #A.db.ask==0 and SIM.find('Data by Warcraft Logs, a minute ago.')")
u.do("SIM.press('Your guild') SIM.go(.6)"); check(u, "your guild can be updated", UP); shot(u, "g-update-guild")
u.do("A:Open('fight',{code='R',f=11}) SIM.go(.6)"); check(u, "a fight is over: nothing to update", "not " + UP)
for what, x in (("an older file is left alone", "WoWMobile_LogsData={v=2,fights={}} "), ("and an empty one", "WoWMobile_LogsData={v=3} "), ("and one that isn't a table", "WoWMobile_LogsData=5 ")):
    s = Sim(saved=ON % "" + x, addons=AD); s.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) SIM.press('You') SIM.go(.6) SIM.press('Your guild') SIM.go(.6)"); check(s, what)
# somebody without kills, and an hour without scores
EMPTY = DATA + "WoWMobile_LogsData.characters['bo crow@pvp-us']={name='Bo Crow',class='Mage',server='PvP',region='us',level=60,zones={},bosses={}} "
z = Sim(saved=ON % "" + LOAD + EMPTY, addons=AD); z.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs L=A.logs A:Open('char',{'bo crow@pvp-us'}) SIM.go(.6)")
check(z, "somebody without kills: it says so, and there is nothing to get", "SIM.find('Warcraft Logs shows no ranked kills yet.') and not SIM.find('Get it') and not SIM.find('Not on your phone yet.') and " + UP); shot(z, "h-no-kills")
DRY = "WoWMobile_LogsData.dry=time()+1500 "
z = Sim(saved=ON % ",apps={logs={back={n='char',arg={'cy dune@pvp-us',{name='Cy Dune',class='Mage',server='PvP',region='us'}},at=time()},ask={{kind='character',key='cy dune@pvp-us',label='Cy Dune',at=time()-10}}}}" + LOAD + DATA + DRY, addons=AD); z.do("SIM.go(3) A=P.apps.logs L=A.logs")
check(z, "no more scores this hour: it says until when", "SIM.find('No more scores this hour. Goes on at '..date('%H:%M',L.D.dry)..'.') and SIM.find('Warcraft Logs gives no more scores this hour. It comes by itself after '..date('%H:%M',L.D.dry)..'.') and SIM.find('Check')"); shot(z, "i-dry")
z.do("L.D.dry=time()-5 A:Open('main') SIM.go(.6)"); check(z, "the next hour it waits as ever", "not SIM.find('No more scores this hour. Goes on at '..date('%H:%M',L.D.dry)..'.')")
# the guild's page doesn't need the player's own
NOME = "for k in pairs(WoWMobile_LogsData.characters) do WoWMobile_LogsData.characters[k]=nil end "
z = Sim(saved=ON % "" + LOAD + DATA + NOME + "local _,g=next(WoWMobile_LogsData.guilds) GN=g.name GetGuildInfo=function() return GN end ", addons=AD); z.do(GO + "SIM.press('Your guild') SIM.go(.6)")
check(z, "without the player's own page their guild is there all the same", "A.screens.mine.body.g and A.screens.mine.body.g.name==GN and not SIM.find('The Charging Dock will know your guild.')"); shot(z, "j-guild")
z = Sim(saved=ON % "" + LOAD + DATA + "GetGuildInfo=function() return 'Small Band' end ", addons=AD); z.do(GO + "SIM.press('Your guild') SIM.go(.6)")
check(z, "a guild the dock doesn't have yet can be got by its name", "SIM.find('Small Band') and SIM.find('Get it')"); shot(z, "k-guild"); z.do("SIM.press('Get it') SIM.go(.2)"); check(z, "and it's on the list", "A.db.ask[1].kind=='guild' and A.db.ask[1].key=='small band'")
# a member who was never asked for: what the guild's leaderboard has of them is there at once
z = Sim(saved=ON % "" + LOAD + DATA + DRY, addons=AD); z.do(GO + "A:Open('char',{'bo crow@pvp-us',{name='Bo Crow',class='Mage',server='PvP',region='us',g='Oak'}}) SIM.go(.6)")
check(z, "a member of the guild has a page without being asked for", "SIM.find('40.0') and SIM.find(\"From Oak's leaderboard\") and SIM.find('Not known yet') and SIM.find('Kills, medians and ranks') and SIM.find('Get it')"); shot(z, "l-member")
z.do("SIM.press('Big Boss') SIM.go(.6)"); check(z, "and the kill opens", "A:CurrentScreen()=='fight'"); z.do("A:Back() SIM.go(.6) SIM.press('Get it') SIM.go(.3)"); check(z, "the rest can be got", "A.db.ask[1].key=='bo crow@pvp-us' and SIM.find('40.0')"); shot(z, "l-member-asked")
z.do("SIM.press('Barrow') SIM.go(.3)"); check(z, "a raid the guild knows nothing of them in", "not SIM.find('40.0') and not SIM.find('Warcraft Logs shows no ranked kills in this raid.')")
z = Sim(saved=ON % "" + LOAD + DATA + "WoWMobile_LogsData.characters['bo crow@pvp-us']={name='Bo Crow',class='Mage',server='PvP',region='us',miss={[1]=true},bosses={},zones={[2]={best=41,med=40,bosses={[201]={best=41,med=40,kills=2,v=500,fast=170}}}}} ", addons=AD); z.do(GO + "A:Open('char',{'bo crow@pvp-us'}) SIM.go(.6)")
check(z, "read for the guild: the page of that raid is whole", "SIM.find('41.0') and SIM.find('2 kills, fastest 2:50') and not SIM.find('Get it')"); z.do("SIM.press('Barrow') SIM.go(.3)"); check(z, "and the other raid can be got", "SIM.find('Get it')")
if CUT: print("cut off:", sorted(CUT))
print(done, "checks passed")
