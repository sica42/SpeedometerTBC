---@class Speedometer
Speedometer = Speedometer or {}

---@class Speedometer
local m = Speedometer

m.events = {}

function Speedometer:init()
  self.frame = self:create_frame()

  for k, _ in pairs( self.events ) do
    self.frame:RegisterEvent( k )
  end

  self.api = getfenv( 0 )
  self.db = {}
  self.food = { "Food" }
  self.drink = { "Drink", "Underspore Pod" }
  self.dropdown = CreateFrame( "Frame", "SpeedometerDropdown", self.frame, "UIDropDownMenuTemplate" )

  local origEmote = DoEmote
  DoEmote = function( event, ... )
    if event == "DANCE" then
      m.is_dancing = true
    end

    return origEmote( event, ... )
  end

  SLASH_SPEEDOMETER1 = "/sm"
  SLASH_SPEEDOMETER2 = "/speedometer"
  SlashCmdList[ "SPEEDOMETER" ] = Speedometer.handle_slash
end

function Speedometer.events:PLAYER_LOGIN()
  SpeedometerDB = SpeedometerDB or {}
  self.db = SpeedometerDB
  if self.db.use_metric == nil then self.db.use_metric = false end
  if self.db.show_status == nil then self.db.show_status = true end
  if self.db.skin == nil then self.db.skin = "Classic" end

  if self.db.pos then
    self.frame:SetPoint( self.db.pos.point, UIParent, self.db.pos.relative_point, self.db.pos.x, self.db.pos.y )
  else
    self.frame:SetPoint( "Center", UIParent, "Center", 0, 200 )
  end

  self.frame:SetHeight( self.db.show_status and 50 or 30 )
  self:update_skin()
end

function Speedometer.events:UNIT_AURA( unitId )
  if unitId == "player" and not UnitAffectingCombat( "player" ) then
    self:scan_auras()
  end
end

function Speedometer:scan_auras()
  self.is_eating = false
  self.is_drinking = false
  self.is_fd = false

  for i = 1, 40 do
    local name = UnitAura( "player", i )
    if not name then break end

    if name == "Feign Death" then
      self.is_fd = true
      break
    end

    for _, food in ipairs( self.food ) do
      if string.find( name, food, nil, true ) then
        self.is_eating = true
        break
      end
    end

    for _, drink in ipairs( self.drink ) do
      if string.find( name, drink, nil, true ) then
        self.is_drinking = true
        break
      end
    end

    self:on_update()
  end
end

function Speedometer:on_update()
  local now = GetTime()
  local dt = now - (self.prev_time or 0)

  if dt > 0.1 then
    local speed = GetUnitSpeed( "player" )
    local unit = self.db.use_metric and "m/s" or "yd/s"
    local displaySpeed = self.db.use_metric and speed * 0.9144 or speed

    if speed > 0 then
      self.is_dancing = false
      self.is_bandaging = false
    else
      local spell = UnitChannelInfo( "player" )
      if spell then
        if string.find( spell, "First Aid", nil, true ) then
          self.is_bandaging = true
        end
      else
        self.is_bandaging = false
      end
    end

    self.text_speed:SetText( string.format( "Speed: %.1f %s", displaySpeed, unit ) )
    self:update_status( speed )

    self.prev_time = now
  end
end

function Speedometer.dropdown_initialize( self, level )
  local info = {}

  if level == 1 then
    info.text = m.db.use_metric and "Use Imperial (yards)" or "Use Metric (meters)"
    info.notCheckable = true
    info.arg1 = "use_metric"
    info.func = function( _, setting )
      m.db[ setting ] = not m.db[ setting ]
    end
    UIDropDownMenu_AddButton( info )

    info.text = "Show status"
    info.arg1 = "show_status"
    info.notCheckable = false
    info.checked = m.db.show_status
    UIDropDownMenu_AddButton( info )

    info.func = nil
    info.text = "Skin"
    info.notCheckable = true
    info.menuList = "Skin"
    info.hasArrow = true
    info.checked = false

    UIDropDownMenu_AddButton( info )
  end

  if level == 2 then
    info.text = "Classic"
    info.arg1 = "Classic"
    info.hasArrow = false
    info.checked = m.db.skin == info.arg1
    info.func = function( _, skin )
      m.db.skin = skin
      m:update_skin()
      CloseDropDownMenus()
    end
    UIDropDownMenu_AddButton( info, level )

    info.text = "Flat"
    info.arg1 = "Flat"
    info.checked = m.db.skin == info.arg1
    UIDropDownMenu_AddButton( info, level )
  end
end

function Speedometer:show_dropdown()
  UIDropDownMenu_Initialize( self.dropdown, self.dropdown_initialize, "MENU" )
  ToggleDropDownMenu( 1, nil, self.dropdown, "cursor", 0, 0 )
end

function Speedometer.handle_slash( args )
  if not args or args == "" then
    if m.frame:IsShown() then
      m.frame:Hide()
    else
      m.frame:Show()
    end
  elseif string.find( args, "^c" ) then
    m.db.unequip_click = not m.db.unequip_click
    if m.db.unequip_click then
      DEFAULT_CHAT_FRAME:AddMessage( "|cFF00A2E8Speedometer|r: Unequip swimming outfit on click: |cFF00FF00ON|r" )
    else
      DEFAULT_CHAT_FRAME:AddMessage( "|cFF00A2E8Speedometer|r: Unequip swimming outfit on click: |cFFFF0000OFF|r" )
    end
  else
    DEFAULT_CHAT_FRAME:AddMessage( "|cFF00A2E8Speedometer|r: |cFFBBBBBB/sm click|r to toggle unequip of swimming outfit when clicking Speedometer window." )
  end
end

function Speedometer:update_skin()
  local skin = self.db.skin

  if skin == "Classic" then
    self.frame:SetBackdrop( {
      bgFile = "Interface/Tooltips/UI-Tooltip-Background",
      edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
      tile = true,
      tileSize = 16,
      edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 }
    } )
    self.frame:SetBackdropColor( 0, 0, 0, 0.8 )
  elseif skin == "Flat" then
    self.frame:SetBackdrop( {
      bgFile = "Interface/Buttons/WHITE8x8",
      edgeFile = "Interface/Buttons/WHITE8x8",
      edgeSize = 0.8,
    } )
    self.frame:SetBackdropColor( 0, 0, 0, 0.8 )
    self.frame:SetBackdropBorderColor( 0.2, 0.2, 0.2, 1 )
  end
end

---@param speed number
function Speedometer:update_status( speed )
  if self.db.show_status and not self.text_status:IsShown() then
    self.frame:SetHeight( 50 )
    self.text_status:Show()
  elseif not self.db.show_status then
    if self.text_status:IsShown() then
      self.frame:SetHeight( 30 )
      self.text_status:Hide()
    end
    return
  end

  local state
  if UnitOnTaxi( "player" ) then
    state = "En Route"
  elseif IsFlying() then
    state = "Flying"
  elseif IsSwimming() then
    state = "Swimming"
  elseif IsMounted() then
    state = "Mounted"
  elseif self.is_fd then
    state = "Playing Dead"
  elseif self.is_eating or self.is_drinking then
    state = self.is_eating and "Eating" or ""
    state = state .. (self.is_eating and self.is_drinking and " & " or "") .. (self.is_drinking and "Drinking" or "")
  elseif self.is_dancing then
    state = "Dancing"
  end

  if not state then
    state = self.classify_speed( speed or 0 )
  end

  self.text_status:SetText( state )
end

function Speedometer.classify_speed( speed )
  if speed < 0.1 then
    if UnitAffectingCombat( "player" ) then
      return "In Combat"
    else
      if m.is_bandaging then
        return "Bandaging"
      end

      local _, _, _, _, _, isTradeSkill = UnitCastingInfo("player")
      if isTradeSkill then
        return "Crafting"
      end

      if IsResting() then
        return "Resting"
      end

      return "Standing"
    end
  elseif speed < 3 then
    return "Walking"
  elseif speed < 4.6 then
    return "Moonwalking"
  elseif speed < 14 then
    return "Running"
  else
    return "Unknown"
  end
end

function Speedometer:create_frame()
  local width = 120
  ---@diagnostic disable-next-line: undefined-global
  if IsAddOnLoaded( "pfUI" ) and pfUI and pfUI.api and pfUI.env and pfUI.env.C then
    width = 100
  end
  local frame = CreateFrame( "Frame", "SpeedometerFrame", UIParent, "BackdropTemplate" )
  frame:SetWidth( width )
  frame:EnableMouse( true )
  frame:SetMovable( true )
  frame:RegisterForDrag( "LeftButton" )
  frame:SetFrameStrata( "DIALOG" )
  frame:Show()

  frame:SetScript( "OnUpdate", function() self:on_update() end )
  frame:SetScript( "OnDragStart", function() frame:StartMoving() end )
  frame:SetScript( "OnDragStop", function()
    frame:StopMovingOrSizing()

    local point, _, relative_point, x, y = frame:GetPoint()
    self.db.pos = { point = point, relative_point = relative_point, x = x, y = y }
  end )

  frame:SetScript( "OnMouseUp", function( _, arg1 )
    if arg1 == "RightButton" then
      self:show_dropdown()
    end
  end )

  frame:SetScript( "OnEvent", function( _, event, ... )
    if self.events[ event ] then
      self.events[ event ]( self, ... )
    end
  end )

  self.text_speed = frame:CreateFontString( nil, "OVERLAY", "GameFontNormal" )
  self.text_speed:SetPoint( "TOP", frame, "TOP", 0, -10 )

  self.text_status = frame:CreateFontString( nil, "OVERLAY", "GameFontNormal" )
  self.text_status:SetPoint( "BOTTOM", frame, "BOTTOM", 0, 10 )

  return frame
end

---@param message string
---@param short boolean?
function Speedometer.info( message, short )
  local tag = string.format( "%s%s|r", "|cff4e8a00", short and "SM" or "Speedometer" )
  DEFAULT_CHAT_FRAME:AddMessage( string.format( "%s: %s", tag, message ) )
end

Speedometer:init()
