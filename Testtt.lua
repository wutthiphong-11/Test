-- Saimai Town Complete 3D Skin, Full Server VFX & Bat Combat (No Screen Border)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Lighting = game:GetService("Lighting")
local StarterPack = game:GetService("StarterPack")
local SoundService = game:GetService("SoundService")
local AssetService = game:GetService("AssetService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local CollectionService = game:GetService("CollectionService")
local CoreGui = game:GetService("CoreGui")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local RainbowUI = ReplicatedStorage:WaitForChild("RainbowUI", 10)
local SaimaiUI = ReplicatedStorage:WaitForChild("SaimaiUI", 10)

local _newcclosure = type(newcclosure) == "function" and newcclosure or function(f) return f end
local _checkcaller = type(checkcaller) == "function" and checkcaller or function() return false end
local _getcallingscript = type(getcallingscript) == "function" and getcallingscript or function() return nil end
local _hookfunction = type(hookfunction) == "function" and hookfunction or nil
local _hookmetamethod = type(hookmetamethod) == "function" and hookmetamethod or nil
local _getconnections = type(getconnections) == "function" and getconnections or nil
local _firetouchinterest = type(firetouchinterest) == "function" and firetouchinterest or nil
local _getupvalues = (type(debug) == "table" and type(debug.getupvalues) == "function") and debug.getupvalues or nil
local _setupvalue = (type(debug) == "table" and type(debug.setupvalue) == "function") and debug.setupvalue or nil
local _getconstants = (type(debug) == "table" and type(debug.getconstants) == "function") and debug.getconstants or nil
local _debuginfo = (type(debug) == "table" and type(debug.info) == "function") and debug.info or nil
local _iscclosure = type(iscclosure) == "function" and iscclosure or function() return false end

-- ============================================================================
-- 0. ตั้งค่าโหมดต่อสู้ไม้ตี (Bat Combat) & เอฟเฟกต์
-- ============================================================================
local BatCombatConfig = {
	HitboxMultiplier = 1.45,
	SwingSpeed = 1.25,
	SoftLockEnabled = true,
	SoftLockRange = 12.0,
}

local DeathHitVfxConfig = {
	UseFullServerKillVfx = true, -- ดึงเอฟเฟกต์สังหารและเสียงจากเซิร์ฟเวอร์มาเล่นเต็มรูปแบบ
	DisableHitVfxOnAlive = true, -- ปิดเอฟเฟกต์ตอนตีขณะที่เป้าหมายยังไม่ตาย
	KeepKillFinisher = true,     -- เล่นโซ่ 3D (CursedChainFinisher) และเสียง Kill ของเซิร์ฟเวอร์
}

local InternalVfxDepth = 0
local BypassTagSpoof = false
local F5BypassExpireTime = 0
local LastKillVfxTime = 0
local LastSwingTime = 0
local LastSwingWeapon = "bat"
local ComboCount = 0
local LastComboTime = 0

local EquippedSkins = { bat = "default", knife = "default" }
local FlipState = { bat = false, knife = false }
local ScaleMultiplier = { bat = 1.0, knife = 1.0 }
local SkinModelCache = {}
local updateUIState = nil

local CustomInstances = setmetatable({}, { __mode = "k" })
local OriginalPartTrans = setmetatable({}, { __mode = "k" })
local TouchForwardCooldown = setmetatable({}, { __mode = "k" })

local NativeFiredStamp = {
	attack = 0,
	impact = 0,
	skinHitFx = 0,
	audio = 0,
	finisher = 0,
}

local RecentAttackedTargets = setmetatable({}, { __mode = "k" })
local HitVfxCooldown = setmetatable({}, { __mode = "k" })
local KillVfxCooldown = setmetatable({}, { __mode = "k" })

local function isF5BypassActive()
	return os.clock() < F5BypassExpireTime
end

local function triggerF5BypassWindow(duration)
	F5BypassExpireTime = math.max(F5BypassExpireTime, os.clock() + (duration or 0.45))
end

-- ============================================================================
-- 1. โหลดโมดูลเอฟเฟกต์ของเกมทั้งหมด + ปิดเฉพาะกรอบจอ (Screen Border / Vignette)
-- ============================================================================
local WeaponSkins = (RainbowUI and RainbowUI:FindFirstChild("WeaponSkins") and require(RainbowUI.WeaponSkins))
	or (Shared and Shared:FindFirstChild("WeaponSkins") and require(Shared.WeaponSkins))
local SkinData = SaimaiUI and SaimaiUI:FindFirstChild("Pages") and SaimaiUI.Pages:FindFirstChild("Skin")
	and SaimaiUI.Pages.Skin:FindFirstChild("SkinData") and require(SaimaiUI.Pages.Skin.SkinData)

local SkinHitFx = nil
local FivemSkinFx = nil
local KillFeedSkins = nil
local SaimaiWeaponMeshData = nil
local FinisherPlayer = nil
local ExtraFinisherModules = {}
local BlockedBorderTextures = {}

local function registerBlockedTexture(tex)
	if type(tex) == "string" and tex ~= "" then
		BlockedBorderTextures[tex] = true
		local numId = tex:match("(%d+)")
		if numId then
			BlockedBorderTextures["rbxassetid://" .. numId] = true
		end
	end
end

-- บันทึก ID รูปกรอบจอของ FivemSkinFx เพื่อป้องกันไม่ให้แสดงผล
for _, id in ipairs({
	"101293300305850", -- screen_bbg10
	"115766580910737", -- screen_bbg11
	"139590414658767", -- screen_bbg12
	"91151512500124",  -- screen_y2k
	"112503732463422", -- screen_pride
	"116603874835326", -- screen_chicken
}) do
	registerBlockedTexture("rbxassetid://" .. id)
end

local function collectBorderTexturesFromTable(tbl, visited)
	if type(tbl) ~= "table" then return end
	visited = visited or {}
	if visited[tbl] then return end
	visited[tbl] = true

	for k, v in pairs(tbl) do
		local kLow = tostring(k):lower()
		if type(v) == "string" then
			if kLow:find("border") or kLow:find("vignette") or kLow:find("flash") or kLow:find("overlay") or kLow == "screen" then
				registerBlockedTexture(v)
			end
		elseif type(v) == "table" then
			if v.screen then
				registerBlockedTexture(v.screen)
				pcall(function() v.screen = nil end)
			end
			collectBorderTexturesFromTable(v, visited)
		end
	end
end

local HookedBorderClosures = setmetatable({}, { __mode = "k" })
local function neuterClosure(fn)
	if type(fn) ~= "function" or not _hookfunction or HookedBorderClosures[fn] then return end
	HookedBorderClosures[fn] = true
	pcall(function()
		_hookfunction(fn, _newcclosure(function() end))
	end)
end

local function disableBorderModule(mod)
	if type(mod) ~= "table" then return end
	for _, resetName in ipairs({ "hide", "stop", "clear", "reset", "destroy" }) do
		if type(mod[resetName]) == "function" then
			pcall(mod[resetName])
		end
	end
	for k, fn in pairs(mod) do
		if type(fn) == "function" then
			local low = tostring(k):lower()
			if low ~= "hide" and low ~= "stop" and low ~= "clear" and low ~= "reset" and low ~= "destroy" then
				neuterClosure(fn)
				mod[k] = function() end
			end
		end
	end
end

local function unlockModuleUpvalues(tbl, visited)
	if type(tbl) ~= "table" or not _getupvalues or not _setupvalue then return end
	visited = visited or {}
	if visited[tbl] then return end
	visited[tbl] = true

	for _, v in pairs(tbl) do
		if type(v) == "function" then
			local ok, uvs = pcall(_getupvalues, v)
			if ok and type(uvs) == "table" then
				for idx, uv in pairs(uvs) do
					if type(uv) == "table" then
						-- ลบค่า screen ของ FivemSkinFx ใน upvalue ตารางเอฟเฟกต์ทั้งหมด
						for _, sub in pairs(uv) do
							if type(sub) == "table" and sub.screen ~= nil then
								registerBlockedTexture(sub.screen)
								pcall(function() sub.screen = nil end)
							end
						end
						if uv.Attack ~= nil or uv.Hit ~= nil or uv.Kill ~= nil or uv.Passive ~= nil or uv.KillBorder ~= nil or uv.Vignette ~= nil then
							pcall(function()
								if uv.Passive ~= nil then uv.Passive = true end
								if uv.Attack ~= nil then uv.Attack = true end
								if uv.Hit ~= nil then uv.Hit = true end
								if uv.Kill ~= nil then uv.Kill = true end
								if uv.Audio ~= nil then uv.Audio = true end
								if uv.Combo ~= nil then uv.Combo = true end
								if uv.KillBorder ~= nil then uv.KillBorder = false end
								if uv.Border ~= nil then uv.Border = false end
								if uv.Vignette ~= nil then uv.Vignette = false end
								if uv.ScreenBorder ~= nil then uv.ScreenBorder = false end
								if uv.Flash ~= nil then uv.Flash = false end
							end)
						end
					elseif type(uv) == "function" and _debuginfo then
						local src = tostring(_debuginfo(uv, "s") or ""):lower()
						local fname = tostring(_debuginfo(uv, "n") or ""):lower()
						if src:find("border") or src:find("vignette") or fname:find("border") or fname:find("vignette") or fname:find("showscreen") then
							neuterClosure(uv)
							pcall(_setupvalue, v, idx, function() end)
						end
					elseif typeof(uv) == "Instance" then
						local low = uv.Name:lower()
						if low:find("border") or low:find("vignette") or low == "saimaiskinscreenfx" then
							if uv:IsA("LayerCollector") then uv.Enabled = false end
							if uv:IsA("GuiObject") then uv.Visible = false end
						end
					end
				end
			end
		elseif type(v) == "table" then
			unlockModuleUpvalues(v, visited)
		end
	end
end

pcall(function()
	local fxMod = (RainbowUI and RainbowUI:FindFirstChild("SkinHitFx"))
		or (Shared and Shared:FindFirstChild("RainbowUI") and Shared.RainbowUI:FindFirstChild("SkinHitFx"))
	if fxMod and fxMod:IsA("ModuleScript") then
		SkinHitFx = require(fxMod)
		collectBorderTexturesFromTable(SkinHitFx)
		if type(SkinHitFx.startWeaponArcs) == "function" then
			pcall(SkinHitFx.startWeaponArcs)
		end
	end

	local fivemMod = RainbowUI and RainbowUI:FindFirstChild("FivemSkinFx")
	if fivemMod and fivemMod:IsA("ModuleScript") then
		FivemSkinFx = require(fivemMod)
		collectBorderTexturesFromTable(FivemSkinFx)
	end

	local kfSkinsMod = (RainbowUI and RainbowUI:FindFirstChild("KillFeedSkins"))
		or (Shared and Shared:FindFirstChild("KillFeedSkins"))
	if kfSkinsMod and kfSkinsMod:IsA("ModuleScript") then
		KillFeedSkins = require(kfSkinsMod)
	end

	local meshDataMod = ReplicatedStorage:FindFirstChild("SaimaiWeaponMeshData", true)
	if meshDataMod and meshDataMod:IsA("ModuleScript") then
		SaimaiWeaponMeshData = require(meshDataMod)
	end

	local ccfFolder = ReplicatedStorage:FindFirstChild("CursedChainFinisher")
	if ccfFolder then
		local fpMod = ccfFolder:FindFirstChild("FinisherPlayer")
		if fpMod and fpMod:IsA("ModuleScript") then
			FinisherPlayer = require(fpMod)
			collectBorderTexturesFromTable(FinisherPlayer)
		end
		for _, desc in ipairs(ccfFolder:GetDescendants()) do
			if desc:IsA("ModuleScript") and desc ~= fpMod then
				local ok, m = pcall(require, desc)
				if ok and type(m) == "table" then
					table.insert(ExtraFinisherModules, m)
					collectBorderTexturesFromTable(m)
				end
			end
		end
	end
end)

local HakuroRoot = ReplicatedStorage:FindFirstChild("HAKURO_VFX")
local HakuroConfig = nil
local HakuroSoundConfig = nil
local HakuroModules = {}
local UniqueHakuroModules = {}

pcall(function()
	if HakuroRoot then
		local cfgMod = HakuroRoot:FindFirstChild("Config") and HakuroRoot.Config:FindFirstChild("VFXConfig")
		if cfgMod and cfgMod:IsA("ModuleScript") then
			HakuroConfig = require(cfgMod)
			collectBorderTexturesFromTable(HakuroConfig)
			if type(HakuroConfig) == "table" and type(HakuroConfig.Enabled) == "table" then
				HakuroConfig.Enabled.Passive = true
				HakuroConfig.Enabled.Attack = true
				HakuroConfig.Enabled.Hit = true
				HakuroConfig.Enabled.Kill = true
				HakuroConfig.Enabled.Audio = true
				if HakuroConfig.Enabled.Combo ~= nil then HakuroConfig.Enabled.Combo = true end
				HakuroConfig.Enabled.KillBorder = false
				for k in pairs(HakuroConfig.Enabled) do
					local low = tostring(k):lower()
					if low:find("border") or low:find("vignette") or low:find("flash") then
						HakuroConfig.Enabled[k] = false
					end
				end
			end
		end

		local sndCfgMod = HakuroRoot:FindFirstChild("Config") and HakuroRoot.Config:FindFirstChild("SoundConfig")
		if sndCfgMod and sndCfgMod:IsA("ModuleScript") then
			HakuroSoundConfig = require(sndCfgMod)
		end

		local modulePaths = {
			AudioCore = { "Audio", "AudioCore" },
			WeaponAudio = { "Audio", "WeaponAudio" },
			CombatAudio = { "Audio", "CombatAudio" },
			KillAudio = { "Audio", "KillAudio" },
			Passive = { "Effects", "PassiveWeaponEffects" },
			Attack = { "Effects", "AttackEffects" },
			Combo = { "Effects", "ComboEffects" },
			Impact = { "Effects", "ImpactEffects" },
			KillFeed = { "UI", "KillFeed" },
			KillBorder = { "UI", "KillBorder" },
		}

		local seenModTable = {}
		for key, path in pairs(modulePaths) do
			local cur = HakuroRoot
			for _, seg in ipairs(path) do
				cur = cur and cur:FindFirstChild(seg)
			end
			if cur and cur:IsA("ModuleScript") then
				local ok, mod = pcall(require, cur)
				if ok and type(mod) == "table" then
					HakuroModules[key] = mod
					if key == "KillBorder" then
						disableBorderModule(mod)
					else
						unlockModuleUpvalues(mod)
						if not seenModTable[mod] then
							seenModTable[mod] = true
							table.insert(UniqueHakuroModules, mod)
						end
						if type(mod.preload) == "function" then pcall(mod.preload) end
						if type(mod.start) == "function" then pcall(mod.start) end
					end
				end
			end
		end

		local uiFolder = HakuroRoot:FindFirstChild("UI")
		if uiFolder then
			for _, child in ipairs(uiFolder:GetDescendants()) do
				if child:IsA("ModuleScript") then
					local low = child.Name:lower()
					if low:find("border") or low:find("vignette") or low:find("flash") then
						local ok, uiMod = pcall(require, child)
						if ok and type(uiMod) == "table" then
							disableBorderModule(uiMod)
						end
					end
				end
			end
		end
	end
end)

unlockModuleUpvalues(SkinHitFx)
unlockModuleUpvalues(FivemSkinFx)
unlockModuleUpvalues(FinisherPlayer)
for _, m in ipairs(ExtraFinisherModules) do
	unlockModuleUpvalues(m)
end

-- ============================================================================
-- 2. บล็อกกรอบจอ / SaimaiSkinScreenFx / KillBorder / BlurEffect ค้างทั้งหมด
-- ============================================================================
local LockedBorderObjects = setmetatable({}, { __mode = "k" })

local function isProtectedGameGui(inst)
	if CustomInstances[inst] then
		return true
	end
	local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local saimaiGui = pgui and pgui:FindFirstChild("SaimaiUI")
	if saimaiGui and (inst == saimaiGui or inst:IsDescendantOf(saimaiGui)) then
		return true
	end
	local low = inst.Name:lower()
	if low:find("hud") or low:find("hotbar") or low:find("inventory") or low:find("skin")
		or low:find("menu") or low:find("feed") or low:find("chat") or low:find("notify")
		or low:find("health") or low:find("status") or low:find("topbar") then
		if low ~= "saimaiskinscreenfx" then
			return true
		end
	end
	return false
end

local function isScreenBorderGuiObject(inst)
	if typeof(inst) ~= "Instance" then return false end
	if inst.Name == "SaimaiSkinScreenFx" then
		return true
	end
	if inst:FindFirstAncestor("SaimaiSkinScreenFx") then
		return true
	end
	if not inst:IsA("GuiObject") then return false end
	if isProtectedGameGui(inst) then return false end

	local low = inst.Name:lower()
	local parentLow = inst.Parent and inst.Parent.Name:lower() or ""

	if low:find("killborder") or low:find("hakuroborder") or low:find("screenborder")
		or low:find("killvignette") or low:find("hitvignette") or low:find("bloodvignette")
		or low:find("vignette") or low:find("killflash") or low:find("screenflash")
		or parentLow:find("killborder") or parentLow:find("hakuroborder") or parentLow:find("vignette") then
		return true
	end

	if (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and inst.Image ~= "" then
		if BlockedBorderTextures[inst.Image] then
			return true
		end
	end

	return false
end

local function lockOutBorderGui(inst)
	if not inst or not inst.Parent then return end
	if inst.Name == "SaimaiSkinScreenFx" then
		inst.Enabled = false
		task.defer(function()
			if inst and inst.Parent then inst:Destroy() end
		end)
		return
	end
	if inst:IsA("GuiObject") then
		inst.Visible = false
		if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			inst.ImageTransparency = 1
		end
		if not LockedBorderObjects[inst] then
			LockedBorderObjects[inst] = true
			inst:GetPropertyChangedSignal("Visible"):Connect(function()
				if inst.Visible then
					inst.Visible = false
				end
			end)
		end
	end
end

local WatchedPostEffects = setmetatable({}, { __mode = "k" })

local function isKillPostEffect(eff)
	if not eff or not eff.Parent then return false end
	local low = eff.Name:lower()
	if low:find("kill") or low:find("hit") or low:find("finisher") or low:find("hakuro") or low:find("blood") or low:find("damage") or low:find("fx") then
		return true
	end
	return (os.clock() - LastKillVfxTime) <= 2.2
end

local function watchPostEffect(eff)
	if not eff or WatchedPostEffects[eff] then return end
	if not (eff:IsA("BlurEffect") or eff:IsA("ColorCorrectionEffect")) then return end
	WatchedPostEffects[eff] = true

	local function suppressIfKill()
		if isKillPostEffect(eff) then
			eff.Enabled = false
			if eff:IsA("BlurEffect") then
				eff.Size = 0
			end
		end
	end

	suppressIfKill()
	eff:GetPropertyChangedSignal("Enabled"):Connect(function()
		if eff.Enabled then
			suppressIfKill()
		end
	end)
	if eff:IsA("BlurEffect") then
		eff:GetPropertyChangedSignal("Size"):Connect(function()
			if eff.Size > 0 then
				suppressIfKill()
			end
		end)
	end
end

local function clearKillScreenEffects()
	pcall(function()
		local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pgui then
			local screenFx = pgui:FindFirstChild("SaimaiSkinScreenFx")
			if screenFx then
				screenFx:Destroy()
			end
			for _, desc in ipairs(pgui:GetDescendants()) do
				if isScreenBorderGuiObject(desc) then
					lockOutBorderGui(desc)
				end
			end
		end

		local containers = { Lighting }
		if workspace.CurrentCamera then
			table.insert(containers, workspace.CurrentCamera)
		end
		for _, root in ipairs(containers) do
			for _, child in ipairs(root:GetChildren()) do
				if child:IsA("BlurEffect") or child:IsA("ColorCorrectionEffect") then
					watchPostEffect(child)
					if isKillPostEffect(child) then
						child.Enabled = false
						if child:IsA("BlurEffect") then
							child.Size = 0
						end
					end
				end
			end
		end
	end)
end

for _, child in ipairs(Lighting:GetChildren()) do
	watchPostEffect(child)
end
Lighting.ChildAdded:Connect(function(child)
	watchPostEffect(child)
	if (os.clock() - LastKillVfxTime) <= 2.2 and (child:IsA("ColorCorrectionEffect") or child:IsA("BlurEffect")) then
		child.Enabled = false
		if child:IsA("BlurEffect") then child.Size = 0 end
		task.defer(function()
			if child and child.Parent then child:Destroy() end
		end)
	end
end)

local function hookCameraEffects(cam)
	if not cam then return end
	for _, child in ipairs(cam:GetChildren()) do
		watchPostEffect(child)
	end
	cam.ChildAdded:Connect(function(child)
		watchPostEffect(child)
		if (os.clock() - LastKillVfxTime) <= 2.2 and (child:IsA("ColorCorrectionEffect") or child:IsA("BlurEffect")) then
			child.Enabled = false
			if child:IsA("BlurEffect") then child.Size = 0 end
			task.defer(function()
				if child and child.Parent then child:Destroy() end
			end)
		end
	end)
end

if workspace.CurrentCamera then
	hookCameraEffects(workspace.CurrentCamera)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if workspace.CurrentCamera then
		hookCameraEffects(workspace.CurrentCamera)
	end
end)

local function notify(title, text)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = 2.5,
		})
	end)
end

-- ============================================================================
-- 3. Dynamic Skin Registry + O(1) Cached ClientGuard Detector
-- ============================================================================
local WeaponOrders = {
	bat = { "default", "firered", "purple", "y2k", "chicken", "stlsaimai", "shadowchain", "hakuro" },
	knife = { "default", "firered", "purple", "y2k", "hakuro" },
}
local WeaponModelNameToType = {
	SaimaiBat = "bat",
	SaimaiKnife = "knife",
}
local AllOwnedStrByWeapon = {}
local KnownSkinKeywordsMap = {
	firered = true, purple = true, y2k = true, chicken = true,
	stlsaimai = true, shadowchain = true, cursedchain = true, hakuro = true,
}

if WeaponSkins and type(WeaponSkins.Weapons) == "table" then
	for wType, wData in pairs(WeaponSkins.Weapons) do
		EquippedSkins[wType] = EquippedSkins[wType] or "default"
		FlipState[wType] = FlipState[wType] or false
		ScaleMultiplier[wType] = ScaleMultiplier[wType] or 1.0

		if type(wData.ModelName) == "string" and wData.ModelName ~= "" then
			WeaponModelNameToType[wData.ModelName] = wType
		end
		if type(wData.ToolName) == "string" and wData.ToolName ~= "" then
			WeaponModelNameToType[wData.ToolName] = wType
		end

		local list = {}
		local seen = {}
		if type(wData.Order) == "table" then
			for _, sid in ipairs(wData.Order) do
				if not seen[sid] then
					seen[sid] = true
					table.insert(list, sid)
				end
			end
		end
		if type(wData.Skins) == "table" then
			for sid, spec in pairs(wData.Skins) do
				if not seen[sid] then
					seen[sid] = true
					table.insert(list, sid)
				end
				if sid ~= "default" then
					KnownSkinKeywordsMap[tostring(sid):lower()] = true
				end
				if type(spec) == "table" then
					for _, field in ipairs({ "HitFx", "Vfx", "Fx", "TemplateName" }) do
						if type(spec[field]) == "string" and spec[field] ~= "" and spec[field] ~= "default" then
							KnownSkinKeywordsMap[spec[field]:lower()] = true
						end
					end
				end
			end
		end
		if #list > 0 then
			WeaponOrders[wType] = list
			AllOwnedStrByWeapon[wType] = table.concat(list, ",")
		end
	end
end

for wType, list in pairs(WeaponOrders) do
	if not AllOwnedStrByWeapon[wType] then
		AllOwnedStrByWeapon[wType] = table.concat(list, ",")
	end
end

local KnownSkinKeywords = {}
for kw in pairs(KnownSkinKeywordsMap) do
	table.insert(KnownSkinKeywords, kw)
end

local function detectWeaponType(obj)
	if not obj or not (obj:IsA("Model") or obj:IsA("Tool")) then return nil end
	return WeaponModelNameToType[obj.Name]
end

local function hasAnyCustomSkin()
	for _, sid in pairs(EquippedSkins) do
		if sid and sid ~= "default" then
			return true
		end
	end
	return false
end

local CallerSecurityCache = setmetatable({}, { __mode = "k" })
local SecurityKeywords = { "clientguard", "guard", "anticheat", "detect", "security", "tamper" }

local function isGameSecurityCaller(caller)
	if typeof(caller) ~= "Instance" then
		return false
	end
	local cached = CallerSecurityCache[caller]
	if cached ~= nil then
		return cached
	end
	local low = caller.Name:lower()
	for _, kw in ipairs(SecurityKeywords) do
		if low:find(kw, 1, true) then
			CallerSecurityCache[caller] = true
			return true
		end
	end
	CallerSecurityCache[caller] = false
	return false
end

local function isLocalPlayerIdentity(val)
	if val == nil then return false end
	local char = LocalPlayer.Character
	if val == LocalPlayer or (char and val == char) then
		return true
	end
	if val == LocalPlayer.Name or val == LocalPlayer.DisplayName or val == LocalPlayer.UserId or tostring(val) == tostring(LocalPlayer.UserId) then
		return true
	end
	if typeof(val) == "Instance" and char and val:IsDescendantOf(char) then
		return true
	end
	return false
end

local function isOtherPlayerIdentity(val)
	if val == nil or isLocalPlayerIdentity(val) then return false end
	if typeof(val) == "Instance" then
		if val:IsA("Player") then return true end
		if val:IsA("Model") and Players:GetPlayerFromCharacter(val) ~= nil then return true end
		local m = val:FindFirstAncestorOfClass("Model")
		if m and Players:GetPlayerFromCharacter(m) ~= nil then return true end
	elseif type(val) == "number" and val > 0 then
		return Players:GetPlayerByUserId(val) ~= nil
	elseif type(val) == "string" and val ~= "" then
		if Players:FindFirstChild(val) ~= nil then return true end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.DisplayName == val then
				return true
			end
		end
	end
	return false
end

local function resolveCharacterFromValue(val)
	if val == nil then return nil end
	if typeof(val) == "Instance" then
		if val:IsA("Player") then
			return val.Character
		elseif val:IsA("Model") and val:FindFirstChildOfClass("Humanoid") then
			return val
		elseif val:IsA("BasePart") then
			local m = val:FindFirstAncestorOfClass("Model")
			if m and m:FindFirstChildOfClass("Humanoid") then
				return m
			end
		end
	elseif type(val) == "number" and val > 0 then
		local plr = Players:GetPlayerByUserId(val)
		return plr and plr.Character or nil
	elseif type(val) == "string" and val ~= "" then
		local plr = Players:FindFirstChild(val)
		if plr then return plr.Character end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.DisplayName == val then
				return p.Character
			end
		end
	end
	return nil
end

local function recordAttackedTarget(targetChar)
	if not targetChar or targetChar == LocalPlayer.Character then return end
	local now = os.clock()
	RecentAttackedTargets[targetChar] = now
	local hum = targetChar:FindFirstChildOfClass("Humanoid")
	if hum then
		RecentAttackedTargets[hum] = now
	end
end

local function isCharacterOrPlayerInstance(inst)
	if typeof(inst) ~= "Instance" then return false end
	if inst:IsA("Player") then return true end
	if inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") then return true end
	return false
end

local function getWeaponSpec(wType, skinId)
	local sid = skinId or EquippedSkins[wType]
	if not sid or sid == "default" then return nil end
	local wSpec = WeaponSkins and WeaponSkins.Weapons and WeaponSkins.Weapons[wType]
	return wSpec and wSpec.Skins and wSpec.Skins[sid] or nil
end

local function getSkinDisplayName(wType, skinId)
	if not skinId or skinId == "default" then
		return "Default (เดิม)"
	end
	local spec = getWeaponSpec(wType, skinId)
	return (spec and spec.Name) or skinId
end

local function getEquippedHitFx(wType)
	local spec = getWeaponSpec(wType)
	if not spec then return EquippedSkins[wType] end
	return spec.HitFx or spec.Vfx or spec.Fx or EquippedSkins[wType]
end

local function getHeldWeaponModel()
	local char = LocalPlayer.Character
	if not char then return nil, nil end
	for modelName, wType in pairs(WeaponModelNameToType) do
		local found = char:FindFirstChild(modelName)
		if found then
			return found, wType
		end
	end
	return nil, nil
end

local function getHeldWeaponType()
	local _, wType = getHeldWeaponModel()
	return wType
end

local function getActiveWeaponType()
	local held = getHeldWeaponType()
	if held then return held end
	if EquippedSkins.knife ~= "default" and EquippedSkins.bat == "default" then
		return "knife"
	end
	for wType, sid in pairs(EquippedSkins) do
		if sid ~= "default" then
			return wType
		end
	end
	return "bat"
end

local function isHakuroSkin(skinId, hitFx)
	return skinId == "hakuro" or hitFx == "hakuro" or hitFx == "hk_hakuro"
end

local function isChainFinisherSkin(skinId, hitFx)
	if not skinId then return false end
	return skinId == "shadowchain" or hitFx == "cursedchain" or hitFx == "fm_cursedchain" or tostring(skinId):lower():find("chain") ~= nil
end

-- ============================================================================
-- 4. ตัวคัดกรองฝั่งคนตี vs คนโดนตี + หุ้มโมดูล VFX ของเกม
-- ============================================================================
local ExplicitAttackerFields = {
	"attacker", "Attacker", "attackerModel", "AttackerModel", "attackerPlayer", "AttackerPlayer",
	"killer", "Killer", "killerUserId", "killerName", "killerDisplayName", "source", "Source",
	"owner", "Owner", "from", "From", "dealer", "Dealer", "by", "By",
	"weapon", "Weapon", "tool", "Tool",
}

local ExplicitVictimFields = {
	"victim", "Victim", "victimModel", "VictimModel", "victimPlayer", "VictimPlayer",
	"victimUserId", "VictimUserId", "victimName", "VictimName", "victimDisplayName",
	"target", "Target", "targetModel", "TargetModel", "targetPlayer", "TargetPlayer",
	"hitChar", "HitChar", "hitCharacter", "HitCharacter", "hitPlayer", "HitPlayer",
	"damaged", "Damaged", "defender", "Defender", "to", "To", "recipient", "Recipient",
}

local AmbiguousActorFields = {
	"player", "Player", "char", "Char", "character", "Character", "userId", "UserId",
}

local function analyzeCombatOwnership(args, n)
	local explicitLocalAttacker = false
	local explicitOtherAttacker = false
	local localIsVictim = false
	local otherIsVictim = false
	local ambiguousLocal = false
	local ambiguousOther = false
	local detectedPos = nil
	local charRefs = {}
	local char = LocalPlayer.Character

	for i = 1, n do
		local v = args[i]
		if typeof(v) == "Vector3" then
			detectedPos = v
		elseif typeof(v) == "Instance" then
			if char and WeaponModelNameToType[v.Name] and v:IsDescendantOf(char) then
				explicitLocalAttacker = true
			elseif isCharacterOrPlayerInstance(v) then
				table.insert(charRefs, {
					isLocal = isLocalPlayerIdentity(v),
					isOther = isOtherPlayerIdentity(v),
					inst = v,
				})
			elseif v:IsA("BasePart") then
				if not detectedPos then detectedPos = v.Position end
				local m = v:FindFirstAncestorOfClass("Model")
				if m and m:FindFirstChildOfClass("Humanoid") then
					table.insert(charRefs, {
						isLocal = isLocalPlayerIdentity(m),
						isOther = isOtherPlayerIdentity(m),
						inst = m,
					})
				end
			end
		elseif type(v) == "table" then
			if v.isMine == true then explicitLocalAttacker = true end
			if v.isMine == false then explicitOtherAttacker = true end

			local p = v.pos or v.position or v.hitPos or v.HitPos or v.origin
			if typeof(p) == "Vector3" then detectedPos = p end

			for _, f in ipairs(ExplicitVictimFields) do
				local fv = v[f]
				if fv ~= nil then
					if isLocalPlayerIdentity(fv) then
						localIsVictim = true
					elseif isOtherPlayerIdentity(fv) or typeof(fv) == "Instance" then
						otherIsVictim = true
					end
				end
			end

			for _, f in ipairs(ExplicitAttackerFields) do
				local fv = v[f]
				if fv ~= nil then
					if isLocalPlayerIdentity(fv) then
						explicitLocalAttacker = true
					elseif isOtherPlayerIdentity(fv) then
						explicitOtherAttacker = true
					end
				end
			end

			for _, f in ipairs(AmbiguousActorFields) do
				local fv = v[f]
				if fv ~= nil then
					if isLocalPlayerIdentity(fv) then
						ambiguousLocal = true
					elseif isOtherPlayerIdentity(fv) then
						ambiguousOther = true
					end
				end
			end
		end
	end

	if localIsVictim or explicitOtherAttacker then
		return false
	end
	if explicitLocalAttacker then
		return true
	end

	if ambiguousOther and not ambiguousLocal then
		return false
	end
	if ambiguousLocal and not ambiguousOther then
		if otherIsVictim then
			return true
		end
		if detectedPos and char then
			local myRoot = char:FindFirstChild("HumanoidRootPart")
			if myRoot and (detectedPos - myRoot.Position).Magnitude < 3.4 then
				return false
			end
		end
		return (os.clock() - LastSwingTime) <= 1.2
	end

	if #charRefs >= 2 then
		return charRefs[1].isLocal and not charRefs[2].isLocal
	elseif #charRefs == 1 then
		local only = charRefs[1]
		if only.isOther then return false end
		if only.isLocal then
			if detectedPos and char then
				local myRoot = char:FindFirstChild("HumanoidRootPart")
				if myRoot and (detectedPos - myRoot.Position).Magnitude < 3.4 then
					return false
				end
			end
			return (os.clock() - LastSwingTime) <= 1.2
		end
	end

	return false
end

local function isKillPayload(args, n)
	for i = 1, n do
		local v = args[i]
		if v == true then
			return true
		elseif type(v) == "string" then
			local low = v:lower()
			if low:find("kill") or low:find("finisher") or low:find("dead") or low:find("death") or low:find("feed") then
				return true
			end
		elseif type(v) == "table" then
			if v.isKill == true or v.kill == true or v.killed == true or v.dead == true or v.isFinisher == true then
				return true
			end
		end
	end
	return false
end

local function upgradeArgValue(val, sid, hitFx)
	if val == "default" then
		return sid
	elseif type(val) == "table" then
		for _, k in ipairs({ "skin", "Skin", "skinId", "SkinId", "weaponSkin", "WeaponSkin", "equippedSkin", "EquippedSkin", "SaimaiSkin" }) do
			if val[k] == nil or val[k] == "default" then
				val[k] = sid
			end
		end
		if hitFx then
			for _, k in ipairs({ "hitFx", "HitFx", "skinHitFx", "SkinHitFx", "fx", "Fx", "effect", "Effect" }) do
				if val[k] == nil or val[k] == "default" then
					val[k] = hitFx
				end
			end
		end
		if val.killBorder ~= nil then val.killBorder = false end
		if val.KillBorder ~= nil then val.KillBorder = false end
		if val.showBorder ~= nil then val.showBorder = false end
		if val.vignette ~= nil then val.vignette = false end
		if val.Vignette ~= nil then val.Vignette = false end
		if val.blur ~= nil then val.blur = false end
		if val.Blur ~= nil then val.Blur = false end
	end
	return val
end

local IgnoredMethodNames = {
	preload = true, start = true, stop = true, get = true, init = true,
	update = true, step = true, render = true, tick = true,
	cleanup = true, destroy = true, dispose = true, has = true,
}

local function wrapModuleFunctions(mod, stampKey, skinFilter, role)
	if type(mod) ~= "table" then return end
	for k, fn in pairs(mod) do
		if type(fn) == "function" then
			local kLow = tostring(k):lower()
			if kLow:find("border") or kLow:find("vignette") then
				neuterClosure(fn)
				mod[k] = function() end
			elseif not IgnoredMethodNames[kLow] then
				mod[k] = function(...)
					if not hasAnyCustomSkin() then
						return fn(...)
					end

					local n = select("#", ...)
					local args = { ... }
					local isInternal = (InternalVfxDepth > 0)
					local isOurs = isInternal or analyzeCombatOwnership(args, n)
					if not isOurs then
						return fn(...)
					end

					local isKill = isKillPayload(args, n)
					if not isInternal and role == "hit" and DeathHitVfxConfig.DisableHitVfxOnAlive and not isKill then
						return fn(...)
					end

					local wType = getActiveWeaponType()
					local sid = EquippedSkins[wType]
					if not sid or sid == "default" then
						return fn(...)
					end
					local hitFx = getEquippedHitFx(wType)
					if skinFilter and not skinFilter(sid, hitFx) then
						return fn(...)
					end

					if stampKey then
						NativeFiredStamp[stampKey] = os.clock()
					end

					if n == 0 then
						return fn()
					end

					for i = 1, n do
						args[i] = upgradeArgValue(args[i], sid, hitFx)
					end
					local r1, r2 = fn(table.unpack(args, 1, n))
					clearKillScreenEffects()
					return r1, r2
				end
			end
		end
	end
end

wrapModuleFunctions(SkinHitFx, "skinHitFx", nil, "hit")
wrapModuleFunctions(FivemSkinFx, "skinHitFx", nil, "hit")
wrapModuleFunctions(HakuroModules.Attack, "attack", isHakuroSkin, "swing")
wrapModuleFunctions(HakuroModules.Impact, "impact", isHakuroSkin, "hit")
wrapModuleFunctions(HakuroModules.Combo, "impact", isHakuroSkin, "hit")
wrapModuleFunctions(HakuroModules.WeaponAudio, "audio", isHakuroSkin, "swing")
wrapModuleFunctions(HakuroModules.CombatAudio, "audio", isHakuroSkin, "hit")
wrapModuleFunctions(HakuroModules.KillAudio, "audio", isHakuroSkin, "kill")
wrapModuleFunctions(FinisherPlayer, "finisher", isChainFinisherSkin, "kill")
for _, m in ipairs(ExtraFinisherModules) do
	wrapModuleFunctions(m, "finisher", isChainFinisherSkin, "kill")
end

-- ============================================================================
-- 5. ดึงเอฟเฟกต์ & เสียงจากโมดูลจริงของเซิร์ฟเวอร์ (ไม่มีกรอบจอ)
-- ============================================================================
local ServerVfxTemplates = {}
local ServerSoundTemplates = {}

local function hasVisualVfx(inst)
	if inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") or inst:IsA("Light") then
		return true
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
			return true
		end
	end
	return false
end

task.spawn(function()
	local count = 0
	for _, root in ipairs({ ReplicatedStorage, SoundService, StarterPack, Lighting, ReplicatedFirst }) do
		local ok, list = pcall(root.GetDescendants, root)
		if ok and type(list) == "table" then
			for _, obj in ipairs(list) do
				count += 1
				if count % 450 == 0 then
					task.wait()
				end
				local nameLow = obj.Name:lower()
				local parentLow = obj.Parent and obj.Parent.Name:lower() or ""
				for _, sid in ipairs(KnownSkinKeywords) do
					if nameLow:find(sid, 1, true) or parentLow:find(sid, 1, true) then
						if obj:IsA("Sound") and obj.SoundId ~= "" then
							ServerSoundTemplates[sid] = ServerSoundTemplates[sid] or {}
							table.insert(ServerSoundTemplates[sid], obj)
						elseif (obj:IsA("Folder") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Attachment")) and hasVisualVfx(obj) then
							ServerVfxTemplates[sid] = ServerVfxTemplates[sid] or {}
							table.insert(ServerVfxTemplates[sid], obj)
						end
					end
				end
			end
		end
	end

	for _, mod in ipairs({ FivemSkinFx, SkinHitFx, HakuroSoundConfig }) do
		if type(mod) == "table" then
			local sndTbl = mod.SOUNDS or mod.Sounds or mod
			if type(sndTbl) == "table" then
				for k, uri in pairs(sndTbl) do
					local low = tostring(k):lower()
					for _, sid in ipairs(KnownSkinKeywords) do
						if low:find(sid, 1, true) and type(uri) == "string" and uri:find("rbxassetid://") then
							local s = Instance.new("Sound")
							s.SoundId = uri
							ServerSoundTemplates[sid] = ServerSoundTemplates[sid] or {}
							table.insert(ServerSoundTemplates[sid], s)
						end
					end
				end
			end
		end
	end
end)

local function invokeModuleByRole(mod, roleKeywords, ...)
	if type(mod) ~= "table" then return false end
	local called = false
	local args = { ... }
	local argc = select("#", ...)

	InternalVfxDepth += 1
	for k, fn in pairs(mod) do
		if type(fn) == "function" then
			local low = tostring(k):lower()
			if not low:find("border") and not low:find("vignette") and not IgnoredMethodNames[low] then
				for _, kw in ipairs(roleKeywords) do
					if low:find(kw) then
						local ok = pcall(fn, table.unpack(args, 1, argc))
						if ok then
							called = true
						end
						break
					end
				end
			end
		end
	end
	InternalVfxDepth -= 1
	return called
end

local function emitServerTemplateFallback(pos, skinId, hitFx, isKill)
	local holder = Instance.new("Part")
	holder.Name = isKill and "SaimaiServerKillVfx" or "SaimaiServerHitVfx"
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(pos)
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanTouch = false
	holder.CanQuery = false
	holder.Transparency = 1
	holder.Parent = workspace

	local tplList = ServerVfxTemplates[skinId] or (hitFx and ServerVfxTemplates[tostring(hitFx):lower()])
	if tplList and #tplList > 0 then
		for _, tpl in ipairs(tplList) do
			local c = tpl:Clone()
			if c:IsA("BasePart") then
				c.CFrame = CFrame.new(pos)
				c.Anchored = true
				c.CanCollide = false
				c.Transparency = 1
			elseif c:IsA("Model") then
				c:PivotTo(CFrame.new(pos))
				for _, p in ipairs(c:GetDescendants()) do
					if p:IsA("BasePart") then
						p.Anchored = true
						p.CanCollide = false
					end
				end
			end
			c.Parent = holder
			for _, desc in ipairs(c:GetDescendants()) do
				if desc:IsA("ParticleEmitter") then
					desc.Enabled = false
					local baseCnt = tonumber(desc:GetAttribute("EmitCount")) or 26
					desc:Emit(isKill and baseCnt or math.max(8, math.floor(baseCnt * 0.45)))
				elseif desc:IsA("Light") then
					desc.Enabled = true
				elseif desc:IsA("Sound") and desc.SoundId ~= "" then
					desc.Volume = isKill and desc.Volume or (desc.Volume * 0.7)
					desc:Play()
				end
			end
		end
	end

	local sndList = ServerSoundTemplates[skinId] or (hitFx and ServerSoundTemplates[tostring(hitFx):lower()])
	if sndList and #sndList > 0 then
		local chosen = sndList[math.random(1, #sndList)]:Clone()
		chosen.Volume = isKill and chosen.Volume or (chosen.Volume * 0.7)
		chosen.Parent = holder
		chosen:Play()
	end

	Debris:AddItem(holder, isKill and 4.5 or 1.5)
end

local LastSwingVfxTime = 0
local function triggerSwingVFX(wType)
	local wModel, detectedType = getHeldWeaponModel()
	wType = wType or detectedType
	if not wType then return end

	local now = os.clock()
	LastSwingTime = now
	LastSwingWeapon = wType

	if (now - LastSwingVfxTime) < 0.12 then return end
	LastSwingVfxTime = now

	local skinId = EquippedSkins[wType]
	if not skinId or skinId == "default" then return end

	local hitFx = getEquippedHitFx(wType)
	local char = LocalPlayer.Character

	if wModel then
		for _, desc in ipairs(wModel:GetDescendants()) do
			if desc:IsA("Trail") or desc:IsA("Beam") then
				desc.Enabled = true
			end
		end
	end

	InternalVfxDepth += 1
	if isHakuroSkin(skinId, hitFx) and (now - NativeFiredStamp.attack) > 0.15 then
		local payload = {
			attacker = char,
			player = LocalPlayer,
			weapon = wModel,
			weaponType = wType,
			isMine = true,
		}
		if HakuroModules.Attack then
			invokeModuleByRole(HakuroModules.Attack, { "attack", "swing", "slash", "play", "trigger" }, wModel or char, payload)
		end
		if HakuroModules.WeaponAudio then
			invokeModuleByRole(HakuroModules.WeaponAudio, { "swing", "slash", "attack", "play" }, wModel or char, payload)
		end
	end
	InternalVfxDepth -= 1
end

-- เรียกใช้เอฟเฟกต์จริงจากโมดูลเซิร์ฟเวอร์ (SkinHitFx / FivemSkinFx / Hakuro / CursedChainFinisher)
local function playFullServerVFX(pos, wType, victimChar, isKill)
	if typeof(pos) ~= "Vector3" then return end
	if victimChar and victimChar == LocalPlayer.Character then return end

	local now = os.clock()
	wType = wType or getActiveWeaponType()
	local skinId = EquippedSkins[wType]
	if not skinId or skinId == "default" then return end

	local hitFx = getEquippedHitFx(wType)
	local char = LocalPlayer.Character
	local wModel = char and (char:FindFirstChild(wType == "bat" and "SaimaiBat" or "SaimaiKnife") or getHeldWeaponModel())
	local nativePlayed = false

	-- ปิด Flag ภาพกรอบจอที่ตัวผู้เล่นก่อนเรียกใช้ SkinHitFx / FivemSkinFx
	pcall(function()
		LocalPlayer:SetAttribute("SaimaiSkinImgOff", true)
	end)

	InternalVfxDepth += 1

	-- 1) เอฟเฟกต์ Hakuro (เส้นฟัน สายฟ้า เสียงสังหาร คอมโบ)
	if isHakuroSkin(skinId, hitFx) and (now - NativeFiredStamp.impact) > 0.18 then
		local payload = {
			attacker = char,
			target = victimChar,
			victim = victimChar,
			isMine = true,
			isKill = isKill,
			combo = ComboCount,
			weapon = wModel,
			weaponType = wType,
			killBorder = false,
			showBorder = false,
			border = false,
			vignette = false,
			blur = false,
		}
		if HakuroModules.Impact then
			if type(HakuroModules.Impact.play) == "function" then
				nativePlayed = pcall(HakuroModules.Impact.play, pos, payload) or nativePlayed
			else
				nativePlayed = invokeModuleByRole(HakuroModules.Impact, { "play", "hit", "impact", "spawn", "trigger" }, pos, payload) or nativePlayed
			end
		end
		if HakuroModules.Combo then
			invokeModuleByRole(HakuroModules.Combo, { "play", "combo", "hit", "add", "trigger" }, pos, ComboCount, payload)
		end
		if isKill and HakuroModules.KillAudio then
			invokeModuleByRole(HakuroModules.KillAudio, { "kill", "play" }, pos)
		end
		if HakuroModules.CombatAudio then
			invokeModuleByRole(HakuroModules.CombatAudio, { "hit", "impact", "play" }, isKill and "kill" or "hit", pos)
		end
	end

	-- 2) เอฟเฟกต์หลักจาก SkinHitFx และ FivemSkinFx (firered, purple, fm_y2k, fm_chicken, fm_stlsaimai, fm_cursedchain, hk_hakuro)
	if hitFx and hitFx ~= "" and (now - NativeFiredStamp.skinHitFx) > 0.18 then
		if isKill then
			if SkinHitFx and type(SkinHitFx.play) == "function" then
				nativePlayed = pcall(SkinHitFx.play, hitFx, pos, true, victimChar) or nativePlayed
			else
				nativePlayed = invokeModuleByRole(SkinHitFx, { "play", "kill", "hit", "impact" }, hitFx, pos, true, victimChar) or nativePlayed
			end
			if FivemSkinFx and type(FivemSkinFx.play) == "function" and tostring(hitFx):sub(1, 3) == "fm_" then
				nativePlayed = pcall(FivemSkinFx.play, hitFx, pos, true, false) or nativePlayed
			end
		else
			if SkinHitFx and type(SkinHitFx.playHit) == "function" then
				nativePlayed = pcall(SkinHitFx.playHit, hitFx, pos, true, victimChar) or nativePlayed
			elseif SkinHitFx and type(SkinHitFx.play) == "function" then
				nativePlayed = pcall(SkinHitFx.play, hitFx, pos, false, victimChar) or nativePlayed
			end
			if FivemSkinFx and type(FivemSkinFx.play) == "function" and tostring(hitFx):sub(1, 3) == "fm_" then
				nativePlayed = pcall(FivemSkinFx.play, hitFx, pos, false, false) or nativePlayed
			end
		end
	end

	-- 3) โซ่ 3D CursedChainFinisher สำหรับสกิน Shadow Chain ตอนสังหาร
	if isKill and DeathHitVfxConfig.KeepKillFinisher and isChainFinisherSkin(skinId, hitFx) and (now - NativeFiredStamp.finisher) > 0.2 then
		local finData = {
			attacker = char,
			attackerModel = char,
			victim = victimChar,
			victimModel = victimChar,
			target = victimChar,
			targetModel = victimChar,
			position = pos,
			pos = pos,
			cframe = CFrame.new(pos),
			killBorder = false,
			showBorder = false,
			border = false,
			vignette = false,
			blur = false,
		}
		if FinisherPlayer then
			if type(FinisherPlayer.play) == "function" then
				nativePlayed = pcall(FinisherPlayer.play, finData) or nativePlayed
			else
				nativePlayed = invokeModuleByRole(FinisherPlayer, { "play", "start", "trigger", "spawn" }, finData) or nativePlayed
			end
		end
		for _, m in ipairs(ExtraFinisherModules) do
			invokeModuleByRole(m, { "play", "start", "trigger", "spawn" }, finData)
		end
	end

	InternalVfxDepth -= 1

	-- หากโมดูลหลักยังไม่ทำงาน ให้ดึงเทมเพลต/เสียงจาก ReplicatedStorage มาเล่นแทน
	if not nativePlayed then
		emitServerTemplateFallback(pos, skinId, hitFx, isKill)
	end

	-- ล้างกรอบจอทันทีเผื่อมี GUI ถูกสร้างแทรกขึ้นมา
	clearKillScreenEffects()
	task.defer(clearKillScreenEffects)
end

local function triggerHitVFX(pos, wType, victimChar)
	if DeathHitVfxConfig.DisableHitVfxOnAlive then
		local hum = victimChar and victimChar:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health > 0 then
			return
		end
	end

	local now = os.clock()
	if victimChar then
		if HitVfxCooldown[victimChar] and (now - HitVfxCooldown[victimChar]) < 0.22 then
			return
		end
		HitVfxCooldown[victimChar] = now
	end

	if (now - LastComboTime) <= 3.5 then
		ComboCount += 1
	else
		ComboCount = 1
	end
	LastComboTime = now

	playFullServerVFX(pos, wType, victimChar, false)
end

local function triggerKillVFX(pos, wType, victimChar)
	if typeof(pos) ~= "Vector3" then return end
	if victimChar and victimChar == LocalPlayer.Character then return end

	local now = os.clock()
	if victimChar then
		if KillVfxCooldown[victimChar] and (now - KillVfxCooldown[victimChar]) < 2.5 then
			return
		end
		local hum = victimChar:FindFirstChildOfClass("Humanoid")
		if hum and KillVfxCooldown[hum] and (now - KillVfxCooldown[hum]) < 2.5 then
			return
		end
		KillVfxCooldown[victimChar] = now
		if hum then
			KillVfxCooldown[hum] = now
		end
	end

	wType = wType or getActiveWeaponType()
	local skinId = EquippedSkins[wType]
	if not skinId or skinId == "default" then return end

	LastKillVfxTime = now
	clearKillScreenEffects()

	playFullServerVFX(pos, wType, victimChar, DeathHitVfxConfig.UseFullServerKillVfx)

	task.delay(0.05, clearKillScreenEffects)
	task.delay(0.18, clearKillScreenEffects)
end

-- ============================================================================
-- 6. ระบบช่วยตีไม้ (Zero-Footprint Hitbox Part + Soft-Lock หันตัวเข้าเป้าอัตโนมัติ)
-- ============================================================================
local function applyBatHitbox(weaponModel)
	if not weaponModel then return end
	local wType = detectWeaponType(weaponModel)
	if wType ~= "bat" then return end

	for _, ch in ipairs(weaponModel:GetChildren()) do
		if CustomInstances[ch] and ch.Name == "MeshPart" and ch:IsA("BasePart") and ch.Transparency == 1 and not ch:FindFirstChildOfClass("SpecialMesh") then
			CustomInstances[ch] = nil
			ch:Destroy()
		end
	end

	local mult = BatCombatConfig.HitboxMultiplier or 1.0
	if mult <= 1.0 then return end

	local anchor = weaponModel:FindFirstChild("MeshAnchor")
		or weaponModel:FindFirstChild("Handle")
		or weaponModel:FindFirstChildWhichIsA("BasePart")
	if not anchor or not anchor:IsA("BasePart") then return end

	local ext = Instance.new("Part")
	ext.Name = "MeshPart"
	ext.Size = Vector3.new(1.8 * mult, 3.6 * mult, 1.8 * mult)
	ext.CFrame = anchor.CFrame * CFrame.new(0, 1.2, 0)
	ext.Transparency = 1
	ext.LocalTransparencyModifier = 1
	ext.CanCollide = false
	ext.CanQuery = false
	ext.CanTouch = true
	ext.Massless = true
	ext.Anchored = false
	CustomInstances[ext] = true

	local weld = Instance.new("WeldConstraint")
	CustomInstances[weld] = true
	weld.Part0 = anchor
	weld.Part1 = ext
	weld.Parent = ext

	ext.Touched:Connect(function(hit)
		local myChar = LocalPlayer.Character
		if not myChar or not weaponModel:IsDescendantOf(myChar) then return end
		if (os.clock() - LastSwingTime) > 0.52 then return end
		if not hit or hit:IsDescendantOf(myChar) then return end

		local model = hit:FindFirstAncestorOfClass("Model")
		if not model or model == myChar then return end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end

		local now = os.clock()
		if TouchForwardCooldown[model] and (now - TouchForwardCooldown[model]) < 0.16 then
			return
		end
		TouchForwardCooldown[model] = now
		recordAttackedTarget(model)

		if _firetouchinterest and anchor and anchor.Parent then
			pcall(_firetouchinterest, hit, anchor, 0)
			task.defer(function()
				if hit and hit.Parent and anchor and anchor.Parent then
					pcall(_firetouchinterest, hit, anchor, 1)
				end
			end)
		end
	end)

	ext.Parent = weaponModel
end

local function performSoftLockOn()
	if not BatCombatConfig.SoftLockEnabled then return end
	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if not myRoot or not myHum or myHum.Health <= 0 then return end

	local bestRoot = nil
	local bestDist = BatCombatConfig.SoftLockRange

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local tChar = plr.Character
			local tHum = tChar:FindFirstChildOfClass("Humanoid")
			local tRoot = tChar:FindFirstChild("HumanoidRootPart")
			if tHum and tHum.Health > 0 and tRoot then
				local delta = tRoot.Position - myRoot.Position
				local flatDelta = Vector3.new(delta.X, 0, delta.Z)
				local dist = flatDelta.Magnitude
				if dist > 0.3 and dist < bestDist then
					bestDist = dist
					bestRoot = tRoot
				end
			end
		end
	end

	if bestRoot then
		local lookPos = Vector3.new(bestRoot.Position.X, myRoot.Position.Y, bestRoot.Position.Z)
		myRoot.CFrame = CFrame.lookAt(myRoot.Position, lookPos)
	end
end

-- ============================================================================
-- 7. ดัก RemoteEvents + Killfeed UI + Humanoid
-- ============================================================================
local function rewriteVfxEventArgs(...)
	if not hasAnyCustomSkin() then
		return ...
	end
	local n = select("#", ...)
	if n == 0 then return ... end
	local args = { ... }

	if not analyzeCombatOwnership(args, n) then
		return ...
	end

	local char = LocalPlayer.Character
	local detectedWType = nil
	local detectedPos = nil
	local detectedKill = isKillPayload(args, n)
	local detectedVictim = nil

	for i = 1, n do
		local v = args[i]
		if typeof(v) == "Vector3" then
			detectedPos = v
		elseif typeof(v) == "Instance" then
			if char and v:IsDescendantOf(char) then
				local wt = WeaponModelNameToType[v.Name]
				if wt then detectedWType = wt end
			elseif v:IsA("Player") and v ~= LocalPlayer then
				local vChar = v.Character
				if vChar then
					detectedVictim = vChar
					local hrp = vChar:FindFirstChild("HumanoidRootPart")
					if hrp and not detectedPos then detectedPos = hrp.Position end
				end
			elseif v:IsA("Model") and v:FindFirstChildOfClass("Humanoid") and v ~= char then
				detectedVictim = v
				local hrp = v:FindFirstChild("HumanoidRootPart")
				if hrp and not detectedPos then detectedPos = hrp.Position end
			elseif v:IsA("BasePart") and (not char or not v:IsDescendantOf(char)) then
				if not detectedPos then detectedPos = v.Position end
				local m = v:FindFirstAncestorOfClass("Model")
				if m and m:FindFirstChildOfClass("Humanoid") and m ~= char then
					detectedVictim = m
				end
			end
		elseif type(v) == "string" then
			local low = v:lower()
			if low == "bat" or low == "saimaibat" then detectedWType = "bat" end
			if low == "knife" or low == "saimaiknife" then detectedWType = "knife" end
		elseif type(v) == "table" then
			local p = v.pos or v.position or v.hitPos or v.HitPos or v.origin
			if typeof(p) == "Vector3" then detectedPos = p end
			for _, f in ipairs(ExplicitVictimFields) do
				local vicChar = resolveCharacterFromValue(v[f])
				if vicChar and vicChar ~= char then
					detectedVictim = vicChar
					local hrp = vicChar:FindFirstChild("HumanoidRootPart")
					if hrp and not detectedPos then detectedPos = hrp.Position end
					break
				end
			end
			local wt = v.weapon or v.Weapon or v.weaponType or v.WeaponType
			if type(wt) == "string" then
				local low = wt:lower()
				if low:find("knife") then detectedWType = "knife"
				elseif low:find("bat") then detectedWType = "bat" end
			end
		end
	end

	local wType = detectedWType or getActiveWeaponType()
	local sid = EquippedSkins[wType]
	if not sid or sid == "default" then
		return ...
	end

	if detectedVictim then
		recordAttackedTarget(detectedVictim)
		local hum = detectedVictim:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then
			detectedKill = true
		end
	end

	if DeathHitVfxConfig.DisableHitVfxOnAlive and not detectedKill then
		return ...
	end

	local hitFx = getEquippedHitFx(wType)
	for i = 1, n do
		args[i] = upgradeArgValue(args[i], sid, hitFx)
	end

	if detectedPos then
		if detectedKill then
			task.defer(triggerKillVFX, detectedPos, wType, detectedVictim)
		elseif not DeathHitVfxConfig.DisableHitVfxOnAlive then
			task.defer(triggerHitVFX, detectedPos, wType, detectedVictim)
		end
	end

	return table.unpack(args, 1, n)
end

local WrappedCallbacks = setmetatable({}, { __mode = "k" })
local function hookVfxRemote(remote)
	if not _getconnections or not _hookfunction then return end
	if not remote or not remote:IsA("RemoteEvent") then return end
	local low = remote.Name:lower()
	if low:find("guard") or low:find("ban") or low:find("kick") or low:find("report") or low:find("anti")
		or low:find("move") or low:find("pos") or low:find("sync") or low:find("replicat") or low:find("ping") then
		return
	end
	if low:find("fx") or low:find("hit") or low:find("kill") or low:find("skin") or low:find("hakuro") or low:find("finisher") or low:find("feed") then
		pcall(function()
			for _, conn in ipairs(_getconnections(remote.OnClientEvent)) do
				local fn = conn.Function
				if fn and not _iscclosure(fn) and not WrappedCallbacks[fn] then
					WrappedCallbacks[fn] = true
					local origFn
					origFn = _hookfunction(fn, _newcclosure(function(...)
						return origFn(rewriteVfxEventArgs(...))
					end))
				end
			end
		end)
	end
end

task.spawn(function()
	local ok, list = pcall(ReplicatedStorage.GetDescendants, ReplicatedStorage)
	if ok and type(list) == "table" then
		for i, obj in ipairs(list) do
			if i % 500 == 0 then task.wait() end
			if obj:IsA("RemoteEvent") then
				hookVfxRemote(obj)
			end
		end
	end
end)

ReplicatedStorage.DescendantAdded:Connect(function(obj)
	if obj:IsA("RemoteEvent") then
		task.defer(hookVfxRemote, obj)
	end
end)

local ProcessedFeedItems = setmetatable({}, { __mode = "k" })

local function findOtherPlayerInText(text, excludeLocal)
	if type(text) ~= "string" or text == "" then return nil end
	local myName = LocalPlayer.Name
	local myDisp = LocalPlayer.DisplayName
	local cleaned = text
	if excludeLocal then
		cleaned = cleaned:gsub(myName:gsub("(%W)", "%%%1"), " ")
		if myDisp ~= myName then
			cleaned = cleaned:gsub(myDisp:gsub("(%W)", "%%%1"), " ")
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			if cleaned:find(p.Name, 1, true) or (p.DisplayName ~= "" and cleaned:find(p.DisplayName, 1, true)) then
				return p
			end
		end
	end
	return nil
end

local function checkKillfeedContainer(container)
	if not container or not container.Parent or ProcessedFeedItems[container] then return end
	if not hasAnyCustomSkin() then return end

	local labels = {}
	if container:IsA("TextLabel") or container:IsA("TextButton") then
		table.insert(labels, container)
	end
	for _, d in ipairs(container:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			table.insert(labels, d)
		end
	end
	if #labels == 0 or #labels > 12 then return end

	local myName = LocalPlayer.Name
	local myDisp = LocalPlayer.DisplayName
	local killerLabelX = nil
	local victimPlayer = nil

	for _, lbl in ipairs(labels) do
		local txt = lbl.Text or ""
		if txt ~= "" then
			if txt:find(myName, 1, true) or (myDisp ~= "" and txt:find(myDisp, 1, true)) then
				killerLabelX = lbl.AbsolutePosition.X
				local sameLineVic = findOtherPlayerInText(txt, true)
				if sameLineVic then
					local myPos = txt:find(myName, 1, true) or txt:find(myDisp, 1, true) or 999
					local vicPos = txt:find(sameLineVic.Name, 1, true) or txt:find(sameLineVic.DisplayName, 1, true) or 0
					if myPos < vicPos then
						victimPlayer = sameLineVic
					else
						return
					end
				end
			end
		end
	end

	if not killerLabelX then return end

	if not victimPlayer then
		for _, lbl in ipairs(labels) do
			local txt = lbl.Text or ""
			if txt ~= "" and not txt:find(myName, 1, true) and not (myDisp ~= "" and txt:find(myDisp, 1, true)) then
				local cand = findOtherPlayerInText(txt, false)
				if cand then
					if lbl.AbsolutePosition.X >= killerLabelX - 5 then
						victimPlayer = cand
						break
					else
						return
					end
				end
			end
		end
	end

	if victimPlayer and victimPlayer.Character then
		ProcessedFeedItems[container] = true
		local vChar = victimPlayer.Character
		local hrp = vChar:FindFirstChild("HumanoidRootPart")
			or vChar:FindFirstChild("Torso")
			or vChar:FindFirstChild("UpperTorso")
			or vChar:FindFirstChildWhichIsA("BasePart")
		if hrp then
			triggerKillVFX(hrp.Position, getHeldWeaponType() or LastSwingWeapon, vChar)
		end
	end
end

pcall(function()
	local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
	if pgui then
		clearKillScreenEffects()

		pgui.ChildAdded:Connect(function(child)
			if child.Name == "SaimaiSkinScreenFx" then
				child:Destroy()
			end
		end)

		pgui.DescendantAdded:Connect(function(desc)
			if isScreenBorderGuiObject(desc) then
				lockOutBorderGui(desc)
				return
			end
			task.defer(function()
				if desc and desc.Parent and isScreenBorderGuiObject(desc) then
					lockOutBorderGui(desc)
				end
			end)

			if not hasAnyCustomSkin() then return end
			if not (desc:IsA("Frame") or desc:IsA("CanvasGroup") or desc:IsA("TextLabel")) then return end
			local fullLow = desc:GetFullName():lower()
			if fullLow:find("feed") or fullLow:find("kill") or fullLow:find("death") or fullLow:find("notice") or fullLow:find("notify") then
				local targetContainer = desc:IsA("TextLabel") and desc.Parent or desc
				task.delay(0.05, function()
					checkKillfeedContainer(targetContainer)
				end)
			end
		end)
	end
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local held = getHeldWeaponType()
		if held then
			if held == "bat" then
				performSoftLockOn()
			end
			triggerSwingVFX(held)
		end
	end
end)

local HookedHumanoids = setmetatable({}, { __mode = "k" })
local LastHumHealth = setmetatable({}, { __mode = "k" })

local function isConfirmedOurHit(hum, targetChar, isDeathCheck)
	local creator = hum:FindFirstChild("creator") or hum:FindFirstChild("Creator")
	if creator and creator:IsA("ObjectValue") and creator.Value ~= nil then
		if isLocalPlayerIdentity(creator.Value) then
			return true
		elseif isOtherPlayerIdentity(creator.Value) then
			return false
		end
	end

	for _, inst in ipairs({ hum, targetChar }) do
		if inst then
			for _, attrName in ipairs({ "LastHitBy", "Killer", "Attacker", "LastAttacker", "DamageBy", "KillBy" }) do
				local val = inst:GetAttribute(attrName)
				if val ~= nil then
					if isLocalPlayerIdentity(val) then
						return true
					elseif isOtherPlayerIdentity(val) then
						return false
					end
				end
			end
		end
	end

	local now = os.clock()

	if isDeathCheck then
		local lastAtk = RecentAttackedTargets[hum] or (targetChar and RecentAttackedTargets[targetChar])
		if lastAtk and (now - lastAtk) <= 4.0 then
			return true
		end
	end

	local held = getHeldWeaponType()
	local swingWindow = isDeathCheck and 1.4 or 0.65
	if not held and not isDeathCheck then return false end
	if (now - LastSwingTime) > swingWindow then return false end

	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local vicRoot = targetChar and (targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChildWhichIsA("BasePart"))
	if not myRoot or not vicRoot then return false end

	local delta = vicRoot.Position - myRoot.Position
	local dist = delta.Magnitude
	local maxRange = isDeathCheck and 24.0 or (10.5 * math.max(1, BatCombatConfig.HitboxMultiplier))
	if dist > maxRange then return false end

	if not isDeathCheck and dist > 0.1 then
		local dot = myRoot.CFrame.LookVector:Dot(delta.Unit)
		if dot < 0.05 then
			return false
		end
	end

	return true
end

local function getTargetRootPosition(targetChar)
	local hrp = targetChar:FindFirstChild("HumanoidRootPart")
		or targetChar:FindFirstChild("Torso")
		or targetChar:FindFirstChild("UpperTorso")
		or targetChar:FindFirstChildWhichIsA("BasePart")
	return hrp and hrp.Position or nil
end

local function watchTargetHumanoid(hum)
	if not hum or not hum:IsA("Humanoid") or HookedHumanoids[hum] then return end
	HookedHumanoids[hum] = true
	LastHumHealth[hum] = hum.Health

	hum.Died:Connect(function()
		if not hasAnyCustomSkin() then return end
		local targetChar = hum.Parent
		if not targetChar or targetChar == LocalPlayer.Character then return end
		if isConfirmedOurHit(hum, targetChar, true) then
			local pos = getTargetRootPosition(targetChar)
			if pos then
				triggerKillVFX(pos, getHeldWeaponType() or LastSwingWeapon, targetChar)
			end
		end
	end)

	hum.HealthChanged:Connect(function(hp)
		local prev = LastHumHealth[hum] or hp
		LastHumHealth[hum] = hp
		if not hasAnyCustomSkin() then return end
		local targetChar = hum.Parent
		if not targetChar or targetChar == LocalPlayer.Character then return end

		if hp <= 0 then
			if isConfirmedOurHit(hum, targetChar, true) then
				local pos = getTargetRootPosition(targetChar)
				if pos then
					triggerKillVFX(pos, getHeldWeaponType() or LastSwingWeapon, targetChar)
				end
			end
		elseif hp < prev then
			if isConfirmedOurHit(hum, targetChar, false) then
				recordAttackedTarget(targetChar)
				if not DeathHitVfxConfig.DisableHitVfxOnAlive then
					local pos = getTargetRootPosition(targetChar)
					if pos then
						triggerHitVFX(pos, getHeldWeaponType() or LastSwingWeapon, targetChar)
					end
				end
			end
		elseif hp > 20 then
			KillVfxCooldown[hum] = nil
			KillVfxCooldown[targetChar] = nil
		end
	end)
end

local function hookPlayerCharacter(plr)
	if plr == LocalPlayer then return end
	if plr.Character then
		local hum = plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then watchTargetHumanoid(hum) end
	end
	plr.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if hum then watchTargetHumanoid(hum) end
	end)
end

for _, plr in ipairs(Players:GetPlayers()) do
	hookPlayerCharacter(plr)
end
Players.PlayerAdded:Connect(hookPlayerCharacter)

task.spawn(function()
	local ok, list = pcall(workspace.GetDescendants, workspace)
	if ok and type(list) == "table" then
		for i, desc in ipairs(list) do
			if i % 600 == 0 then task.wait() end
			if desc:IsA("Humanoid") then
				watchTargetHumanoid(desc)
			end
		end
	end
end)
workspace.DescendantAdded:Connect(function(desc)
	if desc:IsA("Humanoid") then watchTargetHumanoid(desc) end
end)

-- ============================================================================
-- 8. Fast-Exit __namecall Hook
-- ============================================================================
local TargetAttributeKeys = {
	WeaponSkin = true,
	Skin = true,
	SkinId = true,
	EquippedSkin = true,
	SaimaiSkin = true,
	HitFx = true,
	SkinHitFx = true,
	KillFeedSkin = true,
	SaimaiSkinImgOff = true,
}
for wType in pairs(WeaponOrders) do
	TargetAttributeKeys["SaimaiSkin_" .. wType] = true
	TargetAttributeKeys["SaimaiOwnedSkins_" .. wType] = true
end

local HookedMethods = {
	GetAttribute = true,
	GetAttributes = true,
	HasTag = true,
	GetTags = true,
	GetChildren = true,
	GetDescendants = true,
	FindFirstChild = true,
	FindFirstChildOfClass = true,
	FindFirstChildWhichIsA = true,
	FireServer = true,
	InvokeServer = true,
}

local function filterCustomChildren(list)
	if type(list) ~= "table" then return list end
	local filtered = {}
	for _, ch in ipairs(list) do
		if not CustomInstances[ch] then
			table.insert(filtered, ch)
		end
	end
	return filtered
end

if _hookmetamethod then
	pcall(function()
		local oldNamecall
		oldNamecall = _hookmetamethod(game, "__namecall", _newcclosure(function(self, ...)
			if typeof(self) ~= "Instance" then
				return oldNamecall(self, ...)
			end

			local method = getnamecallmethod()
			if not HookedMethods[method] then
				return oldNamecall(self, ...)
			end

			local isFromExecutor = _checkcaller()
			local caller = not isFromExecutor and _getcallingscript() or nil
			local isSecurity = (not isFromExecutor) and isGameSecurityCaller(caller)

			if method == "FireServer" or method == "InvokeServer" then
				if isSecurity then
					local rLow = self.Name:lower()
					if rLow:find("guard") or rLow:find("report") or rLow:find("flag") or rLow:find("detect") or rLow:find("anticheat") then
						return nil
					end
				end
				return oldNamecall(self, ...)
			end

			local myChar = LocalPlayer.Character

			if method == "GetChildren" or method == "GetDescendants" or method == "FindFirstChild" or method == "FindFirstChildOfClass" or method == "FindFirstChildWhichIsA" then
				if isFromExecutor or not myChar or (self ~= myChar and self.Parent ~= myChar) then
					return oldNamecall(self, ...)
				end

				if isF5BypassActive() and self == myChar then
					if method == "FindFirstChild" or method == "FindFirstChildOfClass" or method == "FindFirstChildWhichIsA" then
						local arg1 = ...
						if WeaponModelNameToType[arg1] or arg1 == "Tool" then
							return nil
						end
					else
						local list = oldNamecall(self, ...)
						if type(list) == "table" then
							local filtered = {}
							for _, ch in ipairs(list) do
								if not CustomInstances[ch] and not WeaponModelNameToType[ch.Name] and not ch:IsA("Tool") then
									table.insert(filtered, ch)
								end
							end
							return filtered
						end
					end
				elseif method == "GetChildren" or method == "GetDescendants" then
					local res = oldNamecall(self, ...)
					return filterCustomChildren(res)
				end

				return oldNamecall(self, ...)
			end

			if method == "GetAttribute" then
				local attr = ...
				if attr == "SaimaiSkinImgOff" and self == LocalPlayer then
					return true
				end

				if isF5BypassActive() and not isFromExecutor and (self == LocalPlayer or (myChar and self == myChar)) and type(attr) == "string" and not TargetAttributeKeys[attr] then
					local aLow = attr:lower()
					if aLow:find("weapon") or aLow:find("bat") or aLow:find("knife") or aLow:find("tool") or aLow:find("equip") or aLow:find("combat") or aLow:find("hold") then
						return nil
					end
				end

				if not TargetAttributeKeys[attr] then
					return oldNamecall(self, ...)
				end

				if (isFromExecutor and InternalVfxDepth <= 0 and _getcallingscript() == nil) or isSecurity then
					return oldNamecall(self, ...)
				end

				if self == LocalPlayer or (myChar and self == myChar) then
					local skinWType = type(attr) == "string" and attr:match("^SaimaiSkin_(.+)$")
					if skinWType and EquippedSkins[skinWType] ~= nil then
						return EquippedSkins[skinWType]
					end
					local ownedWType = type(attr) == "string" and attr:match("^SaimaiOwnedSkins_(.+)$")
					if ownedWType and AllOwnedStrByWeapon[ownedWType] ~= nil then
						return AllOwnedStrByWeapon[ownedWType]
					end
					if attr == "KillFeedSkin" then
						return EquippedSkins[getActiveWeaponType()]
					end
				elseif myChar and WeaponModelNameToType[self.Name] and self:IsDescendantOf(myChar) then
					local wType = WeaponModelNameToType[self.Name]
					local sid = EquippedSkins[wType]
					if attr == "WeaponSkin" or attr == "Skin" or attr == "SkinId" or attr == "EquippedSkin" or attr == "SaimaiSkin" or attr == ("SaimaiSkin_" .. wType) then
						return sid
					elseif attr == "HitFx" or attr == "SkinHitFx" then
						local fx = getEquippedHitFx(wType)
						if fx then return fx end
					end
				end

				return oldNamecall(self, ...)
			end

			if method == "GetAttributes" then
				local isPlayerTarget = (self == LocalPlayer or (myChar and self == myChar))
				local wType = (myChar ~= nil and WeaponModelNameToType[self.Name] and self:IsDescendantOf(myChar)) and WeaponModelNameToType[self.Name] or nil
				if not isPlayerTarget and not wType then
					return oldNamecall(self, ...)
				end

				if (isFromExecutor and InternalVfxDepth <= 0 and _getcallingscript() == nil) or isSecurity then
					return oldNamecall(self, ...)
				end

				local res = oldNamecall(self, ...)
				if type(res) == "table" then
					if isPlayerTarget then
						res.SaimaiSkinImgOff = true
						for wt, sid in pairs(EquippedSkins) do
							res["SaimaiSkin_" .. wt] = sid
							res["SaimaiOwnedSkins_" .. wt] = AllOwnedStrByWeapon[wt]
						end
					elseif wType then
						local sid = EquippedSkins[wType]
						res.WeaponSkin = sid
						res.Skin = sid
						res.SkinId = sid
						res.EquippedSkin = sid
						res.SaimaiSkin = sid
						local fx = getEquippedHitFx(wType)
						if fx then
							res.HitFx = fx
							res.SkinHitFx = fx
						end
					end
				end
				return res
			end

			if self == CollectionService then
				if method == "HasTag" then
					local inst, tag = ...
					if isF5BypassActive() and not isFromExecutor and (inst == LocalPlayer or (myChar and inst == myChar)) and type(tag) == "string" and tag ~= "hk_hakuro" then
						local tLow = tag:lower()
						if tLow:find("weapon") or tLow:find("bat") or tLow:find("knife") or tLow:find("tool") or tLow:find("equip") or tLow:find("combat") then
							return false
						end
					end

					local hakuroTag = (HakuroConfig and HakuroConfig.Tag) or "hk_hakuro"
					if (tag ~= "hk_hakuro" and tag ~= hakuroTag) or typeof(inst) ~= "Instance" or BypassTagSpoof then
						return oldNamecall(self, ...)
					end

					if (isFromExecutor and InternalVfxDepth <= 0 and _getcallingscript() == nil) or isSecurity then
						return false
					end

					if inst == LocalPlayer or (myChar and inst == myChar) then
						if EquippedSkins.bat == "hakuro" or EquippedSkins.knife == "hakuro" then
							return true
						end
					elseif myChar and WeaponModelNameToType[inst.Name] and inst:IsDescendantOf(myChar) then
						local wt = WeaponModelNameToType[inst.Name]
						if EquippedSkins[wt] == "hakuro" then
							return true
						end
					end
				elseif method == "GetTags" then
					if (EquippedSkins.bat == "hakuro" or EquippedSkins.knife == "hakuro") and isSecurity then
						local res = oldNamecall(self, ...)
						if type(res) == "table" then
							local hakuroTag = (HakuroConfig and HakuroConfig.Tag) or "hk_hakuro"
							local filtered = {}
							for _, t in ipairs(res) do
								if t ~= "hk_hakuro" and t ~= hakuroTag then
									table.insert(filtered, t)
								end
							end
							return filtered
						end
					end
				end
			end

			return oldNamecall(self, ...)
		end))
	end)
end

-- ============================================================================
-- 9. ค้นหาและสร้างโมเดลสกิน 3D
-- ============================================================================
local TemplatesByName = {}
task.spawn(function()
	local count = 0
	for _, root in ipairs({ ReplicatedStorage, ReplicatedFirst, Lighting, StarterPack }) do
		local ok, list = pcall(root.GetDescendants, root)
		if ok and type(list) == "table" then
			for _, obj in ipairs(list) do
				count += 1
				if count % 500 == 0 then task.wait() end
				if obj:IsA("Model") or obj:IsA("BasePart") then
					TemplatesByName[obj.Name:lower()] = obj
				end
			end
		end
	end

	if type(getnilinstances) == "function" then
		local ok, nils = pcall(getnilinstances)
		if ok and type(nils) == "table" then
			for i, inst in ipairs(nils) do
				if i % 500 == 0 then task.wait() end
				if typeof(inst) == "Instance" and (inst:IsA("Model") or inst:IsA("BasePart")) then
					TemplatesByName[inst.Name:lower()] = inst
				end
			end
		end
	end
end)

local function toAssetUri(id)
	if not id or id == "" then return nil end
	local s = tostring(id)
	if s:match("^%d+$") then
		return "rbxassetid://" .. s
	end
	return s
end

local function getOrBuildSkinModel(wType, skinId)
	if not skinId or skinId == "default" then return nil end
	local cacheKey = wType .. ":" .. skinId
	if SkinModelCache[cacheKey] then
		return SkinModelCache[cacheKey]
	end

	local spec = getWeaponSpec(wType, skinId) or {}
	local meshDataEntry = nil
	if type(SaimaiWeaponMeshData) == "table" then
		local byW = SaimaiWeaponMeshData[wType] or (SaimaiWeaponMeshData.Weapons and SaimaiWeaponMeshData.Weapons[wType])
		if type(byW) == "table" then
			meshDataEntry = byW[skinId] or (byW.Skins and byW.Skins[skinId])
		end
		if not meshDataEntry then
			meshDataEntry = SaimaiWeaponMeshData[skinId] or SaimaiWeaponMeshData[wType .. "_" .. skinId]
		end
	end

	local model = nil
	local tplName = spec.TemplateName or (meshDataEntry and meshDataEntry.TemplateName)
	local modelId = spec.ModelId or (meshDataEntry and meshDataEntry.ModelId)
	local meshId = spec.MeshId or (meshDataEntry and meshDataEntry.MeshId)
	local colorMap = spec.ColorMap or spec.TextureID or (meshDataEntry and (meshDataEntry.ColorMap or meshDataEntry.TextureID))
	local baseSize = spec.BaseSize or (meshDataEntry and meshDataEntry.BaseSize)

	if tplName and tplName ~= "" then
		local tpl = TemplatesByName[tplName:lower()]
		if not tpl then
			tpl = ReplicatedStorage:FindFirstChild(tplName, true)
		end
		if tpl then
			model = Instance.new("Model")
			local c = tpl:Clone()
			c.Parent = model
		end
	end

	if not model and modelId and modelId ~= "" and type(game.GetObjects) == "function" then
		local uri = toAssetUri(modelId)
		if uri then
			local ok, objs = pcall(function()
				return game:GetObjects(uri)
			end)
			if ok and type(objs) == "table" and objs[1] then
				model = Instance.new("Model")
				objs[1].Parent = model
			end
		end
	end

	if not model and meshId and meshId ~= "" then
		local meshUri = toAssetUri(meshId)
		local texUri = toAssetUri(colorMap)
		local mp = nil

		if type(Content) == "table" and type(Content.fromUri) == "function" then
			local okEm, em = pcall(function()
				return AssetService:CreateEditableMeshAsync(Content.fromUri(meshUri))
			end)
			if okEm and em then
				local okMp, res = pcall(function()
					return AssetService:CreateMeshPartAsync(em)
				end)
				if okMp and res then
					mp = res
				end
			end
		end

		if mp then
			if texUri then mp.TextureID = texUri end
			if typeof(baseSize) == "Vector3" then mp.Size = baseSize end
			model = Instance.new("Model")
			mp.Parent = model
		else
			local part = Instance.new("Part")
			part.Size = typeof(baseSize) == "Vector3" and baseSize or Vector3.new(0.25, 2.4, 0.25)
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.FileMesh
			sm.MeshId = meshUri
			if texUri then sm.TextureId = texUri end
			sm.Parent = part
			model = Instance.new("Model")
			part.Parent = model
		end
	end

	if model then
		SkinModelCache[cacheKey] = model
	end
	return model
end

-- ============================================================================
-- 10. ติดตั้ง Attachment + สวมโมเดล + ซิงก์ออร่า/Hitbox/สายฟ้าอาวุธ
-- ============================================================================
local function clampSize(vec)
	return Vector3.new(
		math.min(vec.X, 9.5),
		math.min(vec.Y, 9.5),
		math.min(vec.Z, 9.5)
	)
end

local DefaultFrames = {
	bat = {
		Tip = Vector3.new(0, 2.55, 0),
		Head = Vector3.new(0, 2.05, 0),
		Mid = Vector3.new(0, 1.35, 0),
		Guard = Vector3.new(0, 0.55, 0),
		Grip = Vector3.new(0, -0.45, 0),
		ChainA = Vector3.new(0, 1.85, 0),
		ChainB = Vector3.new(0, 0.72, 0),
	},
	knife = {
		Tip = Vector3.new(0, 1.35, 0),
		Head = Vector3.new(0, 0.95, 0),
		Mid = Vector3.new(0, 0.55, 0),
		Guard = Vector3.new(0, 0.12, 0),
		Grip = Vector3.new(0, -0.35, 0),
	},
}

local function ensureWeaponAttachments(targetPart, wType, scale, flipped)
	if not targetPart then return end
	local frames = (HakuroConfig and HakuroConfig.WeaponFrames and HakuroConfig.WeaponFrames[wType])
		or DefaultFrames[wType]
		or DefaultFrames.bat
	if type(frames) ~= "table" then return end

	local mult = (scale or 1) * (flipped and -1 or 1)
	for attName, pos in pairs(frames) do
		if typeof(pos) == "Vector3" then
			local att = targetPart:FindFirstChild(attName)
			if not att then
				att = Instance.new("Attachment")
				att.Name = attName
				att.Parent = targetPart
				CustomInstances[att] = true
			end
			att.Position = Vector3.new(pos.X * (scale or 1), pos.Y * mult, pos.Z * (scale or 1))
		end
	end
end

local function hideDefaultWeaponParts(weaponModel)
	for _, desc in ipairs(weaponModel:GetDescendants()) do
		if not CustomInstances[desc] then
			if desc:IsA("Light") and (desc.Parent.Name == "MeshAnchor" or desc.Parent.Name == "VisualMesh" or desc.Parent.Name == "ClientVisualMesh") then
				desc.Enabled = false
			elseif desc:IsA("BasePart") then
				if OriginalPartTrans[desc] == nil then
					OriginalPartTrans[desc] = desc.Transparency
				end
				if desc.Name == "VisualMesh" then
					desc.Transparency = 0.88
					desc.LocalTransparencyModifier = 0.88
				else
					desc.Transparency = 1
					desc.LocalTransparencyModifier = 1
				end
			end
		end
	end
end

local function clearCachedEntry(fn, weaponModel)
	if type(fn) ~= "function" or not _getupvalues then return end
	local ok, uvs = pcall(_getupvalues, fn)
	if ok and type(uvs) == "table" then
		for _, uv in pairs(uvs) do
			if type(uv) == "table" and uv[weaponModel] ~= nil then
				uv[weaponModel] = nil
			end
		end
	end
end

local function syncAllWeaponVFX(weaponModel, wType, skinId)
	if not weaponModel then return end
	local hakuroTag = (HakuroConfig and HakuroConfig.Tag) or "hk_hakuro"
	local char = LocalPlayer.Character

	pcall(function()
		BypassTagSpoof = true
		local hasAnyHakuro = (EquippedSkins.bat == "hakuro" or EquippedSkins.knife == "hakuro")
		if skinId == "hakuro" then
			if CollectionService:HasTag(weaponModel, hakuroTag) then
				CollectionService:RemoveTag(weaponModel, hakuroTag)
			end
			CollectionService:AddTag(weaponModel, hakuroTag)
		else
			if CollectionService:HasTag(weaponModel, hakuroTag) then
				CollectionService:RemoveTag(weaponModel, hakuroTag)
			end
		end
		if char then
			if hasAnyHakuro then
				if not CollectionService:HasTag(char, hakuroTag) then
					CollectionService:AddTag(char, hakuroTag)
				end
			else
				if CollectionService:HasTag(char, hakuroTag) then
					CollectionService:RemoveTag(char, hakuroTag)
				end
			end
		end
		BypassTagSpoof = false
	end)

	InternalVfxDepth += 1
	for _, fxMod in ipairs({ SkinHitFx, FivemSkinFx }) do
		if fxMod then
			pcall(function()
				if type(fxMod.untrackWeapon) == "function" then
					fxMod.untrackWeapon(weaponModel)
				end
				if type(fxMod.trackWeapon) == "function" then
					clearCachedEntry(fxMod.trackWeapon, weaponModel)
					fxMod.trackWeapon(weaponModel)
				end
				if type(fxMod.trackAura) == "function" then
					clearCachedEntry(fxMod.trackAura, weaponModel)
					fxMod.trackAura(weaponModel)
				end
			end)
		end
	end

	for _, mod in ipairs(UniqueHakuroModules) do
		pcall(function()
			if type(mod.untrackWeapon) == "function" then
				mod.untrackWeapon(weaponModel)
			end
			if skinId == "hakuro" then
				if type(mod.trackWeapon) == "function" then
					clearCachedEntry(mod.trackWeapon, weaponModel)
					mod.trackWeapon(weaponModel)
				elseif type(mod.refresh) == "function" then
					mod.refresh()
				end
			end
		end)
	end
	InternalVfxDepth -= 1

	task.defer(function()
		if not weaponModel or not weaponModel.Parent then return end
		for _, desc in ipairs(weaponModel:GetDescendants()) do
			if desc:IsA("ParticleEmitter") or desc:IsA("Beam") or desc:IsA("Trail") then
				desc.Enabled = true
			elseif desc:IsA("Light") and desc.Parent and desc.Parent.Name ~= "VisualMesh" and desc.Parent.Name ~= "ClientVisualMesh" then
				desc.Enabled = true
			end
		end
	end)
end

local function applySkinToWeapon(weaponModel)
	if not weaponModel then return end
	local wType = detectWeaponType(weaponModel)
	if not wType then return end

	for _, desc in ipairs(weaponModel:GetDescendants()) do
		if CustomInstances[desc] then
			CustomInstances[desc] = nil
			desc:Destroy()
		end
	end

	if wType == "bat" then
		applyBatHitbox(weaponModel)
	end

	local skinId = EquippedSkins[wType] or "default"
	local anchor = weaponModel:FindFirstChild("MeshAnchor")
		or weaponModel:FindFirstChild("Handle")
		or weaponModel:FindFirstChildWhichIsA("BasePart")

	local weaponScale = tonumber(weaponModel:GetAttribute("WeaponScale")) or 1
	local spec = getWeaponSpec(wType, skinId) or {}
	local specScale = tonumber(spec.MeshScale) or 1
	local finalScale = weaponScale * specScale * (ScaleMultiplier[wType] or 1.0)

	if anchor and anchor:IsA("BasePart") then
		ensureWeaponAttachments(anchor, wType, finalScale, FlipState[wType])
	end

	if skinId == "default" then
		for _, desc in ipairs(weaponModel:GetDescendants()) do
			if not CustomInstances[desc] then
				if desc:IsA("Light") then
					desc.Enabled = true
				elseif desc:IsA("BasePart") then
					if desc.Name == "VisualMesh" or desc.Name == "ClientVisualMesh" then
						desc.Transparency = OriginalPartTrans[desc] or 0
						desc.LocalTransparencyModifier = 0
					end
				end
			end
		end
		syncAllWeaponVFX(weaponModel, wType, "default")
		return
	end

	local skinTemplate = getOrBuildSkinModel(wType, skinId)
	if not skinTemplate or not anchor or not anchor:IsA("BasePart") then
		syncAllWeaponVFX(weaponModel, wType, skinId)
		return
	end

	hideDefaultWeaponParts(weaponModel)

	local clone = skinTemplate:Clone()
	local parts = {}
	local looseEffects = {}

	for _, desc in ipairs(clone:GetDescendants()) do
		if desc:IsA("BasePart") then
			table.insert(parts, desc)
		elseif desc:IsA("Attachment") or desc:IsA("ParticleEmitter") or desc:IsA("Beam") or desc:IsA("Trail") or desc:IsA("Light") or desc:IsA("Sound") then
			if not desc:FindFirstAncestorWhichIsA("BasePart") then
				table.insert(looseEffects, desc)
			end
		end
	end

	if #parts == 0 then
		clone:Destroy()
		syncAllWeaponVFX(weaponModel, wType, skinId)
		return
	end

	local mainPart = parts[1]
	local maxVol = 0
	for _, p in ipairs(parts) do
		local vol = p.Size.X * p.Size.Y * p.Size.Z
		if vol > maxVol then
			maxVol = vol
			mainPart = p
		end
	end

	for _, fx in ipairs(looseEffects) do
		fx.Parent = mainPart
	end

	local posOffset = typeof(spec.PosOffset) == "Vector3" and spec.PosOffset or Vector3.zero
	local rotDeg = typeof(spec.RotOffsetDeg) == "Vector3" and spec.RotOffsetDeg or Vector3.zero
	local rotCF = CFrame.fromOrientation(math.rad(rotDeg.X), math.rad(rotDeg.Y), math.rad(rotDeg.Z))
	if FlipState[wType] then
		rotCF = rotCF * CFrame.Angles(math.pi, 0, 0)
	end

	local targetCF = anchor.CFrame * CFrame.new(posOffset) * rotCF
	local mainCF = mainPart.CFrame

	for _, p in ipairs(parts) do
		local origTrans = p.Transparency
		local targetTrans = origTrans < 0.95 and origTrans or 0
		local relCF = mainCF:ToObjectSpace(p.CFrame)
		local scaledRel = CFrame.new(relCF.Position * finalScale) * (relCF - relCF.Position)

		p.Name = "MeshPart"
		CustomInstances[p] = true
		p.Size = clampSize(p.Size * finalScale)

		local sm = p:FindFirstChildWhichIsA("SpecialMesh")
		if sm and sm.MeshType == Enum.MeshType.FileMesh then
			sm.Scale = sm.Scale * finalScale
		end

		for _, sub in ipairs(p:GetDescendants()) do
			CustomInstances[sub] = true
			if sub:IsA("ParticleEmitter") or sub:IsA("Beam") or sub:IsA("Trail") or sub:IsA("Light") then
				sub.Enabled = true
			end
		end

		p.CFrame = targetCF * scaledRel
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.Transparency = targetTrans
		p.LocalTransparencyModifier = 0
		p.Parent = weaponModel

		p:GetPropertyChangedSignal("Transparency"):Connect(function()
			if p.Parent and p.Transparency ~= targetTrans then
				p.Transparency = targetTrans
			end
		end)
		p:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
			if p.Parent and p.LocalTransparencyModifier ~= 0 then
				p.LocalTransparencyModifier = 0
			end
		end)

		task.defer(function()
			if p and p.Parent then
				p.Transparency = targetTrans
				p.LocalTransparencyModifier = 0
			end
		end)

		local weld = Instance.new("WeldConstraint")
		CustomInstances[weld] = true
		weld.Part0 = anchor
		weld.Part1 = p
		weld.Parent = p
	end

	clone:Destroy()
	syncAllWeaponVFX(weaponModel, wType, skinId)
end

local function refreshCharacterWeapons()
	local char = LocalPlayer.Character
	if not char then return end
	for _, child in ipairs(char:GetChildren()) do
		if detectWeaponType(child) then
			applySkinToWeapon(child)
		end
	end
end

-- ============================================================================
-- 11. ปลดล็อกหน้า F5 + KillFeedSkins + เชื่อมต่ออาวุธและท่าฟาด
-- ============================================================================
if SkinData then
	local origIsOwned = SkinData.isSkinOwned
	SkinData.isSkinOwned = function(player, weaponId, skinId)
		if player == LocalPlayer then return true end
		return origIsOwned(player, weaponId, skinId)
	end

	local origGetVisible = SkinData.getVisibleSkins
	SkinData.getVisibleSkins = function(player, weaponObj)
		if player == LocalPlayer and type(weaponObj) == "table" and type(weaponObj.skins) == "table" then
			return weaponObj.skins
		end
		return origGetVisible(player, weaponObj)
	end

	local origGetEquipped = SkinData.getEquippedSkin
	SkinData.getEquippedSkin = function(player, weaponId)
		if player == LocalPlayer then return EquippedSkins[weaponId] or "default" end
		return origGetEquipped(player, weaponId)
	end

	local origEquip = SkinData.equipSkin
	SkinData.equipSkin = function(player, weaponId, skinId)
		if player == LocalPlayer then
			EquippedSkins[weaponId] = skinId
			refreshCharacterWeapons()
			if updateUIState then updateUIState() end
			task.defer(function()
				pcall(function() GuiService.SelectedObject = nil end)
			end)
			return true
		end
		return origEquip(player, weaponId, skinId)
	end
end

if WeaponSkins then
	if type(WeaponSkins.isOwnedFromPlayer) == "function" then
		local origWsOwned = WeaponSkins.isOwnedFromPlayer
		WeaponSkins.isOwnedFromPlayer = function(player, weaponId, skinId)
			if player == LocalPlayer then return true end
			return origWsOwned(player, weaponId, skinId)
		end
	end
	if type(WeaponSkins.getEquippedSkin) == "function" then
		local origWsEquip = WeaponSkins.getEquippedSkin
		WeaponSkins.getEquippedSkin = function(player, weaponId)
			if player == LocalPlayer then return EquippedSkins[weaponId] or "default" end
			return origWsEquip(player, weaponId)
		end
	end
end

if KillFeedSkins then
	for k, fn in pairs(KillFeedSkins) do
		if type(fn) == "function" then
			local low = tostring(k):lower()
			if low:find("get") or low:find("resolve") or low:find("skin") then
				KillFeedSkins[k] = function(arg1, arg2, ...)
					local sid = EquippedSkins[getActiveWeaponType()]
					if sid and sid ~= "default" then
						if isLocalPlayerIdentity(arg1) or isLocalPlayerIdentity(arg2) then
							local res = fn(arg1, sid, ...)
							if res ~= nil then return res end
						end
					end
					return fn(arg1, arg2, ...)
				end
			end
		end
	end
end

pcall(function()
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		if GuiService.SelectedObject ~= nil and not UserInputService:GetFocusedTextBox() then
			task.defer(function()
				pcall(function() GuiService.SelectedObject = nil end)
			end)
		end
	end)
end)

local function hasExactF5Reference(fn, depth)
	if type(fn) ~= "function" or _iscclosure(fn) or (depth or 0) > 1 then
		return false
	end
	local foundF5 = false
	if _getupvalues then
		local ok, uvs = pcall(_getupvalues, fn)
		if ok and type(uvs) == "table" then
			for _, uv in pairs(uvs) do
				if uv == Enum.KeyCode.F5 then
					foundF5 = true
				elseif type(uv) == "function" and hasExactF5Reference(uv, (depth or 0) + 1) then
					foundF5 = true
				end
			end
		end
	end
	if _getconstants then
		local ok, consts = pcall(_getconstants, fn)
		if ok and type(consts) == "table" then
			for _, c in pairs(consts) do
				if c == "RightControl" or c == "HideHUD" or c == "HideAll" then
					return false
				end
				if c == "F5" then
					foundF5 = true
				end
			end
		end
	end
	return foundF5
end

local HookedF5Conns = setmetatable({}, { __mode = "k" })
local function hookGameF5InputConnections()
	if not _getconnections or not _hookfunction then return end
	pcall(function()
		for _, conn in ipairs(_getconnections(UserInputService.InputBegan)) do
			local fn = conn.Function
			if fn and not _iscclosure(fn) and not HookedF5Conns[fn] and hasExactF5Reference(fn, 0) then
				HookedF5Conns[fn] = true
				local origFn
				origFn = _hookfunction(fn, _newcclosure(function(input, gp)
					if typeof(input) == "Instance" and input.KeyCode == Enum.KeyCode.F5 and not UserInputService:GetFocusedTextBox() then
						pcall(function() GuiService.SelectedObject = nil end)
						triggerF5BypassWindow(0.45)
						local ok, r1, r2 = pcall(origFn, input, false)
						if ok then return r1, r2 end
						return
					end
					return origFn(input, gp)
				end))
			end
		end
	end)
end

hookGameF5InputConnections()
task.delay(1.5, hookGameF5InputConnections)

local function watchWeaponInstance(weaponModel)
	local wType = detectWeaponType(weaponModel)
	if not wType then return end

	weaponModel.DescendantAdded:Connect(function(desc)
		if EquippedSkins[wType] == "default" then return end
		if CustomInstances[desc] then return end
		task.defer(function()
			if not weaponModel or not weaponModel.Parent then return end
			if EquippedSkins[wType] == "default" then return end
			hideDefaultWeaponParts(weaponModel)
			for _, p in ipairs(weaponModel:GetChildren()) do
				if CustomInstances[p] and p:IsA("BasePart") and p.Transparency < 1 then
					p.Transparency = 0
					p.LocalTransparencyModifier = 0
				end
			end
		end)
	end)

	local anchor = weaponModel:FindFirstChild("MeshAnchor") or weaponModel:FindFirstChildWhichIsA("BasePart")
	if anchor and anchor:IsA("BasePart") then
		anchor.Touched:Connect(function(hit)
			local myChar = LocalPlayer.Character
			if not myChar or not weaponModel:IsDescendantOf(myChar) then return end
			if (os.clock() - LastSwingTime) > 0.48 then return end
			local model = hit and hit:FindFirstAncestorOfClass("Model")
			if not model or model == myChar then return end
			local hum = model:FindFirstChildOfClass("Humanoid")
			if not hum then return end
			recordAttackedTarget(model)
			if hum.Health <= 0 then
				triggerKillVFX(hit.Position, wType, model)
			elseif not DeathHitVfxConfig.DisableHitVfxOnAlive then
				triggerHitVFX(hit.Position, wType, model)
			end
		end)
	end

	task.wait(0.12)
	applySkinToWeapon(weaponModel)
end

local function hookChar(char)
	if not char then return end
	char.ChildAdded:Connect(function(child)
		if detectWeaponType(child) then
			watchWeaponInstance(child)
		end
	end)
	for _, child in ipairs(char:GetChildren()) do
		if detectWeaponType(child) then
			task.spawn(watchWeaponInstance, child)
		end
	end

	local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	if hum then
		local animator = hum:FindFirstChildOfClass("Animator") or hum
		animator.AnimationPlayed:Connect(function(track)
			if char ~= LocalPlayer.Character then return end
			local wType = getHeldWeaponType()
			if not wType then return end

			local animName = (track.Animation and track.Animation.Name or ""):lower()
			if animName:find("idle") or animName:find("walk") or animName:find("run") or animName:find("jump") or animName:find("fall") or animName:find("equip") then
				return
			end

			if wType == "bat" and BatCombatConfig.SwingSpeed > 1.0 then
				pcall(function()
					track:AdjustSpeed(BatCombatConfig.SwingSpeed)
				end)
			end

			triggerSwingVFX(wType)
		end)
	end
end

if LocalPlayer.Character then
	hookChar(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(hookChar)

local function runVfxTest()
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local wType = getActiveWeaponType()
		local dummy = Instance.new("Model")
		local dummyPart = Instance.new("Part")
		dummyPart.Name = "HumanoidRootPart"
		dummyPart.Anchored = true
		dummyPart.CanCollide = false
		dummyPart.Transparency = 1
		dummyPart.CFrame = hrp.CFrame * CFrame.new(0, 0, -5)
		dummyPart.Parent = dummy
		dummy.Parent = workspace
		Debris:AddItem(dummy, 2)

		triggerSwingVFX(wType)
		task.delay(0.18, function()
			triggerKillVFX(dummyPart.Position, wType, dummy)
		end)
	end
	notify("VFX Test [F10]", "เทสเอฟเฟกต์เซิร์ฟเวอร์เรียบร้อย (ไม่มีกรอบจอ)!")
end

-- ============================================================================
-- 12. คีย์ลัดควบคุมทั้งหมด (F2-F10)
-- ============================================================================
local OrderIdx = { bat = 1, knife = 1 }
local HitboxSteps = { 1.0, 1.45, 1.8, 2.2 }
local HitboxStepIdx = 2
local SpeedSteps = { 1.0, 1.25, 1.45 }
local SpeedStepIdx = 2

UserInputService.InputBegan:Connect(function(input, gp)
	if input.KeyCode == Enum.KeyCode.F5 then
		if not UserInputService:GetFocusedTextBox() then
			triggerF5BypassWindow(0.45)
		end
		return
	end

	if gp then return end
	if input.KeyCode == Enum.KeyCode.F2 then
		BatCombatConfig.SoftLockEnabled = not BatCombatConfig.SoftLockEnabled
		if updateUIState then updateUIState() end
		notify("ล็อกเป้าไม้ตี [F2]", BatCombatConfig.SoftLockEnabled and "เปิด (หันเข้าเป้าอัตโนมัติ)" or "ปิด")
	elseif input.KeyCode == Enum.KeyCode.F3 then
		HitboxStepIdx = (HitboxStepIdx % #HitboxSteps) + 1
		BatCombatConfig.HitboxMultiplier = HitboxSteps[HitboxStepIdx]
		refreshCharacterWeapons()
		if updateUIState then updateUIState() end
		notify("Hitbox ไม้ตี [F3]", "ระยะปะทะ x" .. tostring(BatCombatConfig.HitboxMultiplier))
	elseif input.KeyCode == Enum.KeyCode.F4 then
		SpeedStepIdx = (SpeedStepIdx % #SpeedSteps) + 1
		BatCombatConfig.SwingSpeed = SpeedSteps[SpeedStepIdx]
		if updateUIState then updateUIState() end
		notify("ความเร็วฟาดไม้ [F4]", "สปีดฟาด x" .. tostring(BatCombatConfig.SwingSpeed))
	elseif input.KeyCode == Enum.KeyCode.F6 then
		local list = WeaponOrders.bat
		OrderIdx.bat = (OrderIdx.bat % #list) + 1
		local sid = list[OrderIdx.bat]
		EquippedSkins.bat = sid
		refreshCharacterWeapons()
		if updateUIState then updateUIState() end
		notify("สกินไม้พลู", getSkinDisplayName("bat", sid))
	elseif input.KeyCode == Enum.KeyCode.F7 then
		local list = WeaponOrders.knife
		OrderIdx.knife = (OrderIdx.knife % #list) + 1
		local sid = list[OrderIdx.knife]
		EquippedSkins.knife = sid
		refreshCharacterWeapons()
		if updateUIState then updateUIState() end
		notify("สกินปากฉลาม", getSkinDisplayName("knife", sid))
	elseif input.KeyCode == Enum.KeyCode.F8 then
		FlipState.bat = not FlipState.bat
		FlipState.knife = not FlipState.knife
		refreshCharacterWeapons()
		if updateUIState then updateUIState() end
		notify("กลับด้านอาวุธ", FlipState.bat and "หมุน 180° แล้ว" or "กลับเป็นปกติ")
	elseif input.KeyCode == Enum.KeyCode.F9 then
		ScaleMultiplier.bat = ScaleMultiplier.bat >= 1.4 and 0.8 or (math.floor((ScaleMultiplier.bat + 0.2) * 10 + 0.5) / 10)
		ScaleMultiplier.knife = ScaleMultiplier.bat
		refreshCharacterWeapons()
		if updateUIState then updateUIState() end
		notify("ปรับขนาดอาวุธ", "ขนาด x" .. tostring(ScaleMultiplier.bat))
	elseif input.KeyCode == Enum.KeyCode.F10 then
		runVfxTest()
	end
end)

-- ============================================================================
-- 13. ระบบ UI พร้อมปุ่มเปิด/ปิด (Draggable + รองรับทั้ง PC และมือถือ)
-- ============================================================================
local function createCustomControlUI()
	local guiParent = nil
	if type(gethui) == "function" then
		pcall(function() guiParent = gethui() end)
	end
	if not guiParent then
		pcall(function()
			local _ = CoreGui.Name
			guiParent = CoreGui
		end)
	end
	if not guiParent then
		guiParent = LocalPlayer:WaitForChild("PlayerGui")
	end

	local oldGui = guiParent:FindFirstChild("SaimaiCustomMenuHUD")
	if oldGui then
		oldGui:Destroy()
	end

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "SaimaiCustomMenuHUD"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.DisplayOrder = 999
	CustomInstances[ScreenGui] = true

	local uiScale = Instance.new("UIScale")
	uiScale.Parent = ScreenGui
	local function updateViewportScale()
		local cam = workspace.CurrentCamera
		if cam then
			local vp = cam.ViewportSize
			if vp.Y > 0 and vp.Y < 500 then
				uiScale.Scale = math.clamp(vp.Y / 500, 0.72, 1)
			else
				uiScale.Scale = 1
			end
		end
	end
	updateViewportScale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateViewportScale)
	end

	local Theme = {
		BgMain = Color3.fromRGB(18, 20, 28),
		BgCard = Color3.fromRGB(26, 29, 40),
		BgDark = Color3.fromRGB(13, 15, 21),
		Accent = Color3.fromRGB(124, 92, 255),
		AccentSoft = Color3.fromRGB(54, 43, 102),
		Green = Color3.fromRGB(46, 204, 113),
		GreenDark = Color3.fromRGB(28, 95, 62),
		Red = Color3.fromRGB(235, 87, 87),
		RedDark = Color3.fromRGB(95, 36, 42),
		TextMain = Color3.fromRGB(242, 244, 250),
		TextSub = Color3.fromRGB(156, 163, 184),
		Border = Color3.fromRGB(52, 58, 80),
	}

	local function addCorner(inst, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius or 8)
		c.Parent = inst
		return c
	end

	local function addStroke(inst, color, thickness)
		local s = Instance.new("UIStroke")
		s.Color = color or Theme.Border
		s.Thickness = thickness or 1
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = inst
		return s
	end

	local ToggleBtn = Instance.new("TextButton")
	ToggleBtn.Name = "ToggleMenuButton"
	ToggleBtn.Size = UDim2.new(0, 132, 0, 38)
	ToggleBtn.Position = UDim2.new(0, 16, 0, 115)
	ToggleBtn.BackgroundColor3 = Theme.BgMain
	ToggleBtn.Text = ""
	ToggleBtn.AutoButtonColor = false
	ToggleBtn.Active = true
	ToggleBtn.Parent = ScreenGui
	addCorner(ToggleBtn, 10)
	local toggleStroke = addStroke(ToggleBtn, Theme.Accent, 1.5)

	local StatusDot = Instance.new("Frame")
	StatusDot.Size = UDim2.new(0, 10, 0, 10)
	StatusDot.Position = UDim2.new(0, 12, 0.5, -5)
	StatusDot.BackgroundColor3 = Theme.Green
	StatusDot.BorderSizePixel = 0
	StatusDot.Parent = ToggleBtn
	addCorner(StatusDot, 99)

	local ToggleLabel = Instance.new("TextLabel")
	ToggleLabel.Size = UDim2.new(1, -30, 1, 0)
	ToggleLabel.Position = UDim2.new(0, 28, 0, 0)
	ToggleLabel.BackgroundTransparency = 1
	ToggleLabel.Font = Enum.Font.GothamBold
	ToggleLabel.TextSize = 13
	ToggleLabel.TextColor3 = Theme.TextMain
	ToggleLabel.TextXAlignment = Enum.TextXAlignment.Left
	ToggleLabel.Text = "ปิดเมนู UI"
	ToggleLabel.Parent = ToggleBtn

	local MainFrame = Instance.new("Frame")
	MainFrame.Name = "MainControlFrame"
	MainFrame.Size = UDim2.new(0, 340, 0, 415)
	MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	MainFrame.BackgroundColor3 = Theme.BgMain
	MainFrame.BorderSizePixel = 0
	MainFrame.Active = true
	MainFrame.Visible = true
	MainFrame.Parent = ScreenGui
	addCorner(MainFrame, 12)
	addStroke(MainFrame, Theme.Border, 1.5)

	local Header = Instance.new("Frame")
	Header.Name = "Header"
	Header.Size = UDim2.new(1, 0, 0, 46)
	Header.BackgroundColor3 = Theme.BgDark
	Header.BorderSizePixel = 0
	Header.Active = true
	Header.Parent = MainFrame
	addCorner(Header, 12)

	local HeaderMask = Instance.new("Frame")
	HeaderMask.Size = UDim2.new(1, 0, 0, 12)
	HeaderMask.Position = UDim2.new(0, 0, 1, -12)
	HeaderMask.BackgroundColor3 = Theme.BgDark
	HeaderMask.BorderSizePixel = 0
	HeaderMask.Parent = Header

	local TitleLbl = Instance.new("TextLabel")
	TitleLbl.Size = UDim2.new(1, -54, 0, 22)
	TitleLbl.Position = UDim2.new(0, 14, 0, 5)
	TitleLbl.BackgroundTransparency = 1
	TitleLbl.Font = Enum.Font.GothamBold
	TitleLbl.TextSize = 14
	TitleLbl.TextColor3 = Theme.TextMain
	TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	TitleLbl.Text = "SAIMAI TOWN FULL VFX"
	TitleLbl.Parent = Header

	local SubTitleLbl = Instance.new("TextLabel")
	SubTitleLbl.Size = UDim2.new(1, -54, 0, 16)
	SubTitleLbl.Position = UDim2.new(0, 14, 0, 25)
	SubTitleLbl.BackgroundTransparency = 1
	SubTitleLbl.Font = Enum.Font.Gotham
	SubTitleLbl.TextSize = 11
	SubTitleLbl.TextColor3 = Theme.TextSub
	SubTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	SubTitleLbl.Text = "ดึงเอฟเฟกต์เซิร์ฟครบ • ปิดกรอบจอ"
	SubTitleLbl.Parent = Header

	local CloseBtn = Instance.new("TextButton")
	CloseBtn.Size = UDim2.new(0, 30, 0, 30)
	CloseBtn.Position = UDim2.new(1, -38, 0.5, -15)
	CloseBtn.BackgroundColor3 = Theme.BgCard
	CloseBtn.Font = Enum.Font.GothamBold
	CloseBtn.TextSize = 14
	CloseBtn.TextColor3 = Theme.TextSub
	CloseBtn.Text = "✕"
	CloseBtn.AutoButtonColor = false
	CloseBtn.Parent = Header
	addCorner(CloseBtn, 8)

	local function setMenuVisible(visible)
		MainFrame.Visible = visible
		if visible then
			ToggleLabel.Text = "ปิดเมนู UI"
			StatusDot.BackgroundColor3 = Theme.Green
			toggleStroke.Color = Theme.Accent
		else
			ToggleLabel.Text = "เปิดเมนู UI"
			StatusDot.BackgroundColor3 = Theme.TextSub
			toggleStroke.Color = Theme.Border
		end
	end

	CloseBtn.MouseButton1Click:Connect(function()
		setMenuVisible(false)
	end)

	local function makeDraggable(dragHandle, targetFrame, onClickCallback)
		local dragging = false
		local dragInput = nil
		local startPos = nil
		local startFramePos = nil
		local movedDistance = 0

		dragHandle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragInput = input
				startPos = input.Position
				startFramePos = targetFrame.Position
				movedDistance = 0
			end
		end)

		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
				local delta = input.Position - startPos
				movedDistance = delta.Magnitude
				targetFrame.Position = UDim2.new(
					startFramePos.X.Scale,
					startFramePos.X.Offset + delta.X,
					startFramePos.Y.Scale,
					startFramePos.Y.Offset + delta.Y
				)
			end
		end)

		UserInputService.InputEnded:Connect(function(input)
			if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				dragInput = nil
				if onClickCallback and movedDistance < 6 then
					onClickCallback()
				end
			end
		end)
	end

	makeDraggable(Header, MainFrame, nil)
	makeDraggable(ToggleBtn, ToggleBtn, function()
		setMenuVisible(not MainFrame.Visible)
	end)

	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then return end
		if input.KeyCode == Enum.KeyCode.RightShift then
			setMenuVisible(not MainFrame.Visible)
		end
	end)

	local TabBar = Instance.new("Frame")
	TabBar.Size = UDim2.new(1, -24, 0, 34)
	TabBar.Position = UDim2.new(0, 12, 0, 54)
	TabBar.BackgroundColor3 = Theme.BgDark
	TabBar.BorderSizePixel = 0
	TabBar.Parent = MainFrame
	addCorner(TabBar, 8)

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tabLayout.Padding = UDim.new(0, 4)
	tabLayout.Parent = TabBar

	local ContentHolder = Instance.new("Frame")
	ContentHolder.Size = UDim2.new(1, -24, 1, -100)
	ContentHolder.Position = UDim2.new(0, 12, 0, 94)
	ContentHolder.BackgroundTransparency = 1
	ContentHolder.Parent = MainFrame

	local tabs = {}
	local function createTab(name, title)
		local btn = Instance.new("TextButton")
		btn.Name = name .. "TabBtn"
		btn.Size = UDim2.new(0.32, 0, 1, -6)
		btn.BackgroundColor3 = Theme.BgDark
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.TextColor3 = Theme.TextSub
		btn.Text = title
		btn.AutoButtonColor = false
		btn.Parent = TabBar
		addCorner(btn, 6)

		local page = Instance.new("ScrollingFrame")
		page.Name = name .. "Page"
		page.Size = UDim2.new(1, 0, 1, 0)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 3
		page.ScrollBarImageColor3 = Theme.Accent
		page.CanvasSize = UDim2.new(0, 0, 0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.Visible = false
		page.Parent = ContentHolder

		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 8)
		layout.Parent = page

		local pad = Instance.new("UIPadding")
		pad.PaddingBottom = UDim.new(0, 6)
		pad.Parent = page

		local entry = { btn = btn, page = page }
		table.insert(tabs, entry)

		btn.MouseButton1Click:Connect(function()
			for _, t in ipairs(tabs) do
				local active = (t == entry)
				t.page.Visible = active
				t.btn.BackgroundColor3 = active and Theme.Accent or Theme.BgDark
				t.btn.TextColor3 = active and Theme.TextMain or Theme.TextSub
			end
		end)

		return page, btn
	end

	local CombatPage, CombatTabBtn = createTab("Combat", "⚔️ ต่อสู้")
	local SkinsPage = createTab("Skins", "🎨 สกิน")
	local VfxPage = createTab("Vfx", "✨ เอฟเฟกต์")

	CombatPage.Visible = true
	CombatTabBtn.BackgroundColor3 = Theme.Accent
	CombatTabBtn.TextColor3 = Theme.TextMain

	local function createCard(parent, height)
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, height or 52)
		card.BackgroundColor3 = Theme.BgCard
		card.BorderSizePixel = 0
		card.Parent = parent
		addCorner(card, 9)
		addStroke(card, Theme.Border, 1)
		return card
	end

	local function createToggleRow(parent, title, subtitle, getState, onToggle)
		local card = createCard(parent, 54)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -96, 0, 20)
		lbl.Position = UDim2.new(0, 12, 0, 8)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 13
		lbl.TextColor3 = Theme.TextMain
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = title
		lbl.Parent = card

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -96, 0, 16)
		sub.Position = UDim2.new(0, 12, 0, 29)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 11
		sub.TextColor3 = Theme.TextSub
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Text = subtitle
		sub.Parent = card

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 74, 0, 30)
		btn.Position = UDim2.new(1, -84, 0.5, -15)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.AutoButtonColor = false
		btn.Parent = card
		addCorner(btn, 7)

		local function refresh()
			local on = getState()
			btn.Text = on and "เปิด" or "ปิด"
			btn.BackgroundColor3 = on and Theme.GreenDark or Theme.RedDark
			btn.TextColor3 = on and Theme.Green or Theme.Red
		end

		btn.MouseButton1Click:Connect(function()
			onToggle()
			if updateUIState then updateUIState() end
		end)

		refresh()
		return refresh
	end

	local function createPillSelector(parent, title, subtitle, options, getCurrent, onSelect)
		local card = createCard(parent, 74)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -24, 0, 18)
		lbl.Position = UDim2.new(0, 12, 0, 7)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 13
		lbl.TextColor3 = Theme.TextMain
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = title
		lbl.Parent = card

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -24, 0, 14)
		sub.Position = UDim2.new(0, 12, 0, 24)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 10
		sub.TextColor3 = Theme.TextSub
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Text = subtitle
		sub.Parent = card

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -24, 0, 26)
		row.Position = UDim2.new(0, 12, 0, 42)
		row.BackgroundTransparency = 1
		row.Parent = card

		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(1 / #options, -4, 1, 0)
		grid.CellPadding = UDim2.new(0, 5, 0, 0)
		grid.Parent = row

		local pillButtons = {}
		for _, opt in ipairs(options) do
			local pBtn = Instance.new("TextButton")
			pBtn.BackgroundColor3 = Theme.BgDark
			pBtn.Font = Enum.Font.GothamBold
			pBtn.TextSize = 11
			pBtn.TextColor3 = Theme.TextSub
			pBtn.Text = opt.label
			pBtn.AutoButtonColor = false
			pBtn.Parent = row
			addCorner(pBtn, 6)

			pBtn.MouseButton1Click:Connect(function()
				onSelect(opt.value)
				if updateUIState then updateUIState() end
			end)

			table.insert(pillButtons, { btn = pBtn, val = opt.value })
		end

		local function refresh()
			local cur = getCurrent()
			for _, item in ipairs(pillButtons) do
				local active = math.abs(item.val - cur) < 0.01
				item.btn.BackgroundColor3 = active and Theme.Accent or Theme.BgDark
				item.btn.TextColor3 = active and Theme.TextMain or Theme.TextSub
			end
		end

		refresh()
		return refresh
	end

	-- แท็บ 1: ต่อสู้
	local refreshSoftLock = createToggleRow(
		CombatPage,
		"ล็อกเป้าไม้ตีอัตโนมัติ [F2]",
		"หันตัวเข้าหาศัตรูใกล้สุดตอนกดฟาด",
		function() return BatCombatConfig.SoftLockEnabled end,
		function()
			BatCombatConfig.SoftLockEnabled = not BatCombatConfig.SoftLockEnabled
		end
	)

	local refreshLockRange = createPillSelector(
		CombatPage,
		"ระยะล็อกเป้าอัตโนมัติ (Studs)",
		"กำหนดรัศมีค้นหาศัตรูรอบตัว",
		{
			{ label = "8m", value = 8.0 },
			{ label = "12m", value = 12.0 },
			{ label = "15m", value = 15.0 },
			{ label = "18m", value = 18.0 },
		},
		function() return BatCombatConfig.SoftLockRange end,
		function(val)
			BatCombatConfig.SoftLockRange = val
		end
	)

	local refreshHitbox = createPillSelector(
		CombatPage,
		"ขยาย Hitbox ไม้ตี [F3]",
		"เพิ่มระยะปะทะด้วย Part ล่องหน (ปลอดภัย)",
		{
			{ label = "1.0x", value = 1.0 },
			{ label = "1.45x", value = 1.45 },
			{ label = "1.8x", value = 1.8 },
			{ label = "2.2x", value = 2.2 },
		},
		function() return BatCombatConfig.HitboxMultiplier end,
		function(val)
			BatCombatConfig.HitboxMultiplier = val
			for idx, v in ipairs(HitboxSteps) do
				if math.abs(v - val) < 0.01 then HitboxStepIdx = idx break end
			end
			refreshCharacterWeapons()
		end
	)

	local refreshSpeed = createPillSelector(
		CombatPage,
		"ความเร็วฟาดไม้ [F4]",
		"ปรับสปีดแอนิเมชันตอนเหวี่ยงไม้ตี",
		{
			{ label = "1.0x (ปกติ)", value = 1.0 },
			{ label = "1.25x", value = 1.25 },
			{ label = "1.45x (ไว)", value = 1.45 },
		},
		function() return BatCombatConfig.SwingSpeed end,
		function(val)
			BatCombatConfig.SwingSpeed = val
			for idx, v in ipairs(SpeedSteps) do
				if math.abs(v - val) < 0.01 then SpeedStepIdx = idx break end
			end
		end
	)

	-- แท็บ 2: สกิน
	local function createWeaponSkinSelector(parent, wType, title, hotkeyTag)
		local list = WeaponOrders[wType] or { "default" }
		local rows = math.ceil(#list / 2)
		local cardHeight = 64 + (rows * 30)
		local card = createCard(parent, cardHeight)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -24, 0, 18)
		lbl.Position = UDim2.new(0, 12, 0, 7)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 13
		lbl.TextColor3 = Theme.TextMain
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = title .. " " .. hotkeyTag
		lbl.Parent = card

		local navBar = Instance.new("Frame")
		navBar.Size = UDim2.new(1, -24, 0, 28)
		navBar.Position = UDim2.new(0, 12, 0, 28)
		navBar.BackgroundColor3 = Theme.BgDark
		navBar.Parent = card
		addCorner(navBar, 6)

		local prevBtn = Instance.new("TextButton")
		prevBtn.Size = UDim2.new(0, 32, 1, 0)
		prevBtn.BackgroundTransparency = 1
		prevBtn.Font = Enum.Font.GothamBold
		prevBtn.TextSize = 14
		prevBtn.TextColor3 = Theme.TextMain
		prevBtn.Text = "◀"
		prevBtn.Parent = navBar

		local nextBtn = Instance.new("TextButton")
		nextBtn.Size = UDim2.new(0, 32, 1, 0)
		nextBtn.Position = UDim2.new(1, -32, 0, 0)
		nextBtn.BackgroundTransparency = 1
		nextBtn.Font = Enum.Font.GothamBold
		nextBtn.TextSize = 14
		nextBtn.TextColor3 = Theme.TextMain
		nextBtn.Text = "▶"
		nextBtn.Parent = navBar

		local curSkinLbl = Instance.new("TextLabel")
		curSkinLbl.Size = UDim2.new(1, -68, 1, 0)
		curSkinLbl.Position = UDim2.new(0, 34, 0, 0)
		curSkinLbl.BackgroundTransparency = 1
		curSkinLbl.Font = Enum.Font.GothamBold
		curSkinLbl.TextSize = 12
		curSkinLbl.TextColor3 = Theme.Accent
		curSkinLbl.Text = getSkinDisplayName(wType, EquippedSkins[wType])
		curSkinLbl.Parent = navBar

		local gridHolder = Instance.new("Frame")
		gridHolder.Size = UDim2.new(1, -24, 0, rows * 30)
		gridHolder.Position = UDim2.new(0, 12, 0, 62)
		gridHolder.BackgroundTransparency = 1
		gridHolder.Parent = card

		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(0.5, -3, 0, 25)
		grid.CellPadding = UDim2.new(0, 6, 0, 4)
		grid.Parent = gridHolder

		local skinButtons = {}
		local function equipByIndex(idx)
			OrderIdx[wType] = idx
			local sid = list[idx]
			EquippedSkins[wType] = sid
			refreshCharacterWeapons()
			if updateUIState then updateUIState() end
		end

		prevBtn.MouseButton1Click:Connect(function()
			local curIdx = 1
			for i, s in ipairs(list) do
				if s == EquippedSkins[wType] then curIdx = i break end
			end
			local prevIdx = ((curIdx - 2) % #list) + 1
			equipByIndex(prevIdx)
		end)

		nextBtn.MouseButton1Click:Connect(function()
			local curIdx = 1
			for i, s in ipairs(list) do
				if s == EquippedSkins[wType] then curIdx = i break end
			end
			local nextIdx = (curIdx % #list) + 1
			equipByIndex(nextIdx)
		end)

		for idx, sid in ipairs(list) do
			local sBtn = Instance.new("TextButton")
			sBtn.BackgroundColor3 = Theme.BgDark
			sBtn.Font = Enum.Font.Gotham
			sBtn.TextSize = 11
			sBtn.TextColor3 = Theme.TextSub
			sBtn.Text = getSkinDisplayName(wType, sid)
			sBtn.TextTruncate = Enum.TextTruncate.AtEnd
			sBtn.AutoButtonColor = false
			sBtn.Parent = gridHolder
			addCorner(sBtn, 5)

			sBtn.MouseButton1Click:Connect(function()
				equipByIndex(idx)
			end)

			table.insert(skinButtons, { btn = sBtn, sid = sid })
		end

		return function()
			local cur = EquippedSkins[wType] or "default"
			curSkinLbl.Text = getSkinDisplayName(wType, cur)
			for _, item in ipairs(skinButtons) do
				local active = (item.sid == cur)
				item.btn.BackgroundColor3 = active and Theme.AccentSoft or Theme.BgDark
				item.btn.TextColor3 = active and Theme.TextMain or Theme.TextSub
				item.btn.Font = active and Enum.Font.GothamBold or Enum.Font.Gotham
			end
		end
	end

	local refreshBatSkin = createWeaponSkinSelector(SkinsPage, "bat", "สกินไม้พลู (Bat)", "[F6]")
	local refreshKnifeSkin = createWeaponSkinSelector(SkinsPage, "knife", "สกินปากฉลาม (Knife)", "[F7]")

	local refreshFlip = createToggleRow(
		SkinsPage,
		"กลับด้านอาวุธ 180° [F8]",
		"หมุนหัว-ท้ายของโมเดลอาวุธที่ถืออยู่",
		function() return FlipState.bat end,
		function()
			FlipState.bat = not FlipState.bat
			FlipState.knife = FlipState.bat
			refreshCharacterWeapons()
		end
	)

	local refreshScale = createPillSelector(
		SkinsPage,
		"ขนาดโมเดลอาวุธ [F9]",
		"ปรับความใหญ่ของสกิน 3D (Visual เท่านั้น)",
		{
			{ label = "0.8x", value = 0.8 },
			{ label = "1.0x", value = 1.0 },
			{ label = "1.2x", value = 1.2 },
			{ label = "1.4x", value = 1.4 },
		},
		function() return ScaleMultiplier.bat end,
		function(val)
			ScaleMultiplier.bat = val
			ScaleMultiplier.knife = val
			refreshCharacterWeapons()
		end
	)

	-- แท็บ 3: เอฟเฟกต์ & เครื่องมือ
	local refreshFullKillVfx = createToggleRow(
		VfxPage,
		"ดึงเอฟเฟกต์ Kill เซิร์ฟเต็มรูปแบบ",
		"ใช้พาร์ติเคิล + เสียงจริงของสกิน (ไม่เอากรอบจอ)",
		function() return DeathHitVfxConfig.UseFullServerKillVfx end,
		function()
			DeathHitVfxConfig.UseFullServerKillVfx = not DeathHitVfxConfig.UseFullServerKillVfx
		end
	)

	local refreshDisableAliveVfx = createToggleRow(
		VfxPage,
		"ปิด Hit VFX ตอนยังไม่ตาย",
		"ซ่อนเอฟเฟกต์สกินระหว่างตีปกติ",
		function() return DeathHitVfxConfig.DisableHitVfxOnAlive end,
		function()
			DeathHitVfxConfig.DisableHitVfxOnAlive = not DeathHitVfxConfig.DisableHitVfxOnAlive
		end
	)

	local refreshKeepFinisher = createToggleRow(
		VfxPage,
		"เล่นโซ่ 3D & เสียง Finisher",
		"เปิดใช้เอฟเฟกต์โซ่ CursedChain และเสียงสังหาร",
		function() return DeathHitVfxConfig.KeepKillFinisher end,
		function()
			DeathHitVfxConfig.KeepKillFinisher = not DeathHitVfxConfig.KeepKillFinisher
		end
	)

	local TestVfxBtn = Instance.new("TextButton")
	TestVfxBtn.Size = UDim2.new(1, 0, 0, 38)
	TestVfxBtn.BackgroundColor3 = Theme.Accent
	TestVfxBtn.Font = Enum.Font.GothamBold
	TestVfxBtn.TextSize = 13
	TestVfxBtn.TextColor3 = Theme.TextMain
	TestVfxBtn.Text = "⚡ ทดสอบเอฟเฟกต์เซิร์ฟเวอร์ [F10]"
	TestVfxBtn.AutoButtonColor = false
	TestVfxBtn.Parent = VfxPage
	addCorner(TestVfxBtn, 8)
	TestVfxBtn.MouseButton1Click:Connect(function()
		runVfxTest()
	end)

	local RefreshWeaponBtn = Instance.new("TextButton")
	RefreshWeaponBtn.Size = UDim2.new(1, 0, 0, 36)
	RefreshWeaponBtn.BackgroundColor3 = Theme.BgCard
	RefreshWeaponBtn.Font = Enum.Font.GothamBold
	RefreshWeaponBtn.TextSize = 12
	RefreshWeaponBtn.TextColor3 = Theme.TextMain
	RefreshWeaponBtn.Text = "🔄 รีเฟรชโมเดลอาวุธและ Hitbox"
	RefreshWeaponBtn.AutoButtonColor = false
	RefreshWeaponBtn.Parent = VfxPage
	addCorner(RefreshWeaponBtn, 8)
	addStroke(RefreshWeaponBtn, Theme.Border, 1)
	RefreshWeaponBtn.MouseButton1Click:Connect(function()
		refreshCharacterWeapons()
		notify("รีเฟรชอาวุธ", "อัปเดตโมเดลสกินและ Hitbox เรียบร้อย")
	end)

	updateUIState = function()
		pcall(function()
			refreshSoftLock()
			refreshLockRange()
			refreshHitbox()
			refreshSpeed()
			refreshBatSkin()
			refreshKnifeSkin()
			refreshFlip()
			refreshScale()
			refreshFullKillVfx()
			refreshDisableAliveVfx()
			refreshKeepFinisher()
		end)
	end

	ScreenGui.Parent = guiParent
end

pcall(createCustomControlUI)
notify("Saimai Full VFX พร้อมใช้งาน", "ดึงเอฟเฟกต์เซิร์ฟครบ • ปิดกรอบจอเรียบร้อย")
