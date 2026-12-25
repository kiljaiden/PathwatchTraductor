--[[ Pathwatch Traductor - Nucleo.lua
     Datos guardados, avisos, temporizador y el filtro del chat que pone la traducción debajo de cada mensaje.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ADDON, ns = ...
local A, M = ns.A, ns.M
local P = { historial = {} }
ns.P = P
P.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(ADDON, "Version") or "1.0.0"

function P.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff40dcc8Pathwatch Traductor|r: " .. tostring(msg)) end

local timers = {}
local tf = CreateFrame("Frame")
tf:SetScript("OnUpdate", function(_, el)
	if #timers == 0 then return end
	for i = #timers, 1, -1 do
		local t = timers[i]
		t.t = t.t - el
		if t.t <= 0 then table.remove(timers, i); t.fn() end
	end
end)
function P.After(s, fn) timers[#timers + 1] = { t = s, fn = fn } end

-------------------------------------------------------------------------------
-- Ajustes
-------------------------------------------------------------------------------
local DEFAULTS = {
	activo = true,
	idiomas = { en = true, pt = true, fr = true, de = true, it = true, ru = true },
	canales = { SAY = true, YELL = true, WHISPER = true, PARTY = true, RAID = true, GUILD = true, OFFICER = true, CHANNEL = true, INSTANCE = true, BN = true },
	minimo = 0.5,          -- parte del mensaje que hay que entender para enseñar la traducción
	soloSeguras = false,
	mostrarIdioma = true,
	propios = false,
	confirmar = true,      -- al hablar, enseñar la traducción antes de enviarla (las seguras también)
	letra = { font = "", letra = 1, escala = 1 },
}
local function Fill(dst, src)
	for k, v in pairs(src) do
		if dst[k] == nil then
			if type(v) == "table" then dst[k] = {}; Fill(dst[k], v) else dst[k] = v end
		elseif type(v) == "table" and type(dst[k]) == "table" then Fill(dst[k], v) end
	end
end

-------------------------------------------------------------------------------
-- Chat
-------------------------------------------------------------------------------
local CANAL = {
	CHAT_MSG_SAY = "SAY", CHAT_MSG_YELL = "YELL", CHAT_MSG_WHISPER = "WHISPER", CHAT_MSG_PARTY = "PARTY",
	CHAT_MSG_PARTY_LEADER = "PARTY", CHAT_MSG_RAID = "RAID", CHAT_MSG_RAID_LEADER = "RAID", CHAT_MSG_RAID_WARNING = "RAID",
	CHAT_MSG_GUILD = "GUILD", CHAT_MSG_OFFICER = "OFFICER", CHAT_MSG_CHANNEL = "CHANNEL",
	CHAT_MSG_INSTANCE_CHAT = "INSTANCE", CHAT_MSG_INSTANCE_CHAT_LEADER = "INSTANCE",
	CHAT_MSG_BATTLEGROUND = "INSTANCE", CHAT_MSG_BATTLEGROUND_LEADER = "INSTANCE",
	CHAT_MSG_BN_WHISPER = "BN",
}
P.CANAL_NOMBRE = { SAY = "Decir", YELL = "Gritar", WHISPER = "Susurros", PARTY = "Grupo", RAID = "Banda", GUILD = "Hermandad",
	OFFICER = "Oficiales", CHANNEL = "Canales (general, comercio...)", INSTANCE = "Estancia y campos de batalla", BN = "Battle.net" }

local cache = {}        -- clave de la línea -> resultado o false
local cacheN = 0
local cola = {}         -- clave -> { marcos = {}, linea }

local function Linea(r, lang)
	local color = r.seguro and "|cff7ed99f" or "|cffb4bcc6"
	local tag = P.db.mostrarIdioma and ("|cff40dcc8[" .. M.CORTO[lang] .. "]|r ") or "|cff40dcc8»|r "
	return "   " .. tag .. color .. r.texto .. "|r"
end

--- Traduce un mensaje entrante (o devuelve nil si no hace falta)
function P:Entrante(msg, autor, canal)
	if not msg or msg == "" then return nil end
	local orig, keys = M.Palabras(msg)
	if #keys == 0 then return nil end
	local lang = M.Detectar(keys, msg)
	if not lang or not self.db.idiomas[lang] then return nil end
	if not M.Disponible(lang, "leer") then return nil end
	local r = M.Traducir(msg, lang, "leer")
	if not r or r.total == 0 then return nil end
	if not r.seguro and (self.db.soloSeguras or r.cobertura < self.db.minimo) then return nil end
	r.lang = lang
	-- lo mismo que el original (p. ej. solo nombres y números): no se enseña
	if M.Clave(r.texto) == table.concat(keys, " ") then return nil end
	local h = self.historial
	table.insert(h, 1, { t = time(), canal = canal, autor = autor, original = msg, lang = lang, texto = r.texto, seguro = r.seguro })
	while #h > 200 do table.remove(h) end
	if ns.W and ns.W.Refresh then ns.W:Refresh("recepcion") end
	return r
end

local function Volcar()
	for k, q in pairs(cola) do
		for marco in pairs(q.marcos) do marco:AddMessage(q.linea, 1, 1, 1) end
		cola[k] = nil
	end
end

local function Filtro(frame, event, msg, autor, ...)
	if not P.db or not P.db.activo then return false end
	if A.Secreto(msg) or A.Secreto(autor) then return false end
	local canal = CANAL[event]
	if not canal or not P.db.canales[canal] then return false end
	local lineID = select(9, ...)
	local key = (lineID and tostring(lineID)) or ((autor or "") .. "\001" .. (msg or ""))
	local r = cache[key]
	if r == nil then
		local nombre = type(autor) == "string" and autor:match("^[^%-]+") or autor
		if nombre == A.Player() and not P.db.propios then
			r = false
		else
			local ok, res = pcall(P.Entrante, P, msg, autor, canal)
			r = ok and res or false
			if not ok then P.Print("Error al traducir: " .. tostring(res)) end
		end
		cache[key] = r; cacheN = cacheN + 1
		if cacheN > 500 then cache = {}; cacheN = 0 end
	end
	if r then
		local q = cola[key]
		if not q then
			q = { marcos = {}, linea = Linea(r, r.lang) }
			cola[key] = q
			P.After(0, Volcar)
		end
		q.marcos[frame] = true
	end
	return false
end

-------------------------------------------------------------------------------
-- Arranque
-------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, arg)
	if event == "ADDON_LOADED" and arg == ADDON then
		if type(PathwatchTraductorDB) ~= "table" then PathwatchTraductorDB = {} end
		P.db = PathwatchTraductorDB
		Fill(P.db, DEFAULTS)
		ns.Letra:Init(function() return P.db.letra end)
	elseif event == "PLAYER_LOGIN" then
		if A.AddFilter then
			for e in pairs(CANAL) do A.AddFilter(e, Filtro) end
		else
			P.Print("Este cliente no tiene filtros de chat: no se puede traducir lo que llega.")
		end
		if ns.H then ns.H:Init() end
	end
end)
