--[[ Pathwatch Traductor - Motor.lua
     Normaliza textos (igual que tools/normaliza.js), busca en los datos (cadenas ordenadas, búsqueda binaria),
     reconoce el idioma y traduce: primero frases enteras (seguras), luego trozos cada vez más cortos y, por
     último, palabra a palabra. Lo que no conoce lo deja como está.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local M = {}
ns.M = M

M.IDIOMAS = { "en", "pt", "fr", "de", "it", "ru" }
M.NOMBRE = { en = "inglés", pt = "portugués", fr = "francés", de = "alemán", it = "italiano", ru = "ruso", es = "español" }
M.CORTO = { en = "EN", pt = "PT", fr = "FR", de = "DE", it = "IT", ru = "RU", es = "ES" }

-------------------------------------------------------------------------------
-- Normalización (tiene que dar lo mismo que tools/normaliza.js)
-------------------------------------------------------------------------------
local SIGNOS = { "¿", "¡", "«", "»", "“", "”", "„", "…", "–", "—", "·", "‹", "›", "°", "•", "\194\160" }
local APOS = { "’", "‘", "`", "´" }
local ACENTOS = {
	["à"] = "a", ["á"] = "a", ["â"] = "a", ["ã"] = "a", ["ä"] = "a", ["å"] = "a", ["ç"] = "c",
	["è"] = "e", ["é"] = "e", ["ê"] = "e", ["ë"] = "e", ["ì"] = "i", ["í"] = "i", ["î"] = "i", ["ï"] = "i", ["ñ"] = "n",
	["ò"] = "o", ["ó"] = "o", ["ô"] = "o", ["õ"] = "o", ["ö"] = "o", ["ù"] = "u", ["ú"] = "u", ["û"] = "u", ["ü"] = "u",
	["ý"] = "y", ["ÿ"] = "y", ["ё"] = "е",
}
local schar = string.char

local function Bajar(s)
	s = s:lower()
	s = s:gsub("\195([\128-\158])", function(b)
		b = b:byte()
		if b == 151 then return nil end
		return "\195" .. schar(b + 32)
	end)
	s = s:gsub("\208([\144-\175])", function(b)
		b = b:byte()
		if b <= 159 then return "\208" .. schar(b + 32) end
		return "\209" .. schar(b - 32)
	end)
	s = s:gsub("\208\129", "\209\145"):gsub("\197\146", "\197\147")
	return s
end

--- Quita signos raros y pone los apóstrofos rectos (sin bajar ni quitar acentos)
local function Limpiar(s)
	for _, a in ipairs(APOS) do s = s:gsub(a, "'") end
	for _, g in ipairs(SIGNOS) do s = s:gsub(g, " ") end
	return s
end

--- Clave de una palabra: minúsculas, sin acentos latinos, sin ' en los bordes
local function ClavePalabra(w)
	w = Bajar(w):gsub("[\195\209][\128-\191]", ACENTOS)
	return (w:gsub("^'+", ""):gsub("'+$", ""))
end
M.ClavePalabra = ClavePalabra

--- Palabras de un texto: devuelve { originales }, { claves }
function M.Palabras(s)
	local orig, keys = {}, {}
	for w in Limpiar(s):gmatch("[%w'\128-\255]+") do
		local k = ClavePalabra(w)
		if k ~= "" then
			orig[#orig + 1] = w:gsub("^'+", ""):gsub("'+$", "")
			keys[#keys + 1] = k
		end
	end
	return orig, keys
end

function M.Clave(s)
	local _, k = M.Palabras(s)
	return table.concat(k, " ")
end

-------------------------------------------------------------------------------
-- Búsqueda en las cadenas de datos: "\nclave\tvalor\nclave\tvalor\n", ordenadas por bytes
-------------------------------------------------------------------------------
local find, sub = string.find, string.sub

local function EnCadena(s, key)
	local lo, hi = 1, #s
	while hi - lo > 64 do
		local mid = math.floor((lo + hi) / 2)
		local nl = find(s, "\n", mid, true)
		if not nl or nl >= hi then break end
		local tab = find(s, "\t", nl + 1, true)
		if not tab then break end
		local k = sub(s, nl + 1, tab - 1)
		if k == key then return sub(s, tab + 1, find(s, "\n", tab, true) - 1) end
		if k < key then lo = nl else hi = nl end
	end
	local p = lo
	while p and p < hi do
		local tab = find(s, "\t", p + 1, true)
		if not tab then return nil end
		local e = find(s, "\n", tab, true)
		if not e then return nil end
		local k = sub(s, p + 1, tab - 1)
		if k == key then return sub(s, tab + 1, e - 1) end
		if k > key then return nil end
		p = e
	end
end

--- partes = { { primera = clave, s = cadena }, ... } en orden
local function EnPartes(partes, key)
	if not partes then return nil end
	local elegida
	for i = 1, #partes do
		if partes[i].primera <= key then elegida = partes[i] else break end
	end
	if elegida then return EnCadena(elegida.s, key) end
end

-------------------------------------------------------------------------------
-- Paquetes de datos (se cargan a demanda)
-------------------------------------------------------------------------------
local estado = {}   -- [lang..dir] = true (cargado) | false (no se pudo)

function M.Paquete(lang, dir)
	return "PathwatchTraductor_" .. lang:upper() .. (dir == "hablar" and "_Hablar" or "")
end

--- Carga el paquete si hace falta. Devuelve los datos o nil.
function M.Datos(lang, dir)
	local D = PathwatchTraductorDatos
	if D and D[lang] and D[lang][dir] then return D[lang][dir] end
	local k = lang .. dir
	if estado[k] == false then return nil end
	local ok = ns.A.Load(M.Paquete(lang, dir))
	estado[k] = ok and true or false
	D = PathwatchTraductorDatos
	if not ok and ns.P then ns.P.Print(("No se pudo cargar %s: ¿está instalado y activado?"):format(M.Paquete(lang, dir))) end
	return D and D[lang] and D[lang][dir]
end

function M.Disponible(lang, dir) return ns.A.Exists(M.Paquete(lang, dir)) end

-------------------------------------------------------------------------------
-- Reconocer el idioma
-------------------------------------------------------------------------------
function M.Detectar(keys, raw)
	local det = ns.DETECCION
	if not det then return nil end
	if raw and raw:find("[\208\209][\128-\191]") then return "ru", 10 end
	local score, n = {}, 0
	for _, k in ipairs(keys) do
		if not ns.JERGA[k] and not k:find("^%d+$") then
			n = n + 1
			for lang, t in pairs(det) do
				local v = t[k]
				if not v and lang ~= "es" then
					local c = ns.CARNET[lang]
					if c and c.leer[k] and ns.CARNET_UNICO[k] == lang then
						v = 2
						for o, ot in pairs(det) do if o ~= lang and ot[k] then v = nil break end end
					end
				end
				if v then score[lang] = (score[lang] or 0) + v end
			end
		end
	end
	if n == 0 then return nil end
	-- mensaje entero que está en el carnet de un solo idioma (p. ej. «inv pls», «obg»)
	local todo = table.concat(keys, " ")
	local solo
	for lang, c in pairs(ns.CARNET) do
		if c.leer[todo] then if solo then solo = false else solo = lang end end
	end
	if solo and not det.es[todo] then return solo, 5 end
	local best, bs, second = nil, 0, 0
	for lang, s in pairs(score) do
		if lang ~= "es" then
			if s > bs then second = bs; best, bs = lang, s elseif s > second then second = s end
		end
	end
	local es = score.es or 0
	if not best or bs < 1.5 then return nil end
	if bs <= es * 1.25 then return nil end
	if second > 0 and bs < second * 1.3 then return nil end
	return best, bs
end

-------------------------------------------------------------------------------
-- Traducir
-------------------------------------------------------------------------------
local SUFIJOS = {
	en = { "'s", "ies:y", "es", "s", "ed", "d", "ing", "ly" },
	pt = { "s", "es" }, fr = { "s", "x", "ez:er", "ons:er", "ent:er", "es", "e" }, it = { "i:o", "e:a", "i:e" },
	de = { "en", "er", "es", "e", "n", "s" }, ru = { "ы", "и", "а", "у", "ом", "ой", "ую", "ая", "ые", "ов" },
	es = { "s", "es" },
}

local function Palabra(datos, lang, k)
	local v = EnPartes(datos.palabras, k)
	if v then return v end
	for _, suf in ipairs(SUFIJOS[lang] or {}) do
		local quita, pone = suf:match("^(.-):(.*)$")
		quita = quita or suf; pone = pone or ""
		if #k > #quita + 2 and k:sub(-#quita) == quita then
			local base = k:sub(1, -#quita - 1) .. pone
			v = EnPartes(datos.palabras, base) or EnPartes(datos.frases, base)
			if v then return v end
		end
	end
end

--- Las frases de Tatoeba traen mayúscula y punto: dentro de otra frase sobran
local function Trozo(v)
	v = v:gsub("^¡", ""):gsub("^¿", ""):gsub("[%.!?]+$", "")
	return v
end

local FIJOS = { "|c%x%x%x%x%x%x%x%x|H.-|h.-|h|r", "|H.-|h.-|h", "|T.-|t", "|A.-|a", "{.-}", "https?://%S+", "www%.%S+" }

--- Parte el mensaje en trozos de texto y trozos fijos (enlaces, iconos, marcas de banda, direcciones)
local function Trozos(msg)
	local out, pos = {}, 1
	while pos <= #msg do
		local bs, be
		for _, pat in ipairs(FIJOS) do
			local s, e = msg:find(pat, pos)
			if s and (not bs or s < bs) then bs, be = s, e end
		end
		if not bs then out[#out + 1] = { msg:sub(pos) }; break end
		if bs > pos then out[#out + 1] = { msg:sub(pos, bs - 1) } end
		out[#out + 1] = { msg:sub(bs, be), fijo = true }
		pos = be + 1
	end
	return out
end

--- Traduce un trozo de texto. Devuelve texto, conocidas, total, seguro
local function TraducirTexto(texto, lang, dir, datos, entero)
	local orig, keys = M.Palabras(texto)
	local n = #keys
	if n == 0 then return texto, 0, 0, false end
	local carnet = ns.CARNET[lang] and ns.CARNET[lang][dir] or {}
	local final = texto:match("([%?!]+)%s*$") or ""
	-- frase entera
	local todo = table.concat(keys, " ")
	local v = carnet[todo] or EnPartes(datos.frases, todo)
	if v then return v, n, n, entero end
	local out, conocidas, total = {}, 0, 0
	local i = 1
	while i <= n do
		local hecho = false
		for len = math.min(6, n - i + 1), 1, -1 do
			local k = table.concat(keys, " ", i, i + len - 1)
			local w = carnet[k]
			if not w and len >= 2 then w = EnPartes(datos.frases, k); if w then w = Trozo(w) end end
			if not w and len == 1 then
				if ns.JERGA[k] or k:find("^%d") then
					w = orig[i]
					out[#out + 1] = w; i = i + 1; hecho = true
					break
				end
				w = Palabra(datos, lang, k) or EnPartes(datos.frases, k)
				if w and len == 1 then w = Trozo(w) end
			end
			if w then
				if w ~= "" then out[#out + 1] = w end
				conocidas = conocidas + len; total = total + len
				i = i + len; hecho = true
				break
			end
		end
		if not hecho then
			out[#out + 1] = orig[i]
			total = total + 1
			i = i + 1
		end
	end
	local res = table.concat(out, " ")
	if final ~= "" and not res:find("[%?!]$") then res = res .. final end
	return res, conocidas, total, false
end

--- Traduce un mensaje. dir = "leer" (lang -> es) o "hablar" (es -> lang).
--- Devuelve { texto, seguro, cobertura } o nil si no hay datos.
function M.Traducir(msg, lang, dir)
	local datos = M.Datos(lang, dir)
	if not datos then return nil end
	local trozos = Trozos(msg)
	local unico = 0
	for _, t in ipairs(trozos) do if not t.fijo and t[1]:find("%S") then unico = unico + 1 end end
	local out, con, tot, seguro = {}, 0, 0, unico == 1
	for _, t in ipairs(trozos) do
		if t.fijo then
			out[#out + 1] = t[1]
		elseif t[1]:find("%S") then
			local lead, trail = t[1]:match("^(%s*)"), t[1]:match("(%s*)$")
			local r, c, n, s = TraducirTexto(t[1], lang, dir, datos, unico == 1)
			out[#out + 1] = lead .. r .. trail
			con, tot = con + c, tot + n
			if not s then seguro = false end
		else
			out[#out + 1] = t[1]
		end
	end
	return { texto = table.concat(out), seguro = seguro and tot > 0, cobertura = tot > 0 and con / tot or 0, total = tot }
end
