"""Checks of Logs, in the phone's simulated WoW. python3 tools/test.py [folder]: with a folder, screenshots go there.
It needs the phone's repository (wow-mobile) beside this one, or its place in WOWMOBILE."""
import os, sys, tempfile, time as T
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
PHONE = os.environ.get("WOWMOBILE") or os.path.join(ROOT, "..", "wow-mobile")
sys.path.insert(0, os.path.join(PHONE, "tools", "sim"))
import sim
from sim import Sim
from PIL import Image, ImageDraw
ICONS = tempfile.mkdtemp(); os.makedirs(ICONS + "/Icons") # stand-ins: the game's own pictures aren't here
for n, c, p in (("Spell_Shadow_RitualOfSacrifice", "#8d1f1c", [(14, 52), (46, 10), (54, 18), (22, 58)]), ("Ability_Rogue_SliceDice", "#b98a1d", [(10, 40), (34, 8), (54, 30), (30, 56)]), ("Ability_Rogue_Eviscerate", "#5d1030", [(32, 6), (44, 34), (32, 58), (20, 34)]), ("INV_Weapon_ShortBlade_05", "#37506b", [(12, 54), (40, 6), (52, 12), (24, 58)]), ("Spell_Shadow_ShadowWordDominate", "#b5432a", [(32, 6), (56, 56), (32, 42), (8, 56)]), ("INV_Misc_QuestionMark", "#444444", [(28, 10), (36, 10), (36, 54), (28, 54)])):
    i = Image.new("RGBA", (64, 64), c); ImageDraw.Draw(i).polygon(p, fill="#f4e6c8"); i.save(f"{ICONS}/Icons/{n}.tga")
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
AD = ("WoWMobile", "WoWMobile_Logs"); ON = "WoWMobileDB={phone={welcomed=true,logins=9%s}} "
s = Sim(saved=ON % "", addons=AD); s.do("SIM.go(7)"); check(s, "samples send no news", "#P.notes==0")
s.do("P.Phone.OpenApp('logs') SIM.go(1.2) A=P.apps.logs L=A.logs F=L.Mine(L.bosses[12],'ROGUE') G=L.Versus(F)"); check(s, "opens on your fights, and says they are samples", "A:CurrentScreen()=='main' and L.SAMPLE and SIM.find('These raids and players are made up, to try the app.')"); shot(s, "1-main")
s.do("tips={} for i,t in ipairs(L.Tips(F,G)) do tips[t.title]=t print(i,('%.0f'):format(t.w),t.title,t.text,t.at and L.Clock(t.at)) end")
check(s, "it stands next to the best rogue there", "G.player.name=='Vessa Quickblade' and G.p==97")
check(s, "it finds the buff that fell off", "tips['Keep Slice and Dice up'] and F.up[2]<G.up[2]-15")
check(s, "and the longest pause, where it was", "tips[\"Don't stop pressing\"] and math.abs(tips[\"Don't stop pressing\"].at-133)<3")
check(s, "every press is in order and inside its fight", "(function() for _,f in ipairs(L.fights) do local p=0 for _,c in ipairs(f.list or {}) do if c.t<p or c.t>f.s then return false end p=c.t end end return true end)()")
s.do("SIM.press('Use Adrenaline Rush sooner') SIM.go(.8)"); check(s, "a row opens its fight", "A:CurrentScreen()=='fight' and A.screens.fight.body.f.boss.id==11")
s.do("A:Open('fight',{f=F}) SIM.go(.8)"); check(s, "a fight says what to change", "A:CurrentScreen()=='fight' and SIM.find('What to change') and SIM.find('Keep Slice and Dice up')"); shot(s, "2-fight"); s.do("A.screens.fight.body.scroll:ScrollTo(420,true) SIM.go(.2)"); shot(s, "3-side")
s.do("A.screens.fight.body.scroll:ScrollTo(0,true) SIM.go(.2) SIM.press(\"Don't stop pressing\") SIM.go(.8)"); check(s, "advice opens the moment it is about", "A:CurrentScreen()=='timeline' and A.screens.timeline.body.scroll.at>3000 and SIM.find('11 s of nothing')"); shot(s, "4-timeline")
s.do("SIM.press('Cooldowns, buffs') SIM.go(.4)"); check(s, "only the big ones", "A.db.big and SIM.find('Adrenaline Rush') ~= nil and not SIM.find('11 s of nothing')"); s.do("A.screens.timeline.body.scroll:ScrollTo(0,true) SIM.go(.2)"); shot(s, "5-big"); s.do("SIM.press('Everything') SIM.go(.3)"); shot(s, "6-start")
s.do("A:Back() SIM.go(.6) A:Open('pick',F) SIM.go(.6)"); check(s, "somebody else to compare with", "SIM.find('Torrin Ashdown') and not SIM.find('Ilyra Frostmantle')"); shot(s, "7-pick"); s.do("SIM.press('Torrin Ashdown') SIM.go(.6)"); check(s, "and back with them", "A:CurrentScreen()=='fight' and A.screens.fight.body.g.player.first=='Torrin'")
s.do("A:Open('players') SIM.go(.6)"); check(s, "other players have their own page", "SIM.find('Ilyra Frostmantle') and SIM.find('Frost Mage, 3 bosses')"); shot(s, "8-players")
s.do("local function go(f) if f.kind=='EditBox' and f:IsVisible() then box=f end for _,c in ipairs(f.children) do go(c) end end go(A.screens.players) box:SetText('vessa') SIM.go(.2)"); check(s, "search", "SIM.find('Vessa Quickblade') and not SIM.find('Ilyra Frostmantle')"); s.do("box:SetText('nobody') SIM.go(.2)"); check(s, "a name nobody has", "SIM.find('Nobody by that name here yet. Looking up new players comes with the Phone Charger.')"); s.do("box:SetText('') SIM.go(.2) SIM.press('Vessa Quickblade') SIM.go(.6)"); check(s, "a player, boss by boss", "A:CurrentScreen()=='player' and SIM.find('Compare with yours')"); shot(s, "9-player")
s.do("SIM.press('Amethrax') SIM.go(.6)"); check(s, "their fight is held against yours", "A.screens.fight.body.f.player.me and A.screens.fight.body.g.player.first=='Vessa'")
s.do("L.Tips(G,F) x=G.tips"); check(s, "the better one gets no advice from the worse", "#x==0")
now = int(T.time()); LOAD = "C_AddOns=C_AddOns or {} C_AddOns.LoadAddOn=function(n) if n=='WoWMobile_LogsData' then WoWMobile_LogsData=DATA return true end end "
def data(fights, extra=""): return LOAD + "DATA={v=2,at=%d,me='a',raids={{1,'Barrow Deeps',bosses={{1,'Boss One'},{2,'Boss Two'}}}},abilities={[1752]={'Sinister Strike','Spell_Shadow_RitualOfSacrifice'},[5]={'Odd','../bad'}},players={a={name='Ana Bell',class='ROGUE',best={[1]={99.6,70,2}}},b={name='Bo Crow',class='ODD',best={}}},fights={%s}%s} " % (now - 7200, ",".join(fights), extra)
k = lambda b, ago, p, more="": f"{{b={b},who='a',t={now - ago},p={p},v=512.4,s=199.6{more}}}"
s = Sim(saved=ON % (",chars={}") + data([k(1, 90000, 99.6, ",casts='1.0:1752,2.5:1752,3:77,x,9:5',id=1"), k(1, 700000, 100), k(9, 90000, 50)]), addons=AD)
s.do("P.apps.logs.charDB.seen=time()-500000 SIM.go(7)"); check(s, "a new evening is news once", "#P.notes==1 and P.notes[1].title=='Barrow Deeps is in'")
s.do("P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs L=A.logs"); check(s, "real fights: unknown bosses and abilities are left out, and it credits where they are from", "not L.SAMPLE and #L.fights==2 and #L.fights[1].list==3 and SIM.find('Nobody to compare with yet') and SIM.find('Only the score is known') and SIM.find('Data by Warcraft Logs, 2 hours ago.')")
s.do("A:Open('fight',{f=L.fights[1]}) SIM.go(.6) A:Open('timeline',{f=L.fights[1]}) SIM.go(.6)"); check(s, "a timeline of one", "SIM.find('You') and SIM.find('Odd')"); s.do("A:Open('player',L.players[1]) SIM.go(.5) A:Open('fight',{f=L.fights[2]}) SIM.go(.5)"); check(s, "a player without a kill, a fight without presses", "SIM.find('Only the score of this fight is known.')")
for what, d in (("no kills yet", data([])), ("a file that isn't right means samples", LOAD + "DATA={v=2,raids={{1,5}},abilities={},players={},fights={}} "), ("so does a broken fight", data(["{b=1,who='a',t='x'}"])), ("and somebody unknown", data(["{b=1,who='zz',t=1,p=1,v=1,s=1}"])), ("and an empty file", LOAD)):
    s = Sim(saved=ON % "" + d, addons=AD); s.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) SIM.press('Players') SIM.go(.5)"); check(s, what, "P.apps.logs.logs.SAMPLE==true" if "yet" not in what else "#P.apps.logs.logs.nights==0")
s = Sim(saved=ON % "", addons=AD); s.do("P.Set('theme','light') P.Phone.OpenApp('logs') SIM.go(1.2) L=P.apps.logs.logs P.apps.logs:Open('fight',{f=L.Mine(L.bosses[12],'ROGUE')}) SIM.go(.8)"); check(s, "in the light theme"); shot(s, "a-light")
if CUT: print("cut off:", sorted(CUT))
print(done, "checks passed")
