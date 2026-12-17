"""Exercise live-slice gestures against a sample/preview model, without NI binaries."""
from pathlib import Path
from lupa.lua51 import LuaRuntime

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r'''
require=function()end
io.open=function()return nil end
NPOS=-1;App={};shift=false;tab=false;manual=true;playing=false;position=0
cuts={0};focus=0;applies=0;moves={};fallback={pad=0,wheel=0,switch=0,timer=0,led=0,sync=0}
screen={}
for _,name in ipairs({'showTextInBottomRow','setTopRowIcon','setBottomRowIcon','setTopRowText','setBottomRowText'}) do
screen[name]=function(self,value)self[name..'Value']=value;return self end
end
sound={};sample={}
slices={getNumSlices=function()return #cuts end,getFocusSliceIndex=function()return focus end,
getFocusSliceFrameRange=function()return {getMin=function()return cuts[focus+1] end}end}
sample.getSliceContainer=function()return slices end
NI={HW={PAGE_SAMPLING=1,PAGE_BROWSE=2,PAD_MODE_NONE=0,PAD_MODE_PAGE_DEFAULT=1,
JOGWHEEL_MODE_DEFAULT=0,JOGWHEEL_MODE_CUSTOM=9,BUTTON_WHEEL=3},
DATA={MODE_MANUAL=1,StateHelper={},SamplePrehearAccess={},TransactionSampleAccess={}}}
NI.DATA.StateHelper.getFocusSound=function()return sound end
NI.DATA.StateHelper.getFocusTransactionSample=function()return sample end
NI.DATA.SamplePrehearAccess.isFocusedZonePlaying=function()return playing end
NI.DATA.TransactionSampleAccess.moveSliceStart=function(a,s,index,new,connected,snap)
assert(s==sample and connected and snap==0);cuts[index+1]=new;table.insert(moves,new)
end
SamplingHelper={isOnTabSlice=function()return tab end,getSlicingMode=function()return manual and 1 or 2 end}
SamplingHelper.sliceNoUndo=function()if #cuts==0 then cuts={0};focus=0 end end
SamplingHelper.setFocusSlice=function(index,preview)assert(index>=1 and index<=#cuts);focus=index-1;playing=preview;position=cuts[index] end
SamplingHelper.sliceFocusSlice=function()
if position>cuts[focus+1] then
table.insert(cuts,focus+2,position);focus=focus+1
end
end
SamplingHelper.updateSlicePagePadLeds=function(leds,bank,enabled)lastLEDBank=bank;assert(enabled)end
SamplingHelper.applySlicing=function()applies=applies+1;if onApply then onApply()end end
top=1;jog=0;padmode=1
NHLController={getPageStack=function()return {getTopPage=function()return top end}end,
getJogWheelMode=function()return jog end,setJogWheelMode=function(self,v)jog=v end,
setPadMode=function(self,v)padmode=v end}
MaschineMikroMK3={isShiftPressed=function()return shift end}
for method,key in pairs({onPadEvent='pad',onWheelEvent='wheel',onSwitchEvent='switch',
onControllerTimer='timer',updateLEDs='led'})do
MaschineMikroMK3[method]=function()fallback[key]=fallback[key]+1 end
end
MaschineMikroMK3.updatePageSync=function(self)
fallback.sync=fallback.sync+1
if top~=1 then self.ActivePage={Name='BrowserPageMikroMK3'};jog=9;padmode=7 end
end
c=setmetatable({SwitchPressed={},PAD_LEDS={},ActivePage={Name='SamplingPageMikroMK3',Screen=screen,
updateScreen=function()nativeScreens=(nativeScreens or 0)+1 end}},{__index=MaschineMikroMK3})
samplingPage=c.ActivePage
function pad(index)c:onPadEvent(index,true,1);c:onPadEvent(index,false,0)end
function click()c:onSwitchEvent(3,true);c:onSwitchEvent(3,false)end
''')
lua.execute((Path(__file__).resolve().parents[1] / 'runtime/live-slicing.lua').read_text(encoding='utf-8'))
lua.execute(r'''
-- Recording and automatic slicing keep their existing controls.
c:onPadEvent(1,true,1);c:onWheelEvent(0,1);click();c:onControllerTimer()
assert(fallback.pad==1 and fallback.wheel==1 and fallback.switch==2 and applies==0 and not c.LiveSlice)
tab=true;manual=false;c:updatePageSync();assert(not c.LiveSlice)
manual=true;c:updatePageSync();assert(c.LiveSlice and jog==9 and padmode==0)
-- Existing pads audition; free pads cut at the preview position.
pad(1);assert(playing and focus==0 and #cuts==1)
position=5000;pad(2);assert(#cuts==2 and cuts[2]==5000 and focus==1)
c:onWheelEvent(0,1);assert(cuts[2]==6000)
shift=true;c:onWheelEvent(0,-1);assert(cuts[2]==5999);shift=false
-- Apply happens once, on release followed by the timer.
c:onSwitchEvent(3,true);c:onControllerTimer();assert(applies==0)
c:onSwitchEvent(3,false);c:onControllerTimer();c:onControllerTimer();assert(applies==1)
assert(screen.setBottomRowTextValue=='Slices applied')
-- A held click from a previous visit cannot apply slices on re-entry.
c:onSwitchEvent(3,true);tab=false;c:updatePageSync();tab=true;c:updatePageSync()
c:onSwitchEvent(3,false);c:onControllerTimer();assert(applies==1)
shift=true;click();shift=false;c:onControllerTimer();assert(applies==1)
-- Changing the Sound after a click cancels the queued operation.
click();sound={};c:onControllerTimer();assert(applies==1 and not c.LiveSlice.Pending)
-- A reentrant native Apply can change the page without leaving a pending action.
onApply=function()top=2;c:updatePageSync(true)end
click();c:onControllerTimer();assert(applies==2 and not c.LiveSlice and jog==9 and padmode==7)
c:onControllerTimer();assert(applies==2);onApply=nil
-- Held pads remain consumed on release after leaving; unrelated releases delegate.
top=1;c.ActivePage=samplingPage;c:updatePageSync(true)
c:onPadEvent(1,true,1);top=2;c:updatePageSync(true)
local before=fallback.pad;c:onPadEvent(1,false,0);assert(fallback.pad==before)
c:onPadEvent(4,false,0);assert(fallback.pad==before+1)
-- A full bank advances only after creating the sixteenth slice, not auditioning it.
top=1;c.ActivePage=samplingPage;cuts={};for i=1,15 do cuts[i]=(i-1)*1000 end
focus=14;playing=true;position=15000;c:updatePageSync(true);pad(16)
assert(#cuts==16 and c.LiveSlice.Bank==1)
shift=true;pad(15);shift=false;assert(c.LiveSlice.Bank==0)
pad(16);assert(#cuts==16 and c.LiveSlice.Bank==0)
shift=true;pad(16);shift=false;assert(c.LiveSlice.Bank==1)
-- The 128-slice limit and reverse boundary do not modify sample markers.
cuts={};for i=1,128 do cuts[i]=(i-1)*1000 end;focus=127;c.LiveSlice.Bank=7
pad(16);assert(#cuts==128 and c.LiveSlice.Bank==7)
shift=true;pad(16);assert(c.LiveSlice.Bank==7);c.LiveSlice.Bank=0;pad(15);assert(c.LiveSlice.Bank==0);shift=false
-- No preview means audition first, without silently creating a cut.
cuts={0,5000};focus=1;playing=false;c.LiveSlice.Bank=0;pad(3)
assert(#cuts==2 and playing and focus==1)
-- Empty containers initialize only on a deliberate pad press.
cuts={};focus=-1;playing=false;c:onControllerTimer();assert(#cuts==0)
pad(1);assert(#cuts==1 and cuts[1]==0 and playing)
-- Manual mode exit restores the original page's pad/jog modes.
c.LiveSlice.JogMode=0;tab=false;c:updatePageSync(true)
assert(not c.LiveSlice and jog==0 and padmode==1)
''')
print('PASS live slicing: manual-mode gate, preview cuts, fine edit, banks, release-only Apply, context cancellation and page-mode restoration')
