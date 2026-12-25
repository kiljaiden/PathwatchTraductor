--[[ Pathwatch Traductor - Compat.lua
     Lo que cambia de un cliente a otro: cargar accesorios, enviar al chat, filtros del chat y valores secretos de Retail.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = {}
ns.A = A

local CA = C_AddOns
local _Load = (CA and CA.LoadAddOn) or LoadAddOn
local _Info = (CA and CA.GetAddOnInfo) or GetAddOnInfo
local _Loaded = (CA and CA.IsAddOnLoaded) or IsAddOnLoaded

function A.Load(name)
	if _Loaded(name) then return true end
	local ok, loaded = pcall(_Load, name)
	return ok and loaded and true or false
end

function A.Exists(name)
	if CA and CA.DoesAddOnExist then local ok, v = pcall(CA.DoesAddOnExist, name); if ok then return v and true or false end end
	local ok, n, _, _, _, reason = pcall(_Info, name)
	if not ok or not n then return false end
	return reason ~= "MISSING"
end

--- Valor secreto de Retail (no se puede leer ni comparar)
function A.Secreto(v) return issecretvalue ~= nil and issecretvalue(v) or false end

local _Send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
function A.Send(msg, chatType, target) _Send(msg, chatType, nil, target) end

A.AddFilter = ChatFrame_AddMessageEventFilter or (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter)

--- Caja de chat que se está usando (o la última), para saber a qué canal contestar
function A.EditBox()
	local f = (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow())
		or (ChatEdit_GetLastActiveWindow and ChatEdit_GetLastActiveWindow())
		or ChatFrameEditBox or (DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)
	return f
end

function A.Player() return UnitName("player") or "?" end
function A.InCombat() return InCombatLockdown and InCombatLockdown() end
