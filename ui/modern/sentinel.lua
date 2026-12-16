-- SPDX-License-Identifier: MIT
-- Sentinel's own UI. Uses only the public Hailstone Lua window API.
-- Read the active pack's live palette. Missing libraries inherit host styling.
local theme_ok, T = pcall(dofile, "lib/theme.lua")
if not theme_ok or type(T) ~= "table" or (type(T.color) ~= "table" and type(T.C) ~= "table") then T = nil end
local Style
if T and T.color then
  local ok, value = pcall(dofile, "lib/style.lua")
  if ok and type(value) == "table" then Style = value end
end
local C, scale = {}, 1
local function refresh_theme()
  if T and T.frame then T.frame() end
  if T and T.TestPaletteCycle then T.TestPaletteCycle() end
  local c = T and (T.color or T.C)
  C.text = c and c.text
  C.muted = c and (c.muted or c.dim)
  C.heading = c and (c.heading or c.accent)
  C.accent = c and c.accent
  C.good = c and (c.good or c.accent)
  C.warning = c and (c.danger or c.endurance)
  C.error = c and (c.bad or c.hp)
  C.line = c and (c.separator or c.edge)
  C.active = c and (c.frameActive or c.selected)
  C.notification = c and c.chatBg
  C.notificationText = c and c.chatText
  C.title = c and (c.title or c.window)
  C.titleActive = c and (c.titleActive or C.title)
  C.border = c and (c.border or c.edge)
  scale = T and T.C and math.max(0.85,T.S or 1,(ui.GetIO().uiScale or 1)*0.85) or math.max(0.7,ui.GetIO().uiScale or 1)
end
-- Semantic alert colors are deliberately independent from the current UI palette.
local COLORS = {
  {"red", "Coral", {0.98,0.40,0.42}}, {"orange", "Orange", {1,0.58,0.29}},
  {"yellow", "Amber", {0.98,0.73,0.36}}, {"green", "Green", {0.50,0.86,0.48}},
  {"cyan", "Teal", {0.29,0.85,0.74}}, {"blue", "Blue", {0.42,0.68,1}},
  {"purple", "Lavender", {0.74,0.62,1}}, {"white", "White", {0.91,0.94,0.92}},
}
local SIZES = {{0,"Small"},{1,"Medium"},{2,"Large"},{3,"Extra large"},{4,"Huge"}}
local TONES = {{"chime","Chime"},{"alert","Alert"},{"critical","Critical"},{"question","Question"},{"default","Default"}}
local NO_ROWS = {}
local WHITE = {1,1,1}
local DARK = {0.08,0.09,0.11}
local BANNER_SIZES = {16,20,26,34,44}
local BANNER_HEIGHTS = {22,26,32,40,50}
local GAMEPAD_COLORS = {
  {"Text","text"},{"TextDisabled","dim","muted"},{"WindowBg","window"},{"PopupBg","popup"},
  {"ChildBg","window"},{"Border","edge","border"},{"FrameBg","raised","frame"},
  {"FrameBgHovered","hover","frameHover"},{"FrameBgActive","selected","frameActive"},
  {"Button","raised","frame"},{"ButtonHovered","selected","frameHover"},{"ButtonActive","accent"},
  {"Header","selected","frameActive"},{"HeaderHovered","hover","frameHover"},{"HeaderActive","selected","frameActive"},
  {"CheckMark","accent"},{"SliderGrab","accent"},{"SliderGrabActive","accent"},{"TitleBg","window"},
  {"TitleBgActive","titleActive"},{"Separator","edge","separator"},{"TextSelectedBg","selected","frameActive"},
}
local P, st
local status_frame, status, legacy_state, main_version, hud_version, hud_state
local clock_frame, now
local watchlist
local tab, selected, draft, search = "library", nil, nil, ""
local category, notice, notice_bad = "All categories", "", false
local share_in, share_out, inspected, delete_id = "", "", nil, nil
local preset_search, preset_category, preset_selected = "", "All categories", nil
local overlay_dragged = false
local overlay_height,overlay_signature
local active_timers, banner_height = NO_ROWS, 0
local timer_draft, timer_remove, timer_profile, timer_group_alpha_draft
local timer_layouts = {}

local function poll_ui()
  local frame=ui.GetFrameCount()
  if status_frame~=frame then
    status_frame=frame
    if not P then
      -- Hailstone 0.7.0 and 0.7.1 exposed the plugin bridge only under its former name.
      local client=hs or eq
      local plugin=client.Plugin("sentinel")
      if plugin then
        -- The host creates a closure for each member lookup on the plugin proxy.
        P={state=plugin.state,ui_status=plugin.ui_status,hud=plugin.hud,ui_time=plugin.ui_time,
          action=plugin.action,save=plugin.save,preview=plugin.preview,export=plugin.export,
          inspect=plugin.inspect,import=plugin.import,settings=plugin.settings,
          timer_save=plugin.timer_save,timer_action=plugin.timer_action,timer_layout=plugin.timer_layout}
      end
    end
    status=P and P.ui_status and P.ui_status()
    if type(status)~="number" then status=nil end
    -- Supports a loose UI file paired with a pre-optimization Sentinel DLL.
    legacy_state=not status and P and P.state() or nil
  end
  return status,legacy_state
end

local function clock_now()
  local frame=ui.GetFrameCount()
  if clock_frame~=frame then clock_frame,now=frame,P.ui_time() end
  return now
end

local function update_timers(timers)
  local sampled
  for _,timer in ipairs(timers or NO_ROWS) do
    if timer.deadline then
      sampled=sampled or clock_now()
      timer.remaining=math.max(0,timer.deadline-sampled)/1000
      timer.running=timer.remaining>0
      timer.finished=not timer.running
    end
  end
end

local function copy(t)
  local r = {}; for k,v in pairs(t or {}) do r[k] = type(v)=="table" and copy(v) or v end; return r
end
local function tint(c, text)
  if c then ui.TextColored(c[1],c[2],c[3],c[4] or 1,tostring(text or ""))
  else ui.Text(tostring(text or "")) end
end
local function push_color(slot,c,alpha)
  if not c then return 0 end
  ui.PushStyleColor(slot,c[1],c[2],c[3],alpha or c[4] or 1)
  return 1
end
local function muted(text)
  if C.muted then tint(C.muted,text) else ui.TextDisabled(tostring(text or "")) end
end
local function gap(n) ui.Dummy(0,(n or 4)*0.65*scale) end
local function line() ui.Separator() end
local function hint(text) if ui.IsItemHovered() then ui.SetTooltip(text) end end
local function color(id)
  for _,v in ipairs(COLORS) do if v[1]==id then return v[3] end end; return COLORS[5][3]
end
local function label(list,id)
  for _,v in ipairs(list) do if (v.id or v[1])==id then return v.label or v[2] end end
  return tostring(id or "Choose one")
end
local function visible_label(value)
  return value:gsub("#+",function(marks) return ("# "):rep(#marks):sub(1,-2) end)
end
local function result(r,success)
  -- A button in the manager can change the HUD before its callback runs.
  status_frame=nil
  if r and r.ok then notice,notice_bad = success or "Saved.",false; return true end
  notice,notice_bad = (r and r.error) or "Sentinel could not complete this action.",true; return false
end
local function act(op,id,message) return result(P.action(op,id or ""),message) end
local function export_alerts(id)
  local value=P.export(id or "")
  if type(value)=="string" then share_out=value; return true end
  result(value); return false
end
local function sounds_path()
  local config=st.config_path or ""
  local dir=config:match("^(.*[/\\])[^/\\]+$")
  return dir and (dir.."Sounds") or "the character's Sentinel settings folder / Sounds"
end
local function selected_alert()
  for _,a in ipairs(st.alerts or {}) do if a.id==selected then return a end end
  return nil
end
local function event_for(id)
  for _,e in ipairs(st.catalog or {}) do if e.id==id then return e end end
  return {label=tostring(id or "Event"),help="Choose when this alert should notify you."}
end
local function combo(id,list,current,width)
  ui.SetNextItemWidth(width or -1)
  local value=current
  if ui.BeginCombo(id,label(list,current)) then
    for _,v in ipairs(list) do
      local key = v.id or v[1]
      if ui.Selectable((v.label or v[2]).."##"..tostring(key),current==key) then value=key end
    end
    ui.EndCombo()
  end
  return value
end
local function check(id,v) local n,changed=ui.Checkbox(id,v==true); return changed and n or (not changed and v==true) end
local function textfield(id,v,help,capacity,width)
  ui.SetNextItemWidth(width or -1)
  local n=ui.InputTextWithHint(id,help or "",tostring(v or ""),capacity or 256)
  return n
end
local function heading(_,title,desc)
  tint(C.heading,title)
  if desc then ui.PushTextWrapPos(0);muted(desc);ui.PopTextWrapPos() end
  gap(5)
end
local function section(n,title)
  gap(6);tint(C.heading,string.format("%02d",n).."  "..title);line();gap(2)
end
local function field(label_text) gap(2);muted(label_text) end
local function primary(text,w,h) return ui.Button(text,w or 0,h or 26*scale) end
local function setstyles()
  refresh_theme()
  local nc,nv=0,0
  if Style then
    Style.Push()
  elseif T then
    -- Same live Gamepad tokens as lib/window.lua, with ordinary resizable geometry.
    local c=T.C or T.color
    for _,entry in ipairs(GAMEPAD_COLORS) do
      local slot=ui.Col[entry[1]]
      if slot then nc=nc+push_color(slot,c[entry[2]] or c[entry[3]]) end
    end
  end
  ui.PushStyleVar(ui.StyleVar.WindowPadding,12*scale,9*scale)
  ui.PushStyleVar(ui.StyleVar.FramePadding,8*scale,4*scale)
  ui.PushStyleVar(ui.StyleVar.ItemSpacing,7*scale,4*scale)
  nv=3
  if T and T.C then
    local px=T.px
    local small=px and px(10) or 10*scale
    ui.PushStyleVar(ui.StyleVar.WindowRounding,px and px(18) or 18*scale)
    ui.PushStyleVar(ui.StyleVar.FrameRounding,small)
    ui.PushStyleVar(ui.StyleVar.ChildRounding,small)
    nv=nv+3
  end
  return nc,nv
end
local function clearstyles(c,v)
  ui.PopStyleVar(v)
  if c>0 then ui.PopStyleColor(c) end
  if Style then Style.Pop() end
end
local function header()
  local x,y=ui.GetCursorScreenPos();local w=ui.GetContentRegionAvail()
  local count=0;for _,a in ipairs(st.alerts or {}) do if a.enabled then count=count+1 end end
  local status=not st.enabled and "Paused" or (st.in_zone and "Watching" or "Waiting for zone")
  tint(st.enabled and C.good or C.warning,status.."  /  "..count.." active")
  if w>620*scale then ui.SameLine();muted((st.character or "").."  /  "..tostring(st.zone_name or "No zone")) end
  ui.SetCursorScreenPos(x+w-124*scale,y)
  if ui.Button(st.enabled and "Pause alerts" or "Resume alerts",124*scale,25*scale) then
    act("toggle",nil,"Sentinel "..(st.enabled and "paused." or "resumed."))
  end
  ui.SetCursorScreenPos(x,y+30*scale);line();gap(3)
end

local function newdraft(a)
  if draft then notice,notice_bad="Finish or cancel your current edits before starting another alert.",true; return end
  draft=copy(a or {name="New alert",event="health_below",enabled=true,category="Personal",section="",subsection="",zone_id=0,
    subject="",threshold=30,message="",cooldown=10,chat=true,overlay=true,sound=true,speech=false,volume=80,tone="alert",
    sound_file="",speech_text="",voice=0,rate=0,color="cyan",size=2,duration=4})
  tab="library"; notice=""; delete_id=nil
end
local function number(v)
  local n=tonumber(v)
  return n and string.format("%g",n) or tostring(v or 0)
end
local function timer_event(event)
  return event=="timer_remaining"
end
local function find_timer(id)
  for _,timer in ipairs(st.timers or {}) do if timer.id==id then return timer end end
end
local function timer_reference(id)
  local timer=find_timer(id)
  if timer then return '"'..timer.name..'"' end
  if id=="unassigned-timer" then return "(choose a timer again)" end
  return (id and id~="") and "(missing timer)" or "(choose a timer)"
end
local function unlinked_timer(id)
  return id and id~="" and not find_timer(id)
end
local function timer_picker(label_id,id,empty_label)
  local list={{"",empty_label}}
  local counts={}
  for _,timer in ipairs(st.timers or {}) do counts[timer.name]=(counts[timer.name] or 0)+1 end
  for _,timer in ipairs(st.timers or {}) do
    local title=visible_label(timer.name).." ("..timer.duration.."s)"
    if counts[timer.name]>1 then title=title.." · "..timer.id end
    list[#list+1]={timer.id,title}
  end
  if unlinked_timer(id) then list[#list+1]={id,id=="unassigned-timer" and "Choose a timer again" or "Missing timer"} end
  return combo(label_id,list,id or "")
end
local function missing_rule_timer(a)
  return (timer_event(a.event) and not find_timer(a.subject)) or
    unlinked_timer(a.timer_id)
end
local function description(a)
  if timer_event(a.event) then
    local prefix="Timer "..timer_reference(a.subject)
    local seconds=tonumber(a.threshold) or 0
    if seconds==0 then return prefix.." finishes" end
    return prefix.." reaches "..number(seconds).." seconds remaining"
  end
  local e=event_for(a.event)
  local s=e.label or tostring(a.event)
  if a.subject and a.subject~="" then s=s..' "'..a.subject..'"' end
  if tostring(a.event):match("_below$") then s=s.." at "..number(a.threshold or 0).."%"
  elseif a.event=="buff_fading" then s=s.." within "..number(a.threshold or 0).." seconds"
  elseif a.event=="spawn_appears" or a.event=="player_appears" then s=s.." within "..number(a.threshold or 0).." units"
  elseif e.threshold_label and e.threshold_label~="" then s=s.." ("..number(a.threshold or 0)..")" end
  return s
end
local function sentence(a)
  local outs={}
  if a.overlay then outs[#outs+1]="an on-screen banner" end
  if a.chat then outs[#outs+1]="a chat message" end
  if a.sound then outs[#outs+1]="a sound" end
  if a.speech then outs[#outs+1]="spoken words" end
  local effects={}
  if a.timer_id and a.timer_id~="" then effects[#effects+1]="start or restart timer "..timer_reference(a.timer_id) end
  if #outs>0 then effects[#effects+1]="notify me with "..table.concat(outs,", ") end
  if #effects==0 then effects[1]="no results are selected" end
  local condition=description(a)
  if timer_event(a.event) then condition=condition:gsub("^Timer","timer") else condition=condition:lower() end
  return "When "..condition..", "..table.concat(effects," and ").."."
end

local function editor()
  local e=event_for(draft.event)
  heading("RULE BUILDER",draft.id and "Refine your alert" or "Create your alert","Start with the moment that matters. Choose how it reaches you.")
  if ui.Button("Cancel edits") then draft=nil; return end
  ui.SameLine()
  if primary("Save alert") then
    local r=P.save(draft)
    if result(r,"Alert saved.") then selected=r.id or draft.id; draft=nil; return end
  end
  ui.SameLine()
  if ui.Button("Preview") then result(P.preview(draft),"Preview sent. Test alerts are marked in Activity.") end
  if draft.timer_id and draft.timer_id~="" then hint("Shows a sample countdown if the result timer is idle.") end
  field("Alert name"); draft.name=textfield("##name",draft.name,"Give this alert a memorable name",160)
  section(1,"WHEN SHOULD SENTINEL NOTIFY YOU?")
  field("Event")
  local prior_event=draft.event
  draft.event=combo("##event",st.catalog or {},prior_event)
  if timer_event(draft.event)~=timer_event(prior_event) then
    draft.subject=""
    if timer_event(draft.event) then draft.threshold=0 end
  end
  e=event_for(draft.event)
  ui.PushTextWrapPos(0); muted(e.help or ""); ui.PopTextWrapPos()
  if timer_event(draft.event) then
    field("Timer bar")
    draft.subject=timer_picker("##eventtimer",draft.subject,"Choose a timer")
  elseif e.subject_label and e.subject_label~="" then
    field(e.subject_label); draft.subject=textfield("##subject",draft.subject,"Enter a name or text to watch",512)
  end
  if e.threshold_label and e.threshold_label~="" then
    field(e.threshold_label)
    ui.SetNextItemWidth(-1)
    local text=ui.InputText("##threshold",tostring(draft.threshold or 0),12,ui.InputTextFlags.CharsDecimal)
    draft.threshold=tonumber(text) or draft.threshold
    if draft.event=="timer_remaining" then muted("Use 0 to trigger when the timer finishes.") end
  end
  field("Cooldown between notifications (seconds)")
  ui.SetNextItemWidth(-1); draft.cooldown=ui.SliderInt("##cooldown",math.floor(draft.cooldown or 10),0,300,tostring(draft.cooldown or 10).." seconds")
  hint("A condition alerts when it becomes true. Cooldown limits repeated events. It does not create a repeating alarm.")
  section(2,"WHAT SHOULD SENTINEL DO?")
  draft.overlay=check("On-screen banner",draft.overlay); ui.SameLine(); draft.chat=check("Chat message",draft.chat)
  draft.sound=check("Play a sound",draft.sound); ui.SameLine(); draft.speech=check("Speak the message",draft.speech)
  field("Start or restart a timer")
  draft.timer_id=timer_picker("##resulttimer",draft.timer_id,"No timer started")
  if unlinked_timer(draft.timer_id) or (timer_event(draft.event) and unlinked_timer(draft.subject)) then
    tint(C.warning,"Choose an existing timer to replace the missing link.")
  end
  if #(st.timers or {})==0 then
    muted("Create a timer in Timer bars to use it here.")
    if ui.SmallButton("Open Timer bars") then tab="timers" end
  end
  if draft.overlay or draft.chat or draft.sound or draft.speech then
    field("Message (leave empty for a helpful automatic message)")
    draft.message=textfield("##message",draft.message,"For example: Heal {C} now!",1024)
    muted("Tokens: {C} your name  /  {L} matched text  /  {COUNTER} times fired")
    muted("Chat patterns can also insert captures such as {S1} and {N1}.")
  end
  if draft.overlay then
    field("Banner color"); draft.color=combo("##color",COLORS,draft.color)
    field("Banner size"); draft.size=combo("##size",SIZES,draft.size or 2)
    field("Time on screen"); ui.SetNextItemWidth(-1)
    draft.duration=ui.SliderFloat("##duration",draft.duration or 4,0.5,30)
  end
  if draft.sound then
    gap(5)
    if not st.audio_available then tint(C.warning,"No audio output is available right now. Banners and chat messages still work.") end
    field("Sound"); draft.tone=combo("##tone",TONES,draft.tone or "alert")
    field("Custom WAV file (optional)")
    local sounds={{"","Use built-in sound"}}
    for _,f in ipairs(st.sounds or {}) do sounds[#sounds+1]={f,f} end
    draft.sound_file=combo("##soundfile",sounds,draft.sound_file or "")
    hint("Place WAV files in "..sounds_path()..", then rescan. Use a plain filename.")
    if ui.SmallButton("Rescan sounds") then act("rescan_sounds",nil,"Sound list refreshed.") end
    field("Volume"); ui.SetNextItemWidth(-1); draft.volume=ui.SliderInt("##volume",draft.volume or 80,0,100)
  end
  if draft.speech then
    gap(5)
    if not st.speech_available then tint(C.warning,"Speech is unavailable right now. Check Custom sounds and speech in Settings & help.") end
    field("Spoken message (empty uses the alert message)")
    draft.speech_text=textfield("##speech",draft.speech_text,"Time to heal",1024)
    field("Voice"); draft.voice=combo("##voice",{{0,"System default"},{1,"Alternate system voice"}},draft.voice or 0)
    field("Speech rate"); ui.SetNextItemWidth(-1); draft.rate=ui.SliderInt("##rate",draft.rate or 0,-10,10)
  end
  section(3,"KEEP IT ORGANIZED")
  field("Category"); draft.category=textfield("##category",draft.category,"Personal, Raids, or your own category",80)
  field("Section"); draft.section=textfield("##section",draft.section,"Optional: encounter or activity",80)
  field("Subsection"); draft.subsection=textfield("##subsection",draft.subsection,"Optional: phase or group",80)
  field("Zone restriction (0 = any zone)")
  ui.SetNextItemWidth(-1)
  local z=ui.InputText("##zone",tostring(draft.zone_id or 0),12,ui.InputTextFlags.CharsDecimal)
  draft.zone_id=tonumber(z) or draft.zone_id
  if ui.SmallButton("Use this zone") then draft.zone_id=st.zone_id or 0 end
  ui.SameLine(); if ui.SmallButton("Any zone") then draft.zone_id=0 end
  gap(5); draft.enabled=check("Enable this alert after saving",draft.enabled)
  gap(12); line(); ui.TextWrapped(sentence(draft)); gap(12)
  if primary("Save alert##bottom",145) then
    local r=P.save(draft); if result(r,"Alert saved.") then selected=r.id or draft.id; draft=nil end
  end
end

local function prepare_watchlist()
  local cats={{"All categories","All categories"}}; local seen={}
  local ordered,groups={},{}
  for _,a in ipairs(st.alerts or NO_ROWS) do
    local c=a.category or "Personal"
    if not seen[c] then seen[c]=true; cats[#cats+1]={c,c} end
    local section,subsection=a.section or "",a.subsection or ""
    local key=table.concat({a.category or "",section,subsection},"\t")
    local group=groups[key] or (#ordered+1)
    groups[key]=group
    ordered[#ordered+1]={alert=a,group=group,name=(a.name or ""):lower(),
      heading=c..(section~="" and " / "..section or "")..(subsection~="" and " / "..subsection or ""),
      haystack=table.concat({a.name or "",a.category or "",section,subsection,event_for(a.event).label or ""}," "):lower(),
      button=(a.enabled and "  " or "[off] ")..(a.name or "Untitled").."##"..tostring(a.id)}
  end
  table.sort(ordered,function(a,b)
    if a.group~=b.group then return a.group<b.group end
    return a.name<b.name
  end)
  watchlist={alerts=st.alerts,catalog=st.catalog,categories=cats,ordered=ordered}
end

local function library_list(w,h)
  if not main_version or not watchlist or watchlist.alerts~=st.alerts or watchlist.catalog~=st.catalog then
    prepare_watchlist()
  end
  ui.BeginChild("##librarylist",w,h,true)
  tint(C.accent,"YOUR WATCHLIST")
  search=textfield("##search",search,"Search alerts, events, or sections")
  category=combo("##categories",watchlist.categories,category)
  gap(3)
  if primary("+ New alert",-1) then newdraft() end
  gap(6); line()
  local found,lastgroup=0,nil
  local needle=search:lower()
  for _,row in ipairs(watchlist.ordered) do
    local a=row.alert
    if (category=="All categories" or a.category==category) and row.haystack:find(needle,1,true) then
      found=found+1
      if row.heading~=lastgroup then gap(7); muted(row.heading); lastgroup=row.heading end
      local is_selected=selected==a.id and not draft
      local pushed=push_color(ui.Col.Text,a.enabled and C.text or C.muted)
      if ui.Selectable(row.button,is_selected,0,0,23*scale) then
        if not draft then selected=a.id end
      end
      if pushed>0 then ui.PopStyleColor(pushed) end
      if ui.IsItemHovered() then
        ui.SetTooltip(description(a)..(draft and "\nFinish or cancel your edits before selecting another alert." or ""))
      end
    end
  end
  if found==0 then gap(12); ui.TextWrapped(search~="" and "No alerts match your search." or "A quiet watchlist. Add your first alert or explore Starter kits.") end
  gap(8); muted(found.." of "..#watchlist.ordered.." alerts")
  ui.EndChild()
end
local function details(a)
  if not a then
    heading("WELCOME TO YOUR WATCH","Notice the moment.","Stay in the fight. Sentinel keeps an eye on what matters.")
    gap(16)
    tint(C.accent,"01   CHOOSE YOUR MOMENT")
    ui.TextWrapped("Watch health and resources, buffs, casts, nearby spawns, chat, and more.")
    gap(13); tint(C.accent,"02   MAKE IT YOURS")
    ui.TextWrapped("Pick a clear banner, a sound, a chat message, or a spoken reminder. Preview before saving.")
    gap(13); tint(C.accent,"03   PLAY WITH CONFIDENCE")
    ui.TextWrapped("Rules watch automatically. Pause them all with one click whenever you need quiet.")
    gap(22)
    if primary("Explore starter kits",190,36) then tab="presets" end
    ui.SameLine(); if ui.Button("Create my own",155,36) then newdraft() end
    gap(18); muted("Open anytime with /sentinel or the Plugins menu.")
    return
  end
  heading("ALERT DETAILS",a.name or "Untitled",a.enabled and "This rule is enabled." or "This rule is paused.")
  if primary("Edit alert") then newdraft(a); return end
  ui.SameLine(); if ui.Button("Preview") then act("test",a.id,"Preview sent.") end
  if a.timer_id and a.timer_id~="" then hint("Shows a sample countdown if the result timer is idle.") end
  ui.SameLine(); if ui.Button(a.enabled and "Pause rule" or "Enable rule") then act("toggle_alert",a.id,"Rule updated.") end
  gap(16); tint(C.accent,"WHEN"); ui.TextWrapped(description(a)); gap(5)
  ui.TextWrapped(event_for(a.event).help or "")
  gap(14); tint(C.accent,"THEN"); ui.TextWrapped(sentence(a))
  if missing_rule_timer(a) then
    gap(5); tint(C.warning,"Edit the alert to choose a timer. You can create one in Timer bars.")
  end
  if a.message and a.message~="" then gap(8);ui.TextWrapped(a.message) end
  gap(14); line(); gap(6)
  local function detail(k,v) muted(k);ui.SameLine(125*scale);ui.Text(v) end
  detail("Cooldown",number(a.cooldown or 0).." seconds")
  detail("Scope",(tonumber(a.zone_id) or 0)==0 and "Any zone" or ("Zone "..a.zone_id))
  detail("Collection",a.category or "Personal")
  if a.section and a.section~="" then detail("Section",a.section) end
  if a.subsection and a.subsection~="" then detail("Subsection",a.subsection) end
  gap(20)
  if ui.Button("Duplicate") then act("duplicate",a.id,"Alert duplicated.") end
  ui.SameLine(); if ui.Button("Share this alert") and export_alerts(a.id) then tab="sharing" end
  ui.SameLine()
  local pushed=push_color(ui.Col.Text,C.error)
  if ui.Button("Delete") then delete_id=a.id end
  if pushed>0 then ui.PopStyleColor(pushed) end
  if delete_id==a.id then
    gap(9); tint(C.warning,"Delete this alert permanently?")
    if ui.Button("Keep alert") then delete_id=nil end
    ui.SameLine(); if ui.Button("Yes, delete") then
      if act("delete",a.id,"Alert deleted.") then delete_id=nil; selected=nil end
    end
  end
end
local function library()
  local w,h=ui.GetContentRegionAvail()
  local lw=math.min(260*scale,math.max(215*scale,w*0.29)); local narrow=w<620*scale
  library_list(narrow and w or lw,narrow and 230 or h)
  if not narrow then ui.SameLine() end
  ui.BeginChild("##details",narrow and w or 0,narrow and 400 or h,false)
  if draft then editor() else details(selected_alert()) end
  ui.EndChild()
end

local function presets()
  local width=ui.GetContentRegionAvail()
  local filters={{"All categories","All categories"}};local groups={}
  for _,a in ipairs(st.presets or {}) do
    local group=event_for(a.event).group or a.category or "General"
    if not groups[group] then groups[group]=#filters;filters[#filters+1]={group,group} end
  end
  preset_search=textfield("##presetsearch",preset_search,"Search starter kits",256,width*0.60)
  ui.SameLine();preset_category=combo("##presetcategory",filters,preset_category,width*0.40-8*scale)
  local filtered={}
  for i,a in ipairs(st.presets or {}) do
    local e=event_for(a.event);local group=e.group or a.category or "General"
    local hay=table.concat({a.name or "",a.description or "",e.label or "",group}," "):lower()
    if (preset_category=="All categories" or preset_category==group) and hay:find(preset_search:lower(),1,true) then
      filtered[#filtered+1]={alert=a,key=a.id or tostring(i),group=group}
    end
  end
  table.sort(filtered,function(a,b)
    if a.group~=b.group then return groups[a.group]<groups[b.group] end
    return (a.alert.name or "")<(b.alert.name or "")
  end)
  local chosen
  for _,v in ipairs(filtered) do if v.key==preset_selected then chosen=v end end
  chosen=chosen or filtered[1]
  if chosen then preset_selected=chosen.key end
  gap(4)
  local w,h=ui.GetContentRegionAvail();local listw=math.floor(w*0.48)
  ui.BeginChild("##presetlist",listw,h,true)
  muted(#filtered.." of "..#(st.presets or {}).." starter kits")
  local lastgroup
  for _,v in ipairs(filtered) do
    if v.group~=lastgroup then gap(4);tint(C.heading,v.group);lastgroup=v.group end
    if ui.Selectable((v.alert.name or "Starter alert").."##preset-"..v.key,v.key==preset_selected,0,0,22*scale) then
      preset_selected=v.key;chosen=v
    end
  end
  if #filtered==0 then ui.TextWrapped("No starter kits match. Try another category or search.") end
  ui.EndChild();ui.SameLine()
  ui.BeginChild("##presetdetails",0,h,false)
  if chosen then
    local a=chosen.alert
    heading("",a.name or "Starter alert",a.description)
    if primary("Customize this alert",180*scale) then local d=copy(a);d.id=nil;newdraft(d) end
    gap(8);tint(C.heading,"When");ui.TextWrapped(description(a))
    gap(8);tint(C.heading,"Notifications");ui.TextWrapped(sentence(a))
    if a.message and a.message~="" then gap(6);ui.TextWrapped(a.message) end
    gap(8);line();gap(5)
    ui.TextWrapped("Customize opens an editable draft. Review the rule, adjust its notifications, then save it to your alerts.")
    if ui.Button("Preview starter") then result(P.preview(a),"Starter preview sent.") end
  end
  ui.EndChild()
end
local function activity()
  heading("ACTIVITY","Your recent moments.","See what fired, what it said, and whether it was a preview.")
  if ui.Button("Clear activity") then act("clear_history",nil,"Activity cleared.") end
  gap(8)
  if #(st.history or {})==0 then gap(20); tint(C.accent,"Nothing to report. You're all caught up."); ui.TextWrapped("Your alerts will appear here as they happen. Use Preview on any rule to try it out.") end
  for i,v in ipairs(st.history or {}) do
    ui.PushID("history"..i)
    tint(C.heading,v.name or "Alert")
    ui.SameLine(); muted(v.test and "PREVIEW" or "LIVE")
    if v.time and v.time~="" then ui.SameLine(); muted(v.time) end
    ui.TextWrapped(v.message or ""); gap(5); line(); gap(5)
    ui.PopID()
  end
end
local function sharing()
  heading("BETTER TOGETHER","Share the watch.","Send a rule or a complete collection. Imports are reviewed and added paused.")
  tint(C.accent,"EXPORT")
  if primary("Export all alerts") then export_alerts("") end
  ui.SameLine()
  if selected_alert() and ui.Button("Export selected") then export_alerts(selected) end
  gap(4); muted("Select the text below, then press Ctrl+C. Send it however you prefer.")
  ui.SetNextItemWidth(-1)
  share_out=ui.InputTextMultiline("##export",share_out,131072,-1,100,ui.InputTextFlags.ReadOnly)
  gap(12); tint(C.accent,"IMPORT")
  muted("Click below and press Ctrl+V, then review the alerts before adding them.")
  ui.SetNextItemWidth(-1)
  local incoming,changed=ui.InputTextMultiline("##import",share_in,131072,-1,120)
  share_in=incoming; if changed then inspected=nil end
  if ui.Button("Review import") then
    inspected=P.inspect(share_in)
    result(inspected,"Import checked. Review the rules below.")
  end
  ui.SameLine(); if ui.Button("Clear text") then share_in=""; inspected=nil end
  if inspected and inspected.ok then
    gap(10); tint(C.accent,tostring(#(inspected.alerts or {})).." alerts ready for review")
    local has_timers=false
    for _,a in ipairs(inspected.alerts or {}) do
      ui.BulletText((a.name or "Untitled").."  /  "..description(a))
      has_timers=has_timers or timer_event(a.event) or (a.timer_id and a.timer_id~="")
    end
    gap(5); ui.TextWrapped("These rules will be added as separate, paused alerts. Enable the ones you want after reviewing their settings.")
    if has_timers then ui.TextWrapped("Check timer conditions and results in the alert editor before enabling imported rules.") end
    gap(5)
    if primary("Add reviewed alerts (paused)",260) then
      local r=P.import(share_in)
      if result(r,tostring(r and r.count or 0).." alerts imported, paused and ready to review.") then inspected=nil; share_in="" end
    end
  end
end

local function timer_clock(seconds)
  local n=math.max(0,math.ceil(seconds or 0))
  if n>=3600 then return string.format("%d:%02d:%02d",n//3600,n//60%60,n%60) end
  return string.format("%d:%02d",n//60,n%60)
end
local function timer_display_clock(timer)
  if timer.finished then return "Done" end
  local seconds=math.ceil(timer.remaining or 0)
  if timer.clock_seconds~=seconds then
    timer.clock_seconds,timer.clock_text=seconds,timer_clock(seconds)
  end
  return timer.clock_text
end
local function timer_color(timer)
  local remaining=timer.remaining or 0
  if timer.running or timer.finished then
    if timer.critical_at>0 and remaining<=timer.critical_at then return color(timer.critical_color) end
    if timer.warning_at>0 and remaining<=timer.warning_at then return color(timer.warning_color) end
  end
  return color(timer.color)
end
local function timer_status(timer)
  if timer.running then return timer_display_clock(timer).." left" end
  if timer.finished then return "Done" end
  return "Ready"
end
local function set_timer_profile(profile)
  if profile and profile~="" and timer_profile~=profile then
    timer_profile=profile
    timer_draft,timer_remove,timer_group_alpha_draft=nil,nil,nil
    timer_layouts={}
    if draft and (timer_event(draft.event) or (draft.timer_id and draft.timer_id~="")) then
      draft,selected=nil,nil
    end
  end
end
local function timer_action(op,id,message)
  return result(P.timer_action(op,id==nil and "" or id),message)
end
local function minimize_timer(plugin,id,layout)
  local label=id=="group" and "Timer pane" or "Timer"
  return result(plugin.timer_layout(id,layout.x,layout.y,layout.width,layout.height,not layout.minimized),
    label..(layout.minimized and " expanded." or " minimized."))
end
local function edit_timer(timer)
  timer_draft=timer and copy(timer) or {name="",duration=60,color="cyan",alpha=100,warning_at=0,warning_color="yellow",
    critical_at=0,critical_color="red"}
  for _,key in ipairs({"duration","warning_at","critical_at","dismiss_after"}) do timer_draft[key]=tostring(timer_draft[key] or 0) end
  timer_remove=nil
end
local function save_timer(start)
  local d=timer_draft
  local name=d.name:match("^%s*(.-)%s*$")
  local duration=math.tointeger(tonumber(d.duration))
  local dismiss_after=math.tointeger(tonumber(d.dismiss_after))
  local warning=math.tointeger(tonumber(d.warning_at))
  local critical=math.tointeger(tonumber(d.critical_at))
  local message
  if name=="" then message="Enter a name for this timer."
  elseif not duration or duration<1 or duration>86400 then message="Duration must be a whole number from 1 to 86,400 seconds."
  elseif not dismiss_after or dismiss_after<0 or dismiss_after>86400 then message="The hide delay must be a whole number from 0 to 86,400 seconds."
  elseif not warning or not critical or warning<0 or critical<0 or warning>duration or critical>duration then
    message="Enter whole seconds between 0 and the duration for each color threshold."
  elseif warning>0 and critical>=warning then message="Critical must have fewer seconds remaining than warning." end
  if message then result({ok=false,error=message});return end
  local saved=P.timer_save({id=d.id,name=name,duration=duration,dismiss_after=dismiss_after,color=d.color,alpha=d.alpha,warning_at=warning,
    warning_color=d.warning_color,critical_at=critical,critical_color=d.critical_color})
  if result(saved,"Timer saved.") then
    timer_draft=nil
    if start then timer_action("start",saved.id or d.id,"Timer started.") end
  end
end
local function timer_editor()
  local d=timer_draft
  heading("",d.id and "Edit timer" or "New timer")
  field("Name")
  d.name=textfield("##timername",d.name,"Example: Lesson refresh",81)
  field("Duration in seconds")
  d.duration=textfield("##timerduration",d.duration,"1 to 86400",32,145*scale)
  field("Hide after finishing (seconds)")
  d.dismiss_after=textfield("##timerdismissafter",d.dismiss_after,"0 keeps it visible",32,145*scale)
  ui.SameLine();muted("0 keeps the finished bar visible.")
  field("Starting color")
  d.color=combo("##timercolor",COLORS,d.color,208*scale)
  field("Opacity (%)")
  ui.SetNextItemWidth(208*scale)
  d.alpha=ui.SliderInt("##timeropacity",d.alpha or 100,10,100)
  gap(9)
  ui.TextWrapped("Set a color change in seconds remaining. Enter 0 to turn it off.")
  for _,condition in ipairs({{"warning","Warning"},{"critical","Critical"}}) do
    local key,title=condition[1],condition[2]
    field(title.." seconds remaining")
    d[key.."_at"]=textfield("##timer"..key,d[key.."_at"],"0 to disable",32,145*scale)
    ui.SameLine()
    d[key.."_color"]=combo("##timer"..key.."color",COLORS,d[key.."_color"],150*scale)
  end
  gap(12)
  if primary(d.id and "Save changes" or "Save timer") then save_timer(false) end
  if not d.id then
    ui.SameLine();if primary("Save & start") then save_timer(true) end
  end
  ui.SameLine();if ui.Button("Cancel timer edits") then timer_draft=nil;notice="" end
end
local function timers()
  if not st.in_zone then
    ui.TextWrapped("Enter the world to manage this character's timers.")
    return
  end
  if timer_draft then timer_editor();return end
  update_timers(st.timers)
  if primary("+ New timer") then edit_timer() end
  ui.SameLine()
  local locked=st.timers_locked==true
  local next_locked=check("Lock timer bars",locked)
  if next_locked~=locked then timer_action(next_locked and "lock" or "unlock",nil,next_locked and "Timer bars locked." or "Timer bars unlocked.") end
  ui.SameLine()
  local grouped=st.timers_grouped==true
  local pane=grouped and st.timer_group_layout
  local next_grouped=check("Group timer bars",grouped)
  if next_grouped~=grouped and timer_action(next_grouped and "group" or "separate",nil,
      next_grouped and "Showing a single timer pane." or "Showing separate timer bars.") then
    timer_group_alpha_draft=nil
  end
  gap(4)
  if locked then
    ui.TextWrapped("Locked bars let clicks pass through. Unlock to move or resize them.")
  elseif pane and pane.title_bar==false then
    ui.TextWrapped("Drag the timer pane by an empty area. Resize from the lower-right corner.")
  else
    ui.TextWrapped(grouped and "Drag the timer pane by its title. Resize from the lower-right corner."
      or "Drag a running bar by its title. Resize from the lower-right corner.")
  end
  if pane then
    if ui.Button(pane.minimized and "Expand pane" or "Minimize pane") then minimize_timer(P,"group",pane) end
    ui.SameLine()
    local hidden=pane.background==false
    local next_hidden=check("Hide pane background",hidden)
    if next_hidden~=hidden and timer_action("group_background",not next_hidden,
        next_hidden and "Pane background hidden." or "Pane background shown.") then hidden=next_hidden end
    ui.SameLine()
    local title_hidden=pane.title_bar==false
    local next_title_hidden=check("Hide pane title bar",title_hidden)
    if next_title_hidden~=title_hidden then
      timer_action("group_title",not next_title_hidden,next_title_hidden and "Pane title bar hidden." or "Pane title bar shown.")
    end
    if not hidden then
      field("Pane background opacity (%)")
      ui.SetNextItemWidth(185*scale)
      local alpha,changed=ui.SliderInt("##timerpaneopacity",timer_group_alpha_draft or pane.alpha or 100,10,100)
      if changed then timer_group_alpha_draft=alpha end
      if timer_group_alpha_draft then
        ui.SameLine();if ui.Button("Apply background opacity") and timer_action("group_alpha",alpha,"Pane background opacity saved.") then
          timer_group_alpha_draft=nil
        end
      end
    end
  end
  if #(st.timers or {})==0 then
    gap(12)
    ui.TextWrapped("Create a timer and start it when you're ready for the countdown.")
  end
  for _,t in ipairs(st.timers or {}) do
    ui.PushID(t.id)
    gap(6);line();gap(3)
    tint(C.heading,t.name)
    muted(timer_clock(t.duration).." duration  /  "..timer_status(t)..(t.minimized and "  /  Minimized" or ""))
    if timer_remove==t.id then
      ui.TextWrapped("Remove this timer and its saved layout?")
      for _,alert in ipairs(st.alerts or {}) do
        if alert.timer_id==t.id or (timer_event(alert.event) and alert.subject==t.id) then
          muted("Alerts linked to this timer will be paused.")
          break
        end
      end
      if ui.Button("Confirm removal") and timer_action("delete",t.id,"Timer removed.") then timer_remove=nil end
      ui.SameLine();if ui.Button("Keep timer") then timer_remove=nil end
    else
      if ui.Button(t.running and "Restart" or "Start") then timer_action("start",t.id,"Timer started.") end
      if t.running or t.finished then
        ui.SameLine();if ui.Button(t.running and "Stop" or "Dismiss") then timer_action("stop",t.id,"Timer cleared.") end
      end
      ui.SameLine();if ui.Button("Edit timer") then edit_timer(t) end
      ui.SameLine();if ui.Button(t.minimized and "Expand" or "Minimize") then minimize_timer(P,t.id,t) end
      ui.SameLine();if ui.Button("Remove timer") then timer_remove=t.id end
    end
    ui.PopID()
  end
end

local function settings()
  heading("YOUR SENTINEL","Settle in.","A few comfort settings, and answers when you need them.")
  tint(C.accent,"OVERLAY POSITION")
  local locked=check("Lock alert banners in place",st.overlay_locked~=false)
  if locked~=(st.overlay_locked~=false) then result(P.settings({overlay_locked=locked}),locked and "Overlay locked." or "Drag the overlay handle to position it.") end
  ui.TextWrapped("Unlock to reveal a draggable preview on your screen. Move it, then lock it when it feels right.")
  if ui.Button("Reset banner position") then result(P.settings({overlay_x=0.5,overlay_y=0.22}),"Banner position reset.") end
  gap(15); tint(C.accent,"QUIET MODE")
  local quiet=check("Mute sounds and speech",st.quiet==true)
  if quiet~=(st.quiet==true) then result(P.settings({quiet=quiet}),quiet and "Quiet mode enabled." or "Audio notifications resumed.") end
  ui.TextWrapped("Banners and chat messages remain visible. Master Pause stops all automatic alerts.")
  gap(16); line(); gap(12); tint(C.accent,"GOOD TO KNOW")
  if ui.CollapsingHeader("How alerts work",0) then
    ui.TextWrapped("State alerts notify you when their condition becomes true. They rearm after the condition clears. Cooldowns prevent repeated events from getting noisy. Previews let you check presentation without changing your character.")
    ui.TextWrapped("Sentinel observes and notifies. It never casts spells, targets enemies, or controls your character.")
  end
  if ui.CollapsingHeader("Missing data and zone changes",0) then
    ui.TextWrapped("The client can only report what the server shares. Unknown health, unavailable mana, or missing target buffs do not count as zero. Group health checks watch group members visible in your zone. State comparisons reset when you zone.")
    ui.TextWrapped("Some servers do not send target buffs or other players' mana. Very short casts may finish between observations.")
  end
  if ui.CollapsingHeader("Custom sounds and speech",0) then
    ui.TextWrapped("Place WAV files in the Sounds folder beside this character's Sentinel settings, then use Rescan sounds in the rule builder. Select a file for your rule. Short, recognizable sounds work best.")
    ui.TextWrapped(sounds_path())
    ui.TextWrapped("Sounds use your system's audio output on Windows, Linux, and macOS. Connect an audio device if no output is available.")
    ui.TextWrapped("Speech uses Windows or macOS system voices. On Linux, install espeak-ng or espeak through your system's package manager to enable speech.")
    ui.TextWrapped("Default and Alternate use the voices available on your system. Banners and chat messages work even when sound or speech is unavailable.")
    muted("Audio output: "..(st.audio_available and "available" or "unavailable").."   /   Speech: "..(st.speech_available and "available" or "unavailable"))
  end
  if ui.CollapsingHeader("Sharing and your settings",0) then
    ui.TextWrapped("Sharing exports alert settings as text. Review imports before adding them; imported alerts begin paused. Your existing rules stay in your watchlist. Rules are saved separately for each server and character.")
    ui.TextWrapped(st.config_path or "Your settings folder is available after entering the world.")
  end
  if ui.CollapsingHeader("Quick commands",0) then
    ui.TextWrapped("/sentinel opens this window. /sentinel on, off, and toggle control the master switch. /sentinel list lists rules; /sentinel test <number> previews one. Enable the addon for your character through the Plugins controls.")
  end
  gap(16); muted("SENTINEL  /  Crafted for Hailstone")
end

local TABS={{"library","My alerts"},{"presets","Starter kits"},{"timers","Timer bars"},{"activity","Activity"},{"sharing","Share & import"},{"settings","Settings & help"}}
ui.window("Sentinel",function()
  local version,legacy=poll_ui()
  if version then
    if (version & 1)==0 then main_version,st,watchlist=nil,nil,nil; return end
    if main_version~=version then
      st=P.state()
      if st then main_version=version end
    end
  else
    st,main_version=legacy,nil
  end
  if not st then return end
  set_timer_profile(st.timer_profile)
  if not st.open then return end
  local nc,nv=setstyles()
  local io=ui.GetIO()
  ui.SetNextWindowSize(math.min(900*scale,math.max(540,(io.width or 1280)-60)),math.min(660*scale,math.max(400,(io.height or 900)-70)),ui.Cond.FirstUseEver)
  local visible,open=ui.Begin("Sentinel##SentinelMainCompact",true,ui.WindowFlags.NoCollapse)
  if not open then P.action("hide","") end
  if visible then
    header()
    local avail=ui.GetContentRegionAvail()
    local columns=avail>=700*scale and #TABS or 3
    local bw=math.max(1,math.floor((avail-(columns-1)*7*scale)/columns))
    for i,v in ipairs(TABS) do
      if (i-1)%columns~=0 then ui.SameLine() end
      local chosen=tab==v[1]
      local pushed=chosen and (push_color(ui.Col.Button,C.active)+push_color(ui.Col.Text,C.accent)) or 0
      if ui.Button(v[2],bw,27*scale) then tab=v[1] end
      if pushed>0 then ui.PopStyleColor(pushed) end
    end
    gap(5)
    local _,h=ui.GetContentRegionAvail()
    ui.BeginChild("##sentinelbody",0,math.max(100,h-42*scale),false)
    if tab=="library" then library()
    elseif tab=="presets" then presets()
    elseif tab=="timers" then timers()
    elseif tab=="activity" then activity()
    elseif tab=="sharing" then sharing()
    else settings() end
    ui.EndChild()
    gap(4); line()
    if notice~="" then
      tint(notice_bad and C.error or C.accent,notice)
      hint(notice)
    elseif st.error and st.error~="" then
      tint(C.error,st.error)
    else
      muted(st.status or "Ready when you are. Choose a rule, or make your first one.")
    end
  end
  ui.End(); clearstyles(nc,nv)
end)

local function clamp(value,low,high)
  return math.max(low,math.min(high,value))
end
local function timer_alpha(layout)
  return (layout.alpha or 100)/100
end
local function timer_track(timer,x,y,width,height)
  local ac=timer_color(timer)
  local track=C.notificationText or C.text or WHITE
  local fraction=clamp((timer.remaining or 0)/math.max(1,timer.run_duration or timer.duration),0,1)
  local fill=math.min(width,math.max(2*scale,width*fraction))
  local radius=math.min(3*scale,height/2)
  ui.DrawRectFilled(x,y,x+width,y+height,track[1],track[2],track[3],0.17,radius)
  ui.DrawRectFilled(x,y,x+fill,y+height,ac[1],ac[2],ac[3],0.96,radius)
end
local function timer_hud_contents(plugin,timer,_,locked)
  local time=timer_display_clock(timer)
  local x,y=ui.GetCursorScreenPos()
  local width,height=ui.GetContentRegionAvail()
  if not locked and not timer.minimized then width=math.max(1,width-6*scale) end
  local clock_width,clock_height=ui.CalcTextSize(time)
  local button_width=not locked and 21*scale or 0
  local button_space=button_width>0 and button_width+5*scale or 0
  local clock_x=x+width-clock_width-button_space
  if timer.minimized then
    local ac=timer_color(timer)
    ui.DrawRectFilled(x,y,x+3*scale,y+height,ac[1],ac[2],ac[3],1,1)
    clock_x=x+10*scale
  else
    local track_width=math.max(1,clock_x-x-8*scale)
    local track_height=math.max(1,height*0.62)
    local track_y=y+(height-track_height)/2
    timer_track(timer,x,track_y,track_width,track_height)
  end
  ui.SetCursorScreenPos(clock_x,y+math.max(0,(height-clock_height)/2))
  tint(C.notificationText,time)
  if not locked then
    local button_height=math.min(height,clock_height+5*scale)
    ui.SetCursorScreenPos(x+width-button_width,y+(height-button_height)/2)
    if ui.Button(timer.minimized and "+##timerexpand" or "-##timerminimize",button_width,button_height) then
      minimize_timer(plugin,timer.id,timer)
    end
    hint(timer.minimized and "Expand timer bar" or "Minimize timer bar")
  end
end
local function group_hud_contents(plugin,timers,pane,locked)
  if pane.title_bar~=false then
    local x,y=ui.GetCursorScreenPos()
    local width=ui.GetContentRegionAvail()
    muted(#timers..(#timers==1 and " timer" or " timers"))
    if not locked then
      ui.SetCursorScreenPos(x+width-27*scale,y)
      if ui.Button(pane.minimized and "+##timerpaneexpand" or "-##timerpaneminimize",21*scale,0) then
        minimize_timer(plugin,"group",pane)
      end
      hint(pane.minimized and "Expand timer pane" or "Minimize timer pane")
    end
  end
  if pane.minimized then return end
  local availw,availh=ui.GetContentRegionAvail()
  local gutter=locked and 0 or 6*scale
  local child_flags=ui.WindowFlags.NoBackground+(locked and ui.WindowFlags.NoInputs or 0)
  if ui.BeginChild("##timergrouplist",math.max(1,availw-gutter),math.max(1,availh-gutter),false,child_flags) then
    for i,timer in ipairs(timers) do
      ui.PushStyleVar(ui.StyleVar.Alpha,timer_alpha(timer))
      local time=timer_display_clock(timer)
      local rx,ry=ui.GetCursorScreenPos()
      local rw=ui.GetContentRegionAvail()
      local tw,th=ui.CalcTextSize(time)
      local name_x=rx
      if timer.minimized then
        local ac=timer_color(timer)
        ui.DrawRectFilled(rx,ry,rx+3*scale,ry+th,ac[1],ac[2],ac[3],1,1)
        name_x=rx+9*scale
        ui.SetCursorScreenPos(name_x,ry)
      end
      ui.PushClipRect(name_x,ry,math.max(name_x,rx+rw-tw-8*scale),ry+th,true)
      tint(C.notificationText,timer.name)
      ui.PopClipRect()
      ui.SetCursorScreenPos(rx+math.max(0,rw-tw),ry)
      tint(C.notificationText,time)
      if not timer.minimized then
        local bx,by=ui.GetCursorScreenPos()
        timer_track(timer,bx,by,math.max(1,rw),7*scale)
        ui.Dummy(0,7*scale)
      end
      ui.PopStyleVar()
      if i<#timers then gap(6) end
    end
  end
  ui.EndChild()
end
local function timer_hud(plugin,id,title,geometry,locked,sw,sh,mouse_down,mouse_released,contents,data)
  local saved_w,saved_h=geometry.width,geometry.height
  local minimized=geometry.minimized
  local grouped=id=="group"
  local height_low,height_high=54,300
  if grouped then height_low,height_high=80,1000 end
  local minw,minh=math.min(160*scale,sw),math.min(height_low*scale,sh)
  local maxw,maxh=math.min(1000*scale,sw),math.min(height_high*scale,sh)
  local w,h=clamp(saved_w*scale,minw,maxw),clamp(saved_h*scale,minh,maxh)
  if minimized then w,h=math.min(w,192*scale),math.min(52*scale,sh) end
  local posx,posy=clamp(geometry.x*sw,0,sw-w),clamp(geometry.y*sh,0,sh-h)
  local layout=timer_layouts[id]
  local apply=not layout or layout.posx~=posx or layout.posy~=posy or layout.width~=w or layout.height~=h
    or layout.sw~=sw or layout.sh~=sh or layout.scale~=scale or layout.minimized~=minimized or layout.locked~=locked
  if apply then
    ui.SetNextWindowPos(posx,posy,ui.Cond.Always)
    ui.SetNextWindowSize(w,h,ui.Cond.Always)
    layout={posx=posx,posy=posy,width=w,height=h,sw=sw,sh=sh,scale=scale,minimized=minimized,locked=locked}
  end
  if title~=layout.title then
    layout.title,layout.label=title,visible_label(title).."###SentinelTimer-"..id
  end
  local f=ui.WindowFlags
  local flags=f.NoCollapse+f.NoSavedSettings+f.NoScrollbar+f.NoScrollWithMouse+f.NoFocusOnAppearing+f.NoBringToFrontOnFocus
  if locked then flags=flags+f.NoInputs+f.NoMove end
  if locked or minimized then flags=flags+f.NoResize
  elseif ui.SetNextWindowSizeConstraints then ui.SetNextWindowSizeConstraints(minw,minh,maxw,maxh) end
  local opacity=timer_alpha(geometry)
  local background_alpha=0.96*opacity
  local background_styles=0
  if grouped then
    if geometry.background==false then
      flags=flags+f.NoBackground
      background_alpha=0
    end
    local title_color=C.title or C.notification or DARK
    background_styles=push_color(ui.Col.Border,C.border or title_color,background_alpha)
    if geometry.title_bar==false then
      flags=flags+f.NoTitleBar
    else
      background_styles=background_styles+push_color(ui.Col.TitleBg,title_color,background_alpha)
        +push_color(ui.Col.TitleBgActive,C.titleActive or title_color,background_alpha)
    end
  else
    ui.PushStyleVar(ui.StyleVar.Alpha,opacity)
  end
  ui.SetNextWindowBgAlpha(background_alpha)
  -- ### lets the name change without changing the ImGui ID for this timer.
  local visible=ui.Begin(layout.label,nil,flags)
  if background_styles>0 then ui.PopStyleColor(background_styles) end
  if visible then
    if not locked then
      local actual_x,actual_y=ui.GetWindowPos()
      local actual_w,actual_h=ui.GetWindowSize()
      if not apply and layout.x and (mouse_down or mouse_released) then
        layout.moved=layout.moved or math.abs(actual_x-layout.x)>.5 or math.abs(actual_y-layout.y)>.5
        layout.widened=layout.widened or math.abs(actual_w-layout.w)>.5
        layout.height_changed=layout.height_changed or math.abs(actual_h-layout.h)>.5
      end
      if not mouse_down and (layout.moved or layout.widened or layout.height_changed) then
        local x=clamp(actual_x,0,math.max(0,sw-actual_w))/sw
        local y=clamp(actual_y,0,math.max(0,sh-actual_h))/sh
        local width=layout.widened and not minimized and clamp(actual_w/scale,160,1000) or saved_w
        local height=layout.height_changed and not minimized and clamp(actual_h/scale,height_low,height_high) or saved_h
        result(plugin.timer_layout(id,x,y,width,height,minimized),"Timer layout saved.")
        layout={}
      end
      layout.x,layout.y,layout.w,layout.h=actual_x,actual_y,actual_w,actual_h
    end
    timer_layouts[id]=layout
    contents(plugin,data,geometry,locked)
  end
  ui.End()
  if not grouped then ui.PopStyleVar() end
end
local function prepare_hud(s)
  set_timer_profile(s.timer_profile)
  local active,shown={},{}
  local pane=s.timers_grouped and s.timer_group_layout
  if s.in_zone and not (pane and pane.minimized and pane.title_bar==false) then
    for _,timer in ipairs(s.timers or NO_ROWS) do
      if timer.deadline or timer.running or timer.finished then
        active[#active+1]=timer
        shown[pane and "group" or timer.id]=true
      end
    end
  end
  for id in pairs(timer_layouts) do if not shown[id] then timer_layouts[id]=nil end end
  active_timers=active

  local locked=s.overlay_locked~=false
  local overlays=s.overlays or NO_ROWS
  local h=locked and 0 or 32
  local signature=locked and "locked" or "unlocked"
  for _,a in ipairs(overlays) do
    h=h+math.max(67,(BANNER_HEIGHTS[(tonumber(a.size) or 2)+1] or 32)+38)
    signature=signature..tostring(a.message)..tostring(a.size)
  end
  if #overlays==0 then h=h+90 end
  if signature~=overlay_signature then overlay_signature,overlay_height=signature,nil end
  banner_height=h
end

local function draw_timer_hud(p,s,io)
  local active=active_timers
  if #active==0 or (io.width or 0)<1 or (io.height or 0)<1 then return end
  local pane=s.timers_grouped and s.timer_group_layout
  if not pane or not pane.minimized then update_timers(active) end
  local c,v=setstyles()
  ui.PushStyleVar(ui.StyleVar.WindowPadding,8*scale,5*scale)
  ui.PushStyleVar(ui.StyleVar.FramePadding,5*scale,3*scale)
  local bg=push_color(ui.Col.WindowBg,C.notification,0.96)
  local locked=s.timers_locked==true
  local down,released=false,false
  if not locked then down,released=ui.IsMouseDown(0),ui.IsMouseReleased(0) end
  if pane then
    timer_hud(p,"group","Sentinel timers",pane,locked,io.width,io.height,down,released,group_hud_contents,active)
  else
    for _,timer in ipairs(active) do
      timer_hud(p,timer.id,timer.name,timer,locked,io.width,io.height,down,released,timer_hud_contents,timer)
    end
  end
  if bg>0 then ui.PopStyleColor(bg) end
  ui.PopStyleVar(2)
  clearstyles(c,v)
end

-- A separate, input-free banner HUD while locked. Unlocking reveals a movable
-- placeholder so the position can be adjusted without an active alert.
local function draw_alert_hud(p,s,io)
  local overlays=s.overlays or NO_ROWS; local locked=s.overlay_locked~=false
  if #overlays==0 and locked then return end
  local sw,sh=io.width or 1280,io.height or 720
  local w=math.min(620,sw-32)
  local h=overlay_height or banner_height
  local flags=ui.WindowFlags.NoDecoration+ui.WindowFlags.NoSavedSettings+ui.WindowFlags.NoFocusOnAppearing+ui.WindowFlags.NoBringToFrontOnFocus
  if locked then flags=flags+ui.WindowFlags.NoInputs+ui.WindowFlags.NoMove end
  local c,v=setstyles()
  ui.PushStyleVar(ui.StyleVar.WindowPadding,12,9)
  local notification_style=push_color(ui.Col.WindowBg,C.notification,0.96)
  ui.SetNextWindowBgAlpha(0.96)
  local px=(s.overlay_x or 0.5)*sw-w/2
  local py=(s.overlay_y or 0.22)*sh
  if locked or not overlay_dragged then ui.SetNextWindowPos(math.max(0,math.min(sw-w,px)),math.max(0,math.min(sh-h,py)),ui.Cond.Always) end
  ui.SetNextWindowSize(w,math.min(h+20,sh-20),ui.Cond.Always)
  local visible=ui.Begin("##SentinelBanners",nil,flags)
  if visible then
    local _,content_start_y=ui.GetCursorScreenPos()
    if not locked then
      tint(C.notificationText,"DRAG TO POSITION  /  Lock in Settings & help")
      line()
    end
    if #overlays==0 then
      tint(C.notificationText,"Alert banner position")
      tint(C.notificationText,"Drag this banner to a comfortable spot.")
    end
    for i,a in ipairs(overlays) do
      local ac=color(a.color)
      local x,y=ui.GetCursorScreenPos(); local aw=ui.GetContentRegionAvail()
      local sz=BANNER_SIZES[(tonumber(a.size) or 2)+1] or 26
      ui.DrawRectFilled(x-3,y,x+1,y+sz+15,ac[1],ac[2],ac[3],1,2)
      ui.SetCursorScreenPos(x+11,y)
      ui.SetWindowFontScale(sz/18)
      ui.PushStyleColor(ui.Col.Text,ac[1],ac[2],ac[3],1)
      ui.PushTextWrapPos(0); ui.TextWrapped(a.message or "Sentinel alert"); ui.PopTextWrapPos()
      ui.PopStyleColor(); ui.SetWindowFontScale(1)
      local seconds=status and a.expires and (a.expires-clock_now())/1000 or tonumber(a.remaining) or 0
      local remain=clamp(seconds/math.max(0.01,tonumber(a.duration) or 4),0,1)
      local bx,by=ui.GetCursorScreenPos()
      if C.notificationText then local track=C.notificationText;ui.DrawRectFilled(bx,by+3,bx+aw,by+5,track[1],track[2],track[3],0.18,1) end
      ui.DrawRectFilled(bx,by+3,bx+aw*remain,by+5,ac[1],ac[2],ac[3],0.8,1)
      gap(i<#overlays and 17 or 9)
    end
    local _,content_end_y=ui.GetCursorScreenPos()
    overlay_height=content_end_y-content_start_y+22
    if not locked then
      if ui.IsWindowHovered() and ui.IsMouseDown(0) then overlay_dragged=true end
      if overlay_dragged and ui.IsMouseReleased(0) then
        local x,y=ui.GetWindowPos()
        p.settings({overlay_x=math.max(0,math.min(1,(x+w/2)/sw)),overlay_y=math.max(0,math.min(1,y/sh))})
        overlay_dragged=false
      end
    else overlay_dragged=false end
  end
  ui.End();if notification_style>0 then ui.PopStyleColor(notification_style) end
  ui.PopStyleVar();clearstyles(c,v)
end

ui.window("Sentinel overlay",function()
  local version,legacy=poll_ui()
  local s
  if version then
    if (version & 2)==0 then
      if hud_state then
        hud_version,hud_state,active_timers=nil,nil,NO_ROWS
        timer_layouts={}
        overlay_dragged,overlay_signature,overlay_height=false,nil,nil
      end
      return
    end
    if hud_version~=version then
      hud_state=P.hud()
      if hud_state then hud_version=version; prepare_hud(hud_state) end
    end
    s=hud_state
  else
    s,hud_version,hud_state=legacy,nil,nil
    if s then prepare_hud(s) end
  end
  if not s then return end
  local io=ui.GetIO()
  draw_timer_hud(P,s,io)
  draw_alert_hud(P,s,io)
end)
