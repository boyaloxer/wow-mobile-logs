"""Checks of Logs, in the phone's simulated WoW. python3 tools/test.py [folder]: with a folder, screenshots go there.
It needs the phone's repository (wow-mobile) beside this one, or its place in WOWMOBILE."""
import os, sys, time as T
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
PHONE = os.environ.get("WOWMOBILE") or os.path.join(ROOT, "..", "wow-mobile")
sys.path.insert(0, os.path.join(PHONE, "tools", "sim"))
import sim
sim.PLACES["WoWMobile_Logs"] = ROOT
from sim import Sim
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
s.do("P.Phone.OpenApp('logs') SIM.go(1.2) A=P.apps.logs L=A.logs"); check(s, "opens on your raids, and says they are samples", "A:CurrentScreen()=='main' and SIM.find('Best average') and L.SAMPLE and SIM.find('These are sample raids, made up to try the app.')"); shot(s, "1-main")
check(s, "the best on each boss counts for the average", "math.abs(L.raids[1].best-(84+37+79+61)/4)<1e-9 and SIM.find('4 of 5 killed')")
check(s, "the trend compares the same bosses", "(function() local d,n=L.Trend(L.raids[1]) return n==4 and math.abs(d-(26+6+13+9)/4)<1e-9 end)()")
check(s, "the weakest boss is the one to work on", "L.WorkOn(L.raids[1]).name=='Khalith the Dreadspinner' and SIM.find('You usually get 31 here, your best is 37.')")
s.do("SIM.press('Khalith the Dreadspinner') SIM.go(.8)"); check(s, "a boss with every kill", "A:CurrentScreen()=='boss' and SIM.find('Up 6 from the one before') and SIM.find('4:04')"); shot(s, "2-boss")
s.do("A:Back() SIM.go(.6) SIM.press('Raid nights') SIM.go(.6)"); check(s, "evenings, newest first", "#L.nights==7 and L.nights[7].raid==L.raids[1]"); shot(s, "3-nights")
s.do("A:Open('night',L.nights[7]) SIM.go(.8)"); check(s, "one evening", "SIM.find('Best: Elder Tangleclaw, 84') and SIM.find('3:01, up 26') and not SIM.find('Full report: click, then Ctrl+C')"); shot(s, "4-night")
s.do("A:Open('night',L.nights[3]) SIM.go(.6)"); check(s, "another evening has no rows left over", "SIM.find('Onyxia') and not SIM.find('Elder Tangleclaw')")
s.do("A:Open('main') SIM.go(.5) SIM.press('Onyxia') SIM.go(.4)"); check(s, "a raid with one boss has nothing to compare", "SIM.find('1 of 1 killed') and not SIM.find('Work on this one next')"); shot(s, "5-onyxia")
now = int(T.time()); LOAD = "C_AddOns=C_AddOns or {} C_AddOns.LoadAddOn=function(n) if n=='WoWMobile_LogsData' then WoWMobile_LogsData=DATA return true end end "
def data(kills, extra=""): return LOAD + "DATA={v=1,at=%d,metric='hps',raids={{id=1,name='Barrow Deeps',bosses={{1,'Boss One'},{2,'Boss Two'}}}},kills={%s}%s} " % (now - 7200, ",".join(kills), extra)
k = lambda b, ago, p, r: f"{{b={b},t={now - ago},p={p},v=512.4,s=199.6,r='{r}',f=1}}"
s = Sim(saved=ON % (",chars={}") + data([k(1, 90000, 99.6, "abC1"), k(1, 700000, 100, "abC0"), k(9, 90000, 50, "abC1")]), addons=AD)
s.do("P.apps.logs.charDB.seen=time()-500000 SIM.go(7)"); check(s, "a new evening is news once", "#P.notes==1 and P.notes[1].title=='Barrow Deeps is in'")
s.do("P.Phone.OpenApp('logs') SIM.go(1) A=P.apps.logs L=A.logs"); check(s, "real kills, in order, unknown bosses left out", "not L.SAMPLE and #L.nights==2 and L.bosses[1].top.p==100 and L.bosses[1].last.p==99.6 and SIM.find('No ranked kill yet') and L.metric=='healing'"); shot(s, "6-real")
s.do("A:Open('night',L.nights[2]) SIM.go(.6)"); check(s, "with a link to the report", "SIM.find('Full report: click, then Ctrl+C')"); shot(s, "7-link")
for what, d in (("no kills yet", data([])), ("a file that isn't right means samples", LOAD + "DATA={v=1,raids={{name=5}},kills={}} "), ("so does a broken kill", data(["{b=1,t='x'}"])), ("and an empty file", LOAD)):
    s = Sim(saved=ON % "" + d, addons=AD); s.do("SIM.go(7) P.Phone.OpenApp('logs') SIM.go(1) SIM.press('Raid nights') SIM.go(.5)"); check(s, what, "P.apps.logs.logs.SAMPLE==true" if "yet" not in what else "SIM.find('No ranked kills yet.')")
s = Sim(saved="WoWMobileDB={phone={welcomed=true,logins=9,theme='light'}} ", addons=AD); s.do("P.Set('theme','light') P.Phone.OpenApp('logs') SIM.go(1.2)"); check(s, "in the light theme"); shot(s, "8-light")
if CUT: print("cut off:", sorted(CUT))
print(done, "checks passed")
