--[[ Pathwatch Traductor - Hablar.lua
     Escribir en otro idioma desde el español: /en, /pt, /fr, /de, /it, /ru (o /tr <idioma> texto).
     Enseña la traducción para poder corregirla antes de enviarla. Órdenes /traductor.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A, M, P, UI = ns.A, ns.M, ns.P, ns.UI
local H = {}
ns.H = H

local NOMBRE_CANAL = { SAY = "decir", YELL = "gritar", PARTY = "grupo", RAID = "banda", RAID_WARNING = "aviso de banda", GUILD = "hermandad",
	OFFICER = "oficiales", WHISPER = "susurro", CHANNEL = "canal", INSTANCE_CHAT = "estancia" }

--- Canal en el que está la caja de chat: tipo, destino
function H.CanalActual()
	local eb = A.EditBox()
	if not eb or not eb.GetAttribute then return "SAY" end
	local t = eb:GetAttribute("chatType") or "SAY"
	if t == "WHISPER" then return t, eb:GetAttribute("tellTarget") end
	if t == "CHANNEL" then
		local c = eb:GetAttribute("channelTarget")
		if c and GetChannelName then c = (GetChannelName(c)) or c end
		return t, c
	end
	if t == "BN_WHISPER" or t == "EMOTE" or t == "AFK" or t == "DND" then return "SAY" end
	return t
end

function H.Enviar(texto, tipo, destino)
	if not texto or texto:gsub("%s", "") == "" then return end
	if #texto > 255 then texto = texto:sub(1, 255) end
	local ok, err = pcall(A.Send, texto, tipo or "SAY", destino)
	if not ok then P.Print("No se pudo enviar: " .. tostring(err)) end
end

--- Traduce y enseña (o envía) un texto en español al idioma pedido
function H:Hablar(lang, texto, tipo, destino)
	texto = (texto or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if texto == "" then
		if ns.W then ns.W:Show("hablar"); ns.W.pages.hablar:SetLang(lang) end
		return
	end
	if not M.Disponible(lang, "hablar") then
		P.Print(("Falta el paquete %s para escribir en %s."):format(M.Paquete(lang, "hablar"), M.NOMBRE[lang])); return
	end
	local r = M.Traducir(texto, lang, "hablar")
	if not r then return end
	if not tipo then tipo, destino = H.CanalActual() end
	if r.seguro and not P.db.confirmar then H.Enviar(r.texto, tipo, destino); return end
	local donde = NOMBRE_CANAL[tipo] or tipo:lower()
	if destino and tipo == "WHISPER" then donde = donde .. " a " .. destino end
	UI.Dialog(("Hablar en %s (%s)"):format(M.NOMBRE[lang], donde),
		("%s%s|r\n\n%s Corrige lo que haga falta y pulsa Enviar."):format("|cff8c99a8", texto,
			r.seguro and "|cff5cdb75Traducción segura (frase conocida).|r" or ("|cffffbd42Traducción aproximada (%d%% conocido).|r"):format(r.cobertura * 100)),
		{
			{ "Enviar", function(v) H.Enviar(v, tipo, destino) end, "accent" },
			{ "Cancelar" },
		}, { edit = r.texto, width = 460 })
end

-------------------------------------------------------------------------------
-- Órdenes
-------------------------------------------------------------------------------
local AYUDA = {
	"/traductor - abre la ventana (Recepción, Hablar, Ajustes)",
	"/en texto · /pt · /fr · /de · /it · /ru - escribir en ese idioma en el canal en que estés",
	"/tr <idioma> texto - lo mismo (en, pt, fr, de, it, ru)",
	"/traductor on | off - encender o apagar las traducciones del chat",
	"/traductor prueba <texto> - ver cómo traduce un texto sin enviarlo",
}

local function Principal(msg)
	msg = (msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, rest = msg:match("^(%S+)%s*(.-)$")
	cmd = (cmd or ""):lower()
	if cmd == "" then if ns.W then ns.W:Toggle() end return end
	if cmd == "ayuda" or cmd == "help" then for _, l in ipairs(AYUDA) do P.Print(l) end return end
	if cmd == "on" then P.db.activo = true; P.Print("Traducciones del chat encendidas."); return end
	if cmd == "off" then P.db.activo = false; P.Print("Traducciones del chat apagadas."); return end
	if cmd == "prueba" then
		local _, keys = M.Palabras(rest)
		local lang = M.Detectar(keys, rest)
		if not lang then P.Print("No reconozco el idioma (o es español)."); return end
		local r = M.Traducir(rest, lang, "leer")
		P.Print(("[%s] %s%s"):format(M.CORTO[lang], r and r.texto or "?", r and (r.seguro and " (segura)" or (" (%d%%)"):format(r.cobertura * 100)) or ""))
		return
	end
	if ns.W and ns.W.pages[cmd] then ns.W:Show(cmd) return end
	P.Print("Orden desconocida. /traductor ayuda")
end

local function Registrar(clave, cmd, fn)
	-- no se pisa una orden que ya tenga otro accesorio
	if hash_SlashCmdList and hash_SlashCmdList[cmd:upper()] then return false end
	for k in pairs(SlashCmdList) do
		local i = 1
		while _G["SLASH_" .. k .. i] do
			if _G["SLASH_" .. k .. i]:lower() == cmd then return false end
			i = i + 1
		end
	end
	_G["SLASH_" .. clave .. "1"] = cmd
	SlashCmdList[clave] = fn
	return true
end

function H:Init()
	SLASH_PATHWATCHTRADUCTOR1 = "/traductor"
	SLASH_PATHWATCHTRADUCTOR2 = "/ptr"
	SlashCmdList.PATHWATCHTRADUCTOR = Principal
	SLASH_PATHWATCHTRADUCTORTR1 = "/tr"
	SlashCmdList.PATHWATCHTRADUCTORTR = function(msg)
		local lang, rest = (msg or ""):match("^%s*(%a%a)%s*(.-)$")
		lang = lang and lang:lower()
		if not lang or not M.NOMBRE[lang] or lang == "es" then P.Print("Uso: /tr <en|pt|fr|de|it|ru> texto"); return end
		H:Hablar(lang, rest)
	end
	local faltan = {}
	for _, lang in ipairs(M.IDIOMAS) do
		if not Registrar("PATHWATCHTRADUCTOR" .. lang:upper(), "/" .. lang, function(msg) H:Hablar(lang, msg) end) then
			faltan[#faltan + 1] = "/" .. lang
		end
	end
	if #faltan > 0 then P.Print(("%s ya los usa otro accesorio: usa /tr <idioma> texto."):format(table.concat(faltan, ", "))) end
	-- lanzador para barras de datos
	local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
	if LDB then
		LDB:NewDataObject("Pathwatch Traductor", {
			type = "launcher", label = "Traductor", icon = UI.MEDIA .. "Emblema",
			OnClick = function(_, btn) if btn == "RightButton" then P.db.activo = not P.db.activo; P.Print(P.db.activo and "Encendido." or "Apagado.") else ns.W:Toggle() end end,
			OnTooltipShow = function(tt)
				tt:AddLine("Pathwatch Traductor")
				tt:AddLine(P.db.activo and "Traduciendo el chat" or "Apagado", 0.55, 0.6, 0.66)
				tt:AddLine("Clic: ventana · Clic derecho: encender/apagar", 0.55, 0.6, 0.66)
			end,
		})
	end
end

function PathwatchTraductor_OnAddonCompartmentClick() if ns.W then ns.W:Toggle() end end
