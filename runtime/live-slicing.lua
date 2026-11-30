-- Mikro live slicing. NI's installed SamplingHelper supplies the sample operations.
require "Scripts/Maschine/Helper/SamplingHelper"
local C=MaschineMikroMK3
local Base=C.LiveSliceOriginals
if not Base then
Base={Timer=C.onControllerTimer,Sync=C.updatePageSync,Pad=C.onPadEvent,
Wheel=C.onWheelEvent,Switch=C.onSwitchEvent,LEDs=C.updateLEDs}
C.LiveSliceOriginals=Base
end
local function Log(message)
pcall(function()
local directory=os.getenv("LOCALAPPDATA")
if not directory then return end
local path=directory.."/MaschineMikroBrowser/live-slicing.log"
local f=io.open(path,"a")
if f and f:seek("end")>262144 then f:close();f=io.open(path,"w") end
if f then f:write(os.date("%H:%M:%S "),message,"\n");f:close() end
end)
end
local function Context(self)
if not self.ActivePage or self.ActivePage.Name~="SamplingPageMikroMK3" or
NHLController:getPageStack():getTopPage()~=NI.HW.PAGE_SAMPLING or
not SamplingHelper.isOnTabSlice() or SamplingHelper.getSlicingMode()~=NI.DATA.MODE_MANUAL then return end
local sound=NI.DATA.StateHelper.getFocusSound(App)
local sample=NI.DATA.StateHelper.getFocusTransactionSample(App)
if not sound or not sample then return end
return sound,sample,sample:getSliceContainer()
end
local function ValidIndex(slices)
local index=slices:getFocusSliceIndex()
return index~=NPOS and index>=0 and index<slices:getNumSlices() and index or nil
end
function C:liveSliceExit()
local state=self.LiveSlice
if not state then return end
self.LiveSlice=nil
if NHLController:getJogWheelMode()==NI.HW.JOGWHEEL_MODE_CUSTOM then
NHLController:setJogWheelMode(state.JogMode)
end
-- A new page may already have selected its own pad mode in onShow().
if self.ActivePage==state.Page then NHLController:setPadMode(NI.HW.PAD_MODE_PAGE_DEFAULT) end
Log("leave")
end
function C:liveSliceSync()
local sound,sample,slices=Context(self)
local state=self.LiveSlice
if state and (state.Sound~=sound or state.Sample~=sample or state.Page~=self.ActivePage) then
self:liveSliceExit();state=nil
end
if not sound or not slices then return end
if not state then
state={Sound=sound,Sample=sample,Page=self.ActivePage,Bank=0,JogMode=NHLController:getJogWheelMode()}
self.LiveSlice=state
NHLController:setJogWheelMode(NI.HW.JOGWHEEL_MODE_CUSTOM)
local page=self.ActivePage
if not page.LiveSliceScreenOriginal then
page.LiveSliceScreenOriginal=page.updateScreen
page.updateScreen=function(p,...)
if self.LiveSlice and self.LiveSlice.Page==p then return self:liveSliceRender() end
return p.LiveSliceScreenOriginal(p,...)
end
end
Log("enter count="..slices:getNumSlices())
end
NHLController:setPadMode(NI.HW.PAD_MODE_NONE)
state.Bank=math.max(0,math.min(7,state.Bank))
return state,slices
end
function C:liveSliceRender()
local state=self.LiveSlice
if not state or self.ActivePage~=state.Page then return end
local slices=state.Sample:getSliceContainer()
local count=slices:getNumSlices()
local index=ValidIndex(slices)
local top="LIVE SLICE "..(state.Bank*16+1).."-"..(state.Bank*16+16)
local bottom="Pad 1: start"
if state.Notice then bottom=state.Notice
elseif index then
local range=slices:getFocusSliceFrameRange()
bottom="S"..(index+1).."/"..count.." "..tostring(range:getMin())
if self:isShiftPressed() then bottom=bottom.." FINE" end
elseif count>0 then bottom=tostring(count).." slices" end
state.Page.Screen:showTextInBottomRow():setTopRowIcon(""):setBottomRowIcon("")
:setTopRowText(top):setBottomRowText(bottom)
end
local function Safe(self,fn,...)
local ok,e=pcall(fn,self,...)
if not ok then
Log("ERROR "..tostring(e))
if self.LiveSlice then self.LiveSlice.Notice="See software";self.LiveSlice.Pending=nil end
end
return ok
end
function C:updatePageSync(force)
-- Release our modes before the destination page chooses its own modes.
if self.LiveSlice then
local ok,sound,sample=pcall(Context,self)
if ok and (sound~=self.LiveSlice.Sound or sample~=self.LiveSlice.Sample) then self:liveSliceExit() end
end
local result=Base.Sync(self,force)
Safe(self,self.liveSliceSync)
return result
end
function C:liveSlicePad(index)
local state,slices=self:liveSliceSync()
if not state then return end
state.Notice=nil
local count=slices:getNumSlices()
if self:isShiftPressed() then
if index==15 or index==16 then
local maxBank=math.min(7,math.floor(math.min(count,127)/16))
state.Bank=math.max(0,math.min(maxBank,state.Bank+(index==16 and 1 or -1)))
end
return
end
local target=state.Bank*16+index
if count==0 then
-- Initialize the manual slice container on an explicit pad press only.
SamplingHelper.sliceNoUndo()
count=slices:getNumSlices()
end
if count<1 then state.Notice="No slices";return end
if target<=count then
SamplingHelper.setFocusSlice(target,true)
Log("audition slice="..target)
return
end
if count>=128 then state.Notice="128 slices max";return end
if not NI.DATA.SamplePrehearAccess.isFocusedZonePlaying(App) then
SamplingHelper.setFocusSlice(count,true)
state.Notice="Playing: tap to cut"
return
end
-- The native split operation uses the audition position in the focused slice.
SamplingHelper.sliceFocusSlice()
local after=slices:getNumSlices()
Log("cut before="..count.." after="..after)
if after>count and after%16==0 and state.Bank==math.floor((after-1)/16) then
state.Bank=math.min(7,state.Bank+1)
end
end
function C:onPadEvent(index,trigger,value)
local held=self.LiveSlicePads
if not trigger and held and held[index] then held[index]=nil;return end
if not trigger then return Base.Pad(self,index,trigger,value) end
local ok,state=pcall(self.liveSliceSync,self)
if ok and state then
if trigger then
self.LiveSlicePads=self.LiveSlicePads or {};self.LiveSlicePads[index]=true
Safe(self,self.liveSlicePad,index)
Safe(self,self.liveSliceRender)
end
return
end
return Base.Pad(self,index,trigger,value)
end
function C:onWheelEvent(id,value)
local ok,state,slices=pcall(self.liveSliceSync,self)
if ok and state then
if value~=0 then Safe(self,function()
local index=ValidIndex(slices)
if not index then return end
state.Notice=nil
local start=slices:getFocusSliceFrameRange():getMin()
local delta=value*(self:isShiftPressed() and 1 or 1000)
NI.DATA.TransactionSampleAccess.moveSliceStart(App,state.Sample,index,math.max(0,start+delta),true,0)
Log("move slice="..(index+1).." delta="..delta)
self:liveSliceRender()
end) end
return
end
return Base.Wheel(self,id,value)
end
function C:onSwitchEvent(id,pressed)
if id==NI.HW.BUTTON_WHEEL then
if not pressed and self.LiveSliceWheelHeld then
local held=self.LiveSliceWheelHeld;self.LiveSliceWheelHeld=nil
self.SwitchPressed[id]=false
local state=self.LiveSlice
if state and held.Sound==state.Sound and held.Sample==state.Sample and not held.Shift then
state.Pending=held
end
return
end
local ok,state=pcall(self.liveSliceSync,self)
if ok and state then
self.SwitchPressed[id]=pressed
if pressed then self.LiveSliceWheelHeld={Sound=state.Sound,Sample=state.Sample,Shift=self:isShiftPressed()} end
return
end
end
return Base.Switch(self,id,pressed)
end
function C:onControllerTimer()
local result=Base.Timer(self)
Safe(self,function()
local state,slices=self:liveSliceSync()
if not state then return end
if state.NoticeTicks then state.NoticeTicks=state.NoticeTicks-1;if state.NoticeTicks<=0 then state.NoticeTicks=nil;state.Notice=nil end end
if state.Pending then
local pending=state.Pending;state.Pending=nil
if pending.Sound==state.Sound and pending.Sample==state.Sample and slices:getNumSlices()>0 then
-- Consume before invoking NI: applying may synchronously change pages or zones.
SamplingHelper.applySlicing()
Log("apply to focused Sound")
if self.LiveSlice==state then state.Notice="Slices applied";state.NoticeTicks=45 end
end
end
self:liveSliceRender()
end)
return result
end
function C:updateLEDs()
local result=Base.LEDs(self)
if self.LiveSlice then Safe(self,function()
SamplingHelper.updateSlicePagePadLeds(self.PAD_LEDS,self.LiveSlice.Bank,true)
end) end
return result
end
Log("loaded")
