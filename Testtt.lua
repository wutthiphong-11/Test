-- STAR HUB | Fixed Combat (ระบบฉีด Inject ไม่แลค - ไม้พลู & มีดปากฉลาม), 3D Skin, Full VFX, Strict KillFeed & ShadowChain Finisher
-- [UPDATED]: แก้บั๊ก ChainRig BulkMoveTo, รองรับชื่อย่อ (...) ใน KillFeed และเปลี่ยนธีมป้ายเฉพาะตอนเราถืออาวุธฆ่าเท่านั้น

local Svc = {
	Players = game:GetService("Players"),
	ReplicatedStorage = game:GetService("ReplicatedStorage"),
	ReplicatedFirst = game:GetService("ReplicatedFirst"),
	Lighting = game:GetService("Lighting"),
	StarterPack = game:GetService("StarterPack"),
	SoundService = game:GetService("SoundService"),
	AssetService = game:GetService("AssetService"),
	ContentProvider = game:GetService("ContentProvider"),
	UserInputService = game:GetService("UserInputService"),
	GuiService = game:GetService("GuiService"),
	StarterGui = game:GetService("StarterGui"),
	CollectionService = game:GetService("CollectionService"),
	CoreGui = game:GetService("CoreGui"),
	Debris = game:GetService("Debris"),
	TweenService = game:GetService("TweenService"),
	RunService = game:GetService("RunService"),
}

local LocalPlayer = Svc.Players.LocalPlayer or Svc.Players.PlayerAdded:Wait()
local PlayerScripts = LocalPlayer:FindFirstChild("PlayerScripts") or LocalPlayer:WaitForChild("PlayerScripts", 5)

local Ext = {
	newcclosure = type(newcclosure) == "function" and newcclosure or function(f) return f end,
	checkcaller = type(checkcaller) == "function" and checkcaller or function() return false end,
	getcallingscript = type(getcallingscript) == "function" and getcallingscript or function() return nil end,
	hookfunction = type(hookfunction) == "function" and hookfunction or nil,
	hookmetamethod = type(hookmetamethod) == "function" and hookmetamethod or nil,
	getconnections = type(getconnections) == "function" and getconnections or nil,
	firesignal = type(firesignal) == "function" and firesignal or nil,
	getupvalues = (type(debug) == "table" and type(debug.getupvalues) == "function") and debug.getupvalues or nil,
	setupvalue = (type(debug) == "table" and type(debug.setupvalue) == "function") and debug.setupvalue or nil,
	getconstants = (type(debug) == "table" and type(debug.getconstants) == "function") and debug.getconstants or nil,
	debuginfo = (type(debug) == "table" and type(debug.info) == "function") and debug.info or nil,
	iscclosure = type(iscclosure) == "function" and iscclosure or function() return false end,
}

-- ============================================================================
-- 0.0 Saimai ClientGuard Bypass (Heartbeat & Canary Safe - ทำงานอัตโนมัติทันที)
-- ============================================================================
do
	local PulseRemote = Svc.ReplicatedStorage:FindFirstChild("SaimaiIntegrityPulse")
		or Svc.ReplicatedStorage:WaitForChild("SaimaiIntegrityPulse", 15)

	local isExecClosure = isexecutorclosure or checkclosure or is_synapse_function
	local getGcFn = type(getgc) == "function" and getgc or nil
	local isLClosureFn = type(islclosure) == "function" and islclosure or nil
	local debugGetInfo = (type(debug) == "table" and type(debug.getinfo) == "function") and debug.getinfo or nil
	local patchedClosures = {}

	local function getFuncSourceAndName(fn)
		if debugGetInfo then
			local ok, info = pcall(debugGetInfo, fn)
			if ok and type(info) == "table" then
				return tostring(info.source or ""), tostring(info.name or "")
			end
		end
		if Ext.debuginfo then
			local ok, src, name = pcall(Ext.debuginfo, fn, "sn")
			if ok then
				return tostring(src or ""), tostring(name or "")
			end
		end
		return "", ""
	end

	local function scanAndPatchClientGuard()
		if not (getGcFn and Ext.getupvalues and Ext.setupvalue) then
			return false
		end

		if not PulseRemote or not PulseRemote.Parent then
			PulseRemote = Svc.ReplicatedStorage:FindFirstChild("SaimaiIntegrityPulse")
		end

		local newList = {}
		local found = false

		for _, obj in ipairs(getGcFn(false)) do
			if type(obj) == "function"
				and (not isLClosureFn or isLClosureFn(obj))
				and (not isExecClosure or not isExecClosure(obj))
				and not Ext.iscclosure(obj)
			then
				local src, fnName = getFuncSourceAndName(obj)
				if string.find(src, "ClientGuard", 1, true) then
					local ok, upvalues = pcall(Ext.getupvalues, obj)
					if ok and type(upvalues) == "table" then
						local hasGuardRef = false
						local boolCount = 0
						local targetIdx = nil

						for idx, val in pairs(upvalues) do
							if (PulseRemote and val == PulseRemote)
								or (type(val) == "table" and (rawget(val, "HumanoidRootPart") ~= nil or rawget(val, "BodyVelocity") ~= nil))
							then
								hasGuardRef = true
							elseif type(val) == "boolean" then
								boolCount += 1
								targetIdx = idx
							end
						end

						if (hasGuardRef or fnName == "isAdminNow") and boolCount == 1 and targetIdx then
							pcall(Ext.setupvalue, obj, targetIdx, true)
							table.insert(newList, { fn = obj, idx = targetIdx })
							found = true
						end
					end
				end
			end
		end

		if #newList > 0 then
			patchedClosures = newList
		end
		return found
	end

	if Ext.hookmetamethod and type(getnamecallmethod) == "function" then
		pcall(function()
			local oldGuardNamecall
			oldGuardNamecall = Ext.hookmetamethod(game, "__namecall", Ext.newcclosure(function(self, ...)
				local method = getnamecallmethod()
				if not Ext.checkcaller() and PulseRemote and self == PulseRemote and method == "FireServer" then
					local args = { ... }
					if args[1] == "flag" then
						local category = args[2]
						local detail = args[3]
						if category == "tamper" and type(detail) == "string" and string.sub(detail, 1, 3) == "ck:" then
							return oldGuardNamecall(self, ...)
						end
						return nil
					end
				end
				return oldGuardNamecall(self, ...)
			end))
		end)
	end

	task.spawn(function()
		local ps = PlayerScripts or LocalPlayer:WaitForChild("PlayerScripts", 15)
		if ps then
			local saimaiClient = ps:FindFirstChild("SaimaiClient") or ps:WaitForChild("SaimaiClient", 15)
			if saimaiClient then
				saimaiClient:WaitForChild("ClientGuard", 15)
			end
		end

		task.wait(0.25)
		scanAndPatchClientGuard()

		local lastRescan = os.clock()
		Svc.RunService.Heartbeat:Connect(function()
			local now = os.clock()
			if #patchedClosures == 0 or (now - lastRescan) >= 4.0 then
				lastRescan = now
				scanAndPatchClientGuard()
			end
			for i = 1, #patchedClosures do
				local entry = patchedClosures[i]
				pcall(Ext.setupvalue, entry.fn, entry.idx, true)
			end
		end)
	end)
end

-- ============================================================================
-- 0. ตั้งค่าโหมดต่อสู้, Knife Takedown & เอฟเฟกต์ Multi-Kill / Shadow Chain
-- ============================================================================
local BatCombatConfig = {
	HitboxMultiplier = 1.85,
	Crit100InstantKill = true,
	MultiTargetCleave = true,
	ServerHitInject = true,
	CritBurstHits = 1,
	ForceHeadshot = true,

	DamageMode = "remote",
	KnifeBurstHits = 1,
	BatBurstHits = 1,
	KnifeReachBase = 6.5,
	BatReachBase = 7.2,
	MaxTargetsPerSwing = 4,
	HitWindowPad = 0.30,
	KnifeHitOffset = 0.32,
	BatHitOffset = 0.60,
}

local KnifeTakedownConfig = {
	Enabled = true,
	TriggerOnKill = true,
	TriggerOnSwing = false,
	TriggerOnHit = false,
	RequireKnife = false,
	AutoFaceTarget = false,
	TargetRange = 12.0,
	Cooldown = 0.45,
	AutoStopDelay = 1.6,
	SelectedEmoteKey = "auto",
}

local DeathHitVfxConfig = {
	UseHitVfxOnDeath = false,
	DisableHitVfxOnAlive = false,
	KeepKillFinisher = true,
	MultiKillChainEnabled = true,  -- เปิดเอฟเฟกต์โซ่ตรวน+วงเวทย์แดงเมื่อฆ่าครบ 3 ตัวขึ้นไป (หรือถือ Shadow Chain)
	MultiKillThreshold = 3,        -- จำนวนคิลต่อเนื่องขั้นต่ำ (3 ตัวขึ้นไป)
	MultiKillWindow = 10.0,        -- ระยะเวลานับคิลต่อเนื่อง (วินาที)
}

local State = {
	InternalVfxDepth = 0,
	InternalEmoteDepth = 0,
	BypassTagSpoof = false,
	F5BypassExpireTime = 0,
	LastKillVfxTime = 0,
	LastSwingTime = 0,
	LastSwingVfxTime = 0,
	LastSwingWeapon = "bat",
	LastTakedownTime = 0,
	ComboCount = 0,
	LastComboTime = 0,
	KillStreakCount = 0,
	LastKillStreakTime = 0,
	LastMultiKillFinisherTime = 0,
	EquippedSkins = { bat = "default", knife = "default" },
	FlipState = { bat = false, knife = false },
	ScaleMultiplier = { bat = 1.0, knife = 1.0 },
	SkinModelCache = {},
	updateUIState = nil,
	OrderIdx = { bat = 1, knife = 1 },
	HitboxSteps = { 1.0, 1.85, 2.35, 2.9 },
	HitboxStepIdx = 2,
	CapturedCombatRemote = nil,
	CapturedCombatTemplate = nil,
	CapturedCombatArgCount = 0,
}

local Cache = {
	CustomInstances = setmetatable({}, { __mode = "k" }),
	OriginalPartTrans = setmetatable({}, { __mode = "k" }),
	RemoteBurstCooldown = setmetatable({}, { __mode = "k" }),
	RecentAttackedTargets = setmetatable({}, { __mode = "k" }),
	VerifiedKillTargets = setmetatable({}, { __mode = "k" }),
	PendingDeathRecords = setmetatable({}, { __mode = "k" }),
	HitVfxCooldown = setmetatable({}, { __mode = "k" }),
	KillVfxCooldown = setmetatable({}, { __mode = "k" }),
	HookedBorderClosures = setmetatable({}, { __mode = "k" }),
	LockedBorderObjects = setmetatable({}, { __mode = "k" }),
	WatchedPostEffects = setmetatable({}, { __mode = "k" }),
	CallerSecurityCache = setmetatable({}, { __mode = "k" }),
	WrappedCallbacks = setmetatable({}, { __mode = "k" }),
	ProcessedFeedItems = setmetatable({}, { __mode = "k" }),
	HookedFeedLabels = setmetatable({}, { __mode = "k" }),
	HookedHumanoids = setmetatable({}, { __mode = "k" }),
	LastHumHealth = setmetatable({}, { __mode = "k" }),
	HookedF5Conns = setmetatable({}, { __mode = "k" }),
	HookedTools = setmetatable({}, { __mode = "k" }),
	NativeFiredStamp = {
		attack = 0,
		impact = 0,
		skinHitFx = 0,
		audio = 0,
		finisher = 0,
	},
}

local Mods = {
	Shared = Svc.ReplicatedStorage:FindFirstChild("Shared") or Svc.ReplicatedStorage:WaitForChild("Shared", 2),
	RainbowUI = Svc.ReplicatedStorage:FindFirstChild("RainbowUI") or Svc.ReplicatedStorage:WaitForChild("RainbowUI", 2),
	SaimaiUI = Svc.ReplicatedStorage:FindFirstChild("SaimaiUI") or Svc.ReplicatedStorage:WaitForChild("SaimaiUI", 2),
	WeaponSkins = nil,
	SkinData = nil,
	SkinHitFx = nil,
	FivemSkinFx = nil,
	KillFeedSkins = nil,
	SaimaiWeaponMeshData = nil,
	SaimaiWeaponModels = Svc.ReplicatedStorage:FindFirstChild("SaimaiWeaponModels"),
	FinisherRoot = Svc.ReplicatedStorage:FindFirstChild("CursedChainFinisher"),
	FinisherEvent = nil,
	FinisherPlayer = nil,
	FinisherConfig = nil,
	ChainRig = nil,
	ExtraFinisherModules = {},
	BlockedBorderTextures = {},
	EmoteCatalog = nil,
	SaimaiEmoteMenuMod = nil,
	SaimaiMotorPlayer = nil,
	SaimaiAnimPack = nil,
	SaimaiPackKnife = nil,
	SaimaiPackBat = nil,
	HakuroRoot = Svc.ReplicatedStorage:FindFirstChild("HAKURO_VFX"),
	HakuroConfig = nil,
	HakuroSoundConfig = nil,
	HakuroModules = {},
	UniqueHakuroModules = {},
}

local Helper = {}
local BorderSys = {}
local SkinReg = {
	WeaponOrders = {
		bat = { "default", "firered", "purple", "y2k", "chicken", "stlsaimai", "shadowchain", "hakuro" },
		knife = { "default", "firered", "purple", "y2k", "hakuro" },
	},
	WeaponModelNameToType = {
		SaimaiBat = "bat",
		SaimaiKnife = "knife",
	},
	AllOwnedStrByWeapon = {},
	KnownSkinKeywordsMap = {
		firered = true, purple = true, y2k = true, chicken = true,
		stlsaimai = true, shadowchain = true, fm_cursedchain = true, cursedchain = true, hakuro = true,
	},
	KnownSkinKeywords = {},
}
local TakedownSys = {
	EmoteList = {},
	EmoteIndex = 1,
	Remotes = {},
	ActiveTrack = nil,
	StopToken = 0,
}
local VfxSys = {
	ServerVfxTemplates = {},
	ServerSoundTemplates = {},
}
local CombatSys = {}
local NetSys = {}
local Skin3D = {
	TemplatesByName = {},
}

function Helper.isF5BypassActive()
	return os.clock() < State.F5BypassExpireTime
end

function Helper.triggerF5BypassWindow(duration)
	State.F5BypassExpireTime = math.max(State.F5BypassExpireTime, os.clock() + (duration or 0.45))
end

function Helper.notify(title, text)
	pcall(function()
		Svc.StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = 2.5,
		})
	end)
end

-- ============================================================================
-- 1. โหลดโมดูลหลักตามโครงสร้างไฟล์จริงของเกม + ปิดฟังก์ชันกรอบจอสี่เหลี่ยมทั้งหมด
-- ============================================================================
function Helper.collectBorderTexturesFromTable(tbl, visited)
	if type(tbl) ~= "table" then return end
	visited = visited or {}
	if visited[tbl] then return end
	visited[tbl] = true

	for k, v in pairs(tbl) do
		local kLow = tostring(k):lower()
		if type(v) == "string" then
			if kLow:find("border") or kLow:find("vignette") or kLow:find("flash") or kLow:find("overlay") or kLow:find("screenfx") or kLow:find("frame") then
				Mods.BlockedBorderTextures[v] = true
				local numId = v:match("(%d+)")
				if numId then
					Mods.BlockedBorderTextures["rbxassetid://" .. numId] = true
				end
			end
		elseif type(v) == "table" then
			Helper.collectBorderTexturesFromTable(v, visited)
		end
	end
end

function Helper.neuterClosure(fn)
	if type(fn) ~= "function" or not Ext.hookfunction or Cache.HookedBorderClosures[fn] then return end
	Cache.HookedBorderClosures[fn] = true
	pcall(function()
		Ext.hookfunction(fn, Ext.newcclosure(function() end))
	end)
end

function Helper.disableBorderModule(mod)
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
				Helper.neuterClosure(fn)
				mod[k] = function() end
			end
		end
	end
end

function Helper.unlockModuleUpvalues(tbl, visited)
	if type(tbl) ~= "table" or not Ext.getupvalues or not Ext.setupvalue then return end
	visited = visited or {}
	if visited[tbl] then return end
	visited[tbl] = true

	for _, v in pairs(tbl) do
		if type(v) == "function" then
			local ok, uvs = pcall(Ext.getupvalues, v)
			if ok and type(uvs) == "table" then
				for idx, uv in pairs(uvs) do
					if type(uv) == "table" then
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
								if uv.ScreenFx ~= nil then uv.ScreenFx = false end
								if uv.Flash ~= nil then uv.Flash = false end
							end)
						end
					elseif type(uv) == "function" and Ext.debuginfo then
						local src = tostring(Ext.debuginfo(uv, "s") or ""):lower()
						local fname = tostring(Ext.debuginfo(uv, "n") or ""):lower()
						if src:find("border") or src:find("vignette") or fname:find("border") or fname:find("vignette") or fname:find("screenfx") then
							Helper.neuterClosure(uv)
							pcall(Ext.setupvalue, v, idx, function() end)
						end
					elseif typeof(uv) == "Instance" then
						local low = uv.Name:lower()
						if low:find("border") or low:find("vignette") or low:find("screenfx") then
							if uv:IsA("LayerCollector") then uv.Enabled = false end
							if uv:IsA("GuiObject") then uv.Visible = false end
						end
					end
				end
			end
		elseif type(v) == "table" then
			Helper.unlockModuleUpvalues(v, visited)
		end
	end
end

pcall(function()
	local wsMod = (Mods.RainbowUI and Mods.RainbowUI:FindFirstChild("WeaponSkins"))
		or (Mods.Shared and Mods.Shared:FindFirstChild("WeaponSkins"))
	if wsMod and wsMod:IsA("ModuleScript") then
		Mods.WeaponSkins = require(wsMod)
	end

	local sdMod = Mods.SaimaiUI and Mods.SaimaiUI:FindFirstChild("Pages") and Mods.SaimaiUI.Pages:FindFirstChild("Skin")
		and Mods.SaimaiUI.Pages.Skin:FindFirstChild("SkinData")
	if sdMod and sdMod:IsA("ModuleScript") then
		Mods.SkinData = require(sdMod)
	end

	local fxMod = (Mods.RainbowUI and Mods.RainbowUI:FindFirstChild("SkinHitFx"))
		or (Mods.Shared and Mods.Shared:FindFirstChild("RainbowUI") and Mods.Shared.RainbowUI:FindFirstChild("SkinHitFx"))
	if fxMod and fxMod:IsA("ModuleScript") then
		Mods.SkinHitFx = require(fxMod)
		Helper.collectBorderTexturesFromTable(Mods.SkinHitFx)
		if type(Mods.SkinHitFx.startWeaponArcs) == "function" then
			pcall(Mods.SkinHitFx.startWeaponArcs)
		end
	end

	local fivemMod = Mods.RainbowUI and Mods.RainbowUI:FindFirstChild("FivemSkinFx")
	if fivemMod and fivemMod:IsA("ModuleScript") then
		Mods.FivemSkinFx = require(fivemMod)
		Helper.collectBorderTexturesFromTable(Mods.FivemSkinFx)
		for k, fn in pairs(Mods.FivemSkinFx) do
			if type(fn) == "function" then
				local low = tostring(k):lower()
				if low:find("screen") or low:find("border") or low:find("vignette") or low:find("overlay") then
					Helper.neuterClosure(fn)
					Mods.FivemSkinFx[k] = function() end
				end
			end
		end
	end

	local kfSkinsMod = Svc.ReplicatedStorage:FindFirstChild("KillFeedSkins")
		or (Mods.RainbowUI and Mods.RainbowUI:FindFirstChild("KillFeedSkins"))
		or (Mods.Shared and Mods.Shared:FindFirstChild("KillFeedSkins"))
	if kfSkinsMod and kfSkinsMod:IsA("ModuleScript") then
		Mods.KillFeedSkins = require(kfSkinsMod)
	end

	local meshDataMod = Svc.ReplicatedStorage:FindFirstChild("SaimaiWeaponMeshData", true)
	if meshDataMod and meshDataMod:IsA("ModuleScript") then
		Mods.SaimaiWeaponMeshData = require(meshDataMod)
	end

	local ccfFolder = Mods.FinisherRoot or Svc.ReplicatedStorage:FindFirstChild("CursedChainFinisher")
	if ccfFolder then
		Mods.FinisherRoot = ccfFolder
		Mods.FinisherEvent = ccfFolder:FindFirstChild("FinisherEvent")

		local fpMod = ccfFolder:FindFirstChild("FinisherPlayer")
		if fpMod and fpMod:IsA("ModuleScript") then
			local ok, m = pcall(require, fpMod)
			if ok and type(m) == "table" then
				Mods.FinisherPlayer = m
				Helper.collectBorderTexturesFromTable(m)
			end
		end

		local cfgMod = ccfFolder:FindFirstChild("Config")
		if cfgMod and cfgMod:IsA("ModuleScript") then
			local ok, m = pcall(require, cfgMod)
			if ok and type(m) == "table" then
				Mods.FinisherConfig = m
				Helper.collectBorderTexturesFromTable(m)
			end
		end

		local rigMod = ccfFolder:FindFirstChild("ChainRig")
		if rigMod and rigMod:IsA("ModuleScript") then
			local ok, m = pcall(require, rigMod)
			if ok and type(m) == "table" then
				Mods.ChainRig = m
			end
		end

		for _, desc in ipairs(ccfFolder:GetDescendants()) do
			if desc:IsA("ModuleScript") and desc ~= fpMod and desc ~= cfgMod and desc ~= rigMod then
				local ok, m = pcall(require, desc)
				if ok and type(m) == "table" then
					table.insert(Mods.ExtraFinisherModules, m)
					Helper.collectBorderTexturesFromTable(m)
				end
			end
		end
	end

	local ecMod = Svc.ReplicatedStorage:FindFirstChild("EmoteCatalog", true)
		or (PlayerScripts and PlayerScripts:FindFirstChild("EmoteCatalog", true))
	if ecMod and ecMod:IsA("ModuleScript") then
		local ok, m = pcall(require, ecMod)
		if ok and type(m) == "table" then Mods.EmoteCatalog = m end
	end

	local emMenuMod = (PlayerScripts and PlayerScripts:FindFirstChild("SaimaiEmoteMenu", true))
		or Svc.ReplicatedStorage:FindFirstChild("SaimaiEmoteMenu", true)
	if emMenuMod and emMenuMod:IsA("ModuleScript") then
		local ok, m = pcall(require, emMenuMod)
		if ok and type(m) == "table" then Mods.SaimaiEmoteMenuMod = m end
	end

	local mpMod = Svc.ReplicatedStorage:FindFirstChild("SaimaiMotorPlayer", true)
		or (PlayerScripts and PlayerScripts:FindFirstChild("SaimaiMotorPlayer", true))
	if mpMod and mpMod:IsA("ModuleScript") then
		local ok, m = pcall(require, mpMod)
		if ok and type(m) == "table" then Mods.SaimaiMotorPlayer = m end
	end

	local apMod = Svc.ReplicatedStorage:FindFirstChild("SaimaiAnimPack", true)
	if apMod and apMod:IsA("ModuleScript") then
		local ok, m = pcall(require, apMod)
		if ok and type(m) == "table" then Mods.SaimaiAnimPack = m end
	end

	local kpMod = Svc.ReplicatedStorage:FindFirstChild("SaimaiPack_Knife", true)
	if kpMod and kpMod:IsA("ModuleScript") then
		local ok, m = pcall(require, kpMod)
		if ok and type(m) == "table" then Mods.SaimaiPackKnife = m end
	end

	local bpMod = Svc.ReplicatedStorage:FindFirstChild("SaimaiPack_Bat", true)
	if bpMod and bpMod:IsA("ModuleScript") then
		local ok, m = pcall(require, bpMod)
		if ok and type(m) == "table" then Mods.SaimaiPackBat = m end
	end

	if Mods.HakuroRoot then
		local cfgMod = Mods.HakuroRoot:FindFirstChild("Config") and Mods.HakuroRoot.Config:FindFirstChild("VFXConfig")
		if cfgMod and cfgMod:IsA("ModuleScript") then
			Mods.HakuroConfig = require(cfgMod)
			Helper.collectBorderTexturesFromTable(Mods.HakuroConfig)
			if type(Mods.HakuroConfig) == "table" and type(Mods.HakuroConfig.Enabled) == "table" then
				Mods.HakuroConfig.Enabled.Passive = true
				Mods.HakuroConfig.Enabled.Attack = true
				Mods.HakuroConfig.Enabled.Hit = true
				Mods.HakuroConfig.Enabled.Kill = true
				Mods.HakuroConfig.Enabled.Audio = true
				if Mods.HakuroConfig.Enabled.Combo ~= nil then Mods.HakuroConfig.Enabled.Combo = true end
				Mods.HakuroConfig.Enabled.KillBorder = false
				for k in pairs(Mods.HakuroConfig.Enabled) do
					local low = tostring(k):lower()
					if low:find("border") or low:find("vignette") or low:find("flash") then
						Mods.HakuroConfig.Enabled[k] = false
					end
				end
			end
		end

		local sndCfgMod = Mods.HakuroRoot:FindFirstChild("Config") and Mods.HakuroRoot.Config:FindFirstChild("SoundConfig")
		if sndCfgMod and sndCfgMod:IsA("ModuleScript") then
			Mods.HakuroSoundConfig = require(sndCfgMod)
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
			local cur = Mods.HakuroRoot
			for _, seg in ipairs(path) do
				cur = cur and cur:FindFirstChild(seg)
			end
			if cur and cur:IsA("ModuleScript") then
				local ok, mod = pcall(require, cur)
				if ok and type(mod) == "table" then
					Mods.HakuroModules[key] = mod
					if key == "KillBorder" then
						Helper.disableBorderModule(mod)
					else
						Helper.unlockModuleUpvalues(mod)
						if not seenModTable[mod] then
							seenModTable[mod] = true
							table.insert(Mods.UniqueHakuroModules, mod)
						end
						if type(mod.preload) == "function" then pcall(mod.preload) end
						if type(mod.start) == "function" then pcall(mod.start) end
					end
				end
			end
		end

		local uiFolder = Mods.HakuroRoot:FindFirstChild("UI")
		if uiFolder then
			for _, child in ipairs(uiFolder:GetDescendants()) do
				if child:IsA("ModuleScript") then
					local low = child.Name:lower()
					if low:find("border") or low:find("vignette") or low:find("flash") then
						local ok, uiMod = pcall(require, child)
						if ok and type(uiMod) == "table" then
							Helper.disableBorderModule(uiMod)
						end
					end
				end
			end
		end
	end
end)

Helper.unlockModuleUpvalues(Mods.SkinHitFx)
Helper.unlockModuleUpvalues(Mods.FivemSkinFx)
Helper.unlockModuleUpvalues(Mods.FinisherPlayer)
for _, m in ipairs(Mods.ExtraFinisherModules) do
	Helper.unlockModuleUpvalues(m)
end

-- ============================================================================
-- 2. บล็อกกรอบจอสี่เหลี่ยม (SaimaiSkinScreenFx / KillBorder) + ล้าง Blur ค้าง
-- ============================================================================
local BlockedScreenGuiNames = {
	saimaiskinscreenfx = true,
	skinscreenfx = true,
	killborder = true,
	hakurokillborder = true,
	hakuroborder = true,
	screenborder = true,
	killvignette = true,
	hitvignette = true,
	bloodvignette = true,
	killflash = true,
	screenflash = true,
}

function BorderSys.isProtectedGameGui(inst)
	if Cache.CustomInstances[inst] then return true end
	local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local saimaiGui = pgui and pgui:FindFirstChild("SaimaiUI")
	if saimaiGui and (inst == saimaiGui or inst:IsDescendantOf(saimaiGui)) then
		return true
	end
	local low = inst.Name:lower()
	if low:find("hud") or low:find("hotbar") or low:find("inventory")
		or low:find("menu") or low:find("feed") or low:find("chat") or low:find("notify")
		or low:find("health") or low:find("status") or low:find("topbar") or low:find("emote") then
		return true
	end
	return false
end

function BorderSys.isScreenBorderGuiObject(inst)
	if typeof(inst) ~= "Instance" then return false end
	if BorderSys.isProtectedGameGui(inst) then return false end

	local low = inst.Name:lower()
	if BlockedScreenGuiNames[low] then
		return true
	end

	if inst:IsA("LayerCollector") then
		if low:find("skinscreen") or low:find("killborder") or low:find("vignette") or low:find("hakuroborder") then
			return true
		end
		return false
	end

	if not inst:IsA("GuiObject") then return false end
	local parentLow = inst.Parent and inst.Parent.Name:lower() or ""

	if BlockedScreenGuiNames[parentLow]
		or low:find("killborder") or low:find("hakuroborder") or low:find("screenborder")
		or low:find("killvignette") or low:find("hitvignette") or low:find("bloodvignette")
		or low:find("vignette") or low:find("killflash") or low:find("screenflash")
		or low:find("skinscreen") or parentLow:find("killborder") or parentLow:find("vignette") then
		return true
	end

	if (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and inst.Image ~= "" then
		if Mods.BlockedBorderTextures[inst.Image] then
			return true
		end
	end

	return false
end

function BorderSys.lockOutBorderGui(inst)
	if not inst or not inst.Parent then return end
	if inst:IsA("LayerCollector") then
		inst.Enabled = false
		if not Cache.LockedBorderObjects[inst] then
			Cache.LockedBorderObjects[inst] = true
			inst:GetPropertyChangedSignal("Enabled"):Connect(function()
				if inst.Enabled then inst.Enabled = false end
			end)
		end
		return
	end

	if inst:IsA("GuiObject") then
		inst.Visible = false
		if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			inst.ImageTransparency = 1
		end
		if not Cache.LockedBorderObjects[inst] then
			Cache.LockedBorderObjects[inst] = true
			inst:GetPropertyChangedSignal("Visible"):Connect(function()
				if inst.Visible then inst.Visible = false end
			end)
		end
	end
end

function BorderSys.isKillPostEffect(eff)
	if not eff or not eff.Parent then return false end
	local low = eff.Name:lower()
	if low:find("kill") or low:find("hit") or low:find("finisher") or low:find("hakuro") or low:find("blood") or low:find("damage") or low:find("fx") then
		return true
	end
	return (os.clock() - State.LastKillVfxTime) <= 2.2
end

function BorderSys.watchPostEffect(eff)
	if not eff or Cache.WatchedPostEffects[eff] then return end
	if not (eff:IsA("BlurEffect") or eff:IsA("ColorCorrectionEffect")) then return end
	Cache.WatchedPostEffects[eff] = true

	local function suppressIfKill()
		if BorderSys.isKillPostEffect(eff) then
			eff.Enabled = false
			if eff:IsA("BlurEffect") then eff.Size = 0 end
		end
	end

	suppressIfKill()
	eff:GetPropertyChangedSignal("Enabled"):Connect(function()
		if eff.Enabled then suppressIfKill() end
	end)
	if eff:IsA("BlurEffect") then
		eff:GetPropertyChangedSignal("Size"):Connect(function()
			if eff.Size > 0 then suppressIfKill() end
		end)
	end
end

function BorderSys.clearKillScreenEffects()
	pcall(function()
		local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pgui then
			for _, child in ipairs(pgui:GetChildren()) do
				if BorderSys.isScreenBorderGuiObject(child) then
					BorderSys.lockOutBorderGui(child)
				end
			end
		end

		local containers = { Svc.Lighting }
		if workspace.CurrentCamera then
			table.insert(containers, workspace.CurrentCamera)
		end
		for _, root in ipairs(containers) do
			for _, child in ipairs(root:GetChildren()) do
				if child:IsA("BlurEffect") or child:IsA("ColorCorrectionEffect") then
					BorderSys.watchPostEffect(child)
					if BorderSys.isKillPostEffect(child) then
						child.Enabled = false
						if child:IsA("BlurEffect") then child.Size = 0 end
					end
				end
			end
		end
	end)
end

for _, child in ipairs(Svc.Lighting:GetChildren()) do
	BorderSys.watchPostEffect(child)
end
Svc.Lighting.ChildAdded:Connect(function(child)
	BorderSys.watchPostEffect(child)
	if (os.clock() - State.LastKillVfxTime) <= 2.2 and (child:IsA("ColorCorrectionEffect") or child:IsA("BlurEffect")) then
		child.Enabled = false
		if child:IsA("BlurEffect") then child.Size = 0 end
		task.defer(function()
			if child and child.Parent then child:Destroy() end
		end)
	end
end)

function BorderSys.hookCameraEffects(cam)
	if not cam then return end
	for _, child in ipairs(cam:GetChildren()) do
		BorderSys.watchPostEffect(child)
	end
	cam.ChildAdded:Connect(function(child)
		BorderSys.watchPostEffect(child)
		if (os.clock() - State.LastKillVfxTime) <= 2.2 and (child:IsA("ColorCorrectionEffect") or child:IsA("BlurEffect")) then
			child.Enabled = false
			if child:IsA("BlurEffect") then child.Size = 0 end
			task.defer(function()
				if child and child.Parent then child:Destroy() end
			end)
		end
	end)
end

if workspace.CurrentCamera then BorderSys.hookCameraEffects(workspace.CurrentCamera) end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if workspace.CurrentCamera then BorderSys.hookCameraEffects(workspace.CurrentCamera) end
end)

-- ============================================================================
-- 3. Dynamic Skin Registry + O(1) Cached ClientGuard Detector + ตัวเช็กชื่อผู้เล่น
-- ============================================================================
if Mods.WeaponSkins and type(Mods.WeaponSkins.Weapons) == "table" then
	for wType, wData in pairs(Mods.WeaponSkins.Weapons) do
		State.EquippedSkins[wType] = State.EquippedSkins[wType] or "default"
		State.FlipState[wType] = State.FlipState[wType] or false
		State.ScaleMultiplier[wType] = State.ScaleMultiplier[wType] or 1.0

		if type(wData.ModelName) == "string" and wData.ModelName ~= "" then
			SkinReg.WeaponModelNameToType[wData.ModelName] = wType
		end
		if type(wData.ToolName) == "string" and wData.ToolName ~= "" then
			SkinReg.WeaponModelNameToType[wData.ToolName] = wType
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
					SkinReg.KnownSkinKeywordsMap[tostring(sid):lower()] = true
				end
				if type(spec) == "table" then
					for _, field in ipairs({ "HitFx", "Vfx", "Fx", "TemplateName" }) do
						if type(spec[field]) == "string" and spec[field] ~= "" and spec[field] ~= "default" then
							SkinReg.KnownSkinKeywordsMap[spec[field]:lower()] = true
						end
					end
				end
			end
		end
		if #list > 0 then
			SkinReg.WeaponOrders[wType] = list
			SkinReg.AllOwnedStrByWeapon[wType] = table.concat(list, ",")
		end
	end
end

for wType, list in pairs(SkinReg.WeaponOrders) do
	if not SkinReg.AllOwnedStrByWeapon[wType] then
		SkinReg.AllOwnedStrByWeapon[wType] = table.concat(list, ",")
	end
end

for kw in pairs(SkinReg.KnownSkinKeywordsMap) do
	table.insert(SkinReg.KnownSkinKeywords, kw)
end

function Helper.syncPlayerSkinAttributes()
	pcall(function()
		for wType, ownedStr in pairs(SkinReg.AllOwnedStrByWeapon) do
			LocalPlayer:SetAttribute("SaimaiOwnedSkins_" .. wType, ownedStr)
			LocalPlayer:SetAttribute("SaimaiSkin_" .. wType, State.EquippedSkins[wType] or "default")
		end
	end)
end
Helper.syncPlayerSkinAttributes()

function Helper.detectWeaponType(obj)
	if not obj or not (obj:IsA("Model") or obj:IsA("Tool")) then return nil end
	local mapped = SkinReg.WeaponModelNameToType[obj.Name]
	if mapped then return mapped end
	local low = obj.Name:lower()
	if low:find("knife", 1, true) or low:find("shark", 1, true) then
		return "knife"
	elseif low:find("bat", 1, true) then
		return "bat"
	end
	return nil
end

function Helper.isTrackedWeaponModel(obj)
	return Helper.detectWeaponType(obj) ~= nil
end

function Helper.hasAnyCustomSkin()
	for _, sid in pairs(State.EquippedSkins) do
		if sid and sid ~= "default" then return true end
	end
	return false
end

do
	local SecurityKeywords = { "clientguard", "guard", "anticheat", "detect", "security", "tamper" }
	function Helper.isGameSecurityCaller(caller)
		if typeof(caller) ~= "Instance" then return false end
		local cached = Cache.CallerSecurityCache[caller]
		if cached ~= nil then return cached end
		local low = caller.Name:lower()
		for _, kw in ipairs(SecurityKeywords) do
			if low:find(kw, 1, true) then
				Cache.CallerSecurityCache[caller] = true
				return true
			end
		end
		Cache.CallerSecurityCache[caller] = false
		return false
	end
end

function Helper.stripRichText(str)
	if type(str) ~= "string" then return "" end
	return (str:gsub("<[^>]+>", ""))
end

function Helper.escapeLuaPattern(str)
	return (str:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"))
end

function Helper.findExactTokenPos(cleanText, token)
	if type(cleanText) ~= "string" or type(token) ~= "string" or token == "" then return nil end
	local escaped = Helper.escapeLuaPattern(token)
	local searchFrom = 1
	while true do
		local s, e = cleanText:find(escaped, searchFrom)
		if not s then break end
		local prevCh = s > 1 and cleanText:sub(s - 1, s - 1) or ""
		local nextCh = e < #cleanText and cleanText:sub(e + 1, e + 1) or ""
		local validPrev = (prevCh == "") or (prevCh:match("[%s%[%]:%-%>%<%(%)•|/,]") ~= nil)
		local validNext = (nextCh == "") or (nextCh:match("[%s%[%]:%-%>%<%(%)•|/,]") ~= nil)
		if validPrev and validNext then return s, e end
		searchFrom = e + 1
	end
	return nil
end

function Helper.findPlayerMatchInText(cleanText, plr)
	if not plr or cleanText == "" then return nil end
	local s1 = Helper.findExactTokenPos(cleanText, plr.Name)
	local s2 = (plr.DisplayName ~= "" and plr.DisplayName ~= plr.Name) and Helper.findExactTokenPos(cleanText, plr.DisplayName) or nil
	if s1 and s2 then return math.min(s1, s2) end
	if s1 or s2 then return s1 or s2 end

	-- รองรับกรณีชื่อยาวเกินกรอบป้าย KillFeed แล้วถูกตัดเป็น "..." เช่น "TECHSUDRAWS..."
	local prefix = cleanText:match("([%w_]+)%s*%.%.%.$") or cleanText:match("^%s*([%w_]+)%.%.%.")
	if prefix and #prefix >= 4 then
		if plr.Name:sub(1, #prefix) == prefix or plr.DisplayName:sub(1, #prefix) == prefix then
			local pos = cleanText:find(Helper.escapeLuaPattern(prefix), 1, true)
			if pos then return pos end
		end
	end

	return nil
end

function Helper.isLocalPlayerIdentity(val)
	if val == nil then return false end
	local char = LocalPlayer.Character
	if val == LocalPlayer or (char and val == char) then return true end
	if val == LocalPlayer.Name or val == LocalPlayer.DisplayName or val == LocalPlayer.UserId or tostring(val) == tostring(LocalPlayer.UserId) then
		return true
	end
	if typeof(val) == "Instance" and char and val:IsDescendantOf(char) then return true end
	if type(val) == "string" and val ~= "" then
		local clean = Helper.stripRichText(val)
		if clean == LocalPlayer.Name or clean == LocalPlayer.DisplayName then return true end
	end
	return false
end

function Helper.isOtherPlayerIdentity(val)
	if val == nil or Helper.isLocalPlayerIdentity(val) then return false end
	if typeof(val) == "Instance" then
		if val:IsA("Player") then return true end
		if val:IsA("Model") and Svc.Players:GetPlayerFromCharacter(val) ~= nil then return true end
		local m = val:FindFirstAncestorOfClass("Model")
		if m and Svc.Players:GetPlayerFromCharacter(m) ~= nil then return true end
	elseif type(val) == "number" and val > 0 then
		return Svc.Players:GetPlayerByUserId(val) ~= nil
	elseif type(val) == "string" and val ~= "" then
		local clean = Helper.stripRichText(val)
		if Svc.Players:FindFirstChild(clean) ~= nil then return true end
		for _, p in ipairs(Svc.Players:GetPlayers()) do
			if p ~= LocalPlayer and (p.Name == clean or p.DisplayName == clean) then return true end
		end
	end
	return false
end

function Helper.resolveCharacterFromValue(val)
	if val == nil then return nil end
	if typeof(val) == "Instance" then
		if val:IsA("Player") then return val.Character
		elseif val:IsA("Model") and val:FindFirstChildOfClass("Humanoid") then return val
		elseif val:IsA("BasePart") then
			local m = val:FindFirstAncestorOfClass("Model")
			if m and m:FindFirstChildOfClass("Humanoid") then return m end
		end
	elseif type(val) == "number" and val > 0 then
		local plr = Svc.Players:GetPlayerByUserId(val)
		return plr and plr.Character or nil
	elseif type(val) == "string" and val ~= "" then
		local clean = Helper.stripRichText(val)
		local plr = Svc.Players:FindFirstChild(clean)
		if plr then return plr.Character end
		for _, p in ipairs(Svc.Players:GetPlayers()) do
			if p.Name == clean or p.DisplayName == clean then return p.Character end
		end
	end
	return nil
end

function Helper.recordAttackedTarget(targetChar)
	if not targetChar or targetChar == LocalPlayer.Character then return end
	local now = os.clock()
	Cache.RecentAttackedTargets[targetChar] = now
	local hum = targetChar:FindFirstChildOfClass("Humanoid")
	if hum then Cache.RecentAttackedTargets[hum] = now end
end

function Helper.markVerifiedKill(targetChar)
	if not targetChar or targetChar == LocalPlayer.Character then return end
	local now = os.clock()
	Cache.VerifiedKillTargets[targetChar] = now
	local hum = targetChar:FindFirstChildOfClass("Humanoid")
	if hum then Cache.VerifiedKillTargets[hum] = now end
end

function Helper.isCharacterOrPlayerInstance(inst)
	if typeof(inst) ~= "Instance" then return false end
	if inst:IsA("Player") then return true end
	if inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") then return true end
	return false
end

function Helper.getWeaponSpec(wType, skinId)
	local sid = skinId or State.EquippedSkins[wType]
	if not sid or sid == "default" then return nil end
	if Mods.WeaponSkins and type(Mods.WeaponSkins.get) == "function" then
		local _, spec = Mods.WeaponSkins.get(wType, sid)
		if spec then return spec end
	end
	local wSpec = Mods.WeaponSkins and Mods.WeaponSkins.Weapons and Mods.WeaponSkins.Weapons[wType]
	return wSpec and wSpec.Skins and wSpec.Skins[sid] or nil
end

function Helper.getSkinDisplayName(wType, skinId)
	if not skinId or skinId == "default" then return "Default (เดิม)" end
	local spec = Helper.getWeaponSpec(wType, skinId)
	return (spec and spec.Name) or skinId
end

function Helper.getEquippedHitFx(wType)
	local sid = State.EquippedSkins[wType]
	if not sid or sid == "default" then return nil end
	local spec = Helper.getWeaponSpec(wType, sid)
	if spec then
		if type(spec.HitFx) == "string" and spec.HitFx ~= "" then return spec.HitFx end
		if type(spec.Vfx) == "string" and spec.Vfx ~= "" then return spec.Vfx end
		if type(spec.Fx) == "string" and spec.Fx ~= "" then return spec.Fx end
	end
	if sid == "shadowchain" then return "fm_cursedchain" end
	return sid
end

function Helper.getHeldWeaponModel()
	local char = LocalPlayer.Character
	if not char then return nil, nil end
	for modelName, wType in pairs(SkinReg.WeaponModelNameToType) do
		local found = char:FindFirstChild(modelName)
		if found then return found, wType end
	end
	for _, child in ipairs(char:GetChildren()) do
		local wType = Helper.detectWeaponType(child)
		if wType then return child, wType end
	end
	return nil, nil
end

function Helper.getHeldWeaponType()
	local _, wType = Helper.getHeldWeaponModel()
	return wType
end

function Helper.getActiveWeaponType()
	local held = Helper.getHeldWeaponType()
	if held then return held end
	if State.EquippedSkins.knife ~= "default" and State.EquippedSkins.bat == "default" then
		return "knife"
	end
	for wType, sid in pairs(State.EquippedSkins) do
		if sid ~= "default" then return wType end
	end
	return "bat"
end

function Helper.isHakuroSkin(skinId, hitFx)
	return skinId == "hakuro" or hitFx == "hakuro" or hitFx == "hk_hakuro"
end

function Helper.isChainFinisherSkin(skinId, hitFx)
	local sLow = tostring(skinId or ""):lower()
	local hLow = tostring(hitFx or ""):lower()
	return sLow == "shadowchain" or sLow:find("chain", 1, true) ~= nil
		or hLow == "fm_cursedchain" or hLow == "cursedchain" or hLow:find("chain", 1, true) ~= nil
end

function Helper.isFivemSkin(skinId, hitFx)
	local hLow = tostring(hitFx or ""):lower()
	return string.sub(hLow, 1, 3) == "fm_" or Helper.isChainFinisherSkin(skinId, hitFx)
end

function Helper.getTargetRootPosition(targetChar)
	if not targetChar then return nil end
	local hrp = targetChar:FindFirstChild("HumanoidRootPart")
		or targetChar:FindFirstChild("Torso")
		or targetChar:FindFirstChild("UpperTorso")
		or targetChar:FindFirstChildWhichIsA("BasePart")
	return hrp and hrp.Position or nil
end

-- ============================================================================
-- 3.5 ระบบ Knife Takedown / Knife Finisher (อีโมร้อย: อีโมหลังฆ่า ไม่ขัดจังหวะการตี)
-- ============================================================================
do
	local TakedownKeywords = {
		{ kw = "knifetakedown", score = 100 },
		{ kw = "knife_takedown", score = 100 },
		{ kw = "knife takedown", score = 100 },
		{ kw = "knifefinisher", score = 95 },
		{ kw = "knife_finisher", score = 95 },
		{ kw = "knife finisher", score = 95 },
		{ kw = "takedown", score = 85 },
		{ kw = "finisher", score = 80 },
		{ kw = "อีโมร้อย", score = 90 },
		{ kw = "ร้อย", score = 75 },
		{ kw = "100", score = 65 },
		{ kw = "stab", score = 60 },
		{ kw = "execute", score = 60 },
		{ kw = "assassin", score = 55 },
		{ kw = "knife", score = 50 },
	}

	function TakedownSys.scoreEmoteEntry(keyStr, nameStr)
		local combined = (tostring(keyStr or "") .. " " .. tostring(nameStr or "")):lower()
		local best = 0
		for _, item in ipairs(TakedownKeywords) do
			if combined:find(item.kw, 1, true) and item.score > best then
				best = item.score
			end
		end
		return best
	end
end

function TakedownSys.normalizeAnimId(raw)
	if raw == nil then return nil end
	local num = tostring(raw):match("(%d+)")
	if num and #num >= 5 then
		return "rbxassetid://" .. num
	end
	return nil
end

function TakedownSys.collectEmotesFromTable(tbl, visited, depth)
	if type(tbl) ~= "table" or (depth or 0) > 4 then return end
	visited = visited or {}
	if visited[tbl] then return end
	visited[tbl] = true

	for k, v in pairs(tbl) do
		if type(v) == "table" then
			local id = v.Id or v.id or v.Key or v.key or v.EmoteId or v.emoteId or (type(k) == "string" and k or nil)
			local title = v.Name or v.name or v.Title or v.title or v.DisplayName or tostring(id or k)
			local animId = TakedownSys.normalizeAnimId(v.AnimId or v.animId or v.AnimationId or v.animationId or v.Anim or v.anim)
			local motorData = v.MotorData or v.motorData or v.Keyframes or v.keyframes or v.Pose or v.pose

			if id ~= nil and (animId ~= nil or motorData ~= nil or v.Name ~= nil or v.Title ~= nil or v.Category ~= nil) then
				table.insert(TakedownSys.EmoteList, {
					key = tostring(id),
					name = tostring(title),
					animId = animId,
					motorData = motorData,
					raw = v,
					score = TakedownSys.scoreEmoteEntry(id, title),
				})
			else
				TakedownSys.collectEmotesFromTable(v, visited, (depth or 0) + 1)
			end
		elseif type(v) == "string" or type(v) == "number" then
			local animId = TakedownSys.normalizeAnimId(v)
			local kStr = tostring(k)
			local sc = TakedownSys.scoreEmoteEntry(kStr, "")
			if animId and sc > 0 then
				table.insert(TakedownSys.EmoteList, {
					key = kStr,
					name = kStr,
					animId = animId,
					motorData = nil,
					raw = v,
					score = sc,
				})
			end
		end
	end
end

function TakedownSys.unlockEmoteModules()
	for _, mod in ipairs({ Mods.EmoteCatalog, Mods.SaimaiEmoteMenuMod }) do
		if type(mod) == "table" then
			for fnName, fn in pairs(mod) do
				if type(fn) == "function" then
					local low = tostring(fnName):lower()
					if low:find("own") or low:find("unlock") or low:find("canuse") or low:find("hasemote") or low:find("check") then
						local origFn = fn
						mod[fnName] = function(player, ...)
							if player == nil or player == LocalPlayer then return true end
							return origFn(player, ...)
						end
					end
				end
			end
		end
	end
end

task.spawn(function()
	TakedownSys.unlockEmoteModules()
	TakedownSys.collectEmotesFromTable(Mods.EmoteCatalog, {}, 0)
	TakedownSys.collectEmotesFromTable(Mods.SaimaiAnimPack, {}, 0)
	TakedownSys.collectEmotesFromTable(Mods.SaimaiPackKnife, {}, 0)

	local ok, list = pcall(Svc.ReplicatedStorage.GetDescendants, Svc.ReplicatedStorage)
	if ok and type(list) == "table" then
		for i, obj in ipairs(list) do
			if i % 600 == 0 then task.wait() end
			if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
				local low = obj.Name:lower()
				if not (low:find("guard") or low:find("ban") or low:find("kick") or low:find("report") or low:find("anti")) then
					if low:find("emote") or low:find("takedown") or low:find("finisher") or low:find("taunt") then
						table.insert(TakedownSys.Remotes, obj)
					end
				end
			elseif obj:IsA("Animation") and obj.AnimationId ~= "" then
				local sc = TakedownSys.scoreEmoteEntry(obj.Name, obj.Parent and obj.Parent.Name or "")
				if sc > 0 then
					table.insert(TakedownSys.EmoteList, {
						key = obj.Name,
						name = obj.Name,
						animId = obj.AnimationId,
						motorData = nil,
						raw = obj,
						score = sc,
					})
				end
			end
		end
	end

	local dedup = {}
	local cleaned = {}
	for _, item in ipairs(TakedownSys.EmoteList) do
		local idKey = (item.key .. "|" .. tostring(item.animId or "")):lower()
		if not dedup[idKey] then
			dedup[idKey] = true
			table.insert(cleaned, item)
		end
	end

	table.sort(cleaned, function(a, b)
		if a.score ~= b.score then return a.score > b.score end
		return a.name < b.name
	end)

	local hasDefaultKt = false
	for _, item in ipairs(cleaned) do
		if item.key:lower():find("takedown") or item.name:lower():find("takedown") then
			hasDefaultKt = true
			break
		end
	end
	if not hasDefaultKt then
		table.insert(cleaned, 1, { key = "KnifeTakedown", name = "Knife Takedown", score = 100 })
		table.insert(cleaned, 2, { key = "KnifeFinisher", name = "Knife Finisher", score = 95 })
	end

	TakedownSys.EmoteList = cleaned
	TakedownSys.EmoteIndex = 1
	if State.updateUIState then State.updateUIState() end
end)

function TakedownSys.getActiveEntry()
	if #TakedownSys.EmoteList == 0 then
		return { key = "KnifeTakedown", name = "Knife Takedown", score = 100 }
	end
	if KnifeTakedownConfig.SelectedEmoteKey ~= "auto" then
		local wanted = tostring(KnifeTakedownConfig.SelectedEmoteKey):lower()
		for idx, item in ipairs(TakedownSys.EmoteList) do
			if item.key:lower() == wanted or item.name:lower() == wanted then
				TakedownSys.EmoteIndex = idx
				return item
			end
		end
	end
	return TakedownSys.EmoteList[TakedownSys.EmoteIndex] or TakedownSys.EmoteList[1]
end

function TakedownSys.findNearestTarget(maxRange)
	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if not myRoot or not myHum or myHum.Health <= 0 then return nil, nil end

	local bestPlayer = nil
	local bestChar = nil
	local bestDist = maxRange or KnifeTakedownConfig.TargetRange or 12.0

	for _, plr in ipairs(Svc.Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local tChar = plr.Character
			local tHum = tChar:FindFirstChildOfClass("Humanoid")
			local tRoot = tChar:FindFirstChild("HumanoidRootPart")
			if tHum and tHum.Health > 0 and tRoot then
				local delta = tRoot.Position - myRoot.Position
				local flatDist = Vector3.new(delta.X, 0, delta.Z).Magnitude
				if flatDist > 0.2 and flatDist < bestDist then
					bestDist = flatDist
					bestPlayer = plr
					bestChar = tChar
				end
			end
		end
	end

	return bestChar, bestPlayer
end

function TakedownSys.stop()
	TakedownSys.StopToken += 1
	if TakedownSys.ActiveTrack then
		pcall(function()
			TakedownSys.ActiveTrack:Stop(0.12)
			TakedownSys.ActiveTrack:Destroy()
		end)
		TakedownSys.ActiveTrack = nil
	end

	if type(Mods.SaimaiMotorPlayer) == "table" then
		pcall(function()
			if type(Mods.SaimaiMotorPlayer.stop) == "function" then
				Mods.SaimaiMotorPlayer.stop()
			elseif type(Mods.SaimaiMotorPlayer.Stop) == "function" then
				Mods.SaimaiMotorPlayer.Stop()
			end
		end)
	end

	State.InternalEmoteDepth += 1
	for _, rem in ipairs(TakedownSys.Remotes) do
		if rem and rem.Parent and rem:IsA("RemoteEvent") then
			pcall(rem.FireServer, rem, "Stop")
		end
	end
	State.InternalEmoteDepth -= 1
end

function TakedownSys.triggerNativeGuiSlot(entry)
	local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pgui then return false end

	local emoteGui = pgui:FindFirstChild("EmoteGui") or pgui:FindFirstChild("SaimaiEmote") or pgui:FindFirstChild("SaimaiUI")
	if not emoteGui then return false end

	local targetKeyLow = entry.key:lower()
	local targetNameLow = entry.name:lower()
	local bestBtn = nil
	local bestScore = 0

	for _, desc in ipairs(emoteGui:GetDescendants()) do
		if desc:IsA("TextButton") or desc:IsA("ImageButton") then
			if desc:GetFullName():lower():find("emote") then
				local labelText = ""
				if desc:IsA("TextButton") then
					labelText = desc.Text:lower()
				else
					local lbl = desc:FindFirstChildWhichIsA("TextLabel", true)
					if lbl then labelText = lbl.Text:lower() end
				end
				local btnNameLow = desc.Name:lower()

				local sc = 0
				if btnNameLow == targetKeyLow or labelText == targetNameLow then
					sc = 100
				elseif btnNameLow:find(targetKeyLow, 1, true) or labelText:find(targetNameLow, 1, true) then
					sc = 80
				elseif labelText:find("takedown", 1, true) or btnNameLow:find("takedown", 1, true)
					or labelText:find("finisher", 1, true) or btnNameLow:find("finisher", 1, true) then
					sc = 70
				end

				if sc > bestScore then
					bestScore = sc
					bestBtn = desc
				end
			end
		end
	end

	if bestBtn then
		if Ext.firesignal then
			pcall(Ext.firesignal, bestBtn.MouseButton1Click)
			pcall(Ext.firesignal, bestBtn.Activated)
			return true
		elseif Ext.getconnections then
			local fired = false
			for _, sig in ipairs({ bestBtn.MouseButton1Click, bestBtn.Activated }) do
				pcall(function()
					for _, conn in ipairs(Ext.getconnections(sig)) do
						if conn.Function then
							task.spawn(conn.Function)
							fired = true
						end
					end
				end)
			end
			if fired then return true end
		end
	end

	return false
end

function TakedownSys.trigger(explicitTargetChar)
	if not KnifeTakedownConfig.Enabled then return end
	if State.InternalEmoteDepth > 0 then return end

	local now = os.clock()
	if (now - State.LastTakedownTime) < (KnifeTakedownConfig.Cooldown or 0.45) then return end
	State.LastTakedownTime = now

	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if not myRoot or not myHum or myHum.Health <= 0 then return end

	local targetChar = explicitTargetChar
	local targetPlayer = targetChar and Svc.Players:GetPlayerFromCharacter(targetChar) or nil
	if not targetChar then
		targetChar, targetPlayer = TakedownSys.findNearestTarget(KnifeTakedownConfig.TargetRange)
	end

	if KnifeTakedownConfig.AutoFaceTarget and targetChar and targetChar ~= myChar then
		local tRoot = targetChar:FindFirstChild("HumanoidRootPart")
		if tRoot then
			local lookPos = Vector3.new(tRoot.Position.X, myRoot.Position.Y, tRoot.Position.Z)
			myRoot.CFrame = CFrame.lookAt(myRoot.Position, lookPos)
		end
	end

	local entry = TakedownSys.getActiveEntry()
	local token = TakedownSys.StopToken + 1
	TakedownSys.StopToken = token

	State.InternalEmoteDepth += 1
	TakedownSys.triggerNativeGuiSlot(entry)

	if type(Mods.SaimaiEmoteMenuMod) == "table" then
		for fnName, fn in pairs(Mods.SaimaiEmoteMenuMod) do
			if type(fn) == "function" then
				local low = tostring(fnName):lower()
				if low:find("play") or low:find("start") or low:find("use") or low:find("trigger") or low:find("emote") then
					pcall(fn, entry.key, targetPlayer or targetChar)
				end
			end
		end
	end

	for _, rem in ipairs(TakedownSys.Remotes) do
		if rem and rem.Parent then
			if rem:IsA("RemoteEvent") then
				pcall(rem.FireServer, rem, entry.key, targetPlayer or targetChar)
				pcall(rem.FireServer, rem, "Play", entry.key, targetPlayer or targetChar)
			elseif rem:IsA("RemoteFunction") then
				task.spawn(pcall, rem.InvokeServer, rem, entry.key, targetPlayer or targetChar)
			end
		end
	end

	if entry.motorData and type(Mods.SaimaiMotorPlayer) == "table" then
		pcall(function()
			if type(Mods.SaimaiMotorPlayer.play) == "function" then
				Mods.SaimaiMotorPlayer.play(myChar, entry.motorData)
			elseif type(Mods.SaimaiMotorPlayer.Play) == "function" then
				Mods.SaimaiMotorPlayer.Play(myChar, entry.motorData)
			end
		end)
	end

	if entry.animId then
		pcall(function()
			if TakedownSys.ActiveTrack then
				TakedownSys.ActiveTrack:Stop(0.08)
				TakedownSys.ActiveTrack:Destroy()
				TakedownSys.ActiveTrack = nil
			end
			local animator = myHum:FindFirstChildOfClass("Animator") or myHum
			local anim = Instance.new("Animation")
			anim.AnimationId = entry.animId
			Cache.CustomInstances[anim] = true
			local track = animator:LoadAnimation(anim)
			track.Priority = Enum.AnimationPriority.Action4
			track.Looped = false
			track:Play(0.08, 1, 1.15)
			TakedownSys.ActiveTrack = track
			anim:Destroy()
		end)
	end

	State.InternalEmoteDepth -= 1

	local stopDelay = KnifeTakedownConfig.AutoStopDelay or 1.6
	if stopDelay > 0 then
		task.delay(stopDelay, function()
			if TakedownSys.StopToken == token then
				TakedownSys.stop()
			end
		end)
	end
end

function TakedownSys.canTriggerWithLoadout()
	if not KnifeTakedownConfig.Enabled then return false end
	local held = Helper.getHeldWeaponType()
	if KnifeTakedownConfig.RequireKnife then
		return held == "knife"
	end
	if held ~= nil then return true end
	local char = LocalPlayer.Character
	return char ~= nil and char:FindFirstChildOfClass("Tool") ~= nil
end

-- ============================================================================
-- 4. ตัวคัดกรองฝั่งคนตี vs คนโดนตี + หุ้มโมดูล VFX & CursedChainFinisher
-- ============================================================================
do
	local ExplicitAttackerFields = {
		"attacker", "Attacker", "attackerModel", "AttackerModel", "attackerPlayer", "AttackerPlayer",
		"attackerName", "AttackerName", "attackerDisplayName", "AttackerDisplayName", "attackerUserId", "AttackerUserId",
		"killer", "Killer", "killerModel", "KillerModel", "killerPlayer", "KillerPlayer",
		"killerUserId", "KillerUserId", "killerName", "KillerName", "killerDisplayName", "KillerDisplayName",
		"source", "Source", "owner", "Owner", "from", "From", "dealer", "Dealer", "by", "By",
		"weapon", "Weapon", "tool", "Tool",
	}
	local ExplicitVictimFields = {
		"victim", "Victim", "victimModel", "VictimModel", "victimPlayer", "VictimPlayer",
		"victimUserId", "VictimUserId", "victimName", "VictimName", "victimDisplayName", "VictimDisplayName",
		"target", "Target", "targetModel", "TargetModel", "targetPlayer", "TargetPlayer",
		"targetName", "TargetName", "targetUserId", "TargetUserId",
		"hitChar", "HitChar", "hitCharacter", "HitCharacter", "hitPlayer", "HitPlayer",
		"damaged", "Damaged", "defender", "Defender", "to", "To", "recipient", "Recipient",
	}
	local AmbiguousActorFields = {
		"player", "Player", "char", "Char", "character", "Character", "userId", "UserId",
	}

	VfxSys.ExplicitVictimFields = ExplicitVictimFields

	function VfxSys.analyzeCombatOwnership(args, n)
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
				if char and Helper.isTrackedWeaponModel(v) and v:IsDescendantOf(char) then
					explicitLocalAttacker = true
				elseif Helper.isCharacterOrPlayerInstance(v) then
					table.insert(charRefs, {
						isLocal = Helper.isLocalPlayerIdentity(v),
						isOther = Helper.isOtherPlayerIdentity(v),
						inst = v,
					})
				elseif v:IsA("BasePart") then
					if not detectedPos then detectedPos = v.Position end
					local m = v:FindFirstAncestorOfClass("Model")
					if m and m:FindFirstChildOfClass("Humanoid") then
						table.insert(charRefs, {
							isLocal = Helper.isLocalPlayerIdentity(m),
							isOther = Helper.isOtherPlayerIdentity(m),
							inst = m,
						})
					end
				end
			elseif type(v) == "string" and v ~= "" then
				if Helper.isLocalPlayerIdentity(v) then
					table.insert(charRefs, { isLocal = true, isOther = false, inst = LocalPlayer })
				elseif Helper.isOtherPlayerIdentity(v) then
					table.insert(charRefs, { isLocal = false, isOther = true, inst = v })
				end
			elseif type(v) == "table" then
				if v.isMine == true then explicitLocalAttacker = true end
				if v.isMine == false then explicitOtherAttacker = true end

				local p = v.pos or v.position or v.hitPos or v.HitPos or v.origin
				if typeof(p) == "Vector3" then detectedPos = p end

				for _, f in ipairs(ExplicitVictimFields) do
					local fv = v[f]
					if fv ~= nil then
						if Helper.isLocalPlayerIdentity(fv) then
							localIsVictim = true
						elseif Helper.isOtherPlayerIdentity(fv) or typeof(fv) == "Instance" then
							otherIsVictim = true
						end
					end
				end

				for _, f in ipairs(ExplicitAttackerFields) do
					local fv = v[f]
					if fv ~= nil then
						if Helper.isLocalPlayerIdentity(fv) then
							explicitLocalAttacker = true
						elseif Helper.isOtherPlayerIdentity(fv) then
							explicitOtherAttacker = true
						end
					end
				end

				for _, f in ipairs(AmbiguousActorFields) do
					local fv = v[f]
					if fv ~= nil then
						if Helper.isLocalPlayerIdentity(fv) then
							ambiguousLocal = true
						elseif Helper.isOtherPlayerIdentity(fv) then
							ambiguousOther = true
						end
					end
				end
			end
		end

		if localIsVictim or explicitOtherAttacker then return false end
		if explicitLocalAttacker then return true end
		if ambiguousOther and not ambiguousLocal then return false end
		if ambiguousLocal and not ambiguousOther then
			if otherIsVictim then return true end
			if detectedPos and char then
				local myRoot = char:FindFirstChild("HumanoidRootPart")
				if myRoot and (detectedPos - myRoot.Position).Magnitude < 3.4 then return false end
			end
			return (os.clock() - State.LastSwingTime) <= 1.2
		end

		if #charRefs >= 2 then
			return charRefs[1].isLocal and not charRefs[2].isLocal
		elseif #charRefs == 1 then
			local only = charRefs[1]
			if only.isOther then return false end
			if only.isLocal then
				if detectedPos and char then
					local myRoot = char:FindFirstChild("HumanoidRootPart")
					if myRoot and (detectedPos - myRoot.Position).Magnitude < 3.4 then return false end
				end
				return (os.clock() - State.LastSwingTime) <= 1.2
			end
		end

		return false
	end
end

function VfxSys.isKillPayload(args, n)
	for i = 1, n do
		local v = args[i]
		if v == true then
			return true
		elseif type(v) == "string" then
			local low = v:lower()
			if low:find("kill") or low:find("finisher") or low:find("dead") or low:find("death") or low:find("feed") or low:find("ace") then
				return true
			end
		elseif type(v) == "table" then
			if v.isKill == true or v.kill == true or v.killed == true or v.dead == true or v.isFinisher == true or v.isAce == true then
				return true
			end
		end
	end
	return false
end

function VfxSys.upgradeArgValue(val, sid, hitFx, forceHitMode)
	if val == "default" then
		return sid
	elseif forceHitMode and val == true then
		return false
	elseif forceHitMode and type(val) == "string" and val:lower() == "kill" then
		return "hit"
	elseif type(val) == "table" then
		for _, k in ipairs({ "skin", "Skin", "skinId", "SkinId", "weaponSkin", "WeaponSkin", "equippedSkin", "EquippedSkin", "SaimaiSkin" }) do
			if val[k] == nil or val[k] == "default" then val[k] = sid end
		end
		if hitFx then
			for _, k in ipairs({ "hitFx", "HitFx", "skinHitFx", "SkinHitFx", "fx", "Fx", "effect", "Effect" }) do
				if val[k] == nil or val[k] == "default" then val[k] = hitFx end
			end
		end
		if forceHitMode then
			if val.isKill ~= nil then val.isKill = false end
			if val.kill ~= nil then val.kill = false end
			if val.killed ~= nil then val.killed = false end
			if val.isFinisher ~= nil then val.isFinisher = false end
		end
		if val.killBorder ~= nil then val.killBorder = false end
		if val.KillBorder ~= nil then val.KillBorder = false end
		if val.showBorder ~= nil then val.showBorder = false end
		if val.screenFx ~= nil then val.screenFx = false end
		if val.ScreenFx ~= nil then val.ScreenFx = false end
		if val.vignette ~= nil then val.vignette = false end
		if val.Vignette ~= nil then val.Vignette = false end
		if val.blur ~= nil then val.blur = false end
		if val.Blur ~= nil then val.blur = false end
	end
	return val
end

do
	local IgnoredMethodNames = {
		preload = true, start = true, stop = true, get = true, init = true,
		update = true, step = true, render = true, tick = true,
		cleanup = true, destroy = true, dispose = true, cancel = true,
		trackweapon = true, untrackweapon = true, trackaura = true, untrackaura = true, startweaponarcs = true,
		newkit = true, newchain = true, attachpos = true, sampleat = true, pointat = true,
		tip = true, explode = true, updatedebris = true, setfade = true,
	}
	VfxSys.IgnoredMethodNames = IgnoredMethodNames

	function VfxSys.wrapModuleFunctions(mod, stampKey, skinFilter, role)
		if type(mod) ~= "table" then return end
		for k, fn in pairs(mod) do
			if type(fn) == "function" then
				local kLow = tostring(k):lower()
				if kLow:find("border") or kLow:find("vignette") or kLow:find("screenfx") then
					Helper.neuterClosure(fn)
					mod[k] = function() end
				elseif not IgnoredMethodNames[kLow] then
					mod[k] = function(...)
						local n = select("#", ...)
						local args = { ... }
						local isInternal = (State.InternalVfxDepth > 0)

						if not Helper.hasAnyCustomSkin() and not isInternal then
							return fn(...)
						end

						local isOurs = isInternal or VfxSys.analyzeCombatOwnership(args, n)
						if not isOurs then return fn(...) end

						local isKill = VfxSys.isKillPayload(args, n)
						if not isInternal and role == "hit" and DeathHitVfxConfig.DisableHitVfxOnAlive and not isKill then
							return fn(...)
						end
						if not isInternal and role == "kill" and DeathHitVfxConfig.UseHitVfxOnDeath and not DeathHitVfxConfig.KeepKillFinisher then
							return fn(...)
						end

						local wType = Helper.getActiveWeaponType()
						local sid = State.EquippedSkins[wType]
						if (not sid or sid == "default") and not isInternal then return fn(...) end
						local hitFx = Helper.getEquippedHitFx(wType)
						if skinFilter and not isInternal and not skinFilter(sid, hitFx) then return fn(...) end

						if stampKey then Cache.NativeFiredStamp[stampKey] = os.clock() end
						if n == 0 then return fn() end

						local forceHitMode = (not isInternal) and (role == "hit") and isKill and DeathHitVfxConfig.UseHitVfxOnDeath and (not DeathHitVfxConfig.KeepKillFinisher)
						for i = 1, n do
							args[i] = VfxSys.upgradeArgValue(args[i], sid or "shadowchain", hitFx, forceHitMode)
						end
						local r1, r2 = fn(table.unpack(args, 1, n))
						BorderSys.clearKillScreenEffects()
						return r1, r2
					end
				end
			end
		end
	end
end

VfxSys.wrapModuleFunctions(Mods.SkinHitFx, "skinHitFx", nil, "hit")
VfxSys.wrapModuleFunctions(Mods.FivemSkinFx, "skinHitFx", nil, "hit")
VfxSys.wrapModuleFunctions(Mods.HakuroModules.Attack, "attack", Helper.isHakuroSkin, "swing")
VfxSys.wrapModuleFunctions(Mods.HakuroModules.Impact, "impact", Helper.isHakuroSkin, "hit")
VfxSys.wrapModuleFunctions(Mods.HakuroModules.Combo, "impact", Helper.isHakuroSkin, "hit")
VfxSys.wrapModuleFunctions(Mods.HakuroModules.WeaponAudio, "audio", Helper.isHakuroSkin, "swing")
VfxSys.wrapModuleFunctions(Mods.HakuroModules.CombatAudio, "audio", Helper.isHakuroSkin, "hit")
VfxSys.wrapModuleFunctions(Mods.HakuroModules.KillAudio, "audio", Helper.isHakuroSkin, "kill")
VfxSys.wrapModuleFunctions(Mods.FinisherPlayer, "finisher", Helper.isChainFinisherSkin, "kill")
for _, m in ipairs(Mods.ExtraFinisherModules) do
	VfxSys.wrapModuleFunctions(m, "finisher", Helper.isChainFinisherSkin, "kill")
end

-- ============================================================================
-- 5. สแกนเทมเพลต VFX/Sound + สร้างเอฟเฟกต์โซ่ตรวน+วงเวทย์แดง (CursedChainFinisher)
-- ============================================================================
function VfxSys.hasVisualVfx(inst)
	if inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") or inst:IsA("Light") then return true end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then return true end
	end
	return false
end

task.spawn(function()
	local count = 0
	for _, root in ipairs({ Svc.ReplicatedStorage, Svc.SoundService, Svc.StarterPack, Svc.Lighting, Svc.ReplicatedFirst }) do
		local ok, list = pcall(root.GetDescendants, root)
		if ok and type(list) == "table" then
			for _, obj in ipairs(list) do
				count += 1
				if count % 600 == 0 then task.wait() end
				local nameLow = obj.Name:lower()
				local parentLow = obj.Parent and obj.Parent.Name:lower() or ""
				for _, sid in ipairs(SkinReg.KnownSkinKeywords) do
					if nameLow:find(sid, 1, true) or parentLow:find(sid, 1, true) then
						if obj:IsA("Sound") and obj.SoundId ~= "" then
							VfxSys.ServerSoundTemplates[sid] = VfxSys.ServerSoundTemplates[sid] or {}
							table.insert(VfxSys.ServerSoundTemplates[sid], obj)
						elseif (obj:IsA("Folder") or obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Attachment")) and VfxSys.hasVisualVfx(obj) then
							VfxSys.ServerVfxTemplates[sid] = VfxSys.ServerVfxTemplates[sid] or {}
							table.insert(VfxSys.ServerVfxTemplates[sid], obj)
						end
					end
				end
			end
		end
	end

	local preloadSounds = {}
	local function registerChainSound(uri)
		if type(uri) == "string" and uri ~= "" and uri:find("rbxassetid://") then
			local s = Instance.new("Sound")
			s.SoundId = uri
			table.insert(preloadSounds, s)
			for _, key in ipairs({ "shadowchain", "fm_cursedchain", "cursedchain" }) do
				VfxSys.ServerSoundTemplates[key] = VfxSys.ServerSoundTemplates[key] or {}
				table.insert(VfxSys.ServerSoundTemplates[key], s)
			end
		end
	end

	if type(Mods.FinisherConfig) == "table" and type(Mods.FinisherConfig.Sounds) == "table" then
		for _, v in pairs(Mods.FinisherConfig.Sounds) do
			if type(v) == "table" then
				registerChainSound(v.id)
				if type(v.layers) == "table" then
					for _, layer in ipairs(v.layers) do
						if type(layer) == "table" then
							registerChainSound(layer.id)
						end
					end
				end
			end
		end
	end

	for _, mod in ipairs({ Mods.FivemSkinFx, Mods.SkinHitFx, Mods.HakuroSoundConfig }) do
		if type(mod) == "table" then
			local sndTbl = mod.SOUNDS or mod.Sounds or mod
			if type(sndTbl) == "table" then
				for k, uri in pairs(sndTbl) do
					local low = tostring(k):lower()
					if low == "cursedchain" or low == "cursedchain_chain" or low == "cursedchain_boom" then
						registerChainSound(uri)
					else
						for _, sid in ipairs(SkinReg.KnownSkinKeywords) do
							if low:find(sid, 1, true) and type(uri) == "string" and uri:find("rbxassetid://") then
								local s = Instance.new("Sound")
								s.SoundId = uri
								VfxSys.ServerSoundTemplates[sid] = VfxSys.ServerSoundTemplates[sid] or {}
								table.insert(VfxSys.ServerSoundTemplates[sid], s)
							end
						end
					end
				end
			end
		end
	end

	if #preloadSounds > 0 then
		pcall(function()
			Svc.ContentProvider:PreloadAsync(preloadSounds)
		end)
	end
end)

function VfxSys.invokeModuleByRole(mod, roleKeywords, ...)
	if type(mod) ~= "table" then return false end
	local called = false
	local args = { ... }
	local argc = select("#", ...)

	State.InternalVfxDepth += 1
	for k, fn in pairs(mod) do
		if type(fn) == "function" then
			local low = tostring(k):lower()
			if not low:find("border") and not low:find("vignette") and not low:find("screenfx") and not VfxSys.IgnoredMethodNames[low] then
				for _, kw in ipairs(roleKeywords) do
					if low:find(kw) then
						if pcall(fn, table.unpack(args, 1, argc)) then called = true end
						break
					end
				end
			end
		end
	end
	State.InternalVfxDepth -= 1
	return called
end

do
	local SkinColorPalettes = {
		firered = { Color3.fromRGB(255, 65, 25), Color3.fromRGB(255, 210, 60) },
		purple = { Color3.fromRGB(170, 60, 255), Color3.fromRGB(235, 160, 255) },
		y2k = { Color3.fromRGB(255, 100, 205), Color3.fromRGB(115, 225, 255) },
		chicken = { Color3.fromRGB(255, 215, 50), Color3.fromRGB(255, 140, 25) },
		stlsaimai = { Color3.fromRGB(110, 240, 255), Color3.fromRGB(255, 120, 225) },
		hakuro = { Color3.fromRGB(240, 245, 255), Color3.fromRGB(185, 165, 255) },
		shadowchain = { Color3.fromRGB(235, 35, 55), Color3.fromRGB(145, 25, 45) },
		fm_cursedchain = { Color3.fromRGB(235, 35, 55), Color3.fromRGB(145, 25, 45) },
	}

	function VfxSys.emitServerVfxBurst(pos, skinId, hitFx, isKill)
		local holder = Instance.new("Part")
		holder.Name = isKill and "SaimaiVerifiedKillVfx" or "SaimaiVerifiedHitVfx"
		holder.Size = Vector3.new(0.2, 0.2, 0.2)
		holder.CFrame = CFrame.new(pos)
		holder.Anchored = true
		holder.CanCollide = false
		holder.CanTouch = false
		holder.CanQuery = false
		holder.Transparency = 1
		holder.Parent = workspace

		local usedTemplate = false
		local tplList = VfxSys.ServerVfxTemplates[skinId] or (hitFx and VfxSys.ServerVfxTemplates[tostring(hitFx):lower()])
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
						usedTemplate = true
						desc.Enabled = false
						local baseCnt = tonumber(desc:GetAttribute("EmitCount")) or 24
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

		local sndList = VfxSys.ServerSoundTemplates[skinId] or (hitFx and VfxSys.ServerSoundTemplates[tostring(hitFx):lower()])
		if sndList and #sndList > 0 then
			local chosen = sndList[math.random(1, #sndList)]:Clone()
			chosen.Volume = isKill and chosen.Volume or (chosen.Volume * 0.7)
			chosen.Parent = holder
			chosen:Play()
		end

		if isKill or not usedTemplate then
			local cols = SkinColorPalettes[skinId] or (hitFx and SkinColorPalettes[tostring(hitFx):lower()]) or { Color3.fromRGB(255, 230, 140), Color3.fromRGB(255, 140, 60) }
			local light = Instance.new("PointLight")
			light.Color = cols[1]
			light.Brightness = isKill and 4.5 or 2.5
			light.Range = isKill and 15 or 9
			light.Parent = holder

			local pe = Instance.new("ParticleEmitter")
			pe.Texture = (Mods.HakuroConfig and Mods.HakuroConfig.Textures and Mods.HakuroConfig.Textures.Sparks) or "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new(cols[1], cols[2])
			pe.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, isKill and 0.7 or 0.4),
				NumberSequenceKeypoint.new(1, 0),
			})
			pe.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.75, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			})
			pe.Lifetime = isKill and NumberRange.new(0.3, 0.7) or NumberRange.new(0.18, 0.35)
			pe.Speed = isKill and NumberRange.new(15, 28) or NumberRange.new(9, 16)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.LightEmission = 1
			pe.Rate = 0
			pe.Parent = holder
			pe:Emit(isKill and (usedTemplate and 12 or 28) or 12)
		end

		Svc.Debris:AddItem(holder, isKill and 1.6 or 0.8)
	end
end

-- เอฟเฟกต์โซ่ตรวน + วงเวทย์แดงพวยพุ่งจากพื้น (รองรับ ChainRig 3D ของตัวเกม + วงเวทย์พื้น/Beam)
function VfxSys.spawnCustomChainRingEffect(pos, victimChar)
	local groundPos = pos - Vector3.new(0, 2.7, 0)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	if LocalPlayer.Character then
		rayParams.FilterDescendantsInstances = { LocalPlayer.Character }
	end
	local ray = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), rayParams)
	if ray then
		groundPos = ray.Position + Vector3.new(0, 0.06, 0)
	end

	local root = Instance.new("Part")
	root.Name = "SaimaiCursedChainFinisherFx"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.CFrame = CFrame.new(groundPos)
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.Transparency = 1
	root.Parent = workspace
	Cache.CustomInstances[root] = true

	local crimson = Color3.fromRGB(235, 30, 50)
	local darkRed = Color3.fromRGB(135, 12, 24)
	local brightGoldRed = Color3.fromRGB(255, 110, 90)

	local light = Instance.new("PointLight")
	light.Color = crimson
	light.Brightness = 6
	light.Range = 22
	light.Parent = root

	-- 1) วงเวทย์สีแดงบนพื้น (2 ชั้นหมุนสวนทางกัน)
	local ringOuter = Instance.new("Part")
	ringOuter.Name = "MagicCircleOuter"
	ringOuter.Size = Vector3.new(11.5, 0.06, 11.5)
	ringOuter.CFrame = CFrame.new(groundPos)
	ringOuter.Anchored = true
	ringOuter.CanCollide = false
	ringOuter.CanTouch = false
	ringOuter.CanQuery = false
	ringOuter.Transparency = 1
	ringOuter.Parent = root

	local decal1 = Instance.new("Decal")
	decal1.Face = Enum.NormalId.Top
	decal1.Texture = (Mods.FinisherConfig and Mods.FinisherConfig.CircleTexture) or "rbxassetid://6023426926"
	decal1.Color3 = crimson
	decal1.Transparency = 0.05
	decal1.Parent = ringOuter

	local ringInner = Instance.new("Part")
	ringInner.Name = "MagicCircleInner"
	ringInner.Size = Vector3.new(7.2, 0.08, 7.2)
	ringInner.CFrame = CFrame.new(groundPos + Vector3.new(0, 0.02, 0))
	ringInner.Anchored = true
	ringInner.CanCollide = false
	ringInner.CanTouch = false
	ringInner.CanQuery = false
	ringInner.Transparency = 1
	ringInner.Parent = root

	local decal2 = Instance.new("Decal")
	decal2.Face = Enum.NormalId.Top
	decal2.Texture = "rbxassetid://6023426926"
	decal2.Color3 = brightGoldRed
	decal2.Transparency = 0.1
	decal2.Parent = ringInner

	-- 2) เสาแสง + ละอองไฟสีแดงพวยพุ่งจากพื้น
	local pillarAtt = Instance.new("Attachment")
	pillarAtt.Position = Vector3.new(0, 0.2, 0)
	pillarAtt.Parent = root

	local burstPe = Instance.new("ParticleEmitter")
	burstPe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	burstPe.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, brightGoldRed),
		ColorSequenceKeypoint.new(0.45, crimson),
		ColorSequenceKeypoint.new(1, darkRed),
	})
	burstPe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.85),
		NumberSequenceKeypoint.new(0.6, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	burstPe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	burstPe.Lifetime = NumberRange.new(0.7, 1.35)
	burstPe.Speed = NumberRange.new(10, 22)
	burstPe.EmissionDirection = Enum.NormalId.Top
	burstPe.SpreadAngle = Vector2.new(28, 28)
	burstPe.LightEmission = 1
	burstPe.Rate = 0
	burstPe.Parent = pillarAtt
	burstPe:Emit(48)

	-- 3) โซ่ตรวน 3D ของตัวเกม (ChainRig + BulkMoveTo) กรณีโหลดโมดูลครบ
	local rigChains = {}
	if type(Mods.ChainRig) == "table" and type(Mods.ChainRig.newKit) == "function" and type(Mods.ChainRig.newChain) == "function" then
		pcall(function()
			local rigFolder = Instance.new("Folder")
			rigFolder.Name = "ChainRig3D"
			rigFolder.Parent = root
			local kit = Mods.ChainRig.newKit(Mods.FinisherConfig or {}, 1, Mods.FinisherRoot or root)
			local targetPart = victimChar and (victimChar:FindFirstChild("HumanoidRootPart") or victimChar:FindFirstChildWhichIsA("BasePart"))
			for i = 1, 4 do
				local angle = (math.pi * 2 / 4) * i
				local anchorPt = groundPos + Vector3.new(math.cos(angle) * 5.2, 0, math.sin(angle) * 5.2)
				local ch = Mods.ChainRig.newChain(kit, rigFolder, {
					anchor = anchorPt,
					getAttach = function()
						if targetPart and targetPart.Parent then
							return targetPart.CFrame
						end
						return CFrame.new(groundPos + Vector3.new(0, 3.2, 0))
					end,
					finalLen = 9,
					maxLinks = 24,
					wrapLinks = 10,
					wrapRadius = 1.6,
					phase = i,
				})
				if ch then table.insert(rigChains, ch) end
			end
		end)
	end

	-- 4) โซ่ตรวน Beam 5 เส้นพุ่งขึ้นจากวงเวทย์ล้อมเป้าหมาย
	local chainTargets = {}
	local chainAngles = { 0, 72, 144, 216, 288 }
	for idx, deg in ipairs(chainAngles) do
		local rad = math.rad(deg)
		local radius = 4.6
		local startPt = groundPos + Vector3.new(math.cos(rad) * radius, 0, math.sin(rad) * radius)
		local endPt = groundPos + Vector3.new(math.cos(rad + 0.45) * 1.1, 7.2 + (idx % 2) * 1.4, math.sin(rad + 0.45) * 1.1)

		local a0 = Instance.new("Attachment")
		a0.WorldPosition = startPt
		a0.Parent = root

		local a1 = Instance.new("Attachment")
		a1.WorldPosition = startPt + Vector3.new(0, 0.3, 0)
		a1.Parent = root

		local beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Texture = (Mods.FinisherConfig and Mods.FinisherConfig.ChainTexture) or "rbxassetid://446111271"
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureLength = 2.2
		beam.TextureSpeed = 1.5
		beam.Color = ColorSequence.new(Color3.fromRGB(35, 10, 15), crimson)
		beam.Width0 = 0.85
		beam.Width1 = 0.65
		beam.LightEmission = 0.85
		beam.FaceCamera = true
		beam.Transparency = NumberSequence.new(0)
		beam.Parent = root

		table.insert(chainTargets, { att = a1, beam = beam, goalPos = endPt })
	end

	-- เสียงโซ่ตรวน + ระเบิดพลัง
	local sndList = VfxSys.ServerSoundTemplates["shadowchain"] or VfxSys.ServerSoundTemplates["fm_cursedchain"]
	if sndList and #sndList > 0 then
		for i = 1, math.min(#sndList, 2) do
			local s = sndList[i]:Clone()
			s.Volume = math.max(s.Volume, 1.0)
			s.Parent = root
			s:Play()
		end
	end

	-- อนิเมชันโซ่พุ่งขึ้น + วงเวทย์หมุน + BulkMoveTo โซ่ 3D + ค่อยๆ จางหาย
	task.spawn(function()
		local t0 = os.clock()
		local lastStep = t0
		local duration = 1.65
		local rng = Random.new()

		while root and root.Parent do
			local now = os.clock()
			local dt = math.max(1 / 120, now - lastStep)
			lastStep = now

			local elapsed = now - t0
			if elapsed >= duration then break end
			local alpha = elapsed / duration
			local extend = math.min(1, alpha / 0.22)
			local easeOut = 1 - (1 - extend) ^ 3

			ringOuter.CFrame = CFrame.new(groundPos) * CFrame.Angles(0, elapsed * 1.8, 0)
			ringInner.CFrame = CFrame.new(groundPos + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, -elapsed * 2.8, 0)

			for _, ch in ipairs(chainTargets) do
				ch.att.WorldPosition = ch.att.WorldPosition:Lerp(ch.goalPos, easeOut)
			end

			if #rigChains > 0 then
				local partsList = {}
				local cframesList = {}
				if elapsed < 1.15 then
					local prog = math.clamp(elapsed / 0.32, 0, 1)
					for _, c in ipairs(rigChains) do
						c.extend = prog
						c.w = prog
						c.wrapAlpha = 1 - prog
						c.wrapSpin = elapsed * 6
						pcall(c.update, c, elapsed, partsList, cframesList)
					end
				else
					local fadeProg = (elapsed - 1.15) / 0.50
					for _, c in ipairs(rigChains) do
						if not c.exploding and type(c.explode) == "function" then
							pcall(c.explode, c, groundPos + Vector3.new(0, 3, 0), rng)
						end
						if type(c.updateDebris) == "function" then
							pcall(c.updateDebris, c, dt, fadeProg, partsList, cframesList)
						end
					end
				end
				if #partsList > 0 then
					pcall(workspace.BulkMoveTo, workspace, partsList, cframesList, Enum.BulkMoveMode.FireCFrameChanged)
				end
			end

			if alpha > 0.65 then
				local fade = (alpha - 0.65) / 0.35
				decal1.Transparency = math.min(1, 0.05 + fade * 0.95)
				decal2.Transparency = math.min(1, 0.1 + fade * 0.9)
				light.Brightness = 6 * (1 - fade)
				for _, ch in ipairs(chainTargets) do
					ch.beam.Transparency = NumberSequence.new(math.min(1, fade))
				end
			end

			Svc.RunService.Heartbeat:Wait()
		end
		if root and root.Parent then root:Destroy() end
	end)

	Svc.Debris:AddItem(root, 2.0)
end

function VfxSys.playCursedChainFinisher(pos, victimChar, isMultiKillBonus)
	local char = LocalPlayer.Character
	local victimPlayer = victimChar and Svc.Players:GetPlayerFromCharacter(victimChar) or nil
	local played = false

	local finData = {
		attacker = char,
		attackerModel = char,
		attackerPlayer = LocalPlayer,
		killer = char,
		killerModel = char,
		killerPlayer = LocalPlayer,
		victim = victimChar,
		victimModel = victimChar,
		victimPlayer = victimPlayer,
		target = victimChar,
		targetModel = victimChar,
		targetPlayer = victimPlayer,
		position = pos,
		pos = pos,
		origin = pos,
		cframe = CFrame.new(pos),
		skin = "shadowchain",
		hitFx = "fm_cursedchain",
		isMine = true,
		isKill = true,
		multiKill = isMultiKillBonus == true,
		killBorder = false,
		showBorder = false,
		border = false,
		screenFx = false,
		vignette = false,
		blur = false,
	}

	State.InternalVfxDepth += 1

	if Mods.FinisherPlayer then
		if type(Mods.FinisherPlayer.play) == "function" then
			played = pcall(Mods.FinisherPlayer.play, finData) or played
			if not played then
				played = pcall(Mods.FinisherPlayer.play, victimChar, pos, LocalPlayer) or played
			end
		else
			played = VfxSys.invokeModuleByRole(Mods.FinisherPlayer, { "play", "start", "trigger", "spawn" }, finData) or played
		end
	end

	for _, m in ipairs(Mods.ExtraFinisherModules) do
		played = VfxSys.invokeModuleByRole(m, { "play", "start", "trigger", "spawn" }, finData) or played
	end

	if Mods.FivemSkinFx then
		if type(Mods.FivemSkinFx.play) == "function" then
			played = pcall(Mods.FivemSkinFx.play, "fm_cursedchain", pos, true, false) or played
		else
			played = VfxSys.invokeModuleByRole(Mods.FivemSkinFx, { "play", "kill", "finisher", "spawn" }, "fm_cursedchain", pos, true, false) or played
		end
	end

	State.InternalVfxDepth -= 1

	-- สร้างเอฟเฟกต์โซ่ตรวน 3D (ChainRig) + วงเวทย์แดงพวยพุ่งจากพื้นทันที
	VfxSys.spawnCustomChainRingEffect(pos, victimChar)
	BorderSys.clearKillScreenEffects()
	return true
end

function VfxSys.triggerSwingVFX(wType)
	local wModel, detectedType = Helper.getHeldWeaponModel()
	wType = wType or detectedType
	if not wType then return end

	local now = os.clock()
	State.LastSwingTime = now
	State.LastSwingWeapon = wType

	if (now - State.LastSwingVfxTime) < 0.14 then return end
	State.LastSwingVfxTime = now

	local skinId = State.EquippedSkins[wType]
	if not skinId or skinId == "default" then return end

	local hitFx = Helper.getEquippedHitFx(wType)
	local char = LocalPlayer.Character

	if wModel then
		for _, desc in ipairs(wModel:GetDescendants()) do
			if desc:IsA("Trail") or desc:IsA("Beam") then desc.Enabled = true end
		end
	end

	State.InternalVfxDepth += 1
	if Helper.isHakuroSkin(skinId, hitFx) and (now - Cache.NativeFiredStamp.attack) > 0.15 then
		local payload = {
			attacker = char,
			player = LocalPlayer,
			weapon = wModel,
			weaponType = wType,
			isMine = true,
		}
		if Mods.HakuroModules.Attack then
			VfxSys.invokeModuleByRole(Mods.HakuroModules.Attack, { "attack", "swing", "slash", "play", "trigger" }, wModel or char, payload)
		end
		if Mods.HakuroModules.WeaponAudio then
			VfxSys.invokeModuleByRole(Mods.HakuroModules.WeaponAudio, { "swing", "slash", "attack", "play" }, wModel or char, payload)
		end
	end
	State.InternalVfxDepth -= 1
end

function VfxSys.playHitVFXCore(pos, wType, victimChar)
	if typeof(pos) ~= "Vector3" then return end
	if victimChar and victimChar == LocalPlayer.Character then return end

	local now = os.clock()
	if victimChar then
		if Cache.HitVfxCooldown[victimChar] and (now - Cache.HitVfxCooldown[victimChar]) < 0.25 then return end
		Cache.HitVfxCooldown[victimChar] = now
	end

	wType = wType or Helper.getActiveWeaponType()
	local skinId = State.EquippedSkins[wType]
	if not skinId or skinId == "default" then return end

	if (now - State.LastComboTime) <= 3.5 then
		State.ComboCount += 1
	else
		State.ComboCount = 1
	end
	State.LastComboTime = now

	local hitFx = Helper.getEquippedHitFx(wType)
	local char = LocalPlayer.Character
	local wModel = char and (char:FindFirstChild(wType == "bat" and "SaimaiBat" or "SaimaiKnife") or Helper.getHeldWeaponModel())
	local nativePlayed = false

	State.InternalVfxDepth += 1

	if Helper.isHakuroSkin(skinId, hitFx) and (now - Cache.NativeFiredStamp.impact) > 0.18 then
		local payload = {
			attacker = char,
			target = victimChar,
			victim = victimChar,
			isMine = true,
			isKill = false,
			combo = State.ComboCount,
			weapon = wModel,
			weaponType = wType,
			killBorder = false,
			screenFx = false,
			vignette = false,
			blur = false,
		}
		if Mods.HakuroModules.Impact then
			if type(Mods.HakuroModules.Impact.play) == "function" then
				nativePlayed = pcall(Mods.HakuroModules.Impact.play, pos, payload) or nativePlayed
			else
				nativePlayed = VfxSys.invokeModuleByRole(Mods.HakuroModules.Impact, { "play", "hit", "impact", "spawn", "trigger" }, pos, payload) or nativePlayed
			end
		end
		if Mods.HakuroModules.Combo then
			VfxSys.invokeModuleByRole(Mods.HakuroModules.Combo, { "play", "combo", "hit", "add", "trigger" }, pos, State.ComboCount, payload)
		end
		if Mods.HakuroModules.CombatAudio then
			VfxSys.invokeModuleByRole(Mods.HakuroModules.CombatAudio, { "hit", "impact", "play" }, "hit", pos)
		end
	end

	if hitFx and hitFx ~= "" and (now - Cache.NativeFiredStamp.skinHitFx) > 0.18 then
		if Mods.SkinHitFx then
			if type(Mods.SkinHitFx.playHit) == "function" then
				nativePlayed = pcall(Mods.SkinHitFx.playHit, hitFx, pos, false, victimChar) or nativePlayed
			elseif type(Mods.SkinHitFx.play) == "function" then
				nativePlayed = pcall(Mods.SkinHitFx.play, hitFx, pos, false, victimChar) or nativePlayed
			end
		end
		if Mods.FivemSkinFx and Helper.isFivemSkin(skinId, hitFx) then
			if type(Mods.FivemSkinFx.play) == "function" then
				nativePlayed = pcall(Mods.FivemSkinFx.play, hitFx, pos, false, false) or nativePlayed
			else
				nativePlayed = VfxSys.invokeModuleByRole(Mods.FivemSkinFx, { "hit", "impact", "play", "spawn", "trigger" }, hitFx, pos, false, false) or nativePlayed
			end
		end
	end

	State.InternalVfxDepth -= 1

	if not nativePlayed then
		VfxSys.emitServerVfxBurst(pos, skinId, hitFx, false)
	end
	BorderSys.clearKillScreenEffects()
end

function VfxSys.triggerHitVFX(pos, wType, victimChar)
	if DeathHitVfxConfig.DisableHitVfxOnAlive then
		local hum = victimChar and victimChar:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health > 0 then return end
	end
	VfxSys.playHitVFXCore(pos, wType, victimChar)
end

-- ระบบเอฟเฟกต์หลังสังหาร (Death / Kill VFX) + เอฟเฟกต์โซ่ตรวน Shadow Chain & Multi-Kill 3+ / ACE
function VfxSys.triggerKillVFX(pos, wType, victimChar)
	if typeof(pos) ~= "Vector3" then return end
	if victimChar and victimChar == LocalPlayer.Character then return end

	local now = os.clock()
	if victimChar then
		if Cache.KillVfxCooldown[victimChar] and (now - Cache.KillVfxCooldown[victimChar]) < 2.2 then return end
		local hum = victimChar:FindFirstChildOfClass("Humanoid")
		if hum and Cache.KillVfxCooldown[hum] and (now - Cache.KillVfxCooldown[hum]) < 2.2 then return end
		Cache.KillVfxCooldown[victimChar] = now
		if hum then Cache.KillVfxCooldown[hum] = now end
		Cache.PendingDeathRecords[victimChar] = nil
	end

	-- นับจำนวนการสังหารต่อเนื่อง (Kill Streak / ACE)
	if (now - State.LastKillStreakTime) <= (DeathHitVfxConfig.MultiKillWindow or 10.0) then
		State.KillStreakCount += 1
	else
		State.KillStreakCount = 1
	end
	State.LastKillStreakTime = now

	wType = wType or Helper.getHeldWeaponType() or Helper.getActiveWeaponType()
	local skinId = State.EquippedSkins[wType]
	local hitFx = Helper.getEquippedHitFx(wType)
	local isShadowChainEquipped = Helper.isChainFinisherSkin(skinId, hitFx)

	local isMultiKill3Plus = DeathHitVfxConfig.MultiKillChainEnabled
		and (State.KillStreakCount >= (DeathHitVfxConfig.MultiKillThreshold or 3))

	if KnifeTakedownConfig.Enabled and KnifeTakedownConfig.TriggerOnKill then
		local activeW = wType or Helper.getHeldWeaponType() or State.LastSwingWeapon
		if not KnifeTakedownConfig.RequireKnife or activeW == "knife" then
			task.defer(TakedownSys.trigger, victimChar)
		end
	end

	State.LastKillVfxTime = now
	BorderSys.clearKillScreenEffects()

	-- ปล่อยเอฟเฟกต์โซ่ตรวน + วงเวทย์แดง ทันทีเมื่อถือ Shadow Chain หรือสังหารครบ 3+ ตัวต่อเนื่อง
	local triggeredChainAlready = false
	if (isShadowChainEquipped or isMultiKill3Plus) and (now - State.LastMultiKillFinisherTime) >= 0.35 then
		State.LastMultiKillFinisherTime = now
		Cache.NativeFiredStamp.finisher = now
		triggeredChainAlready = VfxSys.playCursedChainFinisher(pos, victimChar, isMultiKill3Plus)
	end

	if not skinId or skinId == "default" then
		BorderSys.clearKillScreenEffects()
		return
	end

	if DeathHitVfxConfig.UseHitVfxOnDeath then
		VfxSys.playHitVFXCore(pos, wType, victimChar)
	end

	if DeathHitVfxConfig.KeepKillFinisher or not DeathHitVfxConfig.UseHitVfxOnDeath then
		local char = LocalPlayer.Character
		local wModel = char and (char:FindFirstChild(wType == "bat" and "SaimaiBat" or "SaimaiKnife") or Helper.getHeldWeaponModel())
		local nativeKillPlayed = triggeredChainAlready

		State.InternalVfxDepth += 1

		-- 1) สกินตระกูล Hakuro (hk_hakuro)
		if Helper.isHakuroSkin(skinId, hitFx) then
			if Mods.HakuroModules.Impact and (now - Cache.NativeFiredStamp.impact) > 0.2 then
				local payload = {
					attacker = char,
					target = victimChar,
					victim = victimChar,
					isMine = true,
					isKill = true,
					killBorder = false,
					showBorder = false,
					border = false,
					screenFx = false,
					vignette = false,
					blur = false,
					weapon = wModel,
					weaponType = wType,
				}
				if type(Mods.HakuroModules.Impact.play) == "function" then
					nativeKillPlayed = pcall(Mods.HakuroModules.Impact.play, pos, payload) or nativeKillPlayed
				else
					nativeKillPlayed = VfxSys.invokeModuleByRole(Mods.HakuroModules.Impact, { "play", "hit", "impact", "spawn", "trigger" }, pos, payload) or nativeKillPlayed
				end
			end
			if Mods.HakuroModules.KillAudio then
				VfxSys.invokeModuleByRole(Mods.HakuroModules.KillAudio, { "kill", "play" }, pos)
			end
			if Mods.HakuroModules.CombatAudio then
				VfxSys.invokeModuleByRole(Mods.HakuroModules.CombatAudio, { "hit", "impact", "play" }, "kill", pos)
			end
		end

		-- 2) เอฟเฟกต์ประจำสกิน (SkinHitFx / FivemSkinFx)
		if hitFx and hitFx ~= "" and not isShadowChainEquipped and (now - Cache.NativeFiredStamp.skinHitFx) > 0.2 then
			if Mods.SkinHitFx and type(Mods.SkinHitFx.play) == "function" then
				nativeKillPlayed = pcall(Mods.SkinHitFx.play, hitFx, pos, false, victimChar) or nativeKillPlayed
			else
				nativeKillPlayed = VfxSys.invokeModuleByRole(Mods.SkinHitFx, { "play", "kill", "finisher", "hit", "impact" }, hitFx, pos, false, victimChar, wModel) or nativeKillPlayed
			end

			if Mods.FivemSkinFx and Helper.isFivemSkin(skinId, hitFx) then
				if type(Mods.FivemSkinFx.play) == "function" then
					nativeKillPlayed = pcall(Mods.FivemSkinFx.play, hitFx, pos, true, false) or nativeKillPlayed
				else
					nativeKillPlayed = VfxSys.invokeModuleByRole(Mods.FivemSkinFx, { "play", "kill", "finisher", "hit", "spawn" }, hitFx, pos, true, false) or nativeKillPlayed
				end
			end
		end

		State.InternalVfxDepth -= 1

		if not nativeKillPlayed then
			VfxSys.emitServerVfxBurst(pos, skinId, hitFx, true)
		end
	end

	BorderSys.clearKillScreenEffects()
	task.defer(BorderSys.clearKillScreenEffects)
end

-- ============================================================================
-- 6. ระบบไม้พลู & มีดปากฉลาม: ระบบฉีดแพ็กเก็ต Inject (ไม่ยิง Touch/ไม่แลค)
-- ============================================================================
Mods.SaimaiPackBat = Mods.SaimaiPackBat or (function()
	local m = Svc.ReplicatedStorage:FindFirstChild("SaimaiPack_Bat", true)
	if m and m:IsA("ModuleScript") then
		local ok, r = pcall(require, m)
		if ok and type(r) == "table" then return r end
	end
	return nil
end)()

local Swing = {
	Active = false,
	Id = 0,
	WeaponType = nil,
	WeaponModel = nil,
	Anchor = nil,
	Volume = nil,
	VolumeOffset = 0,
	MaxRange = 8,
	TouchParts = {},
	WindowStart = 0,
	WindowEnd = 0,
	LastPoll = 0,
	Damaged = {},
	NativeHit = {},
	Sent = {},
	Count = 0,
}

local SwingProfiles = {}
for _, pack in ipairs({ Mods.SaimaiPackBat, Mods.SaimaiPackKnife }) do
	if type(pack) == "table" then
		for id, clip in pairs(pack) do
			if type(clip) == "table" and type(clip.hit) == "number" and type(clip.dur) == "number" then
				SwingProfiles[tostring(id):lower()] = { hit = clip.hit, dur = clip.dur }
			end
		end
	end
end

local ProfileRules = {
	{ kw = "anti", score = 100 },
	{ kw = "short0", score = 95 },
	{ kw = "shortm90", score = 90 },
	{ kw = "walkattack", score = 85 },
	{ kw = "runattack", score = 80 },
	{ kw = "shortm180", score = 78 },
	{ kw = "short180", score = 76 },
	{ kw = "groundspot", score = 70 },
	{ kw = "low", score = 65 },
}

function CombatSys.getSwingProfile(wType, animName)
	local low = tostring(animName or ""):lower()
	if low ~= "" then
		local direct = SwingProfiles[low]
		if direct then return direct end
		for _, rule in ipairs(ProfileRules) do
			if low:find(rule.kw, 1, true) then
				for id, prof in pairs(SwingProfiles) do
					if id:find(rule.kw, 1, true) then return prof end
				end
			end
		end
	end
	if wType == "knife" then return { hit = BatCombatConfig.KnifeHitOffset, dur = 1.05 } end
	return { hit = BatCombatConfig.BatHitOffset, dur = 1.40 }
end

function CombatSys.getWeaponTouchParts(weaponModel)
	local list = {}
	if not weaponModel then return list end
	for _, desc in ipairs(weaponModel:GetDescendants()) do
		if desc:IsA("BasePart") and not Cache.CustomInstances[desc] then
			if not desc.CanTouch then desc.CanTouch = true end
			table.insert(list, desc)
		end
	end
	table.sort(list, function(a, b)
		return (a.Size.X * a.Size.Y * a.Size.Z) > (b.Size.X * b.Size.Y * b.Size.Z)
	end)
	local out = {}
	for i = 1, math.min(#list, 3) do out[i] = list[i] end
	return out
end

function CombatSys.buildInjectedArg(tplVal, targetChar, targetPlayer, targetHead, hitPos, actualLimb)
	if tplVal == "__TARGET_PLAYER__" then
		return targetPlayer or targetChar
	elseif tplVal == "__TARGET_CHAR__" then
		return targetChar
	elseif tplVal == "__TARGET_HEAD__" then
		return (BatCombatConfig.ForceHeadshot and targetHead) or actualLimb or targetHead
	elseif tplVal == "__TARGET_POS__" then
		return hitPos
	elseif type(tplVal) == "string" then
		local limbName = tplVal:match("^__TARGET_LIMB__:(.+)$") or tplVal:match("^__TARGET_LIMBNAME__:(.+)$")
		if limbName then
			if BatCombatConfig.ForceHeadshot and targetHead then
				return targetHead
			end
			return (targetChar and targetChar:FindFirstChild(limbName)) or actualLimb or targetHead
		end
	elseif type(tplVal) == "table" then
		local copy = {}
		for k, v in pairs(tplVal) do
			copy[k] = CombatSys.buildInjectedArg(v, targetChar, targetPlayer, targetHead, hitPos, actualLimb)
		end
		if BatCombatConfig.Crit100InstantKill then
			if copy.isCrit ~= nil then copy.isCrit = true end
			if copy.crit ~= nil then copy.crit = true end
			if copy.critical ~= nil then copy.critical = true end
			if copy.isCritical ~= nil then copy.isCritical = true end
			if copy.Crit ~= nil then copy.Crit = true end
			if copy.IsCrit ~= nil then copy.IsCrit = true end
			if copy.critChance ~= nil then copy.critChance = 100 end
			if copy.CritChance ~= nil then copy.CritChance = 100 end
			if copy.critRate ~= nil then copy.critRate = 1 end
		end
		if BatCombatConfig.ForceHeadshot and targetHead then
			if copy.headshot ~= nil then copy.headshot = true end
			if copy.isHeadshot ~= nil then copy.isHeadshot = true end
			if copy.Headshot ~= nil then copy.Headshot = true end
			if typeof(copy.hitPart) == "Instance" then copy.hitPart = targetHead end
			if typeof(copy.HitPart) == "Instance" then copy.HitPart = targetHead end
			if typeof(copy.part) == "Instance" then copy.part = targetHead end
			if typeof(copy.Instance) == "Instance" then copy.Instance = targetHead end
			if type(copy.partName) == "string" then copy.partName = "Head" end
			if type(copy.PartName) == "string" then copy.PartName = "Head" end
			if typeof(copy.hitPos) == "Vector3" then copy.hitPos = targetHead.Position end
			if typeof(copy.HitPos) == "Vector3" then copy.HitPos = targetHead.Position end
			if typeof(copy.Position) == "Vector3" then copy.Position = targetHead.Position end
		end
		return copy
	end
	return tplVal
end

function CombatSys.injectServerKillPacket(targetChar, limb, hits)
	if not BatCombatConfig.ServerHitInject then return false end
	local rem = State.CapturedCombatRemote
	if not rem or not rem.Parent or not State.CapturedCombatTemplate then return false end
	local hum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end

	local fallbackPart = limb
		or targetChar:FindFirstChild("HumanoidRootPart")
		or targetChar:FindFirstChildWhichIsA("BasePart")
	local headPart = targetChar:FindFirstChild("Head") or fallbackPart
	local chosenLimb = (BatCombatConfig.ForceHeadshot and headPart) or fallbackPart
	if not chosenLimb then return false end

	local plr = Svc.Players:GetPlayerFromCharacter(targetChar)
	local n = State.CapturedCombatArgCount
	local args = {}
	for i = 1, n do
		args[i] = CombatSys.buildInjectedArg(State.CapturedCombatTemplate[i], targetChar, plr, headPart, chosenLimb.Position, chosenLimb)
	end

	local count = math.clamp(hits or BatCombatConfig.CritBurstHits or 1, 1, 5)
	if rem:IsA("RemoteEvent") then
		pcall(rem.FireServer, rem, table.unpack(args, 1, n))
		if count > 1 then
			task.spawn(function()
				for i = 2, count do
					task.wait(0.04)
					if hum.Health <= 0 or not rem.Parent then break end
					pcall(rem.FireServer, rem, table.unpack(args, 1, n))
				end
			end)
		end
	elseif rem:IsA("RemoteFunction") then
		task.spawn(pcall, rem.InvokeServer, rem, table.unpack(args, 1, n))
	end
	return true
end

local SwingOverlapParams = OverlapParams.new()
SwingOverlapParams.FilterType = Enum.RaycastFilterType.Exclude
SwingOverlapParams.MaxParts = 24

function CombatSys.deliverHit(targetChar, limb)
	if Swing.Sent[targetChar] then return end

	local hits = math.max(1, BatCombatConfig.CritBurstHits or ((Swing.WeaponType == "knife") and BatCombatConfig.KnifeBurstHits or BatCombatConfig.BatBurstHits))

	if BatCombatConfig.ServerHitInject and not Swing.NativeHit[targetChar] then
		local injected = CombatSys.injectServerKillPacket(targetChar, limb, hits)
		if injected then
			Swing.Sent[targetChar] = true
			Swing.Count += 1
		end
	end
end

function CombatSys.registerHit(targetChar, hitPart)
	if not Swing.Active or not targetChar or targetChar == LocalPlayer.Character then return end
	if Swing.Damaged[targetChar] then return end

	local hum = targetChar:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	local maxTargets = BatCombatConfig.MultiTargetCleave and (BatCombatConfig.MaxTargetsPerSwing or 4) or 1
	if Swing.Count >= maxTargets then return end

	Swing.Damaged[targetChar] = true

	local limb = hitPart
	if BatCombatConfig.ForceHeadshot then
		local head = targetChar:FindFirstChild("Head")
		if head then limb = head end
	end

	Helper.recordAttackedTarget(targetChar)

	if KnifeTakedownConfig.Enabled and KnifeTakedownConfig.TriggerOnHit
		and (not KnifeTakedownConfig.RequireKnife or Swing.WeaponType == "knife") then
		task.defer(TakedownSys.trigger, targetChar)
	end

	CombatSys.deliverHit(targetChar, limb)

	if hum.Health <= 0 then
		NetSys.handleTargetDeathEvent(hum, targetChar)
	end
end

function CombatSys.pollHitbox()
	if not BatCombatConfig.Crit100InstantKill then
		CombatSys.endSwing()
		return
	end

	local myChar = LocalPlayer.Character
	local vol, anchor = Swing.Volume, Swing.Anchor
	if not myChar or not vol or not vol.Parent or not anchor or not anchor.Parent
		or not Swing.WeaponModel or not Swing.WeaponModel:IsDescendantOf(myChar) then
		CombatSys.endSwing()
		return
	end

	local maxTargets = BatCombatConfig.MultiTargetCleave and (BatCombatConfig.MaxTargetsPerSwing or 4) or 1
	if Swing.Count >= maxTargets then return end

	vol.CFrame = anchor.CFrame * CFrame.new(0, Swing.VolumeOffset, 0)
	SwingOverlapParams.FilterDescendantsInstances = { myChar }

	local ok, parts = pcall(workspace.GetPartsInPart, workspace, vol, SwingOverlapParams)
	if ok and type(parts) == "table" then
		local seen = {}
		for _, part in ipairs(parts) do
			if part and not part:IsDescendantOf(myChar) then
				local model = part:FindFirstAncestorOfClass("Model")
				if model and not seen[model] then
					seen[model] = true
					CombatSys.registerHit(model, part)
					if Swing.Count >= maxTargets then return end
				end
			end
		end
	end

	if Swing.Count < maxTargets then
		local myRoot = myChar:FindFirstChild("HumanoidRootPart")
		if myRoot then
			for _, plr in ipairs(Svc.Players:GetPlayers()) do
				local tChar = plr.Character
				if plr ~= LocalPlayer and tChar and not Swing.Damaged[tChar] then
					local tRoot = tChar:FindFirstChild("HumanoidRootPart")
					local tHum = tChar:FindFirstChildOfClass("Humanoid")
					if tRoot and tHum and tHum.Health > 0 then
						local delta = tRoot.Position - myRoot.Position
						local dist = delta.Magnitude
						if dist > 0.2 and dist <= Swing.MaxRange * 0.92
							and myRoot.CFrame.LookVector:Dot(delta.Unit) >= 0.35 then
							CombatSys.registerHit(tChar, tChar:FindFirstChild("Head") or tRoot)
							if Swing.Count >= maxTargets then return end
						end
					end
				end
			end
		end
	end
end

function CombatSys.endSwing()
	Swing.Active = false
	if Swing.Volume then Swing.Volume:Destroy() end
	Swing.Volume = nil
	Swing.WeaponModel = nil
	Swing.Anchor = nil
	Swing.TouchParts = {}
end

function CombatSys.beginSwing(wType, profile)
	CombatSys.endSwing()
	if not BatCombatConfig.Crit100InstantKill then return end

	local myChar = LocalPlayer.Character
	if not myChar then return end

	local wModel, detected = Helper.getHeldWeaponModel()
	wType = wType or detected
	if not wModel or (wType ~= "bat" and wType ~= "knife") then return end

	local anchor = wModel:FindFirstChild("MeshAnchor")
		or wModel:FindFirstChild("Handle")
		or wModel:FindFirstChildWhichIsA("BasePart")
	if not anchor or not anchor:IsA("BasePart") then return end

	local mult = math.max(1.0, BatCombatConfig.HitboxMultiplier or 1.85)
	local isKnife = (wType == "knife")
	local length = (isKnife and 3.6 or 4.5) * mult
	local width = (isKnife and 2.2 or 2.4) * mult

	local vol = Instance.new("Part")
	vol.Name = "SaimaiSwingVolume"
	vol.Size = Vector3.new(width, length, width)
	vol.CFrame = anchor.CFrame * CFrame.new(0, length * 0.4, 0)
	vol.Transparency = 1
	vol.Anchored = true
	vol.CanCollide = false
	vol.CanQuery = false
	vol.CanTouch = false
	vol.Massless = true
	Cache.CustomInstances[vol] = true
	vol.Parent = workspace

	Swing.Active = true
	Swing.Id += 1
	Swing.WeaponType = wType
	Swing.WeaponModel = wModel
	Swing.Anchor = anchor
	Swing.Volume = vol
	Swing.VolumeOffset = length * 0.4
	Swing.TouchParts = CombatSys.getWeaponTouchParts(wModel)
	Swing.MaxRange = (isKnife and BatCombatConfig.KnifeReachBase or BatCombatConfig.BatReachBase) * mult
	Swing.Damaged = {}
	Swing.NativeHit = {}
	Swing.Sent = {}
	Swing.Count = 0
	Swing.LastPoll = 0

	local hit = (profile and profile.hit) or (isKnife and BatCombatConfig.KnifeHitOffset or BatCombatConfig.BatHitOffset)
	local dur = (profile and profile.dur) or 1.2
	local now = os.clock()

	Swing.WindowStart = now + math.max(0.02, hit * 0.8)
	Swing.WindowEnd = now + math.min(hit + (BatCombatConfig.HitWindowPad or 0.30), dur * 0.92)

	local myId = Swing.Id
	task.delay((Swing.WindowEnd - now) + 0.2, function()
		if Swing.Id == myId and Swing.Active then CombatSys.endSwing() end
	end)
end

function CombatSys.applyWeaponHitbox(weaponModel)
	if not weaponModel then return end
	local wType = Helper.detectWeaponType(weaponModel)
	if wType ~= "bat" and wType ~= "knife" then return end
	CombatSys.getWeaponTouchParts(weaponModel)
end

function CombatSys.executeCritInstantKillBurst(targetModel, weaponAnchor, fallbackHitPart)
	CombatSys.registerHit(targetModel, fallbackHitPart or weaponAnchor)
end

function CombatSys.triggerSwingAreaSweep()
end

function CombatSys.onWeaponSwingStarted(wType, animName)
	local _, detectedType = Helper.getHeldWeaponModel()
	wType = wType or detectedType
	if wType ~= "bat" and wType ~= "knife" then return end

	State.LastSwingTime = os.clock()
	State.LastSwingWeapon = wType

	if BatCombatConfig.Crit100InstantKill then
		CombatSys.beginSwing(wType, CombatSys.getSwingProfile(wType, animName))
	end
	VfxSys.triggerSwingVFX(wType)

	if KnifeTakedownConfig.Enabled and KnifeTakedownConfig.TriggerOnSwing and TakedownSys.canTriggerWithLoadout() then
		task.defer(TakedownSys.trigger, nil)
	end
end

Svc.RunService.Heartbeat:Connect(function()
	if not Swing.Active then return end
	local now = os.clock()
	if now > Swing.WindowEnd then
		CombatSys.endSwing()
	elseif now >= Swing.WindowStart and (now - Swing.LastPoll) >= 0.045 then
		Swing.LastPoll = now
		CombatSys.pollHitbox()
	end
end)

-- ============================================================================
-- 7. ดัก RemoteEvents + KillFeed UI (เปลี่ยนเฉพาะตอนเราถือไม้/มีดและเป็นชื่อเราฆ่าเท่านั้น!)
-- ============================================================================
function NetSys.rewriteVfxEventArgs(...)
	if not Helper.hasAnyCustomSkin() then return ... end
	local n = select("#", ...)
	if n == 0 then return ... end
	local args = { ... }

	if not VfxSys.analyzeCombatOwnership(args, n) then return ... end

	local char = LocalPlayer.Character
	local detectedWType = nil
	local detectedPos = nil
	local detectedKill = VfxSys.isKillPayload(args, n)
	local detectedVictim = nil

	for i = 1, n do
		local v = args[i]
		if typeof(v) == "Vector3" then
			detectedPos = v
		elseif typeof(v) == "Instance" then
			if char and v:IsDescendantOf(char) then
				local wt = Helper.detectWeaponType(v)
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
				if m and m:FindFirstChildOfClass("Humanoid") and m ~= char then detectedVictim = m end
			end
		elseif type(v) == "string" then
			local low = v:lower()
			if low == "bat" or low == "saimaibat" then detectedWType = "bat"
			elseif low == "knife" or low == "saimaiknife" then detectedWType = "knife"
			elseif Helper.isOtherPlayerIdentity(v) then
				local vicChar = Helper.resolveCharacterFromValue(v)
				if vicChar and vicChar ~= char then
					detectedVictim = vicChar
					local hrp = vicChar:FindFirstChild("HumanoidRootPart")
					if hrp and not detectedPos then detectedPos = hrp.Position end
				end
			end
		elseif type(v) == "table" then
			local p = v.pos or v.position or v.hitPos or v.HitPos or v.origin
			if typeof(p) == "Vector3" then detectedPos = p end
			for _, f in ipairs(VfxSys.ExplicitVictimFields) do
				local vicChar = Helper.resolveCharacterFromValue(v[f])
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
				if low:find("knife") or low:find("shark") then detectedWType = "knife"
				elseif low:find("bat") then detectedWType = "bat" end
			end
		end
	end

	local wType = detectedWType or Helper.getHeldWeaponType() or Helper.getActiveWeaponType()
	local sid = State.EquippedSkins[wType]
	if not sid or sid == "default" then return ... end

	if detectedVictim then
		Helper.recordAttackedTarget(detectedVictim)
		local hum = detectedVictim:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health <= 0 then detectedKill = true end
		if detectedKill then Helper.markVerifiedKill(detectedVictim) end
	end

	if DeathHitVfxConfig.DisableHitVfxOnAlive and not detectedKill then return ... end

	local hitFx = Helper.getEquippedHitFx(wType)
	for i = 1, n do
		args[i] = VfxSys.upgradeArgValue(args[i], sid, hitFx, false)
	end

	if detectedPos then
		if detectedKill then
			task.defer(VfxSys.triggerKillVFX, detectedPos, wType, detectedVictim)
		elseif not DeathHitVfxConfig.DisableHitVfxOnAlive then
			task.defer(VfxSys.triggerHitVFX, detectedPos, wType, detectedVictim)
		end
	end

	return table.unpack(args, 1, n)
end

-- ดัก FinisherEvent ของ CursedChainFinisherClient โดยตรง
function NetSys.hookFinisherEvent(remote)
	if not Ext.getconnections or not Ext.hookfunction then return end
	if not remote or not remote:IsA("RemoteEvent") then return end

	pcall(function()
		for _, conn in ipairs(Ext.getconnections(remote.OnClientEvent)) do
			local fn = conn.Function
			if fn and not Ext.iscclosure(fn) and not Cache.WrappedCallbacks[fn] then
				Cache.WrappedCallbacks[fn] = true
				local origFn
				origFn = Ext.hookfunction(fn, Ext.newcclosure(function(cmd, payload, ...)
					if cmd == "play" and type(payload) == "table" and Helper.hasAnyCustomSkin() then
						local isOurs = VfxSys.analyzeCombatOwnership({ payload }, 1)
						if isOurs then
							local wType = Helper.getHeldWeaponType() or Helper.getActiveWeaponType()
							local sid = State.EquippedSkins[wType]
							local hitFx = Helper.getEquippedHitFx(wType)
							local isMulti3 = DeathHitVfxConfig.MultiKillChainEnabled
								and (State.KillStreakCount >= (DeathHitVfxConfig.MultiKillThreshold or 3))
							if not Helper.isChainFinisherSkin(sid, hitFx) and not isMulti3 then
								return nil
							end
							Cache.NativeFiredStamp.finisher = os.clock()
							payload = VfxSys.upgradeArgValue(payload, "shadowchain", "fm_cursedchain", false)
						end
					end
					return origFn(cmd, payload, ...)
				end))
			end
		end
	end)
end

function NetSys.hookVfxRemote(remote)
	if not Ext.getconnections or not Ext.hookfunction then return end
	if not remote or not remote:IsA("RemoteEvent") then return end

	if remote == Mods.FinisherEvent or (Mods.FinisherRoot and remote:IsDescendantOf(Mods.FinisherRoot)) then
		NetSys.hookFinisherEvent(remote)
		return
	end

	local low = remote.Name:lower()
	if low:find("guard") or low:find("ban") or low:find("kick") or low:find("report") or low:find("anti")
		or low:find("move") or low:find("pos") or low:find("sync") or low:find("replicat") or low:find("ping") then
		return
	end
	if low:find("fx") or low:find("hit") or low:find("kill") or low:find("skin") or low:find("hakuro") or low:find("finisher") or low:find("feed") then
		pcall(function()
			for _, conn in ipairs(Ext.getconnections(remote.OnClientEvent)) do
				local fn = conn.Function
				if fn and not Ext.iscclosure(fn) and not Cache.WrappedCallbacks[fn] then
					Cache.WrappedCallbacks[fn] = true
					local origFn
					origFn = Ext.hookfunction(fn, Ext.newcclosure(function(...)
						return origFn(NetSys.rewriteVfxEventArgs(...))
					end))
				end
			end
		end)
	end
end

task.spawn(function()
	local ok, list = pcall(Svc.ReplicatedStorage.GetDescendants, Svc.ReplicatedStorage)
	if ok and type(list) == "table" then
		for i, obj in ipairs(list) do
			if i % 600 == 0 then task.wait() end
			if obj:IsA("RemoteEvent") then NetSys.hookVfxRemote(obj) end
		end
	end
end)

Svc.ReplicatedStorage.DescendantAdded:Connect(function(obj)
	if obj:IsA("RemoteEvent") then task.defer(NetSys.hookVfxRemote, obj) end
end)

function NetSys.findBestOtherPlayerInText(cleanText, minPosAfter)
	local bestPlayer = nil
	local bestPos = math.huge
	for _, p in ipairs(Svc.Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local pos = Helper.findPlayerMatchInText(cleanText, p)
			if pos and (not minPosAfter or pos > minPosAfter) and pos < bestPos then
				bestPos = pos
				bestPlayer = p
			end
		end
	end
	return bestPlayer, bestPos
end

function NetSys.isMultiRowFeedList(container)
	if not container or container:IsA("TextLabel") or container:IsA("TextButton") then return false end
	if container:IsA("ScrollingFrame") then return true end
	local listLayout = container:FindFirstChildWhichIsA("UIListLayout")
	if listLayout and listLayout.FillDirection == Enum.FillDirection.Vertical then
		local frameChildren = 0
		for _, ch in ipairs(container:GetChildren()) do
			if ch:IsA("GuiObject") and ch.Visible then
				frameChildren += 1
				if frameChildren >= 2 then return true end
			end
		end
	end
	return false
end

-- เปลี่ยนแบนเนอร์/ไอคอนใน KillFeed เฉพาะแถวที่ "เราถือไม้/มีด" และ "ชื่อคนฆ่าเป็นชื่อเรา" เท่านั้น!
local KillFeedFallbackPalettes = {
	firered = { bg = Color3.fromRGB(115, 30, 20), stroke = Color3.fromRGB(255, 95, 45) },
	purple = { bg = Color3.fromRGB(70, 28, 115), stroke = Color3.fromRGB(190, 100, 255) },
	y2k = { bg = Color3.fromRGB(105, 35, 95), stroke = Color3.fromRGB(115, 225, 255) },
	chicken = { bg = Color3.fromRGB(110, 75, 18), stroke = Color3.fromRGB(255, 215, 50) },
	stlsaimai = { bg = Color3.fromRGB(28, 75, 105), stroke = Color3.fromRGB(110, 240, 255) },
	hakuro = { bg = Color3.fromRGB(58, 52, 88), stroke = Color3.fromRGB(235, 240, 255) },
	shadowchain = { bg = Color3.fromRGB(95, 18, 28), stroke = Color3.fromRGB(235, 40, 60) },
}

function NetSys.applySkinToKillfeedRow(item, wType, skinId)
	if not item or not wType or not skinId or skinId == "default" then return end

	local kfData = (Mods.KillFeedSkins and type(Mods.KillFeedSkins.get) == "function")
		and Mods.KillFeedSkins.get(wType, skinId)
		or nil

	pcall(function()
		local appliedCustomAsset = false
		if type(kfData) == "table" then
			for _, desc in ipairs(item:GetDescendants()) do
				if desc:IsA("ImageLabel") then
					local low = desc.Name:lower()
					if low:find("icon") or low:find("weapon") or (desc.AbsoluteSize.X > 0 and math.abs(desc.AbsoluteSize.X - desc.AbsoluteSize.Y) <= 6 and desc.AbsoluteSize.X <= 42) then
						if kfData.icon then
							desc.Image = kfData.icon
							if kfData.iconRectSize then desc.ImageRectSize = kfData.iconRectSize end
							if kfData.iconRectOffset then desc.ImageRectOffset = kfData.iconRectOffset end
							appliedCustomAsset = true
						end
					elseif low:find("banner") or low:find("bg") or desc.AbsoluteSize.X > 90 then
						if kfData.banner then
							desc.Image = kfData.banner
							if kfData.bannerRectSize then desc.ImageRectSize = kfData.bannerRectSize end
							if kfData.bannerRectOffset then desc.ImageRectOffset = kfData.bannerRectOffset end
							appliedCustomAsset = true
						end
					end
				end
			end
		end

		-- ปรับสีกรอบ/พื้นหลังแถว KillFeed ให้เข้ากับธีมสกินที่ถือ
		local pal = KillFeedFallbackPalettes[skinId]
		if pal then
			if item:IsA("Frame") or item:IsA("CanvasGroup") then
				item.BackgroundColor3 = pal.bg
			end
			for _, desc in ipairs(item:GetDescendants()) do
				if desc:IsA("UIStroke") then
					desc.Color = pal.stroke
				elseif not appliedCustomAsset and desc:IsA("ImageLabel") and desc.AbsoluteSize.X > 90 then
					desc.ImageColor3 = pal.bg
				end
			end
		end
	end)
end

-- เดินขึ้นไปหา Root ของแถว KillFeed 1 บรรทัด (ไม่ให้เผลอไปจับ Container รวมทุกแถว)
function NetSys.resolveFeedRowRoot(inst)
	local cur = inst
	while cur and cur.Parent do
		if NetSys.isMultiRowFeedList(cur.Parent) then
			return cur
		end
		local pLow = cur.Parent.Name:lower()
		if cur.Parent:IsA("ScreenGui") or pLow:find("feed") or pLow:find("kill") then
			if not NetSys.isMultiRowFeedList(cur) then
				return cur
			end
		end
		cur = cur.Parent
	end
	return inst
end

function NetSys.checkKillfeedItem(rawItem)
	if not rawItem or not rawItem.Parent then return end
	local item = NetSys.resolveFeedRowRoot(rawItem)
	if not item or not item.Parent or Cache.ProcessedFeedItems[item] then return end
	if NetSys.isMultiRowFeedList(item) then return end

	local labels = {}
	if item:IsA("TextLabel") or item:IsA("TextButton") then
		table.insert(labels, item)
	else
		for _, d in ipairs(item:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") then table.insert(labels, d) end
		end
	end
	if #labels == 0 or #labels > 10 then return end

	-- ตรวจให้ชัวร์ 100% ว่าแถวนี้ "ชื่อเราอยู่ฝั่งคนฆ่า" (ซ้ายสุด / ก่อนชื่อคนตาย)
	local killerLabelX = nil
	local killerLabelY = nil
	local victimPlayer = nil

	for _, lbl in ipairs(labels) do
		local clean = Helper.stripRichText(lbl.Text or "")
		if clean ~= "" then
			local myPos = Helper.findPlayerMatchInText(clean, LocalPlayer)
			if myPos then
				local sameLineVic, vicPos = NetSys.findBestOtherPlayerInText(clean, nil)
				if sameLineVic and vicPos then
					if myPos < vicPos then
						victimPlayer = sameLineVic
						break
					else
						return
					end
				else
					killerLabelX = lbl.AbsolutePosition.X
					killerLabelY = lbl.AbsolutePosition.Y
				end
			end
		end
	end

	if not victimPlayer and killerLabelX and killerLabelY then
		local bestX = math.huge
		for _, lbl in ipairs(labels) do
			local clean = Helper.stripRichText(lbl.Text or "")
			if clean ~= "" and not Helper.findPlayerMatchInText(clean, LocalPlayer) then
				local cand = NetSys.findBestOtherPlayerInText(clean, nil)
				if cand then
					local dy = math.abs(lbl.AbsolutePosition.Y - killerLabelY)
					local dx = lbl.AbsolutePosition.X - killerLabelX
					if dy <= 18 then
						if dx > 5 and lbl.AbsolutePosition.X < bestX then
							bestX = lbl.AbsolutePosition.X
							victimPlayer = cand
						elseif dx < -5 then
							return
						end
					end
				end
			end
		end
	end

	if victimPlayer and victimPlayer.Character then
		Cache.ProcessedFeedItems[item] = true
		local vChar = victimPlayer.Character
		Helper.markVerifiedKill(vChar)

		local pending = Cache.PendingDeathRecords[vChar]
		local pos = (pending and (os.clock() - pending.time) <= 1.5 and pending.pos)
			or Helper.getTargetRootPosition(vChar)

		-- เช็กอาวุธที่เราถืออยู่จริง (หรือเพิ่งใช้ตีภายใน 1.5 วิ) เท่านั้น! ถ้าไม่ได้ถือไม้/มีดจะไม่เปลี่ยน KillFeed มั่ว
		local heldWType = Helper.getHeldWeaponType()
		local wType = heldWType
			or (pending and pending.wType)
			or (((os.clock() - State.LastSwingTime) <= 1.5) and State.LastSwingWeapon or nil)

		if wType then
			local sid = State.EquippedSkins[wType]
			if sid and sid ~= "default" then
				NetSys.applySkinToKillfeedRow(item, wType, sid)
			end
		end

		if pos then
			VfxSys.triggerKillVFX(pos, wType or Helper.getActiveWeaponType(), vChar)
		end
	end
end

function NetSys.bindKillfeedContainer(container)
	if not container or Cache.CustomInstances[container] then return end
	local low = container.Name:lower()
	if not (low:find("feed") or low:find("kill") or low:find("notice") or low:find("notify")) then return end

	local function hookLabel(lbl)
		if not lbl or not (lbl:IsA("TextLabel") or lbl:IsA("TextButton")) or Cache.HookedFeedLabels[lbl] then return end
		Cache.HookedFeedLabels[lbl] = true
		local createdAt = os.clock()
		local conn
		conn = lbl:GetPropertyChangedSignal("Text"):Connect(function()
			if (os.clock() - createdAt) > 1.2 then
				if conn then conn:Disconnect() end
				return
			end
			NetSys.checkKillfeedItem(lbl)
		end)
		task.delay(1.25, function()
			if conn then conn:Disconnect() end
		end)
		task.defer(NetSys.checkKillfeedItem, lbl)
	end

	for _, desc in ipairs(container:GetDescendants()) do
		if desc:IsA("TextLabel") or desc:IsA("TextButton") then
			hookLabel(desc)
		end
	end

	container.DescendantAdded:Connect(function(desc)
		if desc:IsA("TextLabel") or desc:IsA("TextButton") then
			hookLabel(desc)
		elseif desc:IsA("Frame") or desc:IsA("CanvasGroup") then
			task.defer(NetSys.checkKillfeedItem, desc)
		end
	end)
end

pcall(function()
	local pgui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
	if pgui then
		BorderSys.clearKillScreenEffects()

		pgui.ChildAdded:Connect(function(child)
			if BorderSys.isScreenBorderGuiObject(child) then
				BorderSys.lockOutBorderGui(child)
				return
			end
			NetSys.bindKillfeedContainer(child)
		end)

		for _, child in ipairs(pgui:GetChildren()) do
			NetSys.bindKillfeedContainer(child)
		end
	end
end)

Svc.UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local held = Helper.getHeldWeaponType()
		if held then
			CombatSys.onWeaponSwingStarted(held)
		end
	end
end)

function NetSys.isConfirmedOurHit(hum, targetChar, isDeathCheck)
	local now = os.clock()

	if isDeathCheck then
		local verifiedAt = Cache.VerifiedKillTargets[hum] or (targetChar and Cache.VerifiedKillTargets[targetChar])
		if verifiedAt and (now - verifiedAt) <= 3.0 then return true end

		local attackedAt = Cache.RecentAttackedTargets[hum] or (targetChar and Cache.RecentAttackedTargets[targetChar])
		if attackedAt and (now - attackedAt) <= 1.8 then
			Helper.markVerifiedKill(targetChar)
			return true
		end
	end

	local creator = hum:FindFirstChild("creator") or hum:FindFirstChild("Creator")
	if creator and creator:IsA("ObjectValue") and creator.Value ~= nil then
		if Helper.isLocalPlayerIdentity(creator.Value) then
			if isDeathCheck then Helper.markVerifiedKill(targetChar) end
			return true
		elseif Helper.isOtherPlayerIdentity(creator.Value) then
			return false
		end
	end

	for _, inst in ipairs({ hum, targetChar }) do
		if inst then
			for _, attrName in ipairs({ "LastHitBy", "Killer", "Attacker", "LastAttacker", "DamageBy", "KillBy", "Murderer" }) do
				local val = inst:GetAttribute(attrName)
				if val ~= nil and val ~= "" then
					if Helper.isLocalPlayerIdentity(val) then
						if isDeathCheck then Helper.markVerifiedKill(targetChar) end
						return true
					elseif Helper.isOtherPlayerIdentity(val) then
						return false
					end
				end
			end
		end
	end

	if isDeathCheck then return false end

	if not Swing.Active then return false end
	local held = Swing.WeaponType or Helper.getHeldWeaponType()
	if not held then return false end

	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local vicRoot = targetChar and (targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChildWhichIsA("BasePart"))
	if not myRoot or not vicRoot then return false end

	local delta = vicRoot.Position - myRoot.Position
	local dist = delta.Magnitude
	local maxRange = 11.5 * math.max(1, BatCombatConfig.HitboxMultiplier)
	if dist > maxRange then return false end

	if dist > 0.1 then
		local dot = myRoot.CFrame.LookVector:Dot(delta.Unit)
		if dot < 0.05 then return false end
	end

	return true
end

function NetSys.handleTargetDeathEvent(hum, targetChar)
	local pos = Helper.getTargetRootPosition(targetChar)
	if not pos then return end
	local wType = Helper.getHeldWeaponType() or State.LastSwingWeapon

	if NetSys.isConfirmedOurHit(hum, targetChar, true) then
		VfxSys.triggerKillVFX(pos, wType, targetChar)
		return
	end

	Cache.PendingDeathRecords[targetChar] = {
		pos = pos,
		time = os.clock(),
		wType = wType,
	}

	task.delay(0.12, function()
		if not targetChar or not targetChar.Parent then return end
		if Cache.KillVfxCooldown[targetChar] then return end
		if NetSys.isConfirmedOurHit(hum, targetChar, true) then
			VfxSys.triggerKillVFX(pos, wType, targetChar)
		end
	end)
end

function NetSys.watchTargetHumanoid(hum)
	if not hum or not hum:IsA("Humanoid") or Cache.HookedHumanoids[hum] then return end
	Cache.HookedHumanoids[hum] = true
	Cache.LastHumHealth[hum] = hum.Health

	hum.Died:Connect(function()
		local targetChar = hum.Parent
		if not targetChar or targetChar == LocalPlayer.Character then return end
		NetSys.handleTargetDeathEvent(hum, targetChar)
	end)

	hum.HealthChanged:Connect(function(hp)
		local prev = Cache.LastHumHealth[hum] or hp
		Cache.LastHumHealth[hum] = hp
		local targetChar = hum.Parent
		if not targetChar or targetChar == LocalPlayer.Character then return end

		if hp <= 0 then
			NetSys.handleTargetDeathEvent(hum, targetChar)
		elseif hp < prev then
			if NetSys.isConfirmedOurHit(hum, targetChar, false) then
				Helper.recordAttackedTarget(targetChar)
				if not DeathHitVfxConfig.DisableHitVfxOnAlive then
					local pos = Helper.getTargetRootPosition(targetChar)
					if pos then
						VfxSys.triggerHitVFX(pos, Helper.getHeldWeaponType() or State.LastSwingWeapon, targetChar)
					end
				end
			end
		elseif hp > 20 then
			Cache.KillVfxCooldown[hum] = nil
			Cache.KillVfxCooldown[targetChar] = nil
			Cache.VerifiedKillTargets[hum] = nil
			Cache.VerifiedKillTargets[targetChar] = nil
			Cache.PendingDeathRecords[targetChar] = nil
		end
	end)
end

function NetSys.hookPlayerCharacter(plr)
	if plr == LocalPlayer then return end
	if plr.Character then
		local hum = plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then NetSys.watchTargetHumanoid(hum) end
	end
	plr.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if hum then NetSys.watchTargetHumanoid(hum) end
	end)
end

for _, plr in ipairs(Svc.Players:GetPlayers()) do
	NetSys.hookPlayerCharacter(plr)
end
Svc.Players.PlayerAdded:Connect(NetSys.hookPlayerCharacter)

task.spawn(function()
	for _, folderName in ipairs({ "SaimaiBots", "SaimaiDummies", "NPCs", "Bots" }) do
		local folder = workspace:FindFirstChild(folderName)
		if folder then
			for _, desc in ipairs(folder:GetDescendants()) do
				if desc:IsA("Humanoid") then NetSys.watchTargetHumanoid(desc) end
			end
			folder.DescendantAdded:Connect(function(desc)
				if desc:IsA("Humanoid") then NetSys.watchTargetHumanoid(desc) end
			end)
		end
	end
end)

-- ============================================================================
-- 8. Fast-Exit __namecall Hook + แปลงจุดปะทะเป็น Headshot 100% + จับเทมเพลตระบบฉีด
-- ============================================================================
do
	local TargetAttributeKeys = {
		WeaponSkin = true, Skin = true, SkinId = true, EquippedSkin = true,
		SaimaiSkin = true, HitFx = true, SkinHitFx = true, KillFeedSkin = true,
	}
	for wType in pairs(SkinReg.WeaponOrders) do
		TargetAttributeKeys["SaimaiSkin_" .. wType] = true
		TargetAttributeKeys["SaimaiOwnedSkins_" .. wType] = true
	end

	local CritAttributeKeys = {
		CritChance = true, CriticalChance = true, CritRate = true, CriticalRate = true,
	}

	local HookedMethods = {
		GetAttribute = true, GetAttributes = true, HasTag = true, GetTags = true,
		GetChildren = true, GetDescendants = true, FindFirstChild = true,
		FindFirstChildOfClass = true, FindFirstChildWhichIsA = true,
		FireServer = true, InvokeServer = true,
	}

	local function isNonCombatRemoteName(nameLow)
		return nameLow:find("guard") or nameLow:find("ban") or nameLow:find("kick") or nameLow:find("report")
			or nameLow:find("anti") or nameLow:find("flag") or nameLow:find("detect")
			or nameLow:find("move") or nameLow:find("pos") or nameLow:find("cframe")
			or nameLow:find("ping") or nameLow:find("heartbeat") or nameLow:find("anim")
			or nameLow:find("sound") or nameLow:find("audio") or nameLow:find("vfx")
			or nameLow:find("skin") or nameLow:find("equip") or nameLow:find("chat")
			or nameLow:find("emote") or nameLow:find("phone") or nameLow:find("bank") or nameLow:find("carry")
	end

	local function isCombatAttackRemoteName(nameLow)
		if isNonCombatRemoteName(nameLow) then return false end
		return nameLow:find("hit") or nameLow:find("damage") or nameLow:find("dmg")
			or nameLow:find("attack") or nameLow:find("swing") or nameLow:find("slash")
			or nameLow:find("stab") or nameLow:find("strike") or nameLow:find("melee")
			or nameLow:find("bat") or nameLow:find("knife") or nameLow:find("shark")
			or nameLow:find("combat") or nameLow:find("hurt") or nameLow:find("crit")
	end

	local function findVictimInArgs(args, n)
		local myChar = LocalPlayer.Character
		for i = 1, n do
			local v = args[i]
			if typeof(v) == "Instance" then
				if v:IsA("Player") and v ~= LocalPlayer and v.Character then
					return v.Character
				elseif v:IsA("Model") and v ~= myChar and v:FindFirstChildOfClass("Humanoid") then
					return v
				elseif v:IsA("BasePart") and (not myChar or not v:IsDescendantOf(myChar)) then
					local m = v:FindFirstAncestorOfClass("Model")
					if m and m ~= myChar and m:FindFirstChildOfClass("Humanoid") then
						return m
					end
				end
			elseif type(v) == "table" then
				for _, f in ipairs(VfxSys.ExplicitVictimFields) do
					local resolved = Helper.resolveCharacterFromValue(v[f])
					if resolved and resolved ~= myChar then
						return resolved
					end
				end
			end
		end
		return nil
	end

	local function templateFromVal(val, targetChar, targetPlayer)
		if typeof(val) == "Instance" then
			if val == targetPlayer then return "__TARGET_PLAYER__"
			elseif val == targetChar then return "__TARGET_CHAR__"
			elseif targetChar and val:IsDescendantOf(targetChar) then return "__TARGET_LIMB__:" .. val.Name
			end
			return val
		elseif typeof(val) == "Vector3" and targetChar then
			local root = targetChar:FindFirstChild("HumanoidRootPart")
			if root and (val - root.Position).Magnitude < 12 then
				return "__TARGET_POS__"
			end
			return val
		elseif type(val) == "string" and targetChar then
			if targetChar:FindFirstChild(val) then return "__TARGET_LIMBNAME__:" .. val end
			return val
		elseif type(val) == "table" then
			local t = {}
			for k, v in pairs(val) do
				t[k] = templateFromVal(v, targetChar, targetPlayer)
			end
			return t
		end
		return val
	end

	local function captureCombatTemplate(remote, args, n, targetChar)
		if not remote or not remote:IsA("RemoteEvent") or not targetChar then return end
		local targetPlayer = Svc.Players:GetPlayerFromCharacter(targetChar)
		local tpl = {}
		for i = 1, n do
			tpl[i] = templateFromVal(args[i], targetChar, targetPlayer)
		end
		State.CapturedCombatRemote = remote
		State.CapturedCombatTemplate = tpl
		State.CapturedCombatArgCount = n
	end

	local function upgradeAttackPacketForCrit(args, n, targetChar)
		local targetHead = (BatCombatConfig.ForceHeadshot and targetChar) and targetChar:FindFirstChild("Head") or nil

		for i = 1, n do
			local v = args[i]
			if typeof(v) == "Instance" and v:IsA("BasePart") and targetHead and targetChar and v:IsDescendantOf(targetChar) then
				args[i] = targetHead
			elseif typeof(v) == "Vector3" and targetHead and targetChar then
				local root = targetChar:FindFirstChild("HumanoidRootPart")
				if root and (v - root.Position).Magnitude < 12 then
					args[i] = targetHead.Position
				end
			elseif type(v) == "table" then
				if BatCombatConfig.Crit100InstantKill then
					if v.isCrit ~= nil then v.isCrit = true end
					if v.crit ~= nil then v.crit = true end
					if v.critical ~= nil then v.critical = true end
					if v.isCritical ~= nil then v.isCritical = true end
					if v.Crit ~= nil then v.Crit = true end
					if v.IsCrit ~= nil then v.IsCrit = true end
					if v.critChance ~= nil then v.critChance = 100 end
					if v.CritChance ~= nil then v.CritChance = 100 end
					if v.critRate ~= nil then v.critRate = 1 end
					if v.isHeavy ~= nil then v.isHeavy = true end
					if v.heavy ~= nil then v.heavy = true end
					if v.charged ~= nil then v.charged = true end
				end
				if targetHead then
					if v.headshot ~= nil then v.headshot = true end
					if v.isHeadshot ~= nil then v.isHeadshot = true end
					if v.Headshot ~= nil then v.Headshot = true end
					if typeof(v.hitPart) == "Instance" then v.hitPart = targetHead end
					if typeof(v.HitPart) == "Instance" then v.HitPart = targetHead end
					if typeof(v.part) == "Instance" then v.part = targetHead end
					if typeof(v.Instance) == "Instance" then v.Instance = targetHead end
					if type(v.partName) == "string" then v.partName = "Head" end
					if type(v.PartName) == "string" then v.PartName = "Head" end
					if typeof(v.hitPos) == "Vector3" then v.hitPos = targetHead.Position end
					if typeof(v.HitPos) == "Vector3" then v.HitPos = targetHead.Position end
					if typeof(v.Position) == "Vector3" then v.Position = targetHead.Position end
				end
			end
		end
	end

	if Ext.hookmetamethod then
		pcall(function()
			local oldNamecall
			oldNamecall = Ext.hookmetamethod(game, "__namecall", Ext.newcclosure(function(self, ...)
				if typeof(self) ~= "Instance" then return oldNamecall(self, ...) end

				local method = getnamecallmethod()
				if not HookedMethods[method] then return oldNamecall(self, ...) end

				local isFromExecutor = Ext.checkcaller()
				local caller = not isFromExecutor and Ext.getcallingscript() or nil
				local isSecurity = (not isFromExecutor) and Helper.isGameSecurityCaller(caller)

				if method == "FireServer" or method == "InvokeServer" then
					local rLow = self.Name:lower()
					if isSecurity then
						if rLow:find("guard") or rLow:find("report") or rLow:find("flag") or rLow:find("detect") or rLow:find("anticheat") then
							return nil
						end
						return oldNamecall(self, ...)
					end

					if not isFromExecutor and not isNonCombatRemoteName(rLow) then
						local held = Helper.getHeldWeaponType()
						local recentSwing = (os.clock() - State.LastSwingTime) <= 1.2
						if held ~= nil or recentSwing then
							local n = select("#", ...)
							if n > 0 then
								local args = { ... }
								local targetChar = findVictimInArgs(args, n)
								local isBatOrKnife = (held == "bat" or held == "knife" or State.LastSwingWeapon == "bat" or State.LastSwingWeapon == "knife")
								if targetChar and (isBatOrKnife or isCombatAttackRemoteName(rLow)) then
									Helper.recordAttackedTarget(targetChar)

									if method == "FireServer" then
										captureCombatTemplate(self, args, n, targetChar)
									end

									if BatCombatConfig.Crit100InstantKill then
										upgradeAttackPacketForCrit(args, n, targetChar)

										if Swing.Active then
											Swing.NativeHit[targetChar] = true
											if Swing.Sent[targetChar] and self == State.CapturedCombatRemote then
												return nil
											end
										end

										local hum = targetChar:FindFirstChildOfClass("Humanoid")
										local now = os.clock()
										local burstCount = math.clamp(math.floor((BatCombatConfig.CritBurstHits or 1) + 0.5), 1, 5)

										if method == "FireServer" and hum and hum.Health > 0 and burstCount > 1 and (not Cache.RemoteBurstCooldown[targetChar] or (now - Cache.RemoteBurstCooldown[targetChar]) >= 0.25) then
											Cache.RemoteBurstCooldown[targetChar] = now
											local extraHits = burstCount - 1
											task.spawn(function()
												for j = 1, extraHits do
													task.wait(0.04)
													if not hum or hum.Health <= 0 or not self or not self.Parent then break end
													pcall(oldNamecall, self, table.unpack(args, 1, n))
												end
											end)
										end
									end

									return oldNamecall(self, table.unpack(args, 1, n))
								end
							end
						end
					end

					return oldNamecall(self, ...)
				end

				local myChar = LocalPlayer.Character

				if method == "GetChildren" or method == "GetDescendants" or method == "FindFirstChild" or method == "FindFirstChildOfClass" or method == "FindFirstChildWhichIsA" then
					if isFromExecutor or not myChar or (self ~= myChar and self.Parent ~= myChar) then
						return oldNamecall(self, ...)
					end

					if Helper.isF5BypassActive() and self == myChar then
						if method == "FindFirstChild" or method == "FindFirstChildOfClass" or method == "FindFirstChildWhichIsA" then
							local arg1 = ...
							if SkinReg.WeaponModelNameToType[arg1] or arg1 == "Tool" then return nil end
						else
							local list = oldNamecall(self, ...)
							if type(list) == "table" then
								local filtered = {}
								for _, ch in ipairs(list) do
									if not Cache.CustomInstances[ch] and not Helper.isTrackedWeaponModel(ch) and not ch:IsA("Tool") then
										table.insert(filtered, ch)
									end
								end
								return filtered
							end
						end
					elseif method == "GetChildren" or method == "GetDescendants" then
						local list = oldNamecall(self, ...)
						if type(list) == "table" then
							local filtered = {}
							for _, ch in ipairs(list) do
								if not Cache.CustomInstances[ch] or ch.Name == "HitboxExt" then
									table.insert(filtered, ch)
								end
							end
							return filtered
						end
						return list
					end

					return oldNamecall(self, ...)
				end

				if method == "GetAttribute" then
					local attr = ...
					if BatCombatConfig.Crit100InstantKill and not isFromExecutor and not isSecurity and CritAttributeKeys[attr] then
						if self == LocalPlayer or (myChar and (self == myChar or self:IsDescendantOf(myChar))) then
							return (attr == "CritRate" or attr == "CriticalRate") and 1 or 100
						end
					end

					if Helper.isF5BypassActive() and not isFromExecutor and (self == LocalPlayer or (myChar and self == myChar)) and type(attr) == "string" and not TargetAttributeKeys[attr] then
						local aLow = attr:lower()
						if aLow:find("weapon") or aLow:find("bat") or aLow:find("knife") or aLow:find("tool") or aLow:find("equip") or aLow:find("combat") or aLow:find("hold") then
							return nil
						end
					end

					if not TargetAttributeKeys[attr] then return oldNamecall(self, ...) end
					if (isFromExecutor and State.InternalVfxDepth <= 0 and Ext.getcallingscript() == nil) or isSecurity then
						return oldNamecall(self, ...)
					end

					if self == LocalPlayer or (myChar and self == myChar) then
						local skinWType = type(attr) == "string" and attr:match("^SaimaiSkin_(.+)$")
						if skinWType and State.EquippedSkins[skinWType] ~= nil then return State.EquippedSkins[skinWType] end
						local ownedWType = type(attr) == "string" and attr:match("^SaimaiOwnedSkins_(.+)$")
						if ownedWType and SkinReg.AllOwnedStrByWeapon[ownedWType] ~= nil then return SkinReg.AllOwnedStrByWeapon[ownedWType] end
						if attr == "KillFeedSkin" then
							local held = Helper.getHeldWeaponType()
							return held and State.EquippedSkins[held] or "default"
						end
					elseif myChar and Helper.isTrackedWeaponModel(self) and self:IsDescendantOf(myChar) then
						local wType = Helper.detectWeaponType(self)
						local sid = State.EquippedSkins[wType]
						if attr == "WeaponSkin" or attr == "Skin" or attr == "SkinId" or attr == "EquippedSkin" or attr == "SaimaiSkin" or attr == ("SaimaiSkin_" .. wType) then
							return sid
						elseif attr == "HitFx" or attr == "SkinHitFx" then
							local fx = Helper.getEquippedHitFx(wType)
							if fx then return fx end
						end
					end

					return oldNamecall(self, ...)
				end

				if method == "GetAttributes" then
					local isPlayerTarget = (self == LocalPlayer or (myChar and self == myChar))
					local wType = (myChar ~= nil and Helper.isTrackedWeaponModel(self) and self:IsDescendantOf(myChar)) and Helper.detectWeaponType(self) or nil
					if not isPlayerTarget and not wType then return oldNamecall(self, ...) end

					if (isFromExecutor and State.InternalVfxDepth <= 0 and Ext.getcallingscript() == nil) or isSecurity then
						return oldNamecall(self, ...)
					end

					local res = oldNamecall(self, ...)
					if type(res) == "table" then
						if isPlayerTarget then
							for wt, sid in pairs(State.EquippedSkins) do
								res["SaimaiSkin_" .. wt] = sid
								res["SaimaiOwnedSkins_" .. wt] = SkinReg.AllOwnedStrByWeapon[wt]
							end
						elseif wType then
							local sid = State.EquippedSkins[wType]
							res.WeaponSkin = sid
							res.Skin = sid
							res.SkinId = sid
							res.EquippedSkin = sid
							res.SaimaiSkin = sid
							local fx = Helper.getEquippedHitFx(wType)
							if fx then
								res.HitFx = fx
								res.SkinHitFx = fx
							end
						end
					end
					return res
				end

				if self == Svc.CollectionService then
					if method == "HasTag" then
						local inst, tag = ...
						if Helper.isF5BypassActive() and not isFromExecutor and (inst == LocalPlayer or (myChar and inst == myChar)) and type(tag) == "string" and tag ~= "hk_hakuro" then
							local tLow = tag:lower()
							if tLow:find("weapon") or tLow:find("bat") or tLow:find("knife") or tLow:find("tool") or tLow:find("equip") or tLow:find("combat") then
								return false
							end
						end

						local hakuroTag = (Mods.HakuroConfig and Mods.HakuroConfig.Tag) or "hk_hakuro"
						if (tag ~= "hk_hakuro" and tag ~= hakuroTag) or typeof(inst) ~= "Instance" or State.BypassTagSpoof then
							return oldNamecall(self, ...)
						end

						if (isFromExecutor and State.InternalVfxDepth <= 0 and Ext.getcallingscript() == nil) or isSecurity then
							return false
						end

						if inst == LocalPlayer or (myChar and inst == myChar) then
							if State.EquippedSkins.bat == "hakuro" or State.EquippedSkins.knife == "hakuro" then return true end
						elseif myChar and Helper.isTrackedWeaponModel(inst) and inst:IsDescendantOf(myChar) then
							local wt = Helper.detectWeaponType(inst)
							if State.EquippedSkins[wt] == "hakuro" then return true end
						end
					elseif method == "GetTags" then
						if (State.EquippedSkins.bat == "hakuro" or State.EquippedSkins.knife == "hakuro") and isSecurity then
							local res = oldNamecall(self, ...)
							if type(res) == "table" then
								local hakuroTag = (Mods.HakuroConfig and Mods.HakuroConfig.Tag) or "hk_hakuro"
								local filtered = {}
								for _, t in ipairs(res) do
									if t ~= "hk_hakuro" and t ~= hakuroTag then table.insert(filtered, t) end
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
end

-- ============================================================================
-- 9. ค้นหาและสร้างโมเดลสกิน 3D (ดึงจาก SaimaiWeaponModels ก่อนตามไฟล์จริง)
-- ============================================================================
task.spawn(function()
	local count = 0
	for _, root in ipairs({ Svc.ReplicatedStorage, Svc.ReplicatedFirst, Svc.Lighting, Svc.StarterPack }) do
		local ok, list = pcall(root.GetDescendants, root)
		if ok and type(list) == "table" then
			for _, obj in ipairs(list) do
				count += 1
				if count % 600 == 0 then task.wait() end
				if obj:IsA("Model") or obj:IsA("BasePart") then
					Skin3D.TemplatesByName[obj.Name:lower()] = obj
				end
			end
		end
	end

	if type(getnilinstances) == "function" then
		local ok, nils = pcall(getnilinstances)
		if ok and type(nils) == "table" then
			for i, inst in ipairs(nils) do
				if i % 600 == 0 then task.wait() end
				if typeof(inst) == "Instance" and (inst:IsA("Model") or inst:IsA("BasePart")) then
					Skin3D.TemplatesByName[inst.Name:lower()] = inst
				end
			end
		end
	end
end)

function Skin3D.toAssetUri(id)
	if not id or id == "" then return nil end
	local s = tostring(id)
	if s:match("^%d+$") then return "rbxassetid://" .. s end
	return s
end

function Skin3D.getOrBuildSkinModel(wType, skinId)
	if not skinId or skinId == "default" then return nil end
	local cacheKey = wType .. ":" .. skinId
	if State.SkinModelCache[cacheKey] then return State.SkinModelCache[cacheKey] end

	local spec = Helper.getWeaponSpec(wType, skinId) or {}
	local meshDataEntry = nil
	if type(Mods.SaimaiWeaponMeshData) == "table" then
		local byW = Mods.SaimaiWeaponMeshData[wType] or (Mods.SaimaiWeaponMeshData.Weapons and Mods.SaimaiWeaponMeshData.Weapons[wType])
		if type(byW) == "table" then
			meshDataEntry = byW[skinId] or (byW.Skins and byW.Skins[skinId])
		end
		if not meshDataEntry then
			meshDataEntry = Mods.SaimaiWeaponMeshData[skinId] or Mods.SaimaiWeaponMeshData[wType .. "_" .. skinId]
		end
	end

	local model = nil
	local tplName = spec.TemplateName or (meshDataEntry and meshDataEntry.TemplateName)
	local modelId = spec.ModelId or (meshDataEntry and meshDataEntry.ModelId)
	local meshId = spec.MeshId or (meshDataEntry and meshDataEntry.MeshId)
	local colorMap = spec.ColorMap or spec.TextureID or (meshDataEntry and (meshDataEntry.ColorMap or meshDataEntry.TextureID))
	local baseSize = spec.BaseSize or (meshDataEntry and meshDataEntry.BaseSize)

	if tplName and tplName ~= "" then
		local modelsFolder = Mods.SaimaiWeaponModels or Svc.ReplicatedStorage:FindFirstChild("SaimaiWeaponModels")
		local tpl = (modelsFolder and modelsFolder:FindFirstChild(tplName))
			or Skin3D.TemplatesByName[tplName:lower()]
			or Svc.ReplicatedStorage:FindFirstChild(tplName, true)
		if tpl then
			model = Instance.new("Model")
			local c = tpl:Clone()
			c.Parent = model
		end
	end

	if not model and modelId and modelId ~= "" and type(game.GetObjects) == "function" then
		local uri = Skin3D.toAssetUri(modelId)
		if uri then
			local ok, objs = pcall(function() return game:GetObjects(uri) end)
			if ok and type(objs) == "table" and objs[1] then
				model = Instance.new("Model")
				objs[1].Parent = model
			end
		end
	end

	if not model and meshId and meshId ~= "" then
		local meshUri = Skin3D.toAssetUri(meshId)
		local texUri = Skin3D.toAssetUri(colorMap)
		local mp = nil

		if type(Content) == "table" and type(Content.fromUri) == "function" then
			local okEm, em = pcall(function() return Svc.AssetService:CreateEditableMeshAsync(Content.fromUri(meshUri)) end)
			if okEm and em then
				local okMp, res = pcall(function() return Svc.AssetService:CreateMeshPartAsync(em) end)
				if okMp and res then mp = res end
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

	if model then State.SkinModelCache[cacheKey] = model end
	return model
end

-- ============================================================================
-- 10. ติดตั้ง Attachment (ขยายระยะฟาดจริง) + สวมโมเดล + ซิงก์ออร่าทุกโมดูล
-- ============================================================================
function Skin3D.clampSize(vec)
	return Vector3.new(math.min(vec.X, 9.5), math.min(vec.Y, 9.5), math.min(vec.Z, 9.5))
end

do
	local DefaultFrames = {
		bat = {
			Tip = Vector3.new(0, 2.55, 0), Head = Vector3.new(0, 2.05, 0),
			Mid = Vector3.new(0, 1.35, 0), Guard = Vector3.new(0, 0.55, 0),
			Grip = Vector3.new(0, -0.45, 0), ChainA = Vector3.new(0, 1.85, 0),
			ChainB = Vector3.new(0, 0.72, 0),
		},
		knife = {
			Tip = Vector3.new(0, 1.35, 0), Head = Vector3.new(0, 0.95, 0),
			Mid = Vector3.new(0, 0.55, 0), Guard = Vector3.new(0, 0.12, 0),
			Grip = Vector3.new(0, -0.35, 0),
		},
	}

	function Skin3D.ensureWeaponAttachments(targetPart, wType, scale, flipped, hitboxReachMult)
		if not targetPart then return end
		local frames = (Mods.HakuroConfig and Mods.HakuroConfig.WeaponFrames and Mods.HakuroConfig.WeaponFrames[wType])
			or DefaultFrames[wType]
			or DefaultFrames.bat
		if type(frames) ~= "table" then return end

		local reachBoost = math.max(1.0, hitboxReachMult or 1.0)
		local mult = (scale or 1) * (flipped and -1 or 1)
		for attName, pos in pairs(frames) do
			if typeof(pos) == "Vector3" then
				local att = targetPart:FindFirstChild(attName)
				if not att then
					att = Instance.new("Attachment")
					att.Name = attName
					att.Parent = targetPart
					Cache.CustomInstances[att] = true
				end
				local extraY = (attName == "Tip" or attName == "Head" or attName == "Mid") and reachBoost or 1.0
				att.Position = Vector3.new(pos.X * (scale or 1), pos.Y * mult * extraY, pos.Z * (scale or 1))
			end
		end
	end
end

function Skin3D.hideDefaultWeaponParts(weaponModel)
	for _, desc in ipairs(weaponModel:GetDescendants()) do
		if not Cache.CustomInstances[desc] then
			if desc:IsA("Light") and (desc.Parent.Name == "MeshAnchor" or desc.Parent.Name == "VisualMesh" or desc.Parent.Name == "ClientVisualMesh") then
				desc.Enabled = false
			elseif desc:IsA("BasePart") then
				if Cache.OriginalPartTrans[desc] == nil then Cache.OriginalPartTrans[desc] = desc.Transparency end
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

function Skin3D.clearCachedEntry(fn, weaponModel)
	if type(fn) ~= "function" or not Ext.getupvalues then return end
	local ok, uvs = pcall(Ext.getupvalues, fn)
	if ok and type(uvs) == "table" then
		for _, uv in pairs(uvs) do
			if type(uv) == "table" and uv[weaponModel] ~= nil then uv[weaponModel] = nil end
		end
	end
end

function Skin3D.syncAllWeaponVFX(weaponModel, wType, skinId)
	if not weaponModel then return end
	local hakuroTag = (Mods.HakuroConfig and Mods.HakuroConfig.Tag) or "hk_hakuro"
	local hitFx = Helper.getEquippedHitFx(wType)
	local char = LocalPlayer.Character

	pcall(function()
		weaponModel:SetAttribute("WeaponType", wType)
		weaponModel:SetAttribute("WeaponSkin", skinId)
		weaponModel:SetAttribute("HitFx", hitFx or "")
		weaponModel:SetAttribute("SkinHitFx", hitFx or "")
	end)

	pcall(function()
		State.BypassTagSpoof = true
		local hasAnyHakuro = (State.EquippedSkins.bat == "hakuro" or State.EquippedSkins.knife == "hakuro")
		if skinId == "hakuro" then
			if Svc.CollectionService:HasTag(weaponModel, hakuroTag) then Svc.CollectionService:RemoveTag(weaponModel, hakuroTag) end
			Svc.CollectionService:AddTag(weaponModel, hakuroTag)
		else
			if Svc.CollectionService:HasTag(weaponModel, hakuroTag) then Svc.CollectionService:RemoveTag(weaponModel, hakuroTag) end
		end
		if char then
			if hasAnyHakuro then
				if not Svc.CollectionService:HasTag(char, hakuroTag) then Svc.CollectionService:AddTag(char, hakuroTag) end
			else
				if Svc.CollectionService:HasTag(char, hakuroTag) then Svc.CollectionService:RemoveTag(char, hakuroTag) end
			end
		end
		State.BypassTagSpoof = false
	end)

	State.InternalVfxDepth += 1

	if Mods.SkinHitFx then
		pcall(function()
			if type(Mods.SkinHitFx.untrackWeapon) == "function" then Mods.SkinHitFx.untrackWeapon(weaponModel) end
			if type(Mods.SkinHitFx.trackWeapon) == "function" then
				Skin3D.clearCachedEntry(Mods.SkinHitFx.trackWeapon, weaponModel)
				Mods.SkinHitFx.trackWeapon(weaponModel)
			end
			if type(Mods.SkinHitFx.startWeaponArcs) == "function" then
				Mods.SkinHitFx.startWeaponArcs()
			end
		end)
	end

	if Mods.FivemSkinFx then
		pcall(function()
			if type(Mods.FivemSkinFx.untrackAura) == "function" then Mods.FivemSkinFx.untrackAura(weaponModel) end
			if type(Mods.FivemSkinFx.untrackWeapon) == "function" then Mods.FivemSkinFx.untrackWeapon(weaponModel) end
			if type(Mods.FivemSkinFx.trackAura) == "function" then
				Skin3D.clearCachedEntry(Mods.FivemSkinFx.trackAura, weaponModel)
				Mods.FivemSkinFx.trackAura(weaponModel)
			end
			if type(Mods.FivemSkinFx.trackWeapon) == "function" then
				Skin3D.clearCachedEntry(Mods.FivemSkinFx.trackWeapon, weaponModel)
				Mods.FivemSkinFx.trackWeapon(weaponModel)
			end
		end)
	end

	for _, mod in ipairs(Mods.UniqueHakuroModules) do
		pcall(function()
			if type(mod.untrackWeapon) == "function" then mod.untrackWeapon(weaponModel) end
			if skinId == "hakuro" then
				if type(mod.trackWeapon) == "function" then
					Skin3D.clearCachedEntry(mod.trackWeapon, weaponModel)
					mod.trackWeapon(weaponModel)
				elseif type(mod.refresh) == "function" then
					mod.refresh()
				end
			end
		end)
	end
	State.InternalVfxDepth -= 1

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

function Skin3D.applySkinToWeapon(weaponModel)
	if not weaponModel then return end
	local wType = Helper.detectWeaponType(weaponModel)
	if not wType then return end

	for _, desc in ipairs(weaponModel:GetDescendants()) do
		if Cache.CustomInstances[desc] then
			Cache.CustomInstances[desc] = nil
			desc:Destroy()
		end
	end

	if wType == "bat" or wType == "knife" then CombatSys.applyWeaponHitbox(weaponModel) end

	local skinId = State.EquippedSkins[wType] or "default"
	local anchor = weaponModel:FindFirstChild("MeshAnchor")
		or weaponModel:FindFirstChild("Handle")
		or weaponModel:FindFirstChildWhichIsA("BasePart")

	local weaponScale = tonumber(weaponModel:GetAttribute("WeaponScale")) or 1
	local spec = Helper.getWeaponSpec(wType, skinId) or {}
	local specScale = tonumber(spec.MeshScale) or 1
	local finalScale = weaponScale * specScale * (State.ScaleMultiplier[wType] or 1.0)

	if anchor and anchor:IsA("BasePart") then
		Skin3D.ensureWeaponAttachments(anchor, wType, finalScale, State.FlipState[wType], BatCombatConfig.HitboxMultiplier)
	end

	if skinId == "default" then
		for _, desc in ipairs(weaponModel:GetDescendants()) do
			if not Cache.CustomInstances[desc] then
				if desc:IsA("Light") then
					desc.Enabled = true
				elseif desc:IsA("BasePart") then
					if desc.Name == "VisualMesh" or desc.Name == "ClientVisualMesh" then
						desc.Transparency = Cache.OriginalPartTrans[desc] or 0
						desc.LocalTransparencyModifier = 0
					end
				end
			end
		end
		Skin3D.syncAllWeaponVFX(weaponModel, wType, "default")
		return
	end

	local skinTemplate = Skin3D.getOrBuildSkinModel(wType, skinId)
	if not skinTemplate or not anchor or not anchor:IsA("BasePart") then
		Skin3D.syncAllWeaponVFX(weaponModel, wType, skinId)
		return
	end

	Skin3D.hideDefaultWeaponParts(weaponModel)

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
		Skin3D.syncAllWeaponVFX(weaponModel, wType, skinId)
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

	for _, fx in ipairs(looseEffects) do fx.Parent = mainPart end

	local posOffset = typeof(spec.PosOffset) == "Vector3" and spec.PosOffset or Vector3.zero
	local rotDeg = typeof(spec.RotOffsetDeg) == "Vector3" and spec.RotOffsetDeg or Vector3.zero
	local rotCF = CFrame.fromOrientation(math.rad(rotDeg.X), math.rad(rotDeg.Y), math.rad(rotDeg.Z))
	if State.FlipState[wType] then rotCF = rotCF * CFrame.Angles(math.pi, 0, 0) end

	local targetCF = anchor.CFrame * CFrame.new(posOffset) * rotCF
	local mainCF = mainPart.CFrame

	for _, p in ipairs(parts) do
		local origTrans = p.Transparency
		local targetTrans = origTrans < 0.95 and origTrans or 0
		local relCF = mainCF:ToObjectSpace(p.CFrame)
		local scaledRel = CFrame.new(relCF.Position * finalScale) * (relCF - relCF.Position)

		p.Name = "MeshPart"
		Cache.CustomInstances[p] = true
		p.Size = Skin3D.clampSize(p.Size * finalScale)

		local sm = p:FindFirstChildWhichIsA("SpecialMesh")
		if sm and sm.MeshType == Enum.MeshType.FileMesh then sm.Scale = sm.Scale * finalScale end

		for _, sub in ipairs(p:GetDescendants()) do
			Cache.CustomInstances[sub] = true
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
			if p.Parent and p.Transparency ~= targetTrans then p.Transparency = targetTrans end
		end)
		p:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
			if p.Parent and p.LocalTransparencyModifier ~= 0 then p.LocalTransparencyModifier = 0 end
		end)

		task.defer(function()
			if p and p.Parent then
				p.Transparency = targetTrans
				p.LocalTransparencyModifier = 0
			end
		end)

		local weld = Instance.new("WeldConstraint")
		Cache.CustomInstances[weld] = true
		weld.Part0 = anchor
		weld.Part1 = p
		weld.Parent = p
	end

	clone:Destroy()
	Skin3D.syncAllWeaponVFX(weaponModel, wType, skinId)
end

function Skin3D.refreshCharacterWeapons()
	Helper.syncPlayerSkinAttributes()
	local char = LocalPlayer.Character
	if not char then return end
	for _, child in ipairs(char:GetChildren()) do
		if Helper.detectWeaponType(child) then Skin3D.applySkinToWeapon(child) end
	end
end

-- ============================================================================
-- 11. ปลดล็อกหน้า F5 + เชื่อมต่ออาวุธและท่าฟาด/แทง (ไม่ Hook ทับ KillFeedSkins.get มั่ว)
-- ============================================================================
if Mods.SkinData then
	local origIsOwned = Mods.SkinData.isSkinOwned
	Mods.SkinData.isSkinOwned = function(player, weaponId, skinId)
		if player == LocalPlayer then return true end
		return origIsOwned(player, weaponId, skinId)
	end

	local origGetVisible = Mods.SkinData.getVisibleSkins
	Mods.SkinData.getVisibleSkins = function(player, weaponObj)
		if player == LocalPlayer and type(weaponObj) == "table" and type(weaponObj.skins) == "table" then
			return weaponObj.skins
		end
		return origGetVisible(player, weaponObj)
	end

	local origGetEquipped = Mods.SkinData.getEquippedSkin
	Mods.SkinData.getEquippedSkin = function(player, weaponId)
		if player == LocalPlayer then return State.EquippedSkins[weaponId] or "default" end
		return origGetEquipped(player, weaponId)
	end

	local origEquip = Mods.SkinData.equipSkin
	Mods.SkinData.equipSkin = function(player, weaponId, skinId)
		if player == LocalPlayer then
			State.EquippedSkins[weaponId] = skinId
			Skin3D.refreshCharacterWeapons()
			if State.updateUIState then State.updateUIState() end
			task.defer(function() pcall(function() Svc.GuiService.SelectedObject = nil end) end)
			return true
		end
		return origEquip(player, weaponId, skinId)
	end
end

if Mods.WeaponSkins then
	if type(Mods.WeaponSkins.isOwnedFromPlayer) == "function" then
		local origWsOwned = Mods.WeaponSkins.isOwnedFromPlayer
		Mods.WeaponSkins.isOwnedFromPlayer = function(player, weaponId, skinId)
			if player == LocalPlayer then return true end
			return origWsOwned(player, weaponId, skinId)
		end
	end
	if type(Mods.WeaponSkins.getEquippedSkin) == "function" then
		local origWsEquip = Mods.WeaponSkins.getEquippedSkin
		Mods.WeaponSkins.getEquippedSkin = function(player, weaponId)
			if player == LocalPlayer then return State.EquippedSkins[weaponId] or "default" end
			return origWsEquip(player, weaponId)
		end
	end
end

pcall(function()
	Svc.GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		if Svc.GuiService.SelectedObject ~= nil and not Svc.UserInputService:GetFocusedTextBox() then
			task.defer(function() pcall(function() Svc.GuiService.SelectedObject = nil end) end)
		end
	end)
end)

do
	local function hasExactF5Reference(fn, depth)
		if type(fn) ~= "function" or Ext.iscclosure(fn) or (depth or 0) > 1 then return false end
		local foundF5 = false
		if Ext.getupvalues then
			local ok, uvs = pcall(Ext.getupvalues, fn)
			if ok and type(uvs) == "table" then
				for _, uv in pairs(uvs) do
					if uv == Enum.KeyCode.F5 then foundF5 = true
					elseif type(uv) == "function" and hasExactF5Reference(uv, (depth or 0) + 1) then foundF5 = true end
				end
			end
		end
		if Ext.getconstants then
			local ok, consts = pcall(Ext.getconstants, fn)
			if ok and type(consts) == "table" then
				for _, c in pairs(consts) do
					if c == "RightControl" or c == "HideHUD" or c == "HideAll" then return false end
					if c == "F5" then foundF5 = true end
				end
			end
		end
		return foundF5
	end

	local function hookGameF5InputConnections()
		if not Ext.getconnections or not Ext.hookfunction then return end
		pcall(function()
			for _, conn in ipairs(Ext.getconnections(Svc.UserInputService.InputBegan)) do
				local fn = conn.Function
				if fn and not Ext.iscclosure(fn) and not Cache.HookedF5Conns[fn] and hasExactF5Reference(fn, 0) then
					Cache.HookedF5Conns[fn] = true
					local origFn
					origFn = Ext.hookfunction(fn, Ext.newcclosure(function(input, gp)
						if typeof(input) == "Instance" and input.KeyCode == Enum.KeyCode.F5 and not Svc.UserInputService:GetFocusedTextBox() then
							pcall(function() Svc.GuiService.SelectedObject = nil end)
							Helper.triggerF5BypassWindow(0.45)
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
end

function Skin3D.watchWeaponInstance(weaponModel)
	local wType = Helper.detectWeaponType(weaponModel)
	if not wType then return end

	if weaponModel:IsA("Tool") and not Cache.HookedTools[weaponModel] then
		Cache.HookedTools[weaponModel] = true
		weaponModel.Activated:Connect(function()
			CombatSys.onWeaponSwingStarted(wType)
		end)
	end

	weaponModel.DescendantAdded:Connect(function(desc)
		if State.EquippedSkins[wType] == "default" then return end
		if Cache.CustomInstances[desc] then return end
		task.defer(function()
			if not weaponModel or not weaponModel.Parent then return end
			if State.EquippedSkins[wType] == "default" then return end
			Skin3D.hideDefaultWeaponParts(weaponModel)
			for _, p in ipairs(weaponModel:GetChildren()) do
				if Cache.CustomInstances[p] and p:IsA("BasePart") and p.Name == "MeshPart" and p.Transparency < 1 then
					p.Transparency = 0
					p.LocalTransparencyModifier = 0
				end
			end
		end)
	end)

	local anchor = weaponModel:FindFirstChild("MeshAnchor")
		or weaponModel:FindFirstChild("Handle")
		or weaponModel:FindFirstChildWhichIsA("BasePart")
	if anchor and anchor:IsA("BasePart") then
		anchor.Touched:Connect(function(hit)
			if not Swing.Active then return end
			local model = hit and hit:FindFirstAncestorOfClass("Model")
			if model then CombatSys.registerHit(model, hit) end
		end)
	end

	task.wait(0.12)
	Skin3D.applySkinToWeapon(weaponModel)
end

function Skin3D.hookChar(char)
	if not char then return end
	char.ChildAdded:Connect(function(child)
		if Helper.detectWeaponType(child) then Skin3D.watchWeaponInstance(child) end
	end)
	for _, child in ipairs(char:GetChildren()) do
		if Helper.detectWeaponType(child) then task.spawn(Skin3D.watchWeaponInstance, child) end
	end

	local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	if hum then
		hum.Jumping:Connect(function(active)
			if active and TakedownSys.ActiveTrack then TakedownSys.stop() end
		end)

		local animator = hum:FindFirstChildOfClass("Animator") or hum
		animator.AnimationPlayed:Connect(function(track)
			if char ~= LocalPlayer.Character then return end
			if track == TakedownSys.ActiveTrack then return end

			local wType = Helper.getHeldWeaponType()
			if not wType then return end

			local animName = (track.Animation and track.Animation.Name or ""):lower()
			if animName:find("idle") or animName:find("walk") or animName:find("run") or animName:find("jump") or animName:find("fall") or animName:find("equip") then
				return
			end

			CombatSys.onWeaponSwingStarted(wType, track.Animation and track.Animation.Name or "")
		end)
	end
end

if LocalPlayer.Character then Skin3D.hookChar(LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(Skin3D.hookChar)

function Skin3D.runVfxTest()
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local wType = Helper.getActiveWeaponType()
		local dummy = Instance.new("Model")
		local dummyPart = Instance.new("Part")
		dummyPart.Name = "HumanoidRootPart"
		dummyPart.Anchored = true
		dummyPart.CanCollide = false
		dummyPart.Transparency = 1
		dummyPart.CFrame = hrp.CFrame * CFrame.new(0, 0, -5)
		dummyPart.Parent = dummy
		dummy.Parent = workspace
		Svc.Debris:AddItem(dummy, 2)

		VfxSys.triggerSwingVFX(wType)
		task.delay(0.18, function()
			State.KillStreakCount = (DeathHitVfxConfig.MultiKillThreshold or 3)
			State.LastKillStreakTime = os.clock()
			VfxSys.triggerKillVFX(dummyPart.Position, wType, dummy)
		end)
	end
	Helper.notify("VFX Test [F10]", "เทสโซ่ตรวน + วงเวทย์แดง (ไร้กรอบจอ) เรียบร้อย!")
end

-- ============================================================================
-- 12. คีย์ลัดควบคุมทั้งหมด (F1, F3, F5-F11)
-- ============================================================================
Svc.UserInputService.InputBegan:Connect(function(input, gp)
	if input.KeyCode == Enum.KeyCode.F5 then
		if not Svc.UserInputService:GetFocusedTextBox() then Helper.triggerF5BypassWindow(0.45) end
		return
	end

	if gp then return end
	if input.KeyCode == Enum.KeyCode.F1 then
		BatCombatConfig.Crit100InstantKill = not BatCombatConfig.Crit100InstantKill
		if State.updateUIState then State.updateUIState() end
		Helper.notify("คริ/หัว 100% & ขยายระยะ [F1]", BatCombatConfig.Crit100InstantKill and "เปิด (ระบบฉีดพร้อม)" or "ปิด")
	elseif input.KeyCode == Enum.KeyCode.F3 then
		State.HitboxStepIdx = (State.HitboxStepIdx % #State.HitboxSteps) + 1
		BatCombatConfig.HitboxMultiplier = State.HitboxSteps[State.HitboxStepIdx]
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
		Helper.notify("Hitbox ไม้พลู & ปากฉลาม [F3]", "ระยะปะทะ x" .. tostring(BatCombatConfig.HitboxMultiplier))
	elseif input.KeyCode == Enum.KeyCode.F6 then
		local list = SkinReg.WeaponOrders.bat
		State.OrderIdx.bat = (State.OrderIdx.bat % #list) + 1
		local sid = list[State.OrderIdx.bat]
		State.EquippedSkins.bat = sid
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
		Helper.notify("สกินไม้พลู", Helper.getSkinDisplayName("bat", sid))
	elseif input.KeyCode == Enum.KeyCode.F7 then
		local list = SkinReg.WeaponOrders.knife
		State.OrderIdx.knife = (State.OrderIdx.knife % #list) + 1
		local sid = list[State.OrderIdx.knife]
		State.EquippedSkins.knife = sid
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
		Helper.notify("สกินมีดปากฉลาม", Helper.getSkinDisplayName("knife", sid))
	elseif input.KeyCode == Enum.KeyCode.F8 then
		State.FlipState.bat = not State.FlipState.bat
		State.FlipState.knife = not State.FlipState.knife
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
		Helper.notify("กลับด้านอาวุธ", State.FlipState.bat and "หมุน 180° แล้ว" or "กลับเป็นปกติ")
	elseif input.KeyCode == Enum.KeyCode.F9 then
		State.ScaleMultiplier.bat = State.ScaleMultiplier.bat >= 1.4 and 0.8 or (math.floor((State.ScaleMultiplier.bat + 0.2) * 10 + 0.5) / 10)
		State.ScaleMultiplier.knife = State.ScaleMultiplier.bat
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
		Helper.notify("ปรับขนาดอาวุธ", "ขนาด x" .. tostring(State.ScaleMultiplier.bat))
	elseif input.KeyCode == Enum.KeyCode.F10 then
		Skin3D.runVfxTest()
	elseif input.KeyCode == Enum.KeyCode.F11 then
		KnifeTakedownConfig.Enabled = not KnifeTakedownConfig.Enabled
		if not KnifeTakedownConfig.Enabled then TakedownSys.stop() end
		if State.updateUIState then State.updateUIState() end
		Helper.notify("Knife Takedown (อีโมร้อย) [F11]", KnifeTakedownConfig.Enabled and "เปิด (อีโมหลังฆ่า)" or "ปิด")
	end
end)

-- ============================================================================
-- 13. STAR HUB UI LIBRARY (ธีมสีม่วง Neon Violet & Dark Purple)
-- ============================================================================
local StarUi = {}
StarUi.__index = StarUi

do
	local DefaultLogoUrl = "https://raw.githubusercontent.com/wutthiphong-11/Ui/main/starhubbb.jpeg"

	local Theme = {
		MainBg = Color3.fromRGB(25, 20, 34),
		TabBarBg = Color3.fromRGB(18, 14, 26),
		ContentBg = Color3.fromRGB(20, 16, 28),
		PageBg = Color3.fromRGB(29, 23, 40),
		ElementBg = Color3.fromRGB(36, 28, 50),
		ValueBoxBg = Color3.fromRGB(23, 18, 33),
		LogoBg = Color3.fromRGB(21, 17, 30),
		Accent = Color3.fromRGB(158, 92, 248),
		PurpleGlow = Color3.fromRGB(192, 130, 255),
		RedAccent = Color3.fromRGB(220, 75, 110),
		TextWhite = Color3.fromRGB(245, 240, 255),
		TextGray = Color3.fromRGB(150, 138, 172),
		SwitchBg = Color3.fromRGB(240, 234, 252),
	}

	local function Create(className, props, children)
		local inst = Instance.new(className)
		for k, v in pairs(props or {}) do inst[k] = v end
		for _, child in pairs(children or {}) do child.Parent = inst end
		return inst
	end

	local function HttpFetch(url)
		url = url:gsub("https://github%.com/([^/]+)/([^/]+)/blob/", "https://raw.githubusercontent.com/%1/%2/")
		local req = request or http_request or (syn and syn.request) or (http and http.request)
		if req then
			local ok, res = pcall(function() return req({ Url = url, Method = "GET" }) end)
			if ok and res and res.Body and #res.Body > 0 then return res.Body end
		end
		local ok, body = pcall(function() return game:HttpGet(url) end)
		if ok and body and #body > 0 then return body end
		return nil
	end

	local function ResolveLogo(input)
		input = tostring(input or DefaultLogoUrl):gsub("^%s*(.-)%s*$", "%1")
		if input == "" or input == "rbxassetid://YOUR_IMAGE_ID" then input = DefaultLogoUrl end
		if input:match("^%d+$") then return "rbxassetid://" .. input end
		if input:match("^rbxassetid://") or input:match("^rbxasset://") then return input end

		if input:match("^https?://") then
			local getasset = getcustomasset or getsynasset
			local fileName = "starhubbb_logo.jpeg"
			if writefile and getasset then
				local imgData = HttpFetch(input)
				if imgData then pcall(writefile, fileName, imgData) end
				if isfile and isfile(fileName) then
					local okAsset, asset = pcall(getasset, fileName)
					if okAsset and asset then return asset end
				end
			end
		end
		return nil
	end

	local function CreateLogoIcon(parent, size, pos, logoAsset, cornerRadius, isLarge)
		local holder = Create("Frame", {
			Parent = parent,
			BackgroundColor3 = Theme.LogoBg,
			Size = size or UDim2.new(0, 26, 0, 26),
			Position = pos or UDim2.new(1, -38, 0.5, -13),
			ClipsDescendants = true,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, cornerRadius or 6) }),
		})

		if logoAsset then
			Create("ImageLabel", {
				Parent = holder,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Image = logoAsset,
				ScaleType = Enum.ScaleType.Fit,
			})
		else
			Create("TextLabel", {
				Parent = holder,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Font = Enum.Font.GothamBlack,
				Text = "S★",
				TextColor3 = Theme.PurpleGlow,
				TextSize = isLarge and 22 or 13,
			})
		end
		return holder
	end

	local function CreateUserIcon(parent)
		local circle = Create("Frame", {
			Parent = parent,
			BackgroundColor3 = Theme.TextWhite,
			Size = UDim2.new(0, 18, 0, 18),
			Position = UDim2.new(0, 14, 0.5, -9),
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})
		Create("Frame", {
			Parent = circle,
			BackgroundColor3 = Theme.ElementBg,
			Size = UDim2.new(0, 6, 0, 6),
			Position = UDim2.new(0.5, -3, 0, 3),
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})
		Create("Frame", {
			Parent = circle,
			BackgroundColor3 = Theme.ElementBg,
			Size = UDim2.new(0, 10, 0, 6),
			Position = UDim2.new(0.5, -5, 0, 10),
		}, {
			Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		})
		return circle
	end

	function StarUi:create(titleText, creditText, customLogoId)
		titleText = tostring(titleText or "STAR HUB")
		creditText = tostring(creditText or "Powered by\nStarHub")
		local ActiveLogo = ResolveLogo(customLogoId)

		local firstWord, restWords = titleText:match("^(%S+)%s*(.*)$")
		firstWord = (firstWord or titleText):upper()
		restWords = (restWords or ""):upper()

		local guiParent = (gethui and gethui()) or Svc.CoreGui
		pcall(function()
			if guiParent:FindFirstChild("StarHubUI") then guiParent.StarHubUI:Destroy() end
		end)

		local ScreenGui = Create("ScreenGui", {
			Name = "StarHubUI",
			ResetOnSpawn = false,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			DisplayOrder = 999,
		})
		Cache.CustomInstances[ScreenGui] = true

		local ok = pcall(function() ScreenGui.Parent = guiParent end)
		if not ok then
			ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
		end

		local MainFrame = Create("Frame", {
			Name = "MainFrame",
			Parent = ScreenGui,
			BackgroundColor3 = Theme.MainBg,
			Position = UDim2.new(0.5, -260, 0.5, -170),
			Size = UDim2.new(0, 520, 0, 340),
			BorderSizePixel = 0,
			Visible = true,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Create("UIStroke", { Color = Color3.fromRGB(82, 54, 128), Thickness = 1.2 }),
		})

		local OpenToggleBtn = Create("TextButton", {
			Name = "StarHubOpenButton",
			Parent = ScreenGui,
			BackgroundColor3 = Theme.LogoBg,
			Position = UDim2.new(0, 20, 0.25, 0),
			Size = UDim2.new(0, 54, 0, 54),
			AutoButtonColor = false,
			Text = "",
			ClipsDescendants = true,
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 12) }),
			Create("UIStroke", { Color = Theme.PurpleGlow, Thickness = 1.8 }),
		})

		CreateLogoIcon(OpenToggleBtn, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), ActiveLogo, 12, true)

		do
			local btnDragging = false
			local btnMoved = false
			local btnDragStart, btnStartPos

			OpenToggleBtn.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					btnDragging = true
					btnMoved = false
					btnDragStart = input.Position
					btnStartPos = OpenToggleBtn.Position
				end
			end)

			Svc.UserInputService.InputChanged:Connect(function(input)
				if btnDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					local delta = input.Position - btnDragStart
					if delta.Magnitude > 6 then btnMoved = true end
					if btnMoved then
						OpenToggleBtn.Position = UDim2.new(
							btnStartPos.X.Scale, btnStartPos.X.Offset + delta.X,
							btnStartPos.Y.Scale, btnStartPos.Y.Offset + delta.Y
						)
					end
				end
			end)

			Svc.UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					if btnDragging then
						btnDragging = false
						if not btnMoved then
							MainFrame.Visible = not MainFrame.Visible
							Svc.TweenService:Create(OpenToggleBtn, TweenInfo.new(0.1), { Size = UDim2.new(0, 48, 0, 48) }):Play()
							task.delay(0.1, function()
								Svc.TweenService:Create(OpenToggleBtn, TweenInfo.new(0.15), { Size = UDim2.new(0, 54, 0, 54) }):Play()
							end)
						end
					end
				end
			end)
		end

		local TopBar = Create("Frame", {
			Name = "TopBar",
			Parent = MainFrame,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 38),
		})

		Create("TextLabel", {
			Parent = TopBar,
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 14, 0, 0),
			Size = UDim2.new(0, 310, 1, 0),
			Font = Enum.Font.GothamBold,
			RichText = true,
			Text = string.format(
				'<font color="rgb(245,240,255)">%s</font> <font color="rgb(192,130,255)">%s</font>  <font color="rgb(140,126,165)" size="12">[ RightControl ]</font>',
				firstWord, restWords
			),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
		})

		Create("TextLabel", {
			Parent = TopBar,
			BackgroundTransparency = 1,
			Position = UDim2.new(1, -152, 0, 2),
			Size = UDim2.new(0, 106, 1, -4),
			Font = Enum.Font.GothamMedium,
			Text = creditText,
			TextColor3 = Theme.PurpleGlow,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextYAlignment = Enum.TextYAlignment.Center,
		})

		CreateLogoIcon(TopBar, UDim2.new(0, 26, 0, 26), UDim2.new(1, -38, 0.5, -13), ActiveLogo, 6, false)

		local dragging, dragInput, dragStart, startPos
		TopBar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = MainFrame.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end)
		TopBar.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)
		Svc.UserInputService.InputChanged:Connect(function(input)
			if input == dragInput and dragging then
				local delta = input.Position - dragStart
				MainFrame.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + delta.X,
					startPos.Y.Scale, startPos.Y.Offset + delta.Y
				)
			end
		end)

		Svc.UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
				MainFrame.Visible = not MainFrame.Visible
			end
		end)

		local TabBar = Create("Frame", {
			Name = "TabBar",
			Parent = MainFrame,
			BackgroundColor3 = Theme.TabBarBg,
			Position = UDim2.new(0, 12, 0, 40),
			Size = UDim2.new(1, -24, 0, 30),
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Create("UIStroke", { Color = Color3.fromRGB(58, 40, 90), Thickness = 1 }),
			Create("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }),
			Create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 18),
				VerticalAlignment = Enum.VerticalAlignment.Center,
			}),
		})

		local ContentHolder = Create("Frame", {
			Name = "ContentHolder",
			Parent = MainFrame,
			BackgroundColor3 = Theme.ContentBg,
			Position = UDim2.new(0, 12, 0, 78),
			Size = UDim2.new(1, -24, 1, -90),
		}, {
			Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
		})

		local WindowObj = { Tabs = {}, FirstTab = true }

		function WindowObj:Menu(menuName)
			menuName = tostring(menuName or "Menu")

			local TabBtn = Create("TextButton", {
				Parent = TabBar,
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = menuName,
				TextColor3 = WindowObj.FirstTab and Theme.PurpleGlow or Theme.TextGray,
				TextSize = 13,
			})

			local MenuContainer = Create("Frame", {
				Name = menuName .. "_Container",
				Parent = ContentHolder,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Visible = WindowObj.FirstTab,
			}, {
				Create("UIPadding", {
					PaddingTop = UDim.new(0, 10),
					PaddingBottom = UDim.new(0, 10),
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
				}),
				Create("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 10),
				}),
			})

			table.insert(WindowObj.Tabs, { Button = TabBtn, Container = MenuContainer })
			WindowObj.FirstTab = false

			TabBtn.MouseButton1Click:Connect(function()
				for _, tab in ipairs(WindowObj.Tabs) do
					tab.Container.Visible = false
					tab.Button.TextColor3 = Theme.TextGray
				end
				MenuContainer.Visible = true
				TabBtn.TextColor3 = Theme.PurpleGlow
			end)

			local MenuObj = {}

			function MenuObj:Page()
				local PageCard = Create("Frame", {
					Name = "PageCard",
					Parent = MenuContainer,
					BackgroundColor3 = Theme.PageBg,
					Size = UDim2.new(0.49, 0, 1, 0),
				}, {
					Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
					Create("UIStroke", { Color = Color3.fromRGB(54, 38, 84), Thickness = 1 }),
				})

				local Scroll = Create("ScrollingFrame", {
					Parent = PageCard,
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -4, 1, -8),
					Position = UDim2.new(0, 0, 0, 4),
					CanvasSize = UDim2.new(0, 0, 0, 0),
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					ScrollBarThickness = 3,
					ScrollBarImageColor3 = Theme.Accent,
					BorderSizePixel = 0,
				}, {
					Create("UIPadding", {
						PaddingTop = UDim.new(0, 8),
						PaddingBottom = UDim.new(0, 8),
						PaddingLeft = UDim.new(0, 10),
						PaddingRight = UDim.new(0, 10),
					}),
					Create("UIListLayout", {
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 8),
					}),
				})

				local PageObj = {}

				function PageObj:Label(text)
					return Create("TextLabel", {
						Parent = Scroll,
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 22),
						Font = Enum.Font.GothamBold,
						Text = tostring(text or "Label"),
						TextColor3 = Theme.TextWhite,
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
					})
				end

				function PageObj:Button(text, arg2, callback)
					if type(arg2) == "function" then callback = arg2 end
					callback = callback or function() end

					local Btn = Create("TextButton", {
						Parent = Scroll,
						BackgroundColor3 = Theme.ElementBg,
						Size = UDim2.new(1, 0, 0, 34),
						AutoButtonColor = false,
						Text = "",
					}, {
						Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
						Create("UIStroke", { Color = Theme.Accent, Thickness = 1.2 }),
					})

					local BtnLabel = Create("TextLabel", {
						Parent = Btn,
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 10, 0, 0),
						Size = UDim2.new(1, -20, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = tostring(text or "Button"),
						TextColor3 = Theme.PurpleGlow,
						TextSize = 12,
						TextTruncate = Enum.TextTruncate.AtEnd,
					})

					Btn.MouseButton1Click:Connect(function()
						Svc.TweenService:Create(Btn, TweenInfo.new(0.1), { BackgroundColor3 = Color3.fromRGB(58, 42, 84) }):Play()
						task.delay(0.1, function()
							Svc.TweenService:Create(Btn, TweenInfo.new(0.15), { BackgroundColor3 = Theme.ElementBg }):Play()
						end)
						task.spawn(callback)
					end)

					return {
						Button = Btn,
						SetText = function(newText) BtnLabel.Text = tostring(newText) end,
						SetActive = function(isActive)
							Btn.BackgroundColor3 = isActive and Color3.fromRGB(64, 40, 98) or Theme.ElementBg
							BtnLabel.TextColor3 = isActive and Theme.TextWhite or Theme.PurpleGlow
						end,
					}
				end

				function PageObj:Toggle(text, arg2, defaultState, arg4, callback)
					if type(arg2) == "function" then
						callback = arg2
						defaultState = false
					elseif type(defaultState) == "function" then
						callback = defaultState
						defaultState = false
					elseif type(arg4) == "function" then
						callback = arg4
					end

					local state = (defaultState == true)
					callback = callback or function() end

					local ToggleBtn = Create("TextButton", {
						Parent = Scroll,
						BackgroundColor3 = Theme.ElementBg,
						Size = UDim2.new(1, 0, 0, 35),
						AutoButtonColor = false,
						Text = "",
					}, {
						Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
					})

					local Stroke = Create("UIStroke", {
						Parent = ToggleBtn,
						Color = state and Theme.Accent or Theme.RedAccent,
						Thickness = 1.2,
					})

					CreateUserIcon(ToggleBtn)

					Create("TextLabel", {
						Parent = ToggleBtn,
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 38, 0, 0),
						Size = UDim2.new(1, -88, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = tostring(text or "Toggle"),
						TextColor3 = Theme.TextWhite,
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
					})

					local SwitchPill = Create("Frame", {
						Parent = ToggleBtn,
						BackgroundColor3 = Theme.SwitchBg,
						Size = UDim2.new(0, 38, 0, 18),
						Position = UDim2.new(1, -46, 0.5, -9),
					}, {
						Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					})

					local Knob = Create("Frame", {
						Parent = SwitchPill,
						BackgroundColor3 = state and Theme.Accent or Theme.RedAccent,
						Size = UDim2.new(0, 14, 0, 14),
						Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
					}, {
						Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					})

					local function UpdateToggle(newState, silent)
						state = newState
						local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
						Svc.TweenService:Create(Stroke, info, { Color = state and Theme.Accent or Theme.RedAccent }):Play()
						Svc.TweenService:Create(Knob, info, {
							BackgroundColor3 = state and Theme.Accent or Theme.RedAccent,
							Position = state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
						}):Play()
						if not silent then task.spawn(callback, state) end
					end

					ToggleBtn.MouseButton1Click:Connect(function()
						UpdateToggle(not state, false)
					end)

					return { Set = UpdateToggle }
				end

				function PageObj:Slider(text, min, max, default, callback)
					min = tonumber(min) or 1
					max = tonumber(max) or 100
					local currentVal = math.clamp(tonumber(default) or min, min, max)
					callback = callback or function() end

					local SliderBox = Create("Frame", {
						Parent = Scroll,
						BackgroundColor3 = Theme.ElementBg,
						Size = UDim2.new(1, 0, 0, 60),
					}, {
						Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
						Create("UIStroke", { Color = Theme.Accent, Thickness = 1.2 }),
					})

					Create("TextLabel", {
						Parent = SliderBox,
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 12, 0, 8),
						Size = UDim2.new(1, -76, 0, 20),
						Font = Enum.Font.GothamMedium,
						Text = tostring(text or "Slider"),
						TextColor3 = Theme.TextWhite,
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
					})

					local ValueFrame = Create("Frame", {
						Parent = SliderBox,
						BackgroundColor3 = Theme.ValueBoxBg,
						Position = UDim2.new(1, -56, 0, 8),
						Size = UDim2.new(0, 46, 0, 20),
					}, {
						Create("UICorner", { CornerRadius = UDim.new(0, 4) }),
						Create("UIStroke", { Color = Theme.Accent, Thickness = 1 }),
					})

					local ValueLabel = Create("TextLabel", {
						Parent = ValueFrame,
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = tostring(currentVal),
						TextColor3 = Theme.TextWhite,
						TextSize = 11,
					})

					local MinusBtn = Create("TextButton", {
						Parent = SliderBox,
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 8, 0, 34),
						Size = UDim2.new(0, 20, 0, 20),
						Font = Enum.Font.GothamBold,
						Text = "-",
						TextColor3 = Theme.PurpleGlow,
						TextSize = 18,
					})

					local PlusBtn = Create("TextButton", {
						Parent = SliderBox,
						BackgroundTransparency = 1,
						Position = UDim2.new(1, -28, 0, 34),
						Size = UDim2.new(0, 20, 0, 20),
						Font = Enum.Font.GothamBold,
						Text = "+",
						TextColor3 = Theme.PurpleGlow,
						TextSize = 16,
					})

					local TrackHitbox = Create("TextButton", {
						Parent = SliderBox,
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 32, 0, 34),
						Size = UDim2.new(1, -64, 0, 20),
						Text = "",
					})

					local TrackBg = Create("Frame", {
						Parent = TrackHitbox,
						BackgroundColor3 = Theme.SwitchBg,
						Position = UDim2.new(0, 0, 0.5, -2),
						Size = UDim2.new(1, 0, 0, 4),
					}, {
						Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					})

					local initialAlpha = (currentVal - min) / math.max(max - min, 1)

					local FillBar = Create("Frame", {
						Parent = TrackBg,
						BackgroundColor3 = Theme.Accent,
						Size = UDim2.new(initialAlpha, 0, 1, 0),
					}, {
						Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					})

					local Thumb = Create("Frame", {
						Parent = TrackBg,
						BackgroundColor3 = Theme.PurpleGlow,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(initialAlpha, 0, 0.5, 0),
						Size = UDim2.new(0, 13, 0, 13),
					}, {
						Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
					})

					local function SetValue(val, silent)
						val = math.clamp(math.floor(val + 0.5), min, max)
						currentVal = val
						local alpha = (val - min) / math.max(max - min, 1)
						ValueLabel.Text = tostring(val)
						FillBar.Size = UDim2.new(alpha, 0, 1, 0)
						Thumb.Position = UDim2.new(alpha, 0, 0.5, 0)
						if not silent then task.spawn(callback, val) end
					end

					local sliding = false
					local function UpdateFromInput(input)
						local relX = math.clamp((input.Position.X - TrackBg.AbsolutePosition.X) / TrackBg.AbsoluteSize.X, 0, 1)
						SetValue(min + (max - min) * relX, false)
					end

					TrackHitbox.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							sliding = true
							UpdateFromInput(input)
						end
					end)

					Svc.UserInputService.InputChanged:Connect(function(input)
						if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
							UpdateFromInput(input)
						end
					end)

					Svc.UserInputService.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							sliding = false
						end
					end)

					MinusBtn.MouseButton1Click:Connect(function() SetValue(currentVal - 1, false) end)
					PlusBtn.MouseButton1Click:Connect(function() SetValue(currentVal + 1, false) end)

					return { Set = SetValue }
				end

				return PageObj
			end

			return MenuObj
		end

		return WindowObj
	end
end

-- ============================================================================
-- 14. สร้างหน้าต่างเมนู STAR HUB UI
-- ============================================================================
local function buildStarHubUI()
	local Main = StarUi:create("STAR HUB", "Powered by\nStarHub")

	local CombatMenu = Main:Menu("Combat")
	local CombatLeft = CombatMenu:Page()
	local CombatRight = CombatMenu:Page()

	CombatLeft:Label("ระบบต่อสู้ (ไม้พลู & มีดปากฉลาม)")
	local crit100Toggle = CombatLeft:Toggle("คริ/หัว 100% & ขยายระยะ [F1]", false, BatCombatConfig.Crit100InstantKill, false, function(state)
		BatCombatConfig.Crit100InstantKill = state
	end)

	local cleaveToggle = CombatLeft:Toggle("ฟาดโดนทุกตัวในระยะ (Cleave)", false, BatCombatConfig.MultiTargetCleave, false, function(state)
		BatCombatConfig.MultiTargetCleave = state
	end)

	local forceHeadToggle = CombatLeft:Toggle("แปลงทุกส่วนเป็นหัว (Headshot)", false, BatCombatConfig.ForceHeadshot, false, function(state)
		BatCombatConfig.ForceHeadshot = state
	end)

	local serverInjectToggle = CombatLeft:Toggle("ระบบฉีดแพ็กเก็ต (Inject ไม่แลค)", false, BatCombatConfig.ServerHitInject, false, function(state)
		BatCombatConfig.ServerHitInject = state
		BatCombatConfig.DamageMode = state and "remote" or "native"
		if State.updateUIState then State.updateUIState() end
	end)

	local critBurstSlider = CombatLeft:Slider("ชุดฉีดดาเมจต่อเป้า (1 = ลื่นสุด)", 1, 5, BatCombatConfig.CritBurstHits, function(val)
		BatCombatConfig.CritBurstHits = val
	end)

	local quickTakedownToggle = CombatLeft:Toggle("Knife Takedown (อีโมหลังฆ่า) [F11]", false, KnifeTakedownConfig.Enabled, false, function(state)
		KnifeTakedownConfig.Enabled = state
		if not state then TakedownSys.stop() end
		if State.updateUIState then State.updateUIState() end
	end)

	CombatRight:Label("ระยะปะทะและโหมดฉีด")
	local hitboxBtn = CombatRight:Button("Hitbox อาวุธ: x" .. tostring(BatCombatConfig.HitboxMultiplier) .. " [F3]", function()
		State.HitboxStepIdx = (State.HitboxStepIdx % #State.HitboxSteps) + 1
		BatCombatConfig.HitboxMultiplier = State.HitboxSteps[State.HitboxStepIdx]
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
	end)

	local modeBtn = CombatRight:Button("โหมดโจมตี: ฉีดแพ็กเก็ต (Inject)", function()
		BatCombatConfig.ServerHitInject = not BatCombatConfig.ServerHitInject
		BatCombatConfig.DamageMode = BatCombatConfig.ServerHitInject and "remote" or "native"
		if State.updateUIState then State.updateUIState() end
		Helper.notify("โหมดโจมตี", BatCombatConfig.ServerHitInject and "ฉีดแพ็กเก็ตเข้าเซิร์ฟโดยตรง (ไม่แลค)" or "โจมตีปกติ")
	end)

	CombatRight:Button("รีเฟรชอาวุธและ Hitbox", function()
		Skin3D.refreshCharacterWeapons()
		Helper.notify("รีเฟรชอาวุธ", "อัปเดตโมเดลสกินและ Hitbox ทั้งไม้พลูและปากฉลามเรียบร้อย")
	end)

	local SkinsMenu = Main:Menu("Skins")
	local SkinsLeft = SkinsMenu:Page()
	local SkinsRight = SkinsMenu:Page()

	local batHeaderLbl = SkinsLeft:Label("ไม้พลู: " .. Helper.getSkinDisplayName("bat", State.EquippedSkins.bat))
	SkinsLeft:Button("สกินไม้พลูถัดไป [F6]", function()
		local list = SkinReg.WeaponOrders.bat
		State.OrderIdx.bat = (State.OrderIdx.bat % #list) + 1
		State.EquippedSkins.bat = list[State.OrderIdx.bat]
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
	end)

	local batSkinButtons = {}
	for idx, sid in ipairs(SkinReg.WeaponOrders.bat or { "default" }) do
		local b = SkinsLeft:Button(Helper.getSkinDisplayName("bat", sid), function()
			State.OrderIdx.bat = idx
			State.EquippedSkins.bat = sid
			Skin3D.refreshCharacterWeapons()
			if State.updateUIState then State.updateUIState() end
		end)
		table.insert(batSkinButtons, { btn = b, sid = sid })
	end

	local knifeHeaderLbl = SkinsRight:Label("ปากฉลาม: " .. Helper.getSkinDisplayName("knife", State.EquippedSkins.knife))
	SkinsRight:Button("สกินปากฉลามถัดไป [F7]", function()
		local list = SkinReg.WeaponOrders.knife
		State.OrderIdx.knife = (State.OrderIdx.knife % #list) + 1
		State.EquippedSkins.knife = list[State.OrderIdx.knife]
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
	end)

	local knifeSkinButtons = {}
	for idx, sid in ipairs(SkinReg.WeaponOrders.knife or { "default" }) do
		local b = SkinsRight:Button(Helper.getSkinDisplayName("knife", sid), function()
			State.OrderIdx.knife = idx
			State.EquippedSkins.knife = sid
			Skin3D.refreshCharacterWeapons()
			if State.updateUIState then State.updateUIState() end
		end)
		table.insert(knifeSkinButtons, { btn = b, sid = sid })
	end

	local flipToggle = SkinsRight:Toggle("กลับด้าน 180° [F8]", false, State.FlipState.bat, false, function(state)
		State.FlipState.bat = state
		State.FlipState.knife = state
		Skin3D.refreshCharacterWeapons()
	end)

	local scaleBtn = SkinsRight:Button("ขนาดอาวุธ: x" .. tostring(State.ScaleMultiplier.bat) .. " [F9]", function()
		State.ScaleMultiplier.bat = State.ScaleMultiplier.bat >= 1.4 and 0.8 or (math.floor((State.ScaleMultiplier.bat + 0.2) * 10 + 0.5) / 10)
		State.ScaleMultiplier.knife = State.ScaleMultiplier.bat
		Skin3D.refreshCharacterWeapons()
		if State.updateUIState then State.updateUIState() end
	end)

	local VfxMenu = Main:Menu("VFX")
	local VfxLeft = VfxMenu:Page()
	local VfxRight = VfxMenu:Page()

	VfxLeft:Label("ตั้งค่าเอฟเฟกต์การตี/สังหาร")
	local multiKillChainToggle = VfxLeft:Toggle("เอฟเฟกต์โซ่ตรวนเมื่อฆ่า 3 ตัวขึ้นไป / ACE", false, DeathHitVfxConfig.MultiKillChainEnabled, false, function(state)
		DeathHitVfxConfig.MultiKillChainEnabled = state
	end)

	local multiKillThreshSlider = VfxLeft:Slider("จำนวนคิลปลดล็อกเอฟเฟกต์ใหญ่", 2, 5, DeathHitVfxConfig.MultiKillThreshold, function(val)
		DeathHitVfxConfig.MultiKillThreshold = val
	end)

	local hitOnDeathToggle = VfxLeft:Toggle("ลดขั้นเป็น Hit VFX ตอนตาย", false, DeathHitVfxConfig.UseHitVfxOnDeath, false, function(state)
		DeathHitVfxConfig.UseHitVfxOnDeath = state
	end)

	local disableAliveToggle = VfxLeft:Toggle("ปิด Hit VFX ตอนยังไม่ตาย", false, DeathHitVfxConfig.DisableHitVfxOnAlive, false, function(state)
		DeathHitVfxConfig.DisableHitVfxOnAlive = state
	end)

	local keepFinisherToggle = VfxLeft:Toggle("เล่นเอฟเฟกต์หลังสังหาร (Finisher)", false, DeathHitVfxConfig.KeepKillFinisher, false, function(state)
		DeathHitVfxConfig.KeepKillFinisher = state
	end)

	VfxRight:Label("ทดสอบระบบ")
	VfxRight:Button("ทดสอบเอฟเฟกต์โซ่ตรวน + วงเวทย์แดง [F10]", function()
		Skin3D.runVfxTest()
	end)

	VfxRight:Button("ล้างกรอบจอ / เอฟเฟกต์ค้างทั้งหมด", function()
		BorderSys.clearKillScreenEffects()
		Helper.notify("ล้างเอฟเฟกต์", "ปิดกรอบจอและล้างเอฟเฟกต์ค้างเรียบร้อย")
	end)

	local EmoteMenu = Main:Menu("Takedown")
	local EmoteLeft = EmoteMenu:Page()
	local EmoteRight = EmoteMenu:Page()

	EmoteLeft:Label("ระบบ Knife Takedown (อีโมร้อย)")
	local ktEnableToggle = EmoteLeft:Toggle("เปิดใช้ Knife Takedown [F11]", false, KnifeTakedownConfig.Enabled, false, function(state)
		KnifeTakedownConfig.Enabled = state
		if not state then TakedownSys.stop() end
		if State.updateUIState then State.updateUIState() end
	end)

	local ktOnKillToggle = EmoteLeft:Toggle("เล่นอีโมหลังสังหารสำเร็จ (แนะนำ)", false, KnifeTakedownConfig.TriggerOnKill, false, function(state)
		KnifeTakedownConfig.TriggerOnKill = state
	end)

	local ktOnSwingToggle = EmoteLeft:Toggle("เล่นอีโมทันทีตอนฟาด/แทง", false, KnifeTakedownConfig.TriggerOnSwing, false, function(state)
		KnifeTakedownConfig.TriggerOnSwing = state
	end)

	local ktOnlyKnifeToggle = EmoteLeft:Toggle("เฉพาะตอนถือมีดปากฉลามเท่านั้น", false, KnifeTakedownConfig.RequireKnife, false, function(state)
		KnifeTakedownConfig.RequireKnife = state
	end)

	local ktAutoFaceToggle = EmoteLeft:Toggle("หันหน้าหาเป้าหมายอัตโนมัติ", false, KnifeTakedownConfig.AutoFaceTarget, false, function(state)
		KnifeTakedownConfig.AutoFaceTarget = state
	end)

	local activeEmoteLbl = EmoteRight:Label("อีโมที่เลือก: " .. TakedownSys.getActiveEntry().name)
	local cycleEmoteBtn = EmoteRight:Button("เปลี่ยนท่า Takedown / อีโมถัดไป", function()
		if #TakedownSys.EmoteList > 0 then
			TakedownSys.EmoteIndex = (TakedownSys.EmoteIndex % #TakedownSys.EmoteList) + 1
			KnifeTakedownConfig.SelectedEmoteKey = TakedownSys.EmoteList[TakedownSys.EmoteIndex].key
			if State.updateUIState then State.updateUIState() end
			Helper.notify("เลือกท่า Takedown", TakedownSys.getActiveEntry().name)
		end
	end)

	local rangeSlider = EmoteRight:Slider("ระยะตรวจจับเป้าหมาย (Studs)", 6, 25, KnifeTakedownConfig.TargetRange, function(val)
		KnifeTakedownConfig.TargetRange = val
	end)

	EmoteRight:Button("ทดสอบท่า Takedown ตอนนี้", function()
		TakedownSys.trigger(nil)
		Helper.notify("Knife Takedown", "เล่นท่า: " .. TakedownSys.getActiveEntry().name)
	end)

	EmoteRight:Button("หยุดท่า Takedown ทันที", function()
		TakedownSys.stop()
		Helper.notify("Knife Takedown", "หยุดเล่นอีโมเรียบร้อย")
	end)

	State.updateUIState = function()
		pcall(function()
			crit100Toggle.Set(BatCombatConfig.Crit100InstantKill, true)
			cleaveToggle.Set(BatCombatConfig.MultiTargetCleave, true)
			forceHeadToggle.Set(BatCombatConfig.ForceHeadshot, true)
			serverInjectToggle.Set(BatCombatConfig.ServerHitInject, true)
			critBurstSlider.Set(BatCombatConfig.CritBurstHits, true)
			quickTakedownToggle.Set(KnifeTakedownConfig.Enabled, true)

			hitboxBtn.SetText("Hitbox อาวุธ: x" .. tostring(BatCombatConfig.HitboxMultiplier) .. " [F3]")
			modeBtn.SetText(BatCombatConfig.ServerHitInject and "โหมดโจมตี: ฉีดแพ็กเก็ต (Inject)" or "โหมดโจมตี: โจมตีปกติ")

			batHeaderLbl.Text = "ไม้พลู: " .. Helper.getSkinDisplayName("bat", State.EquippedSkins.bat)
			knifeHeaderLbl.Text = "ปากฉลาม: " .. Helper.getSkinDisplayName("knife", State.EquippedSkins.knife)

			for _, item in ipairs(batSkinButtons) do
				item.btn.SetActive(State.EquippedSkins.bat == item.sid)
			end
			for _, item in ipairs(knifeSkinButtons) do
				item.btn.SetActive(State.EquippedSkins.knife == item.sid)
			end

			flipToggle.Set(State.FlipState.bat, true)
			scaleBtn.SetText("ขนาดอาวุธ: x" .. tostring(State.ScaleMultiplier.bat) .. " [F9]")

			multiKillChainToggle.Set(DeathHitVfxConfig.MultiKillChainEnabled, true)
			multiKillThreshSlider.Set(DeathHitVfxConfig.MultiKillThreshold, true)
			hitOnDeathToggle.Set(DeathHitVfxConfig.UseHitVfxOnDeath, true)
			disableAliveToggle.Set(DeathHitVfxConfig.DisableHitVfxOnAlive, true)
			keepFinisherToggle.Set(DeathHitVfxConfig.KeepKillFinisher, true)

			ktEnableToggle.Set(KnifeTakedownConfig.Enabled, true)
			ktOnKillToggle.Set(KnifeTakedownConfig.TriggerOnKill, true)
			ktOnSwingToggle.Set(KnifeTakedownConfig.TriggerOnSwing, true)
			ktOnlyKnifeToggle.Set(KnifeTakedownConfig.RequireKnife, true)
			ktAutoFaceToggle.Set(KnifeTakedownConfig.AutoFaceTarget, true)
			activeEmoteLbl.Text = "อีโมที่เลือก: " .. TakedownSys.getActiveEntry().name
			cycleEmoteBtn.SetText("เปลี่ยนท่า (" .. tostring(TakedownSys.EmoteIndex) .. "/" .. tostring(math.max(1, #TakedownSys.EmoteList)) .. ")")
			rangeSlider.Set(KnifeTakedownConfig.TargetRange, true)
		end)
	end

	State.updateUIState()
end

buildStarHubUI()
Helper.notify("STAR HUB พร้อมใช้งาน", "กด [RightControl] เพื่อเปิด/ปิดหน้าต่างเมนู")
