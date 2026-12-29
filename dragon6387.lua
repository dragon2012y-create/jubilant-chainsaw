--// DRAGON HUB v1.1 — "Dragon Tiles" edition (UI เขียนเองทั้งหมด ไม่ใช้ไลบรารี)
--// แนวคิด: การ์ดสี่เหลี่ยมมนขนาดเท่ากัน เรียงเป็นตาราง 3 คอลัมน์ ไม่มีแถวรก ๆ
--//   เปิดฟังก์ชัน = การ์ดนั้นเรืองแดง / แถบแท็บแบบแคปซูลเลื่อนได้ / กรอบแสงวิ่งรอบหน้าต่าง

local LOGO_URL  = "https://raw.githubusercontent.com/dragon2012y-create/effective-funicular/refs/heads/main/file_00000000a6049211a704ea35deee5948.png"
local LOGO_FILE = "DragonHub_logo_square.png"
local GUI_NAME  = "DragonHubSquare"

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Stats        = game:GetService("Stats")
local LocalPlayer  = Players.LocalPlayer

-- รันซ้ำ = ลบตัวเก่าก่อน
if getgenv and getgenv().DragonSquareUnload then pcall(getgenv().DragonSquareUnload) end
local parentGui = (gethui and gethui()) or game:GetService("CoreGui")
pcall(function()
    local old = parentGui:FindFirstChild(GUI_NAME)
    if old then old:Destroy() end
end)

----------------------------------------------------------------
-- สี / ตัวช่วยสร้าง UI
----------------------------------------------------------------
local C = {
    bg     = Color3.fromRGB(11, 11, 14),
    panel2 = Color3.fromRGB(26, 26, 32),
    line   = Color3.fromRGB(38, 38, 46),
    lineHi = Color3.fromRGB(64, 64, 76),
    red    = Color3.fromRGB(232, 52, 60),
    redHot = Color3.fromRGB(255, 92, 98),
    redDeep= Color3.fromRGB(150, 24, 32),
    redDim = Color3.fromRGB(40, 18, 21),
    text   = Color3.fromRGB(240, 240, 246),
    sub    = Color3.fromRGB(150, 150, 164),
    mute   = Color3.fromRGB(96, 96, 110),
    green  = Color3.fromRGB(86, 200, 125),
}
local BOLD, MED = Enum.Font.GothamBold, Enum.Font.GothamMedium
local LEFT, CENTER, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local conns = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end

local function new(class, props, kids)
    local o = Instance.new(class)
    local parent
    for k, v in pairs(props or {}) do
        if k == "Parent" then parent = v else o[k] = v end
    end
    for _, ch in ipairs(kids or {}) do ch.Parent = o end
    if parent then o.Parent = parent end
    return o
end

local function corner(r) return new("UICorner", { CornerRadius = UDim.new(0, r) }) end

local function stroke(color, thick, trans)
    return new("UIStroke", {
        Color = color, Thickness = thick or 1, Transparency = trans or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function tween(o, t, props, style, dir)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function text(parent, txt, x, y, w, h, size, color, font, align)
    return new("TextLabel", {
        Text = txt, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, TextColor3 = color or C.text, Font = font or MED,
        TextSize = size or 15, TextXAlignment = align or LEFT, TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd, Parent = parent,
    })
end

-- เฟดโปร่งใสด้วย UIGradient (0 = ทึบ, 1 = โปร่ง)
local function fadeGrad(frame, a, b, rot)
    return new("UIGradient", { Rotation = rot or 0, Transparency = NumberSequence.new(a, b), Parent = frame })
end

-- โหลดรูปจากลิงก์ -> เซฟเป็นไฟล์ -> ใช้ซ้ำ (ต้องมี writefile / getcustomasset)
local function getImage(url, file)
    local ok, asset = pcall(function()
        if not (isfile and isfile(file)) then writefile(file, game:HttpGet(url)) end
        return (getcustomasset or getsynasset)(file)
    end)
    if ok and asset and asset ~= "" then return asset end
    return nil
end

----------------------------------------------------------------
-- หน้าต่างหลัก
----------------------------------------------------------------
local W, H = 720, 410
local HEADER, TILE_H = 60, 156

local Gui = new("ScreenGui", {
    Name = GUI_NAME, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true, DisplayOrder = 999, Parent = parentGui,
})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(Gui) end end)

local Window = new("Frame", {
    Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, Parent = Gui,
})
local scaleObj = new("UIScale", { Parent = Window })
local popV = new("NumberValue", { Value = 1 })

-- แสงเรืองรอบหน้าต่าง 2 ชั้น (หายใจเข้าออก)
local glowA = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W + 8, H + 8),
    BackgroundTransparency = 1, Parent = Window,
}, { corner(23) })
local glowAS = stroke(C.red, 2, 0.82); glowAS.Parent = glowA
local glowB = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W + 22, H + 22),
    BackgroundTransparency = 1, Parent = Window,
}, { corner(30) })
local glowBS = stroke(C.red, 6, 0.94); glowBS.Parent = glowB

local Body = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true, Parent = Window,
}, {
    corner(18),
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(20, 15, 18), Color3.fromRGB(9, 9, 12)) }),
})
-- ขอบหน้าต่าง: ไล่สีแดง-ดำ หมุนวนช้าๆ
local edge = stroke(Color3.new(1, 1, 1), 1.5); edge.Parent = Body
local edgeGrad = new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.redHot), ColorSequenceKeypoint.new(0.3, Color3.fromRGB(44, 30, 34)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(44, 30, 34)), ColorSequenceKeypoint.new(1, C.redHot),
    }),
    Parent = edge,
})

-- ปรับสเกลให้พอดีจอ + ซูมตอนเปิด/ปิด
local userScale, baseScale = 1, 1
local function applyScale() scaleObj.Scale = baseScale * userScale * popV.Value end
local function fitScale()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    baseScale = math.clamp(math.min((vp.X - 24) / W, (vp.Y - 24) / H), 0.4, 1)
    applyScale()
end
connect(popV:GetPropertyChangedSignal("Value"), applyScale)
fitScale()
if workspace.CurrentCamera then connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fitScale) end

----------------------------------------------------------------
-- ลากย้าย (ไม่ลากถ้ายังไม่ขยับเกิน 6 พิกเซล = นับเป็นการแตะ)
----------------------------------------------------------------
local locked = false
local function makeDraggable(handle, target, onTap, canDrag)
    local dragging, moved, startMouse, startPos = false, false, nil, nil
    connect(handle.InputBegan, function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging, moved = true, false
        startMouse = Vector2.new(i.Position.X, i.Position.Y)
        startPos = target.Position
    end)
    connect(UIS.InputChanged, function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = Vector2.new(i.Position.X, i.Position.Y) - startMouse
        if not moved and d.Magnitude < 6 then return end
        if canDrag and not canDrag() then return end
        moved = true
        local vp = workspace.CurrentCamera.ViewportSize
        target.Position = UDim2.fromScale(
            math.clamp(startPos.X.Scale + d.X / vp.X, 0.04, 0.96),
            math.clamp(startPos.Y.Scale + d.Y / vp.Y, 0.04, 0.96))
    end)
    connect(UIS.InputEnded, function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging = false
        if not moved and onTap then onTap() end
    end)
end

----------------------------------------------------------------
-- โลโก้ (รูปจากลิงก์ ถ้าโหลดไม่ได้ใช้ตัว D สำรอง)
----------------------------------------------------------------
local logoImgs = {}
local function makeLogo(parent, size, x, y, radius, ring)
    local f = new("Frame", {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0, ClipsDescendants = true, Parent = parent,
    }, { corner(radius) })
    if ring then local s = stroke(C.red, ring); s.Parent = f end
    new("TextLabel", {
        Text = "D", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = C.redHot,
        Font = Enum.Font.GothamBlack, TextSize = math.floor(size * 0.6), Parent = f,
    })
    local im = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ZIndex = 2, Parent = f })
    table.insert(logoImgs, im)
    return f
end

----------------------------------------------------------------
-- ส่วนหัว: โลโก้ + ชื่อ / แท็บแคปซูล / FPS-PING / ย่อ-ปิด
----------------------------------------------------------------
local Header = new("TextButton", {
    Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, HEADER), BackgroundTransparency = 1, Parent = Body,
})
-- เส้นแสงบนสุด + แสงวิ่ง
local topLine = new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 3, Parent = Body })
fadeGrad(topLine, 0, 1, 0)
local shine = new("Frame", {
    Position = UDim2.fromOffset(-120, 0), Size = UDim2.fromOffset(120, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4, Parent = Body,
})
new("UIGradient", {
    Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1) }),
    Parent = shine,
})
-- เส้นคั่นใต้หัว
local hLine = new("Frame", { Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line, BorderSizePixel = 0, Parent = Body })
fadeGrad(hLine, 1, 0, 0).Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0), NumberSequenceKeypoint.new(0.85, 0), NumberSequenceKeypoint.new(1, 1),
})

makeLogo(Header, 38, 16, 11, 11, 1.5)
new("TextLabel", {
    Text = 'DRAGON <font color="rgb(255,82,90)">HUB</font>', RichText = true, Position = UDim2.fromOffset(64, 11), Size = UDim2.fromOffset(150, 22),
    BackgroundTransparency = 1, TextColor3 = C.text, Font = BOLD, TextSize = 18, TextXAlignment = LEFT, Parent = Header,
})
text(Header, "Dragon Tiles  v1.1", 64, 33, 150, 16, 11, C.mute, MED)

-- แท็บแคปซูล (ไฮไลต์เลื่อนไปมา)
local SEG, TAB_COUNT = 96, 7
local seg = new("ScrollingFrame", {   -- ปัดซ้าย/ขวาเพื่อดูแท็บที่เหลือ
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 13), Size = UDim2.fromOffset(SEG * 3 + 8, 34),
    CanvasSize = UDim2.fromOffset(SEG * TAB_COUNT + 8, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0,
    BackgroundColor3 = Color3.fromRGB(17, 17, 22), BorderSizePixel = 0, ZIndex = 5, Parent = Body,
}, { corner(17), stroke(C.line, 1) })
local pill = new("Frame", {
    Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(SEG, 26), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5, Parent = seg,
}, { corner(13), new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C.redHot, C.redDeep) }) })
local tabBtns = {}
local function addSegTab(key, label, idx)
    local b = new("TextButton", {
        Text = label, AutoButtonColor = false, BackgroundTransparency = 1, Font = BOLD, TextSize = 14, TextColor3 = C.sub,
        Position = UDim2.fromOffset(4 + (idx - 1) * SEG, 4), Size = UDim2.fromOffset(SEG, 26), ZIndex = 6, Parent = seg,
    })
    tabBtns[key] = { btn = b, idx = idx }
    return b
end

-- FPS / PING + ปุ่มย่อ / ปิด
local function roundBtn(xFromRight, label, hoverColor)
    local b = new("TextButton", {
        Text = label, AutoButtonColor = false, Font = BOLD, TextSize = 22, TextColor3 = C.sub,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -xFromRight, 0, 15), Size = UDim2.fromOffset(30, 30),
        BackgroundColor3 = Color3.fromRGB(20, 20, 26), BorderSizePixel = 0, ZIndex = 6, Parent = Body,
    }, { corner(15), stroke(C.line, 1) })
    connect(b.MouseEnter, function() tween(b, 0.12, { BackgroundColor3 = hoverColor, TextColor3 = Color3.new(1, 1, 1) }) end)
    connect(b.MouseLeave, function() tween(b, 0.18, { BackgroundColor3 = Color3.fromRGB(20, 20, 26), TextColor3 = C.sub }) end)
    return b
end
local btnClose = roundBtn(16, "×", C.redDeep)
local statTx = new("TextLabel", {
    Text = "FPS --   PING --", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -56, 0, 15), Size = UDim2.fromOffset(150, 30),
    BackgroundTransparency = 1, TextColor3 = C.mute, Font = BOLD, TextSize = 11, TextXAlignment = RIGHT, Parent = Body,
})

----------------------------------------------------------------
-- หน้า + การ์ด
----------------------------------------------------------------
local pages = {}
local function newPage(key)
    local f = new("ScrollingFrame", {   -- เลื่อนขึ้น/ลงได้ ขนาดหน้าต่างเท่าเดิม
        Position = UDim2.fromOffset(13, HEADER + 11), Size = UDim2.new(1, -26, 1, -(HEADER + 24)),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Parent = Body,
        CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.red,
    }, {
        new("UIPadding", { PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1), PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 1) }),
        new("UIGridLayout", {
            CellSize = UDim2.new(1 / 3, -10, 0, TILE_H), CellPadding = UDim2.fromOffset(12, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }),
    })
    pages[key] = { frame = f, n = 0 }
    return pages[key]
end

local currentPage
local function showPage(key)
    for k, p in pairs(pages) do p.frame.Visible = (k == key) end
    local tb = tabBtns[key]
    tween(pill, 0.28, { Position = UDim2.fromOffset(4 + (tb.idx - 1) * SEG, 4) })
    for k, t in pairs(tabBtns) do tween(t.btn, 0.2, { TextColor3 = (k == key) and Color3.new(1, 1, 1) or C.sub }) end
    local f = pages[key].frame
    f.Position = UDim2.fromOffset(13, HEADER + 21)
    tween(f, 0.3, { Position = UDim2.fromOffset(13, HEADER + 11) })
    currentPage = key
end

-- การ์ดพื้นฐาน: ป้ายรหัส / สถานะ ON-OFF / ชื่อ / คำอธิบาย (ใส่ตัวควบคุมด้านล่างต่อ)
local function newTile(page, code, title, desc)
    page.n = page.n + 1
    local f = new("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, LayoutOrder = page.n, Parent = page.frame,
    }, {
        corner(14),
        new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(26, 26, 32), Color3.fromRGB(15, 15, 19)) }),
    })
    local st = stroke(C.line, 1); st.Parent = f
    local wash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.red, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = f }, { corner(14) })
    fadeGrad(wash, 0.72, 1, 40)

    local badge = new("Frame", {
        Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = Color3.fromRGB(10, 10, 13), BorderSizePixel = 0, Parent = f,
    }, { corner(11), stroke(C.lineHi, 1) })
    local badgeS = badge:FindFirstChildOfClass("UIStroke")
    local badgeT = text(badge, code, 0, 0, 38, 38, 13, C.sub, BOLD, CENTER)
    local stateT = new("TextLabel", {
        Text = "OFF", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 24), Size = UDim2.fromOffset(60, 16),
        BackgroundTransparency = 1, TextColor3 = C.mute, Font = BOLD, TextSize = 12, TextXAlignment = RIGHT, Parent = f,
    })
    local titleT = new("TextLabel", {
        Text = title, Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 0, 24), BackgroundTransparency = 1,
        TextColor3 = C.text, Font = BOLD, TextSize = 18, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
    })
    new("TextLabel", {
        Text = desc, Position = UDim2.fromOffset(14, 87), Size = UDim2.new(1, -28, 0, 16), BackgroundTransparency = 1,
        TextColor3 = C.sub, Font = MED, TextSize = 12, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Parent = f,
    })

    local t = { frame = f }
    function t.visual(v)
        tween(st, 0.2, { Color = v and C.red or C.line })
        tween(wash, 0.28, { BackgroundTransparency = v and 0 or 1 })
        tween(badge, 0.2, { BackgroundColor3 = v and C.red or Color3.fromRGB(10, 10, 13) })
        tween(badgeS, 0.2, { Color = v and C.redHot or C.lineHi })
        tween(badgeT, 0.2, { TextColor3 = v and Color3.new(1, 1, 1) or C.sub })
        tween(titleT, 0.2, { TextColor3 = v and Color3.new(1, 1, 1) or C.text })
        stateT.Text = v and "ON" or "OFF"
        tween(stateT, 0.2, { TextColor3 = v and C.redHot or C.mute })
    end
    return t
end

-- สวิตช์ (กดตรงไหนของการ์ดก็สลับได้)
local function addSwitch(t, default, cb)
    local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = t.frame })
    local track = new("Frame", {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(54, 28),
        BackgroundColor3 = C.panel2, BorderSizePixel = 0, ZIndex = 3, Parent = t.frame,
    }, { corner(14), stroke(C.lineHi, 1) })
    local ts = track:FindFirstChildOfClass("UIStroke")
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(20, 20),
        BackgroundColor3 = C.sub, BorderSizePixel = 0, ZIndex = 4, Parent = track,
    }, { corner(10) })
    local state = false
    local function set(v, silent)
        state = v
        t.visual(v)
        tween(track, 0.2, { BackgroundColor3 = v and C.red or C.panel2 })
        tween(ts, 0.2, { Color = v and C.redHot or C.lineHi })
        tween(knob, 0.24, {
            Position = v and UDim2.new(1, -24, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
            BackgroundColor3 = v and Color3.new(1, 1, 1) or C.sub,
        })
        if not silent then cb(v) end
    end
    connect(hit.Activated, function() set(not state) end)
    if default then set(true, true) cb(true) end
    return set
end

-- ช่องพิมพ์ตัวเลข (ค่ามีผลตอนออกจากช่อง)
local function addNumber(t, default, cb, maxv)
    local current = default
    local box = new("TextBox", {
        Text = tostring(default), PlaceholderText = "ตัวเลข", PlaceholderColor3 = C.mute, ClearTextOnFocus = true,
        Position = UDim2.new(0, 14, 1, -46), Size = UDim2.fromOffset(112, 32), BackgroundColor3 = Color3.fromRGB(9, 9, 12),
        BorderSizePixel = 0, TextColor3 = C.text, Font = BOLD, TextSize = 16, ZIndex = 4, Parent = t.frame,
    }, { corner(9), stroke(C.lineHi, 1) })
    local bs = box:FindFirstChildOfClass("UIStroke")
    local under = new("Frame", { Position = UDim2.new(0, 10, 1, -3), Size = UDim2.fromOffset(0, 2), BackgroundColor3 = C.red, BorderSizePixel = 0, ZIndex = 5, Parent = box })
    connect(box.Focused, function()
        tween(bs, 0.12, { Color = C.red })
        tween(under, 0.3, { Size = UDim2.fromOffset(92, 2) })
    end)
    connect(box.FocusLost, function()
        tween(bs, 0.18, { Color = C.lineHi })
        tween(under, 0.2, { Size = UDim2.fromOffset(0, 2) })
        local n = tonumber(box.Text)
        if n and n == n and n >= 0 then
            current = math.min(n, maxv or 1e5)
            cb(current)
        end
        box.Text = tostring(current)
    end)
    return box
end

-- สไลเดอร์ (ค่ามีผลตอนปล่อยนิ้ว)
local function addSlider(t, min, max, default, fmt, onRelease)
    local val = new("TextLabel", {
        Text = fmt(default), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 24), Size = UDim2.fromOffset(70, 16),
        BackgroundTransparency = 1, TextColor3 = C.redHot, Font = BOLD, TextSize = 13, TextXAlignment = RIGHT, Parent = t.frame,
    })
    local track = new("Frame", {
        Position = UDim2.new(0, 14, 1, -34), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = C.line, BorderSizePixel = 0, ZIndex = 3, Parent = t.frame,
    }, { corner(3) })
    local frac = (default - min) / (max - min)
    local fill = new("Frame", { Size = UDim2.fromScale(frac, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = track },
        { corner(3), new("UIGradient", { Color = ColorSequence.new(C.redDeep, C.redHot) }) })
    local knob = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(frac, 0, 0.5, 0), Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4, Parent = track,
    }, { corner(8), stroke(C.red, 2) })
    local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -50), Size = UDim2.new(1, 0, 0, 44), ZIndex = 5, Parent = t.frame })
    local dragging, value = false, default
    local function setFromX(x)
        local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        value = math.floor((min + f * (max - min)) * 100 + 0.5) / 100
        fill.Size = UDim2.fromScale(f, 1)
        knob.Position = UDim2.new(f, 0, 0.5, 0)
        val.Text = fmt(value)
    end
    connect(hit.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            t.frame.Parent.ScrollingEnabled = false
            t.visual(true)
            tween(knob, 0.12, { Size = UDim2.fromOffset(20, 20) })
            setFromX(i.Position.X)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end)
    connect(UIS.InputEnded, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            t.frame.Parent.ScrollingEnabled = true
            t.visual(false)
            tween(knob, 0.15, { Size = UDim2.fromOffset(16, 16) })
            onRelease(value)
        end
    end)
end

local function addChip(t, label)
    local chip = new("Frame", {
        Position = UDim2.new(0, 14, 1, -46), Size = UDim2.fromOffset(130, 32), BackgroundColor3 = Color3.fromRGB(9, 9, 12), BorderSizePixel = 0, Parent = t.frame,
    }, { corner(9), stroke(C.lineHi, 1) })
    text(chip, label, 0, 0, 130, 32, 13, C.text, BOLD, CENTER)
end

local function addButton(t, label, cb)
    local b = new("TextButton", {
        Text = label, AutoButtonColor = false, Font = BOLD, TextSize = 14, TextColor3 = C.redHot, BackgroundColor3 = C.redDim, BorderSizePixel = 0,
        Position = UDim2.new(0, 14, 1, -46), Size = UDim2.new(1, -28, 0, 32), ZIndex = 4, Parent = t.frame,
    }, { corner(9), stroke(C.redDeep, 1) })
    local bs = b:FindFirstChildOfClass("UIStroke")
    connect(b.MouseEnter, function() tween(b, 0.12, { BackgroundColor3 = C.redDeep, TextColor3 = Color3.new(1, 1, 1) }) tween(bs, 0.12, { Color = C.red }) end)
    connect(b.MouseLeave, function() tween(b, 0.18, { BackgroundColor3 = C.redDim, TextColor3 = C.redHot }) tween(bs, 0.18, { Color = C.redDeep }) end)
    connect(b.Activated, cb)
    return b
end

-- การ์ดตกแต่ง: โลโก้ + ข้อความ (ไม่ใช่ปุ่ม)
local function addBrandTile(page, line1, line2, line3, greenDot)
    page.n = page.n + 1
    local f = new("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, LayoutOrder = page.n, ClipsDescendants = true, Parent = page.frame,
    }, {
        corner(14),
        new("UIGradient", { Rotation = 60, Color = ColorSequence.new(Color3.fromRGB(46, 16, 20), Color3.fromRGB(14, 14, 18)) }),
        stroke(C.redDeep, 1),
    })
    local big = makeLogo(f, 150, 96, 34, 24)
    big.BackgroundTransparency = 1
    for _, im in ipairs(big:GetChildren()) do
        if im:IsA("ImageLabel") then im.ImageTransparency = 0.82 end
        if im:IsA("TextLabel") then im.TextTransparency = 0.88 end
    end
    makeLogo(f, 40, 14, 14, 12, 1.5)
    new("TextLabel", {
        Text = line1, Position = UDim2.fromOffset(14, 66), Size = UDim2.new(1, -28, 0, 24), BackgroundTransparency = 1,
        TextColor3 = C.text, Font = BOLD, TextSize = 18, TextXAlignment = LEFT, RichText = true, Parent = f,
    })
    text(f, line2, 14, 90, 200, 16, 12, C.sub, MED)
    if greenDot then
        new("Frame", { Position = UDim2.new(0, 14, 1, -38), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = C.green, BorderSizePixel = 0, Parent = f }, { corner(4) })
        text(f, line3, 28, TILE_H - 46, 180, 24, 12, C.green, BOLD)
    else
        text(f, line3, 14, TILE_H - 38, 200, 24, 12, C.mute, BOLD)
    end
    return f
end


----------------------------------------------------------------
-- ปุ่มโลโก้ลอย (ตอนซ่อนเมนู) + เปิด/ปิดหน้าต่าง
----------------------------------------------------------------
local Float = new("TextButton", {
    Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.06, 0.32),
    Size = UDim2.fromOffset(54, 54), BackgroundTransparency = 1, Visible = false, ZIndex = 10, Parent = Gui,
})
local ring = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(54, 54),
    BackgroundTransparency = 1, Parent = Float,
}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local ringS = stroke(C.red, 2, 0.4); ringS.Parent = ring
makeLogo(Float, 54, 0, 0, 27, 2)

local shown = false
local function setShown(v)
    shown = v
    if v then
        Float.Visible = false
        Window.Visible = true
        popV.Value = 0.9
        tween(popV, 0.3, { Value = 1 })
    else
        tween(popV, 0.18, { Value = 0.9 })
        task.delay(0.18, function()
            if not shown then
                Window.Visible = false
                Float.Visible = true
            end
        end)
    end
end

connect(btnClose.Activated, function() setShown(false) end)
connect(UIS.InputBegan, function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightControl then setShown(not shown) end
end)
-- กันไม่ให้หน้าต่างขยับตามตอนปัดแถบแท็บ
local tabTouch = false
connect(seg.InputBegan, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then tabTouch = true end
end)
connect(UIS.InputEnded, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then tabTouch = false end
end)
makeDraggable(Header, Window, nil, function() return not locked and not tabTouch end)
makeDraggable(Float, Float, function() setShown(true) end)

-- ฟังก์ชันที่ใช้งานได้จริง
----------------------------------------------------------------
local S = { speed = false, speedVal = 32, noclip = false, inf = false, high = false, highVal = 100, fly = false, flyVal = 50, cam = false }
local origWalk = nil

local function getHum()
    local ch = LocalPlayer.Character
    return ch and ch:FindFirstChildOfClass("Humanoid")
end

connect(RunService.Heartbeat, function()
    local hum = getHum()
    if not hum then return end
    if S.speed then
        if not origWalk then origWalk = hum.WalkSpeed end
        if hum.WalkSpeed ~= S.speedVal then hum.WalkSpeed = S.speedVal end
    elseif origWalk then
        hum.WalkSpeed = origWalk
        origWalk = nil
    end
end)
connect(LocalPlayer.CharacterAdded, function() origWalk = nil end)

-- เดินทะลุ: จำชิ้นส่วนที่ปิดการชนไว้ ตอนปิดสวิตช์จะคืนค่าเดิม
local noclipParts = {}
local function restoreClip()
    for p in pairs(noclipParts) do pcall(function() p.CanCollide = true end) end
    noclipParts = {}
end
connect(RunService.Stepped, function()
    if not S.noclip then return end
    local ch = LocalPlayer.Character
    if not ch then return end
    for _, p in ipairs(ch:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            noclipParts[p] = true
            p.CanCollide = false
        end
    end
end)

-- กระโดดไม่จำกัด: กดกระโดดกลางอากาศได้เรื่อยๆ
connect(UIS.JumpRequest, function()
    if not S.inf then return end
    local hum = getHum()
    if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- กระโดดสูง: ตอนกระโดดจะดันตัวขึ้นด้วยความแรงตามเลขที่พิมพ์ (ปกติของเกมประมาณ 50)
local function hookJump(char)
    local hum = char:WaitForChild("Humanoid", 10)
    if not hum then return end
    connect(hum.StateChanged, function(_, state)
        if not S.high or state ~= Enum.HumanoidStateType.Jumping then return end
        RunService.Heartbeat:Wait()   -- รอให้เกมกระโดดก่อน แล้วค่อยทับความแรง
        local root = char:FindFirstChild("HumanoidRootPart")
        if S.high and root then
            local v = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.new(v.X, S.highVal, v.Z)
        end
    end)
end
connect(LocalPlayer.CharacterAdded, hookJump)
if LocalPlayer.Character then task.spawn(hookJump, LocalPlayer.Character) end

-- บิน: ดันตัวไปทางที่กล้องมอง (เงยกล้องขึ้น/ก้มลงก็บินขึ้น/ลงตาม) ปรับความเร็วได้ไม่จำกัดจากช่องพิมพ์
local flyBV, flyBG = nil, nil
local function stopFly()
    if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
    local hum = getHum()
    if hum then hum.PlatformStand = false end
end
local function startFly(hum, hrp)
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    flyBG.P = 9e4
    flyBG.CFrame = hrp.CFrame
    flyBG.Parent = hrp
    hum.PlatformStand = true
end
connect(RunService.RenderStepped, function()
    local hum = getHum()
    local hrp = hum and hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
    if not S.fly or not hum or not hrp or hum.Health <= 0 then
        if flyBV or flyBG then stopFly() end
        return
    end
    if not flyBV or flyBV.Parent ~= hrp then
        stopFly()
        startFly(hum, hrp)
    end
    local n = tonumber(S.flyVal) or 0
    if n ~= n or n < 0 then n = 0 end   -- กัน NaN/ติดลบ (พิมพ์ได้ไม่จำกัดเพดานบน)
    local cam = workspace.CurrentCamera
    local look = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
    local flat = Vector3.new(look.X, 0, look.Z)
    flat = (flat.Magnitude > 0.001) and flat.Unit or Vector3.zero
    local move = hum.MoveDirection
    local vel = Vector3.zero
    if move.Magnitude > 0.01 then
        local fwd = move:Dot(flat)
        vel = (move - flat * fwd) + look * fwd
    end
    local up = 0
    if UIS:IsKeyDown(Enum.KeyCode.Space) or hum.Jump then up += 1 end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then up -= 1 end
    vel = vel + Vector3.new(0, up, 0)
    if vel.Magnitude > 1 then vel = vel.Unit end
    flyBV.Velocity = vel * n
    if flat.Magnitude > 0 then
        flyBG.CFrame = CFrame.new(hrp.Position, hrp.Position + flat)
    end
end)
connect(LocalPlayer.CharacterAdded, function() flyBV, flyBG = nil, nil end)

-- ปลดล็อคมุมมอง: เอาขีดจำกัดระยะซูมกล้องที่เกมตั้งไว้ออก ซูมไกล/ใกล้ได้ไม่จำกัด
local origMinZoom, origMaxZoom = nil, nil
local function restoreCamZoom()
    if origMaxZoom then
        pcall(function()
            LocalPlayer.CameraMinZoomDistance = origMinZoom
            LocalPlayer.CameraMaxZoomDistance = origMaxZoom
        end)
    end
    origMinZoom, origMaxZoom = nil, nil
end
connect(RunService.Heartbeat, function()
    if S.cam then
        if not origMaxZoom then
            origMinZoom = LocalPlayer.CameraMinZoomDistance
            origMaxZoom = LocalPlayer.CameraMaxZoomDistance
        end
        if LocalPlayer.CameraMaxZoomDistance < 100000 then LocalPlayer.CameraMaxZoomDistance = 100000 end
        if LocalPlayer.CameraMinZoomDistance > 0 then LocalPlayer.CameraMinZoomDistance = 0 end
    elseif origMaxZoom then
        restoreCamZoom()
    end
end)

-- กันโปรดีด: ปิดการชนกับตัวผู้เล่นอื่น (เฉพาะฝั่งเรา) + ถ้ายังโดนเหวี่ยงแรงผิดปกติ ดึงกลับจุดเดิม
local antiFling = false
local ghostParts = {}
local safeCF = nil
local function restoreGhost()
    for p in pairs(ghostParts) do pcall(function() p.CanCollide = true end) end
    ghostParts = {}
    safeCF = nil
end
-- ทำงานทุก 0.2 วินาที ไม่ใช่ทุกฟิสิกส์เฟรม (เดิมไล่ทุกชิ้นของทุกคนทุก Stepped จนหน่วงมาก)
local antiFlingAcc = 0
connect(RunService.Stepped, function(dt)
    if not antiFling then return end
    antiFlingAcc += dt
    if antiFlingAcc < 0.2 then return end
    antiFlingAcc = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            for _, p in ipairs(plr.Character:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    ghostParts[p] = true
                    p.CanCollide = false
                end
            end
        end
    end
end)
connect(RunService.Heartbeat, function()
    if not antiFling then return end
    local hum = getHum()
    local root = hum and hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
    if not root or hum.Health <= 0 then safeCF = nil return end
    -- เพดานความเร็ว: เผื่อค่าวิ่งเร็ว / กระโดดสูง / บิน ที่ตั้งไว้เอง
    local limit = 250
    if S.speed then limit = math.max(limit, S.speedVal * 1.5) end
    if S.high then limit = math.max(limit, S.highVal * 1.5) end
    if S.fly then limit = math.max(limit, S.flyVal * 1.5) end
    local v = root.AssemblyLinearVelocity
    local flung = Vector3.new(v.X, 0, v.Z).Magnitude > limit or v.Y > limit   -- ไม่นับตอนตกลงมา
    local spinning = root.AssemblyAngularVelocity.Magnitude > 50
    if flung or spinning then
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        if safeCF then root.CFrame = safeCF end
    elseif hum.FloorMaterial ~= Enum.Material.Air then
        safeCF = root.CFrame
    end
end)
connect(LocalPlayer.CharacterAdded, function() safeCF = nil end)

-- AFK: Roblox เตะเมื่อไม่ขยับนาน 20 นาที พอเกมแจ้งว่าเรานิ่ง ให้จำลองการคลิกเพื่อรีเซ็ตเวลา
local antiAfk = false
local VirtualUser = game:GetService("VirtualUser")
connect(LocalPlayer.Idled, function()
    if not antiAfk then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

----------------------------------------------------------------
-- ปิดสคริปต์ (ลบ UI + คืนค่าทุกอย่าง)
----------------------------------------------------------------
local espClearAll = function() end   -- ถูกนิยามทีหลังในส่วน ESP มอง
local circleClearAll = function() end   -- ถูกนิยามทีหลังในส่วนวงเล็งนายอำเภอ
local prankClearAll = function() end    -- ถูกนิยามทีหลังในส่วนรายชื่อผู้เล่น (แท็บ แกล้ง)
local function unload()
    pcall(espClearAll)
    pcall(circleClearAll)
    pcall(prankClearAll)
    S.speed = false
    S.noclip = false
    S.inf = false
    S.high = false
    S.fly = false
    stopFly()
    restoreClip()
    S.cam = false
    restoreCamZoom()
    antiFling = false
    restoreGhost()
    antiAfk = false
    local hum = getHum()
    if hum and origWalk then hum.WalkSpeed = origWalk end
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() popV:Destroy() end)
    pcall(function() Gui:Destroy() end)
    if getgenv then getgenv().DragonSquareUnload = nil end
end
if getgenv then getgenv().DragonSquareUnload = unload end

----------------------------------------------------------------
-- ตัวเลข FPS / PING / จำนวนผู้เล่น (การ์ดสถานะในหน้าตั้งค่า)
----------------------------------------------------------------
local statusRefs = {}
local function addStatusTile(page)
    page.n = page.n + 1
    local f = new("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, LayoutOrder = page.n, Parent = page.frame,
    }, {
        corner(14),
        new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(26, 26, 32), Color3.fromRGB(15, 15, 19)) }),
        stroke(C.line, 1),
    })
    text(f, "//  SYSTEM", 14, 16, 140, 16, 11, C.red, BOLD)
    local function stat(label, x)
        local num = new("TextLabel", {
            Text = "--", Position = UDim2.fromOffset(x, 54), Size = UDim2.fromOffset(64, 36), BackgroundTransparency = 1,
            TextColor3 = C.text, Font = BOLD, TextSize = 28, TextXAlignment = LEFT, Parent = f,
        })
        text(f, label, x, 94, 64, 14, 11, C.mute, BOLD)
        return num
    end
    statusRefs.fps = stat("FPS", 14)
    statusRefs.ping = stat("PING ms", 82)
    statusRefs.plr = stat("ผู้เล่น", 150)
end

----------------------------------------------------------------
-- สร้างหน้า
----------------------------------------------------------------
local pHome = newPage("home")
local pSet  = newPage("settings")
addSegTab("home", "หน้าหลัก", 1)
addSegTab("settings", "ตั้งค่า", 7)   -- อยู่ท้ายสุด ต่อจากแท็บทดลอง
local TEST_TAB_NAMES = { "มอง", "นายอำเภอ", "ฆ่าตะกร", "วาป/อื่นๆ", "แกล้ง" }   -- ชื่อแท็บ 1-5
for i = 1, 5 do
    newPage("test" .. i)
    addSegTab("test" .. i, TEST_TAB_NAMES[i] or ("ทดลอง" .. i), i + 1)
end
for k, tb in pairs(tabBtns) do connect(tb.btn.Activated, function() showPage(k) end) end

-- หน้าหลัก
local tSpd = newTile(pHome, "SP", "วิ่งเร็ว", "ใส่ความเร็วเท่าไรก็ได้")
addNumber(tSpd, 32, function(n) S.speedVal = n end)
addSwitch(tSpd, false, function(v) S.speed = v end)

local tFly = newTile(pHome, "FL", "บิน", "ปรับความเร็วได้ไม่จำกัด")
addNumber(tFly, 50, function(n) S.flyVal = n end, math.huge)
addSwitch(tFly, false, function(v) S.fly = v end)

local tHigh = newTile(pHome, "HJ", "กระโดดสูง", "ปกติ 50 ใส่เท่าไรก็ได้")
addNumber(tHigh, 100, function(n) S.highVal = n end, math.huge)
addSwitch(tHigh, false, function(v) S.high = v end)

local tClip = newTile(pHome, "NC", "เดินทะลุ", "ผ่านกำแพงและวัตถุได้")
addSwitch(tClip, false, function(v)
    S.noclip = v
    if not v then restoreClip() end
end)

local tInf = newTile(pHome, "IJ", "กระโดดไม่จำกัด", "กดกระโดดซ้ำกลางอากาศ")
addSwitch(tInf, false, function(v) S.inf = v end)

addBrandTile(pHome, 'DRAGON <font color="rgb(255,82,90)">HUB</font>', "Red Dragon edition", "ออนไลน์ · " .. LocalPlayer.Name, true)

-- หน้าตั้งค่า
local tLock = newTile(pSet, "LK", "ล็อกตำแหน่ง", "กันเผลอลากหน้าต่าง")
addSwitch(tLock, false, function(v) locked = v end)

local tScale = newTile(pSet, "SC", "ขนาด UI", "ปรับขนาดหน้าต่าง")
addSlider(tScale, 0.6, 1.3, 1, function(v) return string.format("%.2fx", v) end, function(v)
    userScale = v
    applyScale()
end)

local tKey = newTile(pSet, "KY", "เปิด / ปิดเมนู", "มือถือ: แตะโลโก้ที่ลอยอยู่")
addChip(tKey, "RightControl")

local tOff = newTile(pSet, "OFF", "ปิดสคริปต์", "ลบ UI ออกทั้งหมด")
addButton(tOff, "ปิดสคริปต์ (ลบ UI)", unload)

addStatusTile(pSet)
addBrandTile(pSet, "เกี่ยวกับ", "DRAGON HUB v1.1", "Dragon Tiles UI", false)

local tAnti = newTile(pSet, "AF", "กันโปรดีด", "กันคนอื่นเหวี่ยงตัวเรา")
addSwitch(tAnti, false, function(v)   -- ปิดไว้ก่อน เปิดเองเมื่อต้องการ (กินทรัพยากรพอสมควร)
    antiFling = v
    if not v then restoreGhost() end
end)

local tAfk = newTile(pSet, "AK", "AFK", "กันโดนเตะตอนนิ่งนาน 20 นาที")
addSwitch(tAfk, true, function(v) antiAfk = v end)   -- เปิดไว้ตั้งแต่รันสคริปต์

local tCam = newTile(pSet, "CV", "ปลดล็อคมุมมอง", "ซูมกล้องได้ไม่จำกัดระยะ")
addSwitch(tCam, false, function(v) S.cam = v end)

-- ป้ายซ้ายกลางจอ: โผล่มาตอนกดเข้าเซิร์ฟเวอร์ (บอกจำนวนคน/ปิงของห้องที่เจอ) แล้วค่อยๆจางหายไปเอง
local hud = new("Frame", {
    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(126, 50),
    BackgroundColor3 = C.bg, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Parent = Gui,
}, { corner(10), stroke(C.redDeep, 1) })
local hudStroke = hud:FindFirstChildOfClass("UIStroke")
hudStroke.Transparency = 1
local hudPlr = text(hud, "ผู้เล่น: --", 10, 6, 108, 18, 14, C.text, BOLD)
local hudPing = text(hud, "ปิง: --", 10, 26, 108, 18, 14, C.text, BOLD)
hudPlr.TextTransparency = 1
hudPing.TextTransparency = 1

-- เรียก flashHud(ผู้เล่น, ปิง) เพื่อให้ป้ายขึ้นมาสักครู่แล้วจางหายไปเอง (ปิง = nil คือไม่ต้องโชว์ปิง)
local hudToken = 0
local function flashHud(playersTxt, pingTxt)
    hudToken += 1
    local my = hudToken
    hud.Visible = true
    hudPlr.Text = "ผู้เล่น: " .. playersTxt
    hudPing.Visible = pingTxt ~= nil
    if pingTxt then hudPing.Text = "ปิง: " .. pingTxt end
    tween(hud, 0.18, { BackgroundTransparency = 0.25 })
    tween(hudStroke, 0.18, { Transparency = 0 })
    tween(hudPlr, 0.18, { TextTransparency = 0 })
    if pingTxt then tween(hudPing, 0.18, { TextTransparency = 0 }) end
    task.delay(2.6, function()
        if my ~= hudToken then return end
        tween(hud, 0.6, { BackgroundTransparency = 1 })
        tween(hudStroke, 0.6, { Transparency = 1 })
        tween(hudPlr, 0.6, { TextTransparency = 1 })
        tween(hudPing, 0.6, { TextTransparency = 1 })
        task.delay(0.62, function()
            if my == hudToken then hud.Visible = false end
        end)
    end)
end

-- เข้าเซิร์ฟเวอร์คนน้อยสุด / คนเยอะสุด (ดึงรายชื่อเซิร์ฟเวอร์สาธารณะของ Roblox)
-- most = true หาห้องคนเยอะสุดที่ยังไม่เต็ม, false หาห้องคนน้อยสุด,
-- "ping" หาห้องคนน้อยและปิงต่ำ, "pingmost" หาห้องคนเยอะและปิงต่ำ
local function findServer(most)
    local sortDesc = (most == true or most == "pingmost")
    local HttpService = game:GetService("HttpService")
    local cursor = ""
    for _ = 1, 5 do
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=" .. (sortDesc and "Desc" or "Asc") .. "&excludeFullGames=true&limit=100"
        if cursor ~= "" then url = url .. "&cursor=" .. HttpService:UrlEncode(cursor) end
        local data = HttpService:JSONDecode(game:HttpGet(url))
        local best
        local list, fewest, most_ = {}, math.huge, 0
        for _, sv in ipairs(data.data or {}) do
            if sv.id ~= game.JobId and type(sv.playing) == "number" and sv.playing < sv.maxPlayers then
                table.insert(list, sv)
                fewest = math.min(fewest, sv.playing)
                most_ = math.max(most_, sv.playing)
            end
        end
        for _, sv in ipairs(list) do
            if most == "ping" then
                -- ในกลุ่มห้องคนน้อย (มากกว่าห้องน้อยสุดไม่เกิน 2 คน) เลือกห้องที่ปิงต่ำสุด
                if sv.playing <= fewest + 2 and ((not best or (sv.ping or math.huge) < (best.ping or math.huge))) then
                    best = sv
                end
            elseif most == "pingmost" then
                -- ในกลุ่มห้องคนเยอะ (น้อยกว่าห้องเยอะสุดไม่เกิน 2 คน) เลือกห้องที่ปิงต่ำสุด
                if sv.playing >= most_ - 2 and ((not best or (sv.ping or math.huge) < (best.ping or math.huge))) then
                    best = sv
                end
            elseif not best or (most and sv.playing > best.playing) or (not most and sv.playing < best.playing) then
                best = sv
            end
        end
        if best then return best end
        if type(data.nextPageCursor) ~= "string" then break end
        cursor = data.nextPageCursor
    end
    return nil
end

local hopBusy = false
local function addHopTile(code, title, desc, label, most)
    local tile = newTile(pSet, code, title, desc)
    for _, o in ipairs(tile.frame:GetChildren()) do
        if o:IsA("TextLabel") and o.Text == title then   -- ชื่อยาว: ย่อตัวอักษรให้พอดีการ์ด
            o.TextScaled = true
            new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 10, Parent = o })
            if most == "ping" or most == "pingmost" then   -- ชื่อยาวมาก: แสดง 2 บรรทัด
                o.Position = UDim2.fromOffset(14, 53)
                o.Size = UDim2.new(1, -28, 0, 33)
                o.TextWrapped = true
                o.TextTruncate = Enum.TextTruncate.None
            end
        end
    end
    local hopBtn
    hopBtn = addButton(tile, label, function()
    if hopBusy then return end
    hopBusy = true
    hopBtn.Text = "กำลังค้นหา..."
    local ok, sv = pcall(findServer, most)
    local msg
    if not ok then
        msg = "โหลดรายชื่อไม่ได้"
    elseif not sv then
        msg = "ไม่พบเซิร์ฟเวอร์อื่น"
    else
        hopBtn.Text = "กำลังเข้า (" .. sv.playing .. " คน)"
        local pingTxt = nil
        if most ~= true and type(sv.ping) == "number" then pingTxt = tostring(math.floor(sv.ping + 0.5)) .. " ms" end
        flashHud(sv.playing .. "/" .. sv.maxPlayers, pingTxt)
        local tpOk = pcall(function()
            game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, sv.id, LocalPlayer)
        end)
        if tpOk then task.wait(8) end
        msg = "เข้าไม่ได้ ลองใหม่"
    end
    hopBtn.Text = msg
    task.wait(2)
    hopBtn.Text = label
    hopBusy = false
    end)
end

addHopTile("SV", "เข้าเซิฟเวอร์คนน้อยที่สุด", "ย้ายไปห้องที่คนน้อยสุด", "เข้าเซิฟเวอร์", false)
addHopTile("MX", "เข้าเซิร์ฟเวอร์คนเยอะที่สุด", "ย้ายไปห้องคนเยอะสุดที่ยังว่าง", "เข้าเซิร์ฟเวอร์", true)
addHopTile("LP", "เข้าเซิร์ฟเวอร์คนที่น้อยที่สุดและปิงน้อยที่สุด", "ห้องคนน้อย + ปิงต่ำ", "เข้าเซิร์ฟเวอร์", "ping")
addHopTile("MP", "เข้าเซิร์ฟเวอร์คนเยอะที่สุดและปิงน้อยสุด", "ห้องคนเยอะ + ปิงต่ำ", "เข้าเซิร์ฟเวอร์", "pingmost")

----------------------------------------------------------------
-- ESP บทบาท (แท็บ มอง): ผู้รอดชีวิต = เขียว / นายอำเภอ = น้ำเงิน / นักฆ่า = แดง
-- สมมติฐานการแยกบทบาท: นักฆ่าถือ "Knife", นายอำเภอถือ "Gun" (ตรวจจาก Backpack/Character)
-- ยังไม่ได้ยืนยันกับเวอร์ชันเกมนี้ ต้องทดสอบในเกมจริง
----------------------------------------------------------------
local ESP = { survivor = false, sheriff = false, murderer = false }
local ESP_COLORS = {
    survivor = Color3.fromRGB(0, 255, 90),
    sheriff  = Color3.fromRGB(0, 130, 255),
    murderer = Color3.fromRGB(255, 40, 40),
}
local espHL = {}   -- [Player] = Highlight ที่ผูกอยู่กับตัวละครของผู้เล่นนั้น

local function hasTool(plr, name)
    local bp = plr:FindFirstChildOfClass("Backpack")
    local ch = plr.Character
    if bp and bp:FindFirstChild(name) then return true end
    if ch and ch:FindFirstChild(name) then return true end
    return false
end

local function roleOf(plr)
    if hasTool(plr, "Knife") then return "murderer" end
    if hasTool(plr, "Gun") then return "sheriff" end
    return "survivor"
end

local function setHighlight(plr, color)
    local ch = plr.Character
    local hl = espHL[plr]
    if not color or not ch then
        if hl then
            pcall(function() hl:Destroy() end)
            espHL[plr] = nil
        end
        return
    end
    if not hl or hl.Parent ~= ch then
        if hl then pcall(function() hl:Destroy() end) end
        hl = Instance.new("Highlight")
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.FillTransparency = 0.6
        hl.OutlineTransparency = 0
        hl.Adornee = ch
        hl.Parent = ch
        espHL[plr] = hl
    end
    hl.FillColor = color
    hl.OutlineColor = color
end

local espAcc = 0
connect(RunService.Heartbeat, function(dt)
    espAcc += dt
    if espAcc < 0.2 then return end   -- อัปเดตทุก 0.2 วินาที ไม่ไล่ทุกเฟรม
    espAcc = 0
    for plr, hl in pairs(espHL) do
        if not plr.Parent then
            pcall(function() hl:Destroy() end)
            espHL[plr] = nil
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local role = roleOf(plr)
            local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
            local alive = hum ~= nil and hum.Health > 0
            local on = ESP[role] and alive
            setHighlight(plr, on and ESP_COLORS[role] or nil)
        end
    end
end)

espClearAll = function()
    for plr, hl in pairs(espHL) do
        pcall(function() hl:Destroy() end)
    end
    espHL = {}
    for k in pairs(ESP) do ESP[k] = false end
end

local tSurv = newTile(pages.test1, "SV", "มองผู้รอดชีวิต", "ไฮไลต์ผู้รอดชีวิตเป็นสีเขียว")
addSwitch(tSurv, false, function(v) ESP.survivor = v end)

local tSher = newTile(pages.test1, "SH", "มองนายอำเภอ", "ไฮไลต์นายอำเภอเป็นสีน้ำเงิน")
addSwitch(tSher, false, function(v) ESP.sheriff = v end)

local tMurd = newTile(pages.test1, "MR", "มองนักฆ่า", "ไฮไลต์นักฆ่าเป็นสีแดง")
addSwitch(tMurd, false, function(v) ESP.murderer = v end)

----------------------------------------------------------------
-- วงเล็งนายอำเภอ (แท็บ นายอำเภอ)
-- เปิดแล้วมีวงกลม (รูปจากลิงก์) ลากได้ / ล็อคได้ / กดวง = หยิบปืนในกระเป๋ามาถือ แล้วยิงนักฆ่าที่อยู่ในวง
-- หมายเหตุ: การยิงแม่นพึ่ง executor ที่รองรับ getrawmetatable/setreadonly/newcclosure
--           และสมมติฐานว่าปืนอ่านตำแหน่งเมาส์จาก Mouse.Hit ยังไม่ได้ยืนยันกับเกมจริง
----------------------------------------------------------------
local circleOn, circleLocked, circleSize = false, false, 160
local circleGui = nil
local circleImg = nil
local aimPos, aimPart = nil, nil
local winOn, winAimPos, winAimPart = false, nil, nil   -- ยิงเพื่อชนะ (ดูส่วนด้านล่าง)
local winCircleGui = nil          -- วงยิงเพื่อชนะ (วงของตัวเอง แยกจากวงเล็งนายอำเภอ)
local winCircleLocked, winCircleSize = false, 160
local aimHookInstalled = false
local mouse = LocalPlayer:GetMouse()

local function installAimHook()
    if aimHookInstalled then return end
    aimHookInstalled = true
    pcall(function()
        local mt = getrawmetatable(mouse)
        if not mt then return end
        local oldIndex = mt.__index
        setreadonly(mt, false)
        mt.__index = newcclosure(function(self, k)
            -- เป้าจากวงเล็ง (aimPos) มาก่อน ถ้าไม่มีค่อยใช้เป้า "ยิงเพื่อชนะ" ที่เปิดอยู่
            local hp = aimPos or (winOn and winAimPos) or nil
            local hpart = (aimPos and aimPart) or (winOn and winAimPart) or nil
            if hp and self == mouse then
                if k == "Hit" then return CFrame.new(hp) end
                if k == "Target" then return hpart end
            end
            if type(oldIndex) == "function" then return oldIndex(self, k) end
            return oldIndex[k]
        end)
        setreadonly(mt, true)
    end)
end

-- หยิบปืนมาถือ (จากกระเป๋าหรือถืออยู่แล้ว) คืนค่า Tool หรือ nil
local function equipGun()
    local ch = LocalPlayer.Character
    if not ch then return nil end
    local held = ch:FindFirstChild("Gun")
    if held then return held end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    local g = bp and bp:FindFirstChild("Gun")
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if g and hum then
        hum:EquipTool(g)
        task.wait()
        return ch:FindFirstChild("Gun")
    end
    return nil
end

-- หานักฆ่าที่อยู่ในวงเล็ง (วัดระยะจากจุดกลางวงบนหน้าจอ) เลือกคนที่ใกล้กลางวงที่สุด
-- inCircle = true: เฉพาะนักฆ่าในวง / false: นักฆ่าที่ใกล้กลางวงที่สุดบนจอ (ไม่จำกัดระยะวง)
local function findMurderer(inCircle)
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local c, r
    if circleGui then
        c = circleGui.AbsolutePosition + circleGui.AbsoluteSize / 2
        r = circleGui.AbsoluteSize.X / 2
    else
        c = cam.ViewportSize / 2
        r = math.huge
    end
    local best, bestD, bestPart, bestSP = nil, math.huge, nil, nil
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and roleOf(plr) == "murderer" then
            local ch = plr.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local head = ch and (ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart"))
            if hum and hum.Health > 0 and head then
                local sp, onScreen = cam:WorldToViewportPoint(head.Position)
                if onScreen and sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - c).Magnitude
                    if (not inCircle or d <= r) and d < bestD then
                        best, bestD, bestPart, bestSP = plr, d, head, sp
                    end
                end
            end
        end
    end
    return best, bestPart, bestSP
end

-- ยิงด้วยการคลิกเมาส์จริง: ลองตัวช่วยของ executor ก่อน (mousemoveabs/mouse1press) ถ้าไม่มีใช้ VirtualInputManager
-- ถ้าทั้งสองไม่มี จึงเรียก Tool:Activate() เป็นทางสำรอง
local function fireAt(sx, sy, tool)
    -- มือถือ: ยิงด้วยการส่งสัญญาณคลิกของ Mouse โดยตรง (ไม่ต้องขยับเคอร์เซอร์ ไม่ต้องพึ่งเมาส์)
    if firesignal then
        local okF = pcall(function()
            firesignal(mouse.Button1Down)
            task.wait(0.05)
            firesignal(mouse.Button1Up)
        end)
        if okF then return end
    end
    local inset = game:GetService("GuiService"):GetGuiInset()
    local x, y = sx, sy + inset.Y
    if mousemoveabs and mouse1press and mouse1release then
        mousemoveabs(x, y)
        task.wait(0.03)
        mouse1press()
        task.wait(0.05)
        mouse1release()
        return
    end
    local okV, vim = pcall(function() return game:GetService("VirtualInputManager") end)
    if okV and vim then
        vim:SendMouseMoveEvent(x, y, game)
        task.wait(0.03)
        vim:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.wait(0.05)
        vim:SendMouseButtonEvent(x, y, 0, false, game, 0)
        return
    end
    pcall(function() tool:Activate() end)
end

local function shootMurderer()
    local tool = equipGun()
    if not tool then return end   -- ไม่มีปืนทั้งในมือและกระเป๋า
    -- เลือกเป้า: นักฆ่าในวงก่อน ถ้าไม่มีก็นักฆ่าที่ใกล้กลางวงที่สุดบนจอ
    local target, part, sp = findMurderer(true)
    if not target then target, part, sp = findMurderer(false) end
    local cam = workspace.CurrentCamera
    local aim
    if sp then
        aim = Vector2.new(sp.X, sp.Y)
    elseif circleGui then
        aim = circleGui.AbsolutePosition + circleGui.AbsoluteSize / 2
    else
        aim = cam and cam.ViewportSize / 2 or Vector2.new(0, 0)
    end
    if part then
        installAimHook()
        aimPos, aimPart = part.Position, part
    end
    -- ซ่อนวงชั่วคราวตอนยิง ไม่งั้น GUI ทับจุดคลิกแล้วเกมอาจไม่รับการคลิก
    local wasVisible = circleGui and circleGui.Visible
    if circleGui then circleGui.Visible = false end
    task.wait(0.02)
    fireAt(aim.X, aim.Y, tool)
    if circleGui and wasVisible then circleGui.Visible = true end
    task.delay(0.15, function() aimPos, aimPart = nil, nil end)
end

local function makeCircle()
    if circleGui then return end
    local f = new("ImageButton", {
        Name = "SheriffCircle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(circleSize, circleSize), BackgroundColor3 = Color3.fromRGB(10, 10, 14),
        BackgroundTransparency = 0.35, AutoButtonColor = false, Image = "", ZIndex = 20, Parent = Gui,
    }, { corner(999) })
    local s = stroke(C.red, 2, 0); s.Parent = f
    circleImg = new("ImageLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 21, Parent = f,
    }, { corner(999) })
    new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4),
        BackgroundColor3 = C.redHot, BorderSizePixel = 0, ZIndex = 22, Parent = f,
    }, { corner(2) })
    circleGui = f
    local myImg = circleImg
    task.spawn(function()
        local asset = getImage(LOGO_URL, "DragonHub_circle.png")
        if asset and circleGui == f then myImg.Image = asset end
    end)
    -- เปิด "ยิงเพื่อชนะ" อยู่ = ปิดการยิงแบบกดวงนี้ (ไม่ซ้ำกัน) กลับมาทำงานเมื่อปิดยิงเพื่อชนะ
    makeDraggable(f, f, function()
        if winOn then return end
        shootMurderer()
    end, function() return not circleLocked end)
end

local tCircle = newTile(pages.test2, "CL", "วงเล็งนายอำเภอ", "เปิดแล้วลากวงได้ กดวงเพื่อยิงนักฆ่า")
addSwitch(tCircle, false, function(v)
    circleOn = v
    if v then
        makeCircle()
        circleGui.Visible = true
    elseif circleGui then
        circleGui.Visible = false
    end
end)

local tLockC = newTile(pages.test2, "LC", "ล็อควงเล็ง", "กันการลากวงโดยไม่ตั้งใจ")
addSwitch(tLockC, false, function(v) circleLocked = v end)

local tSizeC = newTile(pages.test2, "SZ", "ขนาดวงเล็ง", "ปรับขนาดวงกลม")
addSlider(tSizeC, 60, 400, 160, function(v) return string.format("%d px", v) end, function(v)
    circleSize = math.floor(v)
    if circleGui then circleGui.Size = UDim2.fromOffset(circleSize, circleSize) end
end)

circleClearAll = function()
    circleOn, circleLocked = false, false
    aimPos, aimPart = nil, nil
    winOn, winAimPos, winAimPart = false, nil, nil
    if winCircleGui then
        pcall(function() winCircleGui:Destroy() end)
        winCircleGui = nil
    end
    if circleGui then
        pcall(function() circleGui:Destroy() end)
        circleGui, circleImg = nil, nil
    end
end

----------------------------------------------------------------
-- ยิงเพื่อชนะ (แท็บ นายอำเภอ): กระสุนทุกนัดถูกเล็งไปที่หน้าอกของนักฆ่าที่ใกล้ที่สุด
-- ใช้ Mouse.Hit hook ตัวเดียวกับวงเล็ง ถ้า executor ไม่รองรับ getrawmetatable ฟีเจอร์นี้จะไม่ทำงาน
-- ความ "100%" ขึ้นกับตรรกะการยิงของเกม (ถ้าเกมตรวจระยะหรือการชนจริง อาจไม่ตรงทุกนัด)
----------------------------------------------------------------
local function chestOf(ch)
    return ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
end

-- หาหน้าอกของนักฆ่าที่อยู่ "ในวงยิงเพื่อชนะ" เท่านั้น (ใกล้กลางวงที่สุด) ไม่มีวง หรือไม่มีใครในวง = nil
local function nearestMurdererChest()
    local cam = workspace.CurrentCamera
    if not cam or not winCircleGui or not winCircleGui.Visible then return nil end
    local c = winCircleGui.AbsolutePosition + winCircleGui.AbsoluteSize / 2
    local r = winCircleGui.AbsoluteSize.X / 2
    local best, bestD, bestPart = nil, math.huge, nil
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and roleOf(plr) == "murderer" then
            local ch = plr.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local part = ch and chestOf(ch)
            if hum and hum.Health > 0 and part then
                local sp, onScreen = cam:WorldToViewportPoint(part.Position)
                if onScreen and sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - c).Magnitude
                    if d <= r and d < bestD then
                        best, bestD, bestPart = plr, d, part
                    end
                end
            end
        end
    end
    return bestPart
end

-- วงยิงเพื่อชนะ: ลากได้ / ล็อคได้ / ปรับขนาดได้ ใช้รูปเดียวกับวงเล็ง
local function makeWinCircle()
    if winCircleGui then return end
    local f = new("ImageButton", {
        Name = "WinCircle", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.72, 0.5),
        Size = UDim2.fromOffset(winCircleSize, winCircleSize), BackgroundColor3 = Color3.fromRGB(20, 10, 12),
        BackgroundTransparency = 0.35, AutoButtonColor = false, Image = "", ZIndex = 20, Parent = Gui,
    }, { corner(999) })
    local s = stroke(C.redHot, 2, 0); s.Parent = f
    local img = new("ImageLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 21, Parent = f,
    }, { corner(999) })
    new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4),
        BackgroundColor3 = C.redHot, BorderSizePixel = 0, ZIndex = 22, Parent = f,
    }, { corner(2) })
    winCircleGui = f
    task.spawn(function()
        local asset = getImage(LOGO_URL, "DragonHub_circle.png")
        if asset and winCircleGui == f then pcall(function() img.Image = asset end) end
    end)
    makeDraggable(f, f, nil, function() return not winCircleLocked end)
end

local winAccum = 0
connect(RunService.Heartbeat, function(dt)
    if not winOn then
        winAimPos, winAimPart = nil, nil
        return
    end
    winAccum += dt
    if winAccum < 0.05 then return end   -- อัปเดตเป้าทุก 0.05 วินาที
    winAccum = 0
    local part = nearestMurdererChest()
    winAimPart = part
    winAimPos = part and part.Position or nil
end)

local tWin = newTile(pages.test2, "WN", "ยิงเพื่อชนะ", "วาปกระสุนเข้าหน้าอกนักฆ่าที่อยู่ในวง")
addSwitch(tWin, false, function(v)
    winOn = v
    if v then
        installAimHook()
        makeWinCircle()
        winCircleGui.Visible = true
    else
        if winCircleGui then winCircleGui.Visible = false end
        winAimPos, winAimPart = nil, nil
    end
end)

local tWinLock = newTile(pages.test2, "WL", "ล็อควงยิง", "กันการลากวงยิงโดยไม่ตั้งใจ")
addSwitch(tWinLock, false, function(v) winCircleLocked = v end)

local tWinSize = newTile(pages.test2, "WZ", "ขนาดวงยิง", "ปรับขนาดวงยิงเพื่อชนะ")
addSlider(tWinSize, 60, 400, 160, function(v) return string.format("%d px", v) end, function(v)
    winCircleSize = math.floor(v)
    if winCircleGui then winCircleGui.Size = UDim2.fromOffset(winCircleSize, winCircleSize) end
end)

----------------------------------------------------------------
-- เก็บปืนอัตโนมัติ (แท็บ นายอำเภอ): เมื่อนายอำเภอตายแล้วปืนตกลงพื้น จะดีดเข้าตัวเราทันที
-- สมมติฐาน: ปืนที่ตกอยู่ใน workspace ชื่อ "GunDrop" (ยังไม่ได้ยืนยันกับเกมนี้)
-- ดึงด้วยการย้าย CFrame ของชิ้นปืนมาที่ตัวเรา และส่งสัญญาณสัมผัสด้วย firetouchinterest (ถ้า executor มี)
----------------------------------------------------------------
local autoGunOn = false
local autoGunAccum, autoGunCooldown = 0, 0

local function findGunDropHandle()
    local drop = workspace:FindFirstChild("GunDrop")
    if not drop then return nil end
    if drop:IsA("BasePart") then return drop end
    return drop:FindFirstChild("Handle") or drop:FindFirstChildWhichIsA("BasePart")
end

local function pullGunToMe(handle, hrp)
    pcall(function()
        handle.CFrame = hrp.CFrame
    end)
    if firetouchinterest then
        pcall(function()
            firetouchinterest(hrp, handle, 0)
            task.wait()
            firetouchinterest(hrp, handle, 1)
        end)
    end
end

connect(RunService.Heartbeat, function(dt)
    if not autoGunOn then return end
    autoGunAccum += dt
    if autoGunAccum < 0.1 then return end   -- ตรวจทุก 0.1 วินาที
    autoGunAccum = 0
    if os.clock() < autoGunCooldown then return end
    local ch = LocalPlayer.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    -- ถ้าเรามีปืนอยู่แล้ว ไม่ต้องดึง
    if ch:FindFirstChild("Gun") then return end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp and bp:FindFirstChild("Gun") then return end
    local handle = findGunDropHandle()
    if not handle then return end
    autoGunCooldown = os.clock() + 0.5
    pullGunToMe(handle, hrp)
end)

addSwitch(newTile(pages.test2, "AG", "เก็บปืนอัตโนมัติ", "ปืนตกแล้วดีดเข้าตัวทันที"), false, function(v)
    autoGunOn = v
end)

----------------------------------------------------------------
-- รายชื่อผู้เล่น (แท็บ แกล้ง): แสดงรูปโปรไฟล์ / กด "มอง" เพื่อดูจอผู้เล่นนั้น / กด "วาป" เพื่อไปหาผู้เล่น
-- การมองใช้ CameraSubject ของตัวละครเป้าหมาย (ฝั่งเราเท่านั้น) รูปโปรไฟล์ดึงจาก GetUserThumbnailAsync
----------------------------------------------------------------
local prankPage = pages.test5
local spectating = nil        -- Player ที่กำลังมองอยู่
local selectedPlr = nil
local thumbCache = {}
local cardList = {}
local lastKey = nil
local controlsN = 0

local function setSpectate(plr)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local hum = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    if hum then
        spectating = plr
        cam.CameraSubject = hum
    else
        spectating = nil
        cam.CameraSubject = getHum() or cam.CameraSubject
    end
end

local function teleportTo(plr)
    local myHRP = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local theirHRP = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if myHRP and theirHRP then
        myHRP.CFrame = theirHRP.CFrame * CFrame.new(0, 0, 3)
    end
end

local function loadThumb(plr, img)
    if thumbCache[plr.UserId] then
        pcall(function() img.Image = thumbCache[plr.UserId] end)
        return
    end
    task.spawn(function()
        local ok, content = pcall(function()
            return Players:GetUserThumbnailAsync(plr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
        end)
        if ok and content then
            thumbCache[plr.UserId] = content
            pcall(function() img.Image = content end)
        end
    end)
end

local function buildCard(plr, order)
    local t = newTile(prankPage, "", plr.DisplayName, "@" .. plr.Name)
    t.frame.LayoutOrder = order
    local img = new("ImageLabel", {
        Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Crop, ZIndex = 3, Parent = t.frame,
    }, { corner(11) })
    loadThumb(plr, img)

    local hit = new("TextButton", {
        Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = t.frame,
    })
    local function mkBtn(label, x)
        return new("TextButton", {
            Text = label, AutoButtonColor = false, Font = BOLD, TextSize = 13, TextColor3 = C.redHot,
            BackgroundColor3 = C.redDim, BorderSizePixel = 0, Position = UDim2.fromOffset(x, TILE_H - 40),
            Size = UDim2.fromOffset(98, 28), ZIndex = 4, Parent = t.frame,
        }, { corner(8), stroke(C.redDeep, 1) })
    end
    local btnSpec = mkBtn("มอง", 14)
    local btnTp = mkBtn("วาป", 118)

    local card = { frame = t.frame, plr = plr, visual = t.visual }
    connect(hit.Activated, function()
        if selectedPlr == plr then selectedPlr = nil else selectedPlr = plr end
        for _, c in ipairs(cardList) do c.visual(c.plr == selectedPlr) end
    end)
    connect(btnSpec.Activated, function()
        if spectating == plr then setSpectate(nil) else setSpectate(plr) end
    end)
    connect(btnTp.Activated, function() teleportTo(plr) end)
    t.visual(selectedPlr == plr)
    return card
end

local function rebuildList()
    for _, c in ipairs(cardList) do pcall(function() c.frame:Destroy() end) end
    cardList = {}
    local i = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            i += 1
            cardList[#cardList + 1] = buildCard(plr, 100 + i)
        end
    end
    prankPage.n = controlsN + #cardList
    local rows = math.ceil(prankPage.n / 3)
    prankPage.frame.CanvasSize = UDim2.fromOffset(0, math.max(rows * (TILE_H + 12) - 10, 0))
end

-- ปุ่มควบคุม: หยุดมอง (กลับไปดูตัวเอง)
local tStop = newTile(prankPage, "XS", "หยุดมอง", "กลับไปดูตัวเอง")
addButton(tStop, "หยุดมอง", function() setSpectate(nil) end)
controlsN = prankPage.n

prankClearAll = function()
    if spectating then setSpectate(nil) end
    selectedPlr = nil
end

local prankAcc = 0
connect(RunService.Heartbeat, function(dt)
    prankAcc += dt
    if prankAcc < 1 then return end   -- ตรวจทุก 1 วินาที
    prankAcc = 0
    -- ผู้เล่นที่กำลังมองออกไป หรือเปลี่ยนตัวละคร (เช่น ตายเกิดใหม่) ให้กลับไปมองตัวเองหรือผูกกล้องใหม่
    if spectating then
        local hum = spectating.Character and spectating.Character:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera
        if not spectating.Parent or not hum then
            setSpectate(nil)
        elseif cam and cam.CameraSubject ~= hum then
            cam.CameraSubject = hum
        end
    end
    local ids = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then ids[#ids + 1] = tostring(plr.UserId) end
    end
    local key = table.concat(ids, ",")
    if key ~= lastKey then
        lastKey = key
        rebuildList()
    end
end)

-- ตั้งความสูงที่เลื่อนได้ตามจำนวนการ์ด (3 การ์ดต่อแถว)
for _, p in pairs(pages) do
    local rows = math.ceil(p.n / 3)
    p.frame.CanvasSize = UDim2.fromOffset(0, math.max(rows * (TILE_H + 12) - 10, 0))
end

----------------------------------------------------------------
-- แอนิเมชัน (ทำงานเฉพาะตอนเมนู/ปุ่มลอยแสดงอยู่) + FPS/Ping
----------------------------------------------------------------
do
    local fpsAcc, fpsN = 0, 0
    local glowAcc = 0
    connect(RunService.RenderStepped, function(dt)
        local t = os.clock()
        if Window.Visible then
            -- แอนิเมชันขอบ/แสงวิ่ง อัปเดตราว 20 ครั้งต่อวินาที (เดิมทุกเฟรม ทำให้กระตุกบนมือถือตอนเปิดเมนู)
            glowAcc += dt
            if glowAcc >= 0.05 then
                glowAcc = 0
                edgeGrad.Rotation = (t * 50) % 360
                local s = (math.sin(t * 2) + 1) / 2
                glowAS.Transparency = 0.86 - 0.1 * s
                glowBS.Transparency = 0.95 - 0.06 * s
                shine.Position = UDim2.fromOffset(-120 + ((t * 0.35) % 1) * (W + 240), 0)
            end
        end
        if Float.Visible then
            local p = (t * 1.1) % 1
            ring.Size = UDim2.fromOffset(54 + 22 * p, 54 + 22 * p)
            ringS.Transparency = 0.35 + 0.65 * p
        end
        fpsAcc += dt
        fpsN += 1
        if fpsAcc >= 0.5 then
            local fps = math.floor(fpsN / fpsAcc + 0.5)
            local ping = 0
            pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
            statTx.Text = string.format("FPS %d   PING %dms", fps, ping)
            if statusRefs.fps then
                statusRefs.fps.Text = tostring(fps)
                statusRefs.ping.Text = tostring(ping)
                statusRefs.plr.Text = tostring(#Players:GetPlayers())
            end
            fpsAcc, fpsN = 0, 0
        end
    end)
end

----------------------------------------------------------------
-- โหลดโลโก้จากลิงก์ (ไม่ได้ก็ใช้ตัว D สำรอง) แล้วเปิดเมนู
----------------------------------------------------------------
task.spawn(function()
    local asset = getImage(LOGO_URL, LOGO_FILE)
    if asset then
        for _, im in ipairs(logoImgs) do im.Image = asset end
    end
end)

showPage("home")
setShown(true)
