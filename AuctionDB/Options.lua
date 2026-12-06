-- Options panel (Game Menu > Options > AddOns > AHDB), also reachable with /ahdb options.
local _, ADB = ...

-- {key, label, tooltip} checkboxes on ADB.db[key]
local CHECKBOXES = {
  {
    "autoScan", "Full scan when opening the AH",
    "Scan the whole AH when you open it (once per 15 min). Hold Shift to skip."
  }, {
    "scanReadyAlert", "Tell when the next full scan is possible",
    "Chat message when the 15 min between full scans are up and you're not at the AH (/ahdb next: time left)."
  }, {
    "minimapButton", "Minimap button",
    "Shows the time left before the next full scan when hovered, right-click for these options, drag to move it."
  }, {
    "sellWarning", "Warn when selling below vendor price",
    "On the AH sell page, warn when your price (after the AH cut) is less than what a vendor pays for the item."
  }, {
    "recordScans", "Record full scans (for AHDBapp)",
    "Also save every auction of the last scans (/ahdb keepscans, 3 per auction house by default), for the out of game " ..
      "AHDBapp database loader (github.com/mooreatv/AHDBapp). Makes the saved data a few MB bigger per scan kept."
  }, {
    "tooltip", "Prices in item tooltips",
    "Vendor price per unit and the last scan's AH min / median price. Install BVP (BetterVendorPrice) for full " ..
      "stack and stack size vendor prices too (BVP then shows the vendor lines)."
  }, {
    "askPeers", "Ask trusted characters for prices",
    "Get newer prices than yours from an online trusted character of another account (/ahdb trust, on both " ..
      "sides): item tooltips while you hold Alt, the price window by itself. Added to your price history."
  }, {
    "answerLive", "Answer live AH searches",
    "While this character is at an open AH, search items trusted characters ask about (Live button of the price " ..
      "window, /ahdb live) and send them the current prices."
  }, {
    "chatAnswers", "Answer !ahdb in guild, party and raid chat",
    "When someone writes \"!ahdb <item>\" (link, itemID or name) in guild, officer, party or raid chat, " ..
      "answer there with the item's last AH prices, 30 day min - median and vendor price (part of a name: the list " ..
      "of matching items). With several AHDB users there, only one answers."
  }, {"debug", "Debug output", "Print detailed messages to the chat window (always kept in /ahdb bug)."}
}

local refreshers = {}
local function Refresh() for _, fn in ipairs(refreshers) do fn() end end

local function tooltip(widget, title, text)
  widget:SetScript("OnEnter", function(w)
    GameTooltip:SetOwner(w, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  widget:SetScript("OnLeave", GameTooltip_Hide)
end

function ADB:SetOption(key, value)
  self.db[key] = value
  self:Fire("OPTION_CHANGED", key)
end

local function build()
  local panel = CreateFrame("Frame")
  panel:Hide() -- new frames start shown: OnShow (values refresh) wouldn't fire the first time Settings shows it
  panel.name = "AHDB"
  panel:SetScript("OnShow", Refresh)
  local t = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  t:SetPoint("TOPLEFT", 16, -16)
  t:SetText("Auction House DataBase (" .. ADB.version .. ")")
  local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  sub:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
  sub:SetText("All commands: |cFF99E5FF/ahdb help|r")

  local prev = sub
  for _, o in ipairs(CHECKBOXES) do
    local key = o[1]
    local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == sub and -16 or -2)
    cb.Text:SetText(o[2])
    cb:SetScript("OnClick", function(b) ADB:SetOption(key, b:GetChecked() and true or false) end)
    tooltip(cb, o[2], o[3])
    refreshers[#refreshers + 1] = function() cb:SetChecked(ADB.db[key]) end
    prev = cb
  end

  -- full scan wait (minutes), 1-6
  local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  label:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 4, -12)
  label:SetText("Full scan wait (minutes)")
  local s = CreateFrame("Frame", nil, panel, "MinimalSliderWithSteppersTemplate")
  s:SetSize(150, 20)
  s:SetPoint("LEFT", label, "RIGHT", 8, 0)
  local function round(v) return math.floor(v + 0.5) end
  s:Init(ADB.db.scanWait, 1, 6, 5,
         {[MinimalSliderWithSteppersMixin.Label.Right] = function(v) return tostring(round(v)) end})
  s:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged,
                     function(_, v) if round(v) ~= ADB.db.scanWait then ADB:SetOption("scanWait", round(v)) end end, s)
  s.Slider:HookScript("OnEnter", function(b)
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:SetText("Full scan wait")
    GameTooltip:AddLine("How long to wait for the server's full scan data before giving up. Raise it if your scans " ..
                          "end with \"no scan data after ...\" on a big auction house.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  s.Slider:HookScript("OnLeave", GameTooltip_Hide)
  refreshers[#refreshers + 1] = function() s:SetValue(ADB.db.scanWait) end

  local bug = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  bug:SetSize(160, 24)
  bug:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -4, -20)
  bug:SetText("Log (/ahdb bug)")
  bug:SetScript("OnClick", function() ADB:ShowBug() end)

  ADB.category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
  Settings.RegisterAddOnCategory(ADB.category)
end

ADB:Listen("LOGIN", build)
ADB:Listen("OPTION_CHANGED", Refresh)

ADB:AddCommand("options", function(self) Settings.OpenToCategory(self.category:GetID()) end,
               "options - open the options panel")
