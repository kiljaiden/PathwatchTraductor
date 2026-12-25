--[[ Pathwatch Traductor - Ventana.lua
     Ventana con tres pestañas: Recepción (lo traducido), Hablar (escribir en otro idioma) y Ajustes.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A, M, P, UI, H = ns.A, ns.M, ns.P, ns.UI, ns.H
local C, HEX = UI.C, UI.HEX
local W = { pages = {}, order = {} }
ns.W = W

local function Page(key, title, def) def.key, def.title = key, title; W.pages[key] = def; W.order[#W.order + 1] = key end

-------------------------------------------------------------------------------
-- Recepción
-------------------------------------------------------------------------------
local R = { busca = "" }
Page("recepcion", "Recepción", R)

local function Hora(t) return date("%H:%M", t) end

local function MakeRow(r)
	r.bg = UI.Tex(r, "BACKGROUND", C.card); r.bg:SetPoint("TOPLEFT", 0, -2); r.bg:SetPoint("BOTTOMRIGHT", 0, 2)
	r.edge = UI.Tex(r, "ARTWORK", C.accent); r.edge:SetPoint("TOPLEFT", 0, -2); r.edge:SetPoint("BOTTOMLEFT", 0, 2); r.edge:SetWidth(3)
	r.meta = UI.Text(r, 10, C.faint); r.meta:SetPoint("TOPLEFT", 12, -7); r.meta:SetPoint("RIGHT", -10, 0)
	r.trad = UI.Text(r, 12); r.trad:SetPoint("TOPLEFT", r.meta, "BOTTOMLEFT", 0, -4); r.trad:SetPoint("RIGHT", -10, 0)
	r.orig = UI.Text(r, 10, C.dim); r.orig:SetPoint("TOPLEFT", r.trad, "BOTTOMLEFT", 0, -3); r.orig:SetPoint("RIGHT", -10, 0)
	r:SetScript("OnEnter", function(self) self.bg:SetVertexColor(C.cardHi[1], C.cardHi[2], C.cardHi[3]) end)
	r:SetScript("OnLeave", function(self) self.bg:SetVertexColor(C.card[1], C.card[2], C.card[3]) end)
	r:SetScript("OnClick", function(self)
		local it = self.item
		if not it then return end
		UI.Menu(self, {
			{ text = it.autor or "", title = true },
			{ text = ("Responder en %s (susurro)"):format(M.NOMBRE[it.lang]), func = function()
				W:Show("hablar"); W.pages.hablar:Responder(it.lang, it.autor)
			end },
			{ text = "Copiar el original y la traducción", func = function()
				UI.Dialog("Copiar", "Ctrl+C para copiar.", { { "Cerrar" } }, { multi = it.original .. "\n" .. it.texto, readOnly = true })
			end },
		}, 220)
	end)
end

local function UpdateRow(r, it)
	local c = it.seguro and C.good or C.dim
	r.edge:SetVertexColor(c[1], c[2], c[3])
	r.meta:SetText(("%s[%s]|r  %s  ·  %s  ·  %s"):format(HEX.accent, M.CORTO[it.lang], it.autor or "?", P.CANAL_NOMBRE[it.canal] or it.canal or "", Hora(it.t)))
	r.trad:SetText(it.texto); UI.Color(r.trad, it.seguro and { 0.49, 0.85, 0.62 } or C.text)
	r.orig:SetText(it.original)
end

function R:Build(f)
	local s = UI.Edit(f, 260, 26, "Buscar en lo recibido..."); s:SetPoint("TOPLEFT", 16, -12)
	s.onChange = function(v) R.busca = (v or ""):lower(); R:Update() end
	self.tog = UI.Toggle(f, "Solo las seguras", nil, function() return R.soloSeguras end, function(v) R.soloSeguras = v; R:Update() end, 140)
	self.tog:SetPoint("LEFT", s, "RIGHT", 14, -2)
	local clr = UI.Button(f, "Vaciar", nil, 26, "ghost"); clr:SetPoint("TOPRIGHT", -16, -12)
	clr:SetScript("OnClick", function() wipe(P.historial); R:Update() end)
	self.list = UI.List(f, 58, MakeRow, UpdateRow)
	self.list:SetPoint("TOPLEFT", 16, -48); self.list:SetPoint("BOTTOMRIGHT", -16, 10)
	self.empty = UI.Text(f, 12, C.faint); self.empty:SetPoint("CENTER", self.list, "CENTER"); self.empty:SetWidth(420); self.empty:SetJustifyH("CENTER")
	self.empty:SetText("Aquí aparecen los mensajes en otros idiomas con su traducción.\nHaz clic en uno para responder en su idioma.")
end

function R:Update()
	if not self.list then return end
	local items = {}
	for _, h in ipairs(P.historial) do
		if (not self.soloSeguras or h.seguro) and (self.busca == "" or h.original:lower():find(self.busca, 1, true) or h.texto:lower():find(self.busca, 1, true) or (h.autor or ""):lower():find(self.busca, 1, true)) then
			items[#items + 1] = h
		end
	end
	self.list:SetItems(items, true)
	UI.Show(self.empty, #items == 0)
end

-------------------------------------------------------------------------------
-- Hablar
-------------------------------------------------------------------------------
local Hb = { lang = "en", canal = "SAY" }
Page("hablar", "Hablar", Hb)

local CANALES = { { "SAY", "Decir" }, { "YELL", "Gritar" }, { "PARTY", "Grupo" }, { "RAID", "Banda" }, { "INSTANCE_CHAT", "Estancia" },
	{ "GUILD", "Hermandad" }, { "OFFICER", "Oficiales" }, { "WHISPER", "Susurro a..." } }
local RAPIDAS = { "hola", "gracias", "de nada", "invitadme", "listo", "un momento", "vamos", "perdón",
	"necesitamos un tanque", "necesitamos un healer", "¿hablas español?", "no hablo %s", "buen trabajo", "buenas noches", "adiós" }

function Hb:SetLang(l) self.lang = l; if self.langDD then self.langDD:Refresh(); self:Preview() end end
function Hb:Responder(lang, autor)
	self.lang = lang; self.canal = "WHISPER"
	if self.langDD then
		self.langDD:Refresh(); self.chanDD:Refresh()
		self.to:SetText(autor or ""); self.to:Show()
		self.input:SetFocus()
		self:Preview()
	end
end

function Hb:Preview()
	local t = self.input:GetText() or ""
	if t:gsub("%s", "") == "" then self.out:SetText(""); self.st:SetText(""); self.send:SetActive(false); return end
	if not M.Disponible(self.lang, "hablar") then
		self.out:SetText(""); self.st:SetText(HEX.bad .. "Falta instalar " .. M.Paquete(self.lang, "hablar") .. "|r"); self.send:SetActive(false); return
	end
	local r = M.Traducir(t, self.lang, "hablar")
	self.res = r
	self.out:SetText(r and r.texto or "")
	self.st:SetText(r and (r.seguro and (HEX.good .. "Traducción segura (frase conocida)|r") or (HEX.warn .. ("Aproximada: %d%% de las palabras conocidas. Revísala antes de enviar.|r"):format(r.cobertura * 100))) or "")
	self.send:SetActive(r ~= nil)
end

function Hb:Build(f)
	self.langDD = UI.Dropdown(f, 170, function() return M.NOMBRE[self.lang]:gsub("^%l", string.upper) end, function()
		local t = {}
		for _, l in ipairs(M.IDIOMAS) do t[#t + 1] = { text = M.NOMBRE[l]:gsub("^%l", string.upper), checked = self.lang == l, func = function() self:SetLang(l) end } end
		return t
	end, "Idioma:")
	self.langDD:SetPoint("TOPLEFT", 16, -12)
	self.chanDD = UI.Dropdown(f, 190, function()
		for _, c in ipairs(CANALES) do if c[1] == self.canal then return c[2] end end
	end, function()
		local t = {}
		for _, c in ipairs(CANALES) do t[#t + 1] = { text = c[2], checked = self.canal == c[1], func = function()
			self.canal = c[1]; self.chanDD:Refresh(); UI.Show(self.to, c[1] == "WHISPER")
		end } end
		return t
	end, "Canal:")
	self.chanDD:SetPoint("LEFT", self.langDD, "RIGHT", 8, 0)
	self.to = UI.Edit(f, 160, 24, "Nombre del jugador"); self.to:SetPoint("LEFT", self.chanDD, "RIGHT", 8, 0); self.to:Hide()

	local l1 = UI.Text(f, 10, C.accent); l1:SetPoint("TOPLEFT", 16, -50); l1:SetText("LO QUE QUIERES DECIR (EN ESPAÑOL)")
	self.input = UI.Edit(f, 100, 30, "Escribe aquí y mira la traducción debajo..."); self.input:SetPoint("TOPLEFT", 16, -66); self.input:SetPoint("RIGHT", -16, 0)
	self.input:SetMaxLetters(255)
	self.input.onChange = function() Hb:Preview() end
	local l2 = UI.Text(f, 10, C.accent); l2:SetPoint("TOPLEFT", 16, -110); l2:SetText("SE ENVIARÁ (PUEDES CORREGIRLO)")
	self.out = UI.Edit(f, 100, 30, ""); self.out:SetPoint("TOPLEFT", 16, -126); self.out:SetPoint("RIGHT", -150, 0)
	self.out:SetMaxLetters(255)
	self.send = UI.Button(f, "Enviar", 120, 30, "accent"); self.send:SetPoint("LEFT", self.out, "RIGHT", 14, 0)
	self.input.onEnter = function() if Hb.send.active then Hb.send:Click() end end
	self.out.onEnter = self.input.onEnter
	self.send:SetScript("OnClick", function()
		local txt = self.out:GetText()
		local destino
		if self.canal == "WHISPER" then
			destino = (self.to:GetText() or ""):gsub("%s", "")
			if destino == "" then P.Print("Falta el nombre del jugador al que susurrar."); return end
		end
		H.Enviar(txt, self.canal, destino)
		self.input:SetText(""); self.out:SetText("")
	end)
	self.st = UI.Text(f, 10, C.dim); self.st:SetPoint("TOPLEFT", self.out, "BOTTOMLEFT", 0, -6); self.st:SetPoint("RIGHT", -16, 0)

	local l3 = UI.Text(f, 10, C.accent); l3:SetPoint("TOPLEFT", 16, -196); l3:SetText("FRASES RÁPIDAS")
	local x, y = 16, -214
	self.rapidas = {}
	for _, txt in ipairs(RAPIDAS) do
		local b = UI.Button(f, "", nil, 24, "ghost")
		b.base = txt
		b:SetScript("OnClick", function(s) self.input:SetText(s.frase); self.input:SetFocus(); self:Preview() end)
		self.rapidas[#self.rapidas + 1] = b
	end
	self.layoutRapidas = function()
		local w = f:GetWidth() - 32
		local cx, cy = 0, 0
		for _, b in ipairs(self.rapidas) do
			b.frase = b.base:format(M.NOMBRE[self.lang])
			b:SetLabel(b.frase)
			if cx > 0 and cx + b:GetWidth() > w then cx = 0; cy = cy - 30 end
			b:ClearAllPoints(); b:SetPoint("TOPLEFT", x + cx, y + cy)
			cx = cx + b:GetWidth() + 6
		end
	end
	f:SetScript("OnSizeChanged", function() self.layoutRapidas() end)
	local nota = UI.Text(f, 10, C.faint); nota:SetPoint("BOTTOMLEFT", 16, 14); nota:SetPoint("RIGHT", -16, 0)
	nota:SetText("También desde el chat: /en texto, /pt, /fr, /de, /it, /ru (o /tr <idioma> texto) en el canal en que estés.")
end

function Hb:Update()
	if not self.langDD then return end
	self.langDD:Refresh(); self.chanDD:Refresh(); UI.Show(self.to, self.canal == "WHISPER")
	self.layoutRapidas()
	self:Preview()
end

-------------------------------------------------------------------------------
-- Ajustes
-------------------------------------------------------------------------------
local O = {}
Page("ajustes", "Ajustes", O)

function O:Build(f)
	self.t = {}
	local function head(parent, text, x, y) local t = UI.Text(parent, 10, C.accent); t:SetPoint("TOPLEFT", x, y); t:SetText(text:upper()) end
	local function tog(label, desc, get, set, x, y, w)
		local t = UI.Toggle(f, label, desc, get, set, w or 330); t:SetPoint("TOPLEFT", x, y)
		self.t[#self.t + 1] = t
		return t
	end
	local x1, x2 = 20, 380
	local y = -14
	head(f, "Chat", x1, y); y = y - 20
	tog("Traducir el chat", "Pone la traducción debajo de cada mensaje en otro idioma.", function() return P.db.activo end, function(v) P.db.activo = v end, x1, y); y = y - 42
	tog("Solo traducciones seguras", "Solo frases conocidas enteras (las que salen en verde).", function() return P.db.soloSeguras end, function(v) P.db.soloSeguras = v end, x1, y); y = y - 42
	tog("Marcar el idioma", "Pone [EN], [PT]... delante de la traducción.", function() return P.db.mostrarIdioma end, function(v) P.db.mostrarIdioma = v end, x1, y); y = y - 42
	tog("Traducir también mis mensajes", nil, function() return P.db.propios end, function(v) P.db.propios = v end, x1, y); y = y - 26
	tog("Revisar antes de enviar", "Al usar /en, /pt... enseña la traducción antes de enviarla, aunque sea segura.", function() return P.db.confirmar end, function(v) P.db.confirmar = v end, x1, y); y = y - 46
	head(f, "Entender al menos", x1, y); y = y - 18
	local st = CreateFrame("Frame", nil, f); st:SetSize(200, 24); st:SetPoint("TOPLEFT", x1, y)
	st.bg = UI.Tex(st, "BACKGROUND", C.card); st.bg:SetAllPoints()
	local v = UI.Text(st, 12); v:SetPoint("CENTER")
	local function paint() v:SetText(("%d%% del mensaje"):format(P.db.minimo * 100 + 0.5)) end
	local mn = UI.Link(st, "<", 13, C.accent); mn:SetPoint("LEFT", 4, 0)
	local mx = UI.Link(st, ">", 13, C.accent); mx:SetPoint("RIGHT", -4, 0)
	mn:SetScript("OnClick", function() P.db.minimo = math.max(0.2, P.db.minimo - 0.1); paint() end)
	mx:SetScript("OnClick", function() P.db.minimo = math.min(1, P.db.minimo + 0.1); paint() end)
	paint()
	y = y - 34
	local nt = UI.Text(f, 10, C.faint); nt:SetPoint("TOPLEFT", x1, y); nt:SetWidth(330)
	nt:SetText("Si entiende menos, no enseña nada (mejor nada que una traducción sin sentido).")
	y = y - 30
	head(f, "Letra y escala", x1, y)
	ns.Letra:Controls(f, x1, y - 20, { texto = C.text, tenue = C.dim, acento = C.accent, fondo = C.card }, true, 200)

	local y2 = -14
	head(f, "Idiomas que se traducen", x2, y2); y2 = y2 - 20
	self.idi = {}
	for _, l in ipairs(M.IDIOMAS) do
		local t = tog((M.NOMBRE[l]:gsub("^%l", string.upper)), nil, function() return P.db.idiomas[l] end, function(v) P.db.idiomas[l] = v end, x2, y2, 300)
		t.lang = l
		self.idi[#self.idi + 1] = t
		y2 = y2 - 22
	end
	y2 = y2 - 10
	head(f, "Canales", x2, y2); y2 = y2 - 20
	for _, k in ipairs({ "SAY", "YELL", "WHISPER", "PARTY", "RAID", "INSTANCE", "GUILD", "OFFICER", "CHANNEL", "BN" }) do
		tog(P.CANAL_NOMBRE[k], nil, function() return P.db.canales[k] end, function(v) P.db.canales[k] = v end, x2, y2, 300)
		y2 = y2 - 22
	end
end

function O:Update()
	if not self.t then return end
	for _, t in ipairs(self.t) do t:Refresh() end
	for _, t in ipairs(self.idi) do
		local ok = M.Disponible(t.lang, "leer")
		t.label:SetText(M.NOMBRE[t.lang]:gsub("^%l", string.upper) .. (ok and "" or (HEX.bad .. "  (falta el paquete)|r")))
	end
end

-------------------------------------------------------------------------------
-- Acerca de
-------------------------------------------------------------------------------
local Ac = {}
Page("acerca", "Acerca de", Ac)
function Ac:Build(f)
	local logo = f:CreateTexture(nil, "ARTWORK"); logo:SetTexture(UI.MEDIA .. "Logo"); logo:SetSize(72, 72); logo:SetPoint("TOPLEFT", 20, -16)
	local t = UI.Text(f, 16); t:SetPoint("TOPLEFT", logo, "TOPRIGHT", 14, -8); t:SetText("Pathwatch Traductor " .. P.VERSION)
	local s = UI.Text(f, 11, C.dim); s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -6); s:SetText("Creado por Don Arequipa - Líder de la Comunidad Wargames")
	local b = UI.Text(f, 11, C.dim); b:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -18); b:SetPoint("RIGHT", -20, 0)
	b:SetText(table.concat({
		HEX.text .. "Cómo funciona|r",
		"Todo va dentro del accesorio: no usa internet (WoW no lo permite) y tus mensajes no salen de tu ordenador.",
		"Cada idioma es un paquete aparte que se carga solo la primera vez que hace falta.",
		HEX.good .. "En verde|r: frase conocida entera, traducida por una persona. " .. HEX.text .. "En gris|r: armada por trozos y palabras, para entender la idea.",
		"La jerga del juego (tank, dps, ICC, GS...), los enlaces y las marcas de banda se dejan como están.",
		" ",
		HEX.text .. "Datos|r",
		"Frases: Tatoeba (tatoeba.org), licencia CC BY 2.0 FR.",
		"Palabras: diccionarios MUSE de Facebook Research, licencia CC BY-NC 4.0: este accesorio es gratuito y no se puede vender.",
		"Idea: Translatorz, de BG. Código, datos y diseño de Pathwatch Traductor hechos aparte.",
	}, "\n"))
end
function Ac:Update() end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
function W:Build()
	if self.f then return self.f end
	local db = P.db
	local f = CreateFrame("Frame", "PathwatchTraductorFrame", UIParent)
	self.f = f
	f:SetSize(db.w or 820, db.h or 620)
	f:SetFrameStrata("HIGH"); f:SetToplevel(true); f:SetClampedToScreen(true)
	f:EnableMouse(true); f:SetMovable(true); f:SetResizable(true)
	if f.SetResizeBounds then f:SetResizeBounds(760, 600) elseif f.SetMinResize then f:SetMinResize(760, 600) end
	if db.pos then f:SetPoint(db.pos[1], UIParent, db.pos[3], db.pos[4], db.pos[5]) else f:SetPoint("CENTER") end
	f.bg = UI.Tex(f, "BACKGROUND", C.bg, 0.97); f.bg:SetAllPoints()
	UI.Border(f, C.line); UI.Shadow(f, 18)
	tinsert(UISpecialFrames, "PathwatchTraductorFrame")
	local function save()
		local p, _, rp, x, y = f:GetPoint(1)
		db.pos = { p, nil, rp, x, y }; db.w, db.h = math.floor(f:GetWidth()), math.floor(f:GetHeight())
	end
	local head = CreateFrame("Frame", nil, f); head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT"); head:SetHeight(56)
	head.bg = UI.Tex(head, "BACKGROUND", C.rail); head.bg:SetAllPoints()
	head:EnableMouse(true); head:RegisterForDrag("LeftButton")
	head:SetScript("OnDragStart", function() f:StartMoving() end)
	head:SetScript("OnDragStop", function() f:StopMovingOrSizing(); save() end)
	local logo = head:CreateTexture(nil, "ARTWORK"); logo:SetTexture(UI.MEDIA .. "Logo"); logo:SetSize(40, 40); logo:SetPoint("LEFT", 12, 0)
	local t1 = UI.Text(head, 14); t1:SetPoint("TOPLEFT", logo, "TOPRIGHT", 8, -4); t1:SetText("Pathwatch")
	local t2 = UI.Text(head, 10, C.accent); t2:SetPoint("TOPLEFT", t1, "BOTTOMLEFT", 0, -3); t2:SetText("Traductor del chat")
	local close = UI.Link(head, "x", 16, C.dim); close:SetPoint("TOPRIGHT", -8, -6); close:SetScript("OnClick", function() f:Hide() end)
	self.onoff = UI.Button(head, "", nil, 26); self.onoff:SetPoint("RIGHT", -34, 0)
	self.onoff:SetScript("OnClick", function() P.db.activo = not P.db.activo; W:Paint() end)
	self.tabs = {}
	local prev
	for _, key in ipairs(self.order) do
		local b = UI.Button(head, self.pages[key].title, nil, 28, "ghost")
		if prev then b:SetPoint("LEFT", prev, "RIGHT", 6, 0) else b:SetPoint("LEFT", logo, "RIGHT", 150, 0) end
		b:SetScript("OnClick", function() W:Show(key) end)
		self.tabs[key] = b; prev = b
	end
	local hl = UI.Tex(head, "BORDER", C.line); hl:SetPoint("BOTTOMLEFT"); hl:SetPoint("BOTTOMRIGHT"); hl:SetHeight(1)
	self.body = CreateFrame("Frame", nil, f); self.body:SetPoint("TOPLEFT", 0, -56); self.body:SetPoint("BOTTOMRIGHT")
	local grip = CreateFrame("Button", nil, f); grip:SetSize(14, 14); grip:SetPoint("BOTTOMRIGHT", -2, 2); grip:SetFrameLevel(f:GetFrameLevel() + 20)
	for i = 1, 3 do local t = UI.Tex(grip, "OVERLAY", C.lineHi); t:SetSize(i * 4, 1); t:SetPoint("BOTTOMRIGHT", -2, 2 + (i - 1) * 4) end
	grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
	grip:SetScript("OnMouseUp", function() f:StopMovingOrSizing(); save() end)
	f:SetScript("OnShow", function() W:Show(W.cur or "recepcion") end)
	ns.Letra:Add(f, { escala = true })
	f:Hide()
	return f
end

function W:Paint()
	self.onoff:SetLabel(P.db.activo and "Traduciendo" or "Apagado")
	self.onoff:SetKind(P.db.activo and "accent" or "normal")
end

function W:Show(key)
	local f = self:Build()
	if self.cur and self.cur ~= key and self.pages[self.cur].frame then self.pages[self.cur].frame:Hide() end
	self.cur = key
	local pg = self.pages[key]
	if not pg.frame then
		pg.frame = CreateFrame("Frame", nil, self.body); pg.frame:SetAllPoints(self.body)
		pg:Build(pg.frame)
	end
	pg.frame:Show()
	for k, b in pairs(self.tabs) do b:SetOn(k == key) end
	self:Paint()
	if not f:IsShown() then f:Show() return end
	pg:Update()
end

function W:Refresh(key) if self.f and self.f:IsShown() and self.cur == key then self.pages[key]:Update() end end
function W:Toggle() local f = self:Build(); if f:IsShown() then f:Hide() else self:Show(self.cur or "recepcion") end end
