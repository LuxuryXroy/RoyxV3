-- ╔══════════════════════════════════════════════════════════════╗
-- ║         BLOX FRUIT — MAX ULTRA GRAPHICS  V3                  ║
-- ║   Đồ họa như ngoài đời · Hoàn toàn tự động · Không GUI       ║
-- ║         Paste vào executor → Execute → GG!                   ║
-- ╚══════════════════════════════════════════════════════════════╝

-- ═══════════════════════════════════════════════════════
-- SERVICES
-- ═══════════════════════════════════════════════════════
local Lighting     = game:GetService("Lighting")
local RunService   = game:GetService("RunService")
local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInput    = game:GetService("UserInputService")
local Debris       = game:GetService("Debris")
local LP           = Players.LocalPlayer
local Camera       = workspace.CurrentCamera

-- ═══════════════════════════════════════════════════════
-- CONFIG TOÀN CỤC
-- ═══════════════════════════════════════════════════════
local CFG = {
    SKY_CHECK_INTERVAL  = 60,    -- giây kiểm tra giờ 1 lần
    SKY_TWEEN_TIME      = 8,     -- giây chuyển cảnh
    WIND_STRENGTH       = 0.018, -- biên độ lắc lá
    WIND_SPEED          = 1.2,   -- tốc độ gió
    PARTICLE_SCALE      = 2.0,   -- hệ số phóng to particle
    PARTICLE_BRIGHTNESS = 4.0,
    GLOW_PULSE_SPEED    = 1.0,
    ENABLE_RAIN         = false, -- tự bật khi trời tối nếu muốn
}

-- ═══════════════════════════════════════════════════════
-- TIỆN ÍCH
-- ═══════════════════════════════════════════════════════
local function lerp(a, b, t) return a + (b - a) * t end
local function lerpColor(a, b, t)
    return Color3.new(lerp(a.R,b.R,t), lerp(a.G,b.G,t), lerp(a.B,b.B,t))
end

local function tw(obj, dur, props, style, dir)
    style = style or Enum.EasingStyle.Sine
    dir   = dir   or Enum.EasingDirection.InOut
    if not (obj and obj.Parent) then return end
    TweenService:Create(obj, TweenInfo.new(dur, style, dir), props):Play()
end

local function safeSet(obj, prop, val)
    pcall(function() obj[prop] = val end)
end

local function clearClass(parent, ...)
    for _, cls in ipairs({...}) do
        for _, v in ipairs(parent:GetChildren()) do
            if v:IsA(cls) then v:Destroy() end
        end
    end
end

-- ═══════════════════════════════════════════════════════
-- 1.  ĐỊNH NGHĨA BẦU TRỜI THEO GIỜ  (5 giai đoạn)
-- ═══════════════════════════════════════════════════════
--[[
  Giờ thực máy tính:
    00-04 → KHUYA      (Ngân hà, trăng siêu to)
    05-07 → BÌNH MINH  (cam đỏ rực)
    08-15 → BAN NGÀY   (xanh dương trong)
    16-19 → HOÀNG HÔN  (đỏ lửa)
    20-23 → ĐÊM        (xanh tím, trăng to)
]]

local STAGES = {
    -- ─────────── KHUYA ───────────
    midnight = {
        hourMin = 0, hourMax = 5,
        clock   = 0,
        light = {
            Brightness           = 0.18,
            Ambient              = Color3.fromRGB(5, 7, 22),
            OutdoorAmbient       = Color3.fromRGB(10, 13, 42),
            ExposureCompensation = -0.7,
            FogEnd               = 1200,
            FogStart             = 0,
            FogColor             = Color3.fromRGB(4, 6, 18),
            GlobalShadows        = true,
            ShadowSoftness       = 0.25,
        },
        atmo  = { Density=0.04, Offset=0.03, Color=Color3.fromRGB(12,20,65), Decay=Color3.fromRGB(3,5,18), Glare=0,    Haze=0.2  },
        bloom = { Intensity=2.2, Size=65,  Threshold=0.5  },
        sunr  = { Intensity=0,   Spread=0  },
        cc    = { Brightness=-0.08, Contrast=0.3, Saturation=-0.2, TintColor=Color3.fromRGB(170,195,255) },
        sky   = { bk="6444320357",dn="6444320374",ft="6444320405",lt="6444320432",rt="6444320418",up="6444320450",
                  Stars=9000, Moon=35, Sun=3 },  -- Trăng cực to 35!
    },

    -- ─────────── BÌNH MINH ───────────
    dawn = {
        hourMin = 5, hourMax = 8,
        clock   = 5.5,
        light = {
            Brightness           = 1.4,
            Ambient              = Color3.fromRGB(190, 100, 50),
            OutdoorAmbient       = Color3.fromRGB(240, 145, 65),
            ExposureCompensation = 0.15,
            FogEnd               = 3000,
            FogStart             = 0,
            FogColor             = Color3.fromRGB(255, 185, 115),
            GlobalShadows        = true,
            ShadowSoftness       = 0.4,
        },
        atmo  = { Density=0.52, Offset=0.35, Color=Color3.fromRGB(255,155,70), Decay=Color3.fromRGB(110,40,15), Glare=1.0, Haze=3.2 },
        bloom = { Intensity=1.5, Size=48,  Threshold=0.7  },
        sunr  = { Intensity=0.6, Spread=1.1 },
        cc    = { Brightness=0.07, Contrast=0.1, Saturation=0.45, TintColor=Color3.fromRGB(255,228,195) },
        sky   = { bk="159454299",dn="159454296",ft="159454300",lt="159454298",rt="159454297",up="159454301",
                  Stars=300, Moon=8, Sun=11 },
    },

    -- ─────────── BAN NGÀY ───────────
    noon = {
        hourMin = 8, hourMax = 16,
        clock   = 13,
        light = {
            Brightness           = 3.5,
            Ambient              = Color3.fromRGB(85, 108, 158),
            OutdoorAmbient       = Color3.fromRGB(155, 182, 228),
            ExposureCompensation = 0.55,
            FogEnd               = 350000,
            FogStart             = 0,
            FogColor             = Color3.fromRGB(195, 218, 255),
            GlobalShadows        = true,
            ShadowSoftness       = 0.28,
        },
        atmo  = { Density=0.3, Offset=0.2, Color=Color3.fromRGB(185,208,255), Decay=Color3.fromRGB(75,95,140), Glare=0.4, Haze=1.0 },
        bloom = { Intensity=0.85, Size=32, Threshold=0.92 },
        sunr  = { Intensity=0.22, Spread=0.65 },
        cc    = { Brightness=0.05, Contrast=0.1, Saturation=0.32, TintColor=Color3.fromRGB(255,250,235) },
        sky   = { bk="159454299",dn="159454296",ft="159454300",lt="159454298",rt="159454297",up="159454301",
                  Stars=0, Moon=4, Sun=10 },
    },

    -- ─────────── HOÀNG HÔN ───────────
    dusk = {
        hourMin = 16, hourMax = 20,
        clock   = 18.2,
        light = {
            Brightness           = 1.1,
            Ambient              = Color3.fromRGB(210, 85, 35),
            OutdoorAmbient       = Color3.fromRGB(245, 115, 45),
            ExposureCompensation = 0.05,
            FogEnd               = 750,
            FogStart             = 0,
            FogColor             = Color3.fromRGB(215, 105, 55),
            GlobalShadows        = true,
            ShadowSoftness       = 0.45,
        },
        atmo  = { Density=0.62, Offset=0.4, Color=Color3.fromRGB(255,110,42), Decay=Color3.fromRGB(95,25,8), Glare=1.2, Haze=4.5 },
        bloom = { Intensity=1.8, Size=58, Threshold=0.6 },
        sunr  = { Intensity=0.75, Spread=1.3 },
        cc    = { Brightness=0.02, Contrast=0.2, Saturation=0.55, TintColor=Color3.fromRGB(255,205,155) },
        sky   = { bk="159454299",dn="159454296",ft="159454300",lt="159454298",rt="159454297",up="159454301",
                  Stars=600, Moon=14, Sun=7 },
    },

    -- ─────────── ĐÊM ───────────
    night = {
        hourMin = 20, hourMax = 24,
        clock   = 21.5,
        light = {
            Brightness           = 0.35,
            Ambient              = Color3.fromRGB(12, 15, 42),
            OutdoorAmbient       = Color3.fromRGB(22, 28, 72),
            ExposureCompensation = -0.45,
            FogEnd               = 900,
            FogStart             = 0,
            FogColor             = Color3.fromRGB(8, 10, 30),
            GlobalShadows        = true,
            ShadowSoftness       = 0.22,
        },
        atmo  = { Density=0.08, Offset=0.06, Color=Color3.fromRGB(25,38,95), Decay=Color3.fromRGB(6,10,30), Glare=0.02, Haze=0.45 },
        bloom = { Intensity=2.0, Size=62, Threshold=0.52 },
        sunr  = { Intensity=0,   Spread=0  },
        cc    = { Brightness=-0.05, Contrast=0.26, Saturation=-0.12, TintColor=Color3.fromRGB(185,205,255) },
        sky   = { bk="6444320357",dn="6444320374",ft="6444320405",lt="6444320432",rt="6444320418",up="6444320450",
                  Stars=6500, Moon=26, Sun=3 },  -- Trăng to 26!
    },
}

-- ═══════════════════════════════════════════════════════
-- 2.  QUẢN LÝ OBJECTS LIGHTING
-- ═══════════════════════════════════════════════════════
local L = {}  -- cache instances

local function ensureInstance(cls, name, parent)
    if L[name] and L[name].Parent then return L[name] end
    -- Xóa trùng
    for _, v in ipairs(parent:GetChildren()) do
        if v:IsA(cls) then v:Destroy() end
    end
    L[name] = Instance.new(cls, parent)
    return L[name]
end

-- ═══════════════════════════════════════════════════════
-- 3.  ÁP DỤNG STAGE (có tween mượt)
-- ═══════════════════════════════════════════════════════
local function applyStage(s, instant)
    local dur = instant and 0 or CFG.SKY_TWEEN_TIME

    -- ── Sky ──
    local sky = ensureInstance("Sky", "sky", Lighting)
    sky.SkyboxBk        = "rbxassetid://" .. s.sky.bk
    sky.SkyboxDn        = "rbxassetid://" .. s.sky.dn
    sky.SkyboxFt        = "rbxassetid://" .. s.sky.ft
    sky.SkyboxLf        = "rbxassetid://" .. s.sky.lt
    sky.SkyboxRt        = "rbxassetid://" .. s.sky.rt
    sky.SkyboxUp        = "rbxassetid://" .. s.sky.up
    sky.StarCount       = s.sky.Stars
    sky.MoonAngularSize = s.sky.Moon
    sky.SunAngularSize  = s.sky.Sun

    -- ── Atmosphere ──
    local atmo = ensureInstance("Atmosphere", "atmo", Lighting)
    tw(atmo, dur, s.atmo)

    -- ── Bloom ──
    local bloom = ensureInstance("BloomEffect", "bloom", Lighting)
    tw(bloom, dur, s.bloom)

    -- ── SunRays ──
    local sunr = ensureInstance("SunRaysEffect", "sunr", Lighting)
    tw(sunr, dur, s.sunr)

    -- ── ColorCorrection ──
    local cc = ensureInstance("ColorCorrectionEffect", "cc", Lighting)
    tw(cc, dur, s.cc)

    -- ── Lighting chính ──
    local lprops = {}
    for k, v in pairs(s.light) do lprops[k] = v end
    lprops.ClockTime = s.clock
    if instant then
        for k, v in pairs(lprops) do safeSet(Lighting, k, v) end
    else
        tw(Lighting, dur, lprops)
    end
end

-- ═══════════════════════════════════════════════════════
-- 4.  LẤY STAGE THEO GIỜ THỰC
-- ═══════════════════════════════════════════════════════
local function getStage()
    local h = tonumber(os.date("%H"))
    for _, s in pairs(STAGES) do
        if h >= s.hourMin and h < s.hourMax then return s end
    end
    return STAGES.night
end

-- ═══════════════════════════════════════════════════════
-- 5.  KHỞI TẠO LIGHTING MỘT LẦN
-- ═══════════════════════════════════════════════════════
local function initLighting()
    Lighting.GeographicLatitude = 23.5

    -- DepthOfField cinematic
    local dof = ensureInstance("DepthOfFieldEffect", "dof", Lighting)
    dof.FarIntensity  = 0.06
    dof.NearIntensity = 0.0
    dof.FocusDistance = 50
    dof.InFocusRadius = 35

    applyStage(getStage(), true)  -- áp dụng ngay, không tween
end

-- ═══════════════════════════════════════════════════════
-- 6.  VÒNG LẶP TỰ CHUYỂN STAGE
-- ═══════════════════════════════════════════════════════
local lastStageRef = nil
task.spawn(function()
    while true do
        local s = getStage()
        if s ~= lastStageRef then
            lastStageRef = s
            if lastStageRef ~= nil then  -- không tween lần đầu
                applyStage(s, false)
                print("[UG] 🌅 Chuyển giai đoạn → Clock " .. s.clock)
            end
        end
        task.wait(CFG.SKY_CHECK_INTERVAL)
    end
end)

-- ═══════════════════════════════════════════════════════
-- 7.  NÂNG CẤP TERRAIN & NƯỚC
-- ═══════════════════════════════════════════════════════
local function upgradeTerrain()
    local T = workspace.Terrain
    T.WaterColor        = Color3.fromRGB(14, 75, 135)
    T.WaterTransparency = 0.06
    T.WaterWaveSize     = 1.4
    T.WaterWaveSpeed    = 16
    T.WaterReflectance  = 0.82
end

-- ═══════════════════════════════════════════════════════
-- 8.  GIÓ & LÁ CÂY  (Perlin noise – tự nhiên hoàn toàn)
-- ═══════════════════════════════════════════════════════
local leafKeywords = {
    "leaf","leaves","tree","bush","plant","foliage",
    "branch","grass","frond","palm","fern","vine",
    "flower","petal","shrub","hedge","bamboo","reed"
}

local function isLeafPart(part)
    if not (part:IsA("BasePart") or part:IsA("UnionOperation") or part:IsA("MeshPart")) then
        return false
    end
    local n = part.Name:lower()
    for _, kw in ipairs(leafKeywords) do
        if n:find(kw) then return true end
    end
    return false
end

local windedParts = {}   -- tránh đăng ký 2 lần

local function registerWindPart(part)
    if windedParts[part] then return end
    if not isLeafPart(part) then return end
    windedParts[part] = true

    local origin  = part.CFrame
    local seed    = math.random(1, 9999)
    local amp     = CFG.WIND_STRENGTH * (0.6 + math.random() * 0.8)
    local speed   = CFG.WIND_SPEED    * (0.7 + math.random() * 0.6)

    task.spawn(function()
        while part and part.Parent do
            local t = tick() * speed
            -- Perlin-like: sin + cos harmonic
            local rx = math.sin(t + seed)        * amp
            local ry = math.sin(t * 0.7 + seed)  * amp * 0.5
            local rz = math.cos(t * 1.1 + seed)  * amp * 0.8
            part.CFrame = origin * CFrame.Angles(rx, ry, rz)
            RunService.Heartbeat:Wait()
        end
        windedParts[part] = nil
    end)
end

local function scanLeaves()
    for _, obj in ipairs(workspace:GetDescendants()) do
        pcall(registerWindPart, obj)
    end
    workspace.DescendantAdded:Connect(function(obj)
        task.delay(0.3, function() pcall(registerWindPart, obj) end)
    end)
end

-- ═══════════════════════════════════════════════════════
-- 9.  NÂNG CẤP PARTICLE / FX  (chân thật cực đỉnh)
-- ═══════════════════════════════════════════════════════
local upgradedFX = {}

local function scaleNS(ns, factor, clamp)   -- NumberSequence scale
    local kps = {}
    for _, kp in ipairs(ns.Keypoints) do
        local v = math.min(kp.Value * factor, clamp or 999)
        kps[#kps+1] = NumberSequenceKeypoint.new(kp.Time, v, kp.Envelope * factor * 0.8)
    end
    return NumberSequence.new(kps)
end

local function upgradeFX(obj)
    if upgradedFX[obj] then return end
    upgradedFX[obj] = true

    -- ── ParticleEmitter ──
    if obj:IsA("ParticleEmitter") then
        obj.LightEmission  = 1
        obj.LightInfluence = 0
        obj.Brightness     = CFG.PARTICLE_BRIGHTNESS
        pcall(function() obj.Size = scaleNS(obj.Size, CFG.PARTICLE_SCALE) end)
        pcall(function()
            -- Tăng transparency trail (làm mờ đuôi mượt hơn)
            local kps = obj.Transparency.Keypoints
            local nkps = {}
            for i, kp in ipairs(kps) do
                local v = i == 1 and math.max(kp.Value - 0.1, 0) or math.min(kp.Value + 0.05, 1)
                nkps[#nkps+1] = NumberSequenceKeypoint.new(kp.Time, v)
            end
            obj.Transparency = NumberSequence.new(nkps)
        end)
        obj.Speed    = NumberRange.new(obj.Speed.Min * 1.5, obj.Speed.Max * 1.5)
        obj.Lifetime = NumberRange.new(obj.Lifetime.Min * 1.35, obj.Lifetime.Max * 1.35)
        obj.Rate     = math.min(obj.Rate * 1.6, 600)
        obj.Drag     = 1.2           -- kéo lùi tự nhiên
        obj.VelocitySpread = math.min((obj.VelocitySpread or 5) * 1.3, 180)
        obj.RotSpeed = NumberRange.new(-math.pi * 2, math.pi * 2)
    end

    -- ── PointLight / SpotLight  (skill phát sáng mạnh hơn) ──
    if obj:IsA("PointLight") or obj:IsA("SpotLight") then
        obj.Brightness = math.clamp(obj.Brightness * 4, 0, 25)
        obj.Range      = math.clamp(obj.Range * 2.8, 0, 100)
        obj.Shadows    = true
    end

    -- ── Trail (vệt skill) ──
    if obj:IsA("Trail") then
        obj.LightEmission = 1
        obj.Lifetime      = math.min(obj.Lifetime * 1.5, 4)
        pcall(function() obj.WidthScale = scaleNS(obj.WidthScale, 1.7, 3) end)
        pcall(function()
            -- Làm mờ đuôi mượt
            obj.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.1),
                NumberSequenceKeypoint.new(0.5, 0.4),
                NumberSequenceKeypoint.new(1, 1),
            })
        end)
    end

    -- ── Beam (tia sáng) ──
    if obj:IsA("Beam") then
        obj.LightEmission = 1
        obj.Brightness    = 2.5
        obj.Width0 = math.min(obj.Width0 * 1.6, 8)
        obj.Width1 = math.min(obj.Width1 * 1.6, 8)
        pcall(function()
            obj.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.0),
                NumberSequenceKeypoint.new(0.5, 0.1),
                NumberSequenceKeypoint.new(1, 0.3),
            })
        end)
    end

    -- ── Fire / Smoke / Sparkles (built-in effects) ──
    if obj:IsA("Fire") then
        obj.Size  = math.min(obj.Size  * 1.8, 30)
        obj.Heat  = math.min(obj.Heat  * 1.5, 30)
    end
    if obj:IsA("Smoke") then
        obj.RiseVelocity = obj.RiseVelocity * 1.4
        obj.Size         = math.min(obj.Size * 1.6, 25)
        obj.Opacity      = math.min(obj.Opacity * 1.2, 1)
    end
    if obj:IsA("Sparkles") then
        obj.SparkleColor = Color3.fromRGB(255, 230, 150)
    end
end

local function hookFXScan()
    -- Quét toàn workspace 1 lần
    for _, obj in ipairs(workspace:GetDescendants()) do
        pcall(upgradeFX, obj)
    end
    -- Lắng nghe FX mới (skill bắn ra liên tục)
    workspace.DescendantAdded:Connect(function(obj)
        task.delay(0.02, function() pcall(upgradeFX, obj) end)
    end)
    -- Quét lại định kỳ (bắt các FX miss)
    task.spawn(function()
        while true do
            task.wait(5)
            for _, obj in ipairs(workspace:GetDescendants()) do
                pcall(upgradeFX, obj)
            end
        end
    end)
end

-- ═══════════════════════════════════════════════════════
-- 10.  NÂNG CẤP FX TRONG NHÂN VẬT (respawn tự động)
-- ═══════════════════════════════════════════════════════
local function hookCharFX(char)
    char.DescendantAdded:Connect(function(obj)
        task.delay(0.02, function() pcall(upgradeFX, obj) end)
    end)
    for _, obj in ipairs(char:GetDescendants()) do
        pcall(upgradeFX, obj)
    end
end

-- ═══════════════════════════════════════════════════════
-- 11.  GLOW NHỊP ĐẬP NHÂN VẬT  (màu đổi theo giờ)
-- ═══════════════════════════════════════════════════════
local glowColors = {
    midnight = Color3.fromRGB(100, 140, 255),
    dawn     = Color3.fromRGB(255, 180, 100),
    noon     = Color3.fromRGB(200, 230, 255),
    dusk     = Color3.fromRGB(255, 140, 60),
    night    = Color3.fromRGB(140, 170, 255),
}

local function getGlowColor()
    local h = tonumber(os.date("%H"))
    if     h < 5  then return glowColors.midnight
    elseif h < 8  then return glowColors.dawn
    elseif h < 16 then return glowColors.noon
    elseif h < 20 then return glowColors.dusk
    else               return glowColors.night
    end
end

local function addGlow(char)
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    -- Xóa glow cũ
    local old = hrp:FindFirstChild("UG_Glow")
    if old then old:Destroy() end

    local gl = Instance.new("PointLight", hrp)
    gl.Name       = "UG_Glow"
    gl.Color      = getGlowColor()
    gl.Brightness = 3.5
    gl.Range      = 20
    gl.Shadows    = true

    task.spawn(function()
        while gl and gl.Parent do
            local c = getGlowColor()
            tw(gl, CFG.GLOW_PULSE_SPEED, {Brightness=6, Range=28, Color=c})
            task.wait(CFG.GLOW_PULSE_SPEED + 0.05)
            tw(gl, CFG.GLOW_PULSE_SPEED, {Brightness=2.5, Range=16})
            task.wait(CFG.GLOW_PULSE_SPEED + 0.05)
        end
    end)
end

-- ═══════════════════════════════════════════════════════
-- 12.  HIỆU ỨNG BƯỚC CHÂN  (dust khi chạy)
-- ═══════════════════════════════════════════════════════
local function addFootstepFX(char)
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end

    local part = Instance.new("Part")
    part.Size          = Vector3.new(1, 1, 1)
    part.Transparency  = 1
    part.CanCollide    = false
    part.Anchored      = true
    part.CastShadow    = false
    part.Name          = "UG_FootDust"
    part.Parent        = workspace

    local pe = Instance.new("ParticleEmitter", part)
    pe.Texture         = "rbxassetid://243098098"  -- dust texture
    pe.Color           = ColorSequence.new(Color3.fromRGB(200,190,175))
    pe.LightEmission   = 0
    pe.Size            = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.4),
        NumberSequenceKeypoint.new(1, 0),
    })
    pe.Transparency    = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.3),
        NumberSequenceKeypoint.new(1, 1),
    })
    pe.Lifetime        = NumberRange.new(0.4, 0.8)
    pe.Rate            = 0
    pe.Speed           = NumberRange.new(2, 5)
    pe.SpreadAngle     = Vector2.new(60, 60)
    pe.Rotation        = NumberRange.new(0, 360)
    pe.RotSpeed        = NumberRange.new(-90, 90)

    local lastBurst = 0

    local conn = RunService.Heartbeat:Connect(function()
        if not (char and char.Parent and hrp and hrp.Parent) then return end
        part.CFrame = CFrame.new(hrp.Position - Vector3.new(0, 2.8, 0))

        local speed = hum.WalkSpeed > 0 and hrp.AssemblyLinearVelocity.Magnitude or 0
        if speed > 5 and (tick() - lastBurst) > 0.2 then
            lastBurst = tick()
            pe:Emit(math.floor(speed * 0.4))
        end
    end)

    char.AncestryChanged:Connect(function()
        conn:Disconnect()
        part:Destroy()
    end)
end

-- ═══════════════════════════════════════════════════════
-- 13.  SETUP NHÂN VẬT  (auto respawn)
-- ═══════════════════════════════════════════════════════
local function setupChar(char)
    task.wait(1.0)
    if not char.Parent then return end
    hookCharFX(char)
    addGlow(char)
    addFootstepFX(char)
    print("[UG] ✅ Nhân vật đã được nâng cấp FX!")
end

LP.CharacterAdded:Connect(setupChar)
if LP.Character then setupChar(LP.Character) end

-- ═══════════════════════════════════════════════════════
-- 14.  NÂNG CẤP MATERIAL TOÀN MAP  (surfaces sáng hơn)
-- ═══════════════════════════════════════════════════════
local function upgradeMapParts()
    local glossy = {
        Enum.Material.SmoothPlastic,
        Enum.Material.Metal,
        Enum.Material.Neon,
        Enum.Material.Glass,
    }
    local glossSet = {}
    for _, m in ipairs(glossy) do glossSet[m] = true end

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and not obj:IsA("Terrain") then
            -- Tăng reflectance các bề mặt bóng
            if glossSet[obj.Material] then
                obj.Reflectance = math.min(obj.Reflectance * 1.4 + 0.05, 0.7)
            end
            -- Neon sáng hơn
            if obj.Material == Enum.Material.Neon then
                obj.CastShadow = true
            end
        end
    end
end

-- ═══════════════════════════════════════════════════════
-- KHỞI ĐỘNG  (thứ tự tối ưu)
-- ═══════════════════════════════════════════════════════
print("╔══════════════════════════════════════════════╗")
print("║   🔥  MAX ULTRA GRAPHICS V3 — BLOX FRUIT  🔥  ║")
print("║         Đang khởi động toàn bộ...            ║")
print("╚══════════════════════════════════════════════╝")

-- Bước 1: Ánh sáng + Bầu trời ngay lập tức
initLighting()

-- Bước 2: Terrain
upgradeTerrain()

-- Bước 3: Lá cây
task.delay(0.5, scanLeaves)

-- Bước 4: FX toàn workspace
task.delay(1.0, hookFXScan)

-- Bước 5: Material
task.delay(2.0, upgradeMapParts)

-- Bước 6: Update glow color khi stage đổi (mỗi phút)
task.spawn(function()
    while true do
        task.wait(60)
        local char = LP.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local gl = hrp:FindFirstChild("UG_Glow")
                if gl then gl.Color = getGlowColor() end
            end
        end
    end
end)

task.wait(0.1)
print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
print(" ✅ Bầu trời theo giờ thực (Trăng to / Ngân hà): BẬT")
print(" ✅ Atmosphere + Bloom + SunRay + DOF cinematic:  BẬT")
print(" ✅ Lá cây đung đưa Perlin noise:                 BẬT")
print(" ✅ Skill FX × 2 (Particle/Trail/Beam/Fire):      BẬT")
print(" ✅ Glow nhịp đập – đổi màu theo ngày/đêm:        BẬT")
print(" ✅ Bụi chân khi chạy:                            BẬT")
print(" ✅ Reflectance bề mặt map:                       BẬT")
print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
print(" 🚀 V3 CHẠY HOÀN TẤT — Enjoy! ")
