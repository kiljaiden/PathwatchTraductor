--[[ Pathwatch Traductor - Carnet.lua
     Lo que se dice en el chat de WoW, traducido a mano: llamadas de banda, buscar grupo, comercio y
     abreviaturas. Va antes que los diccionarios y, si es el mensaje entero, sale como traducción segura.
     Claves en minúsculas y sin acentos (como Motor.Clave). «leer» = idioma -> español; «hablar» = español -> idioma.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...

--- Palabras que no se traducen (jerga común a todos los idiomas): se dejan como están y no cuentan para el idioma.
ns.JERGA = {}
for w in ([[tank tanks dps heal heals healer healers hc nm hm icc toc togc voa rs os ms naxx ulduar uld eoe ony
	gs ilvl ilv bis boe bop boa lfg lfr rdf pvp pve bg bgs arena 2v2 3v3 5v5 rbg wg aoe cc cd cds dot dots hot hots
	buff buffs debuff debuffs aggro add adds boss pull pug afk dc gg ok kk xd xdd lol lmao rofl hp mp mana dk dh
	pala pally paly druid druida lock warlock mage hunter hunt rogue priest shaman sham warr warrior monk evoker
	bl lust hero heroism ress rez cr br bres tbc wotlk cata mop wod bfa sl df tww m+ mplus key keys keystone
	ep gp dkp sr ss mt ot rl ml wf hk kos gm npc mob mobs ret prot holy disc resto ele enh feral boomy bear
	arms fury frost fire arcane unholy blood shadow sub mm bm surv affli demo destro bb wpvp ilevel achi achiev
	tbh imo gz grats gratz]]):gmatch("%S+") do ns.JERGA[w] = true end

local function T(s)
	local t = {}
	for line in s:gmatch("[^\n]+") do
		local k, v = line:match("^%s*(.-)%s*=%s*(.-)%s*$")
		if k and k ~= "" then
			for kk in k:gmatch("[^|]+") do t[ns.M.Clave(kk)] = v end
		end
	end
	return t
end

ns.CARNET = {}

ns.CARNET.en = {
	leer = T([[
lf = busco
lfm = busco más
lf1m = falta 1
lf2m = faltan 2
lf3m = faltan 3
lf4m = faltan 4
lfg = busco grupo
lf group|looking for group = busco grupo
looking for = busco
looking for more = busco más
wts = vendo
wtb = compro
wtt = cambio
need = necesito
need 1 = falta 1
need 2 = faltan 2
need heal|need heals|need healer = falta healer
need tank = falta tanque
need dps = falta dps
need more = faltan más
inv = invita
inv pls|inv please|inv me|invite me|invite please|can i get an inv|can i get inv|can u inv|can you invite me = invítame, por favor
ty|thx|thanks|thank you|tyvm|thank u|tnx|thks = gracias
np|no problem|no prob = de nada
yw|you're welcome|youre welcome = de nada
brb = ahora vuelvo
bbl = vuelvo luego
omw|on my way = voy de camino
gj|good job = buen trabajo
wp|well played = bien jugado
hi|hello|hey|hiya|yo|sup = hola
hi all|hello all|hey all|hi guys|hello guys|hey guys|hello everyone|hi everyone = hola a todos
bye|cya|see ya|see you|bb = adiós
gn|good night|nite = buenas noches
gm|good morning = buenos días
sry|sorry|soz|srry = perdón
idk|i don't know|i dont know = no sé
nvm|never mind = olvídalo
ofc|of course = claro
pls|plz|please = por favor
rdy|ready = listo
everyone ready|all ready|are you ready|u ready|you ready = ¿estáis listos?
not ready|nr = no estoy listo
wait|w8|wait pls|wait please = esperad
one sec|1 sec|sec|1 min|one min = un momento
stack|stack up = juntaos
stack on me = juntaos conmigo
stack on tank|stack on the tank = juntaos en el tanque
spread|spread out = separaos
move|move out = moveos
get out|out = salid
get out of the fire|move out of the fire|out of fire = salid del fuego
go|go go|lets go|let's go|gogo|gogogo = vamos
follow me|follow = seguidme
come|come here = venid
run|run away = corred
run back = volved corriendo
stop|stop dps|stop dmg|stop damage = parad el daño
kill adds|kill the adds|focus adds = matad los adds
focus boss = todos al jefe
interrupt|kick|int = cortad
heal me|heal pls|heal please = curadme
oom = sin maná
drink|drinking = bebiendo
res pls|rez pls|res me|rez me|res please = resucitadme, por favor
summon|sum|summ = invocación
summon pls|sum pls|summ pls|need summon = invocadme, por favor
wipe|wiped = wipe
again|one more|1 more|one more try|again? = otra vez
release|rel = liberad el espíritu
loot = botín
roll = tirad dados
pass = paso
need or greed = need o greed
where are you|where r u|wru = ¿dónde estás?
where = dónde
how much|how much?|price|price? = ¿cuánto?
pm me|pst|w me|whisper me|msg me|dm me = susúrrame
anyone|any1|anybody = ¿alguien?
anyone?|any1? = ¿alguien?
guild = hermandad
recruiting|recruit = reclutando
lvl|level = nivel
quest = misión
dungeon|dung|instance = mazmorra
raid = banda
mount = montura
gold = oro
u = tú
ur = tu
yes|yeah|yep|ya|yup = sí
no|nope|nah|n = no
k|kk|okay|okey = vale
haha|hahaha|hehe = jaja
lol|lmao|rofl = jaja
wtf = qué demonios
omg = madre mía
gz|grats|gratz|congrats|congratulations = felicidades
gl|good luck|gl hf|glhf = suerte
hf = que os divirtáis
how many|how many? = ¿cuántos?
full|we are full|full group = estamos completos
last spot = última plaza
the = el
a|an = un
to = a
and = y
for = para
of = de
in|on = en
with = con
i = yo
you = tú
we = nosotros
my = mi
is = es
are = son
it = lo
this = esto
that = eso
]]),
	hablar = T([[
hola = hi
hola a todos|hola gente = hi all
gracias|muchas gracias = thanks
de nada = np
adios|chao = bye
busco grupo = LFG
busco = LF
busco mas = LFM
vendo = WTS
compro = WTB
falta un tanque|falta tanque|necesitamos tanque|necesitamos un tanque = need a tank
falta healer|falta heal|necesitamos healer|necesitamos un healer = need a healer
falta dps|necesitamos dps = need dps
invitame|invitadme|me invitas = inv please
por favor = please
listo = ready
estais listos|listos = ready?
esperad|espera|un momento = wait please
juntaos = stack
separaos = spread out
vamos = let's go
ahora vuelvo = brb
perdon|lo siento = sorry
no hablo ingles = I don't speak English
hablas español|hablas espanol = do you speak Spanish?
alguien habla español|alguien habla espanol = does anyone speak Spanish?
bien jugado = well played
buen trabajo = good job
cuanto|cuanto cuesta = how much?
susurrame = whisper me
si = yes
no = no
vale = ok
curadme = heal me please
resucitadme = res me please
me voy = I have to go
buenas noches = good night
buenos dias = good morning
otra vez = one more try
suerte = good luck
felicidades = congrats
no se = I don't know
donde estas = where are you?
seguidme = follow me
cortad = interrupt
el|la|los|las = the
un|una = a
por|para = for
de|del = of
en = in
y = and
con = with
yo = I
a = to
al|a la = to the
]]),
}

ns.CARNET.pt = {
	leer = T([[
oi|ola|olá|eae|e ai|eai|salve = hola
vlw|valeu|obg|obrigado|obrigada|brigado = gracias
blz|beleza = vale
pfv|pf|por favor|pls = por favor
kkk|kkkk|kkkkk|rsrs|kkkkkk = jaja
vc|voce = tú
vcs|voces = vosotros
tb|tbm|tambem = también
q = que
pq|porque = porque
n|nao = no
sim = sí
to = estoy
ta = está
agr|agora = ahora
alguem = alguien
alguem? = ¿alguien?
precisa|precisamos = necesitamos
preciso = necesito
bora|vamo|vamos|bora bora = vamos
pera|peraí|pera ai|espera = espera
cade = ¿dónde está?
msm|mesmo = mismo
tmj = contamos contigo
flw|falou = hasta luego
bom dia = buenos días
boa tarde = buenas tardes
boa noite = buenas noches
tudo bem|td bem|tudo bom|td bom = ¿todo bien?
conv|convida|me conv|me convida|inv = invítame
puxa|puxar = pull
quem = quién
falta = falta
faltam = faltan
grupo = grupo
procurando = buscando
procuro = busco
vendo = vendo
compro = compro
desculpa|foi mal|mals = perdón
nao sei|sei la = no sé
pronto|prontos = listo
de nada = de nada
cura|curar = curar
me cura = cúrame
vou|ja volto = ahora vuelvo
pelo = por el
pela = por la
do = del
da = de la
dos = de los
das = de las
no = en el
na = en la
o = el
a = la
os = los
as = las
e = y
um = un
uma = una
com = con
pra|para = para
em = en
eu = yo
]]),
	hablar = T([[
hola = oi
gracias = obrigado
de nada = de nada
adios = tchau
busco grupo = procurando grupo
falta un tanque|necesitamos un tanque = precisamos de um tank
falta healer|necesitamos healer = precisamos de um healer
invitame = me convida, por favor
por favor = por favor
listo = pronto
esperad|un momento = espera um pouco
vamos = bora
perdon|lo siento = desculpa
no hablo portugues = não falo português
hablas español|hablas espanol = você fala espanhol?
buen trabajo = bom trabalho
si = sim
no = não
vale = beleza
buenas noches = boa noite
buenos dias = bom dia
no se = não sei
donde estas = cadê você?
el = o
la = a
los = os
las = as
del = do
de la = da
al = ao
a la = à
en = em
y = e
con = com
un = um
una = uma
yo = eu
]]),
}

ns.CARNET.fr = {
	leer = T([[
slt|salut|cc|coucou|bonjour|bjr|bonsoir|bsr = hola
mrc|merci|merci beaucoup|thx = gracias
stp|svp|s'il te plait|s'il vous plait = por favor
dsl|desole = perdón
jsp|je sais pas|je ne sais pas = no sé
mdr|ptdr|lol = jaja
oui|ouais|wi = sí
non|nan = no
cherche|recherche|lf = busco
on cherche = buscamos
il manque|manque = falta
go|on y va|allez = vamos
attendez|attends|att = esperad
pret|prets = listo
bn|bonne nuit = buenas noches
a plus|a+|bye = hasta luego
de rien = de nada
inv stp|invite stp = invítame, por favor
qui|qui? = ¿quién?
ou|ou? = ¿dónde?
combien = ¿cuánto?
vends = vendo
achete = compro
guilde = hermandad
groupe = grupo
donjon = mazmorra
vous = vosotros
on = nosotros
je = yo
tu = tú
et = y
pour = para
avec = con
le = el
la = la
les = los
un = un
une = una
]]),
	hablar = T([[
hola = salut
gracias = merci
de nada = de rien
adios = au revoir
busco grupo = cherche groupe
invitame = invite stp
por favor = s'il te plaît
listo = prêt
esperad|un momento = attendez svp
vamos = go
perdon|lo siento = désolé
no hablo frances = je ne parle pas français
hablas español|hablas espanol = tu parles espagnol ?
si = oui
no = non
buenas noches = bonne nuit
no se = je sais pas
]]),
}

ns.CARNET.de = {
	leer = T([[
hallo|hi|moin|servus|huhu|hey = hola
danke|thx|dankeschon|danke schon|vielen dank = gracias
bitte = por favor
sry|sorry|entschuldigung|tut mir leid = perdón
suche|such = busco
suchen = buscamos
sucht = busca
brauchen|brauchen noch = necesitamos
brauche = necesito
noch = todavía
ja|jo|jop = sí
nein|ne|nö = no
gn8|gn|gute nacht = buenas noches
tschuss|ciao|bb = adiós
kp|keine ahnung = ni idea
wb = bienvenido de nuevo
heiler|heal = healer
schaden = daño
warte|wartet|moment|sek = esperad
bereit = listo
alle bereit = ¿todos listos?
los|los gehts|auf gehts = vamos
wer = ¿quién?
wo = ¿dónde?
wie viel|wieviel = ¿cuánto?
verkaufe = vendo
kaufe = compro
gilde = hermandad
gruppe = grupo
inv bitte = invítame, por favor
]]),
	hablar = T([[
hola = hallo
gracias = danke
de nada = bitte
adios = tschüss
busco grupo = suche Gruppe
invitame = inv bitte
por favor = bitte
listo = bereit
esperad|un momento = wartet kurz
vamos = los geht's
perdon|lo siento = sorry
no hablo aleman = ich spreche kein Deutsch
hablas español|hablas espanol = sprichst du Spanisch?
si = ja
no = nein
buenas noches = gute Nacht
no se = keine Ahnung
]]),
}

ns.CARNET.it = {
	leer = T([[
ciao|salve = hola
grazie|grz|grazie mille = gracias
prego = de nada
per favore|pf|perfavore = por favor
cerco = busco
cerchiamo = buscamos
manca = falta
mancano = faltan
andiamo|dai|forza = vamos
scusa|scusate = perdón
ahah|ahahah|ahahahah = jaja
boh|non so = no sé
pronto|pronti = listo
aspetta|aspettate = esperad
buonanotte = buenas noches
buongiorno = buenos días
vendo = vendo
compro = compro
gilda = hermandad
gruppo = grupo
]]),
	hablar = T([[
hola = ciao
gracias = grazie
de nada = prego
adios = ciao
busco grupo = cerco gruppo
invitame = invitami per favore
por favor = per favore
listo = pronto
esperad|un momento = aspettate
vamos = andiamo
perdon|lo siento = scusa
no hablo italiano = non parlo italiano
hablas español|hablas espanol = parli spagnolo?
si = sì
no = no
buenas noches = buonanotte
no se = non lo so
]]),
}

ns.CARNET.ru = {
	leer = T([[
привет|прив|ку|хай|здравствуйте = hola
спасибо|спс|пасиб|сенк = gracias
пожалуйста|плз|пж|плиз = por favor
да|ага = sí
нет|не = no
ищу = busco
нужен|нужна|нужно = se necesita
нужны = se necesitan
хил|хила|хилер = healer
танк|танка = tanque
дд = dps
рдд = dps a distancia
мдд = dps cuerpo a cuerpo
го|погнали|пошли = vamos
кто = ¿quién?
где = ¿dónde?
сколько = ¿cuánto?
ок|окей = vale
хз = ni idea
ахах|хаха|ахахах|хах = jaja
сбор = reunión
рейд = banda
ги|гильдия = hermandad
пул = pull
инвайт|инв|кинь инвайт|инв плз = invítame
жду = espero
готов|готовы = listo
подождите|ждите|сек = esperad
извини|сорри|прости = perdón
в|во = en
на = en
за = por
и = y
с|со = con
я = yo
ты = tú
мы = nosotros
это = esto
продам = vendo
куплю = compro
]]),
	hablar = T([[
hola = привет
gracias = спасибо
de nada = не за что
adios = пока
busco grupo = ищу группу
invitame = кинь инвайт пожалуйста
por favor = пожалуйста
listo = готов
esperad|un momento = подождите
vamos = го
perdon|lo siento = извини
no hablo ruso = я не говорю по-русски
hablas español|hablas espanol = ты говоришь по-испански?
si = да
no = нет
buenas noches = спокойной ночи
no se = не знаю
el|la|los|las|un|una =
y = и
con = с
en = в
yo = я
]]),
}

--- Claves que solo están en el carnet de un idioma (sirven para reconocerlo)
ns.CARNET_UNICO = {}
do
	local visto = {}
	for lang, c in pairs(ns.CARNET) do
		for k in pairs(c.leer) do
			if visto[k] and visto[k] ~= lang then visto[k] = false elseif visto[k] == nil then visto[k] = lang end
		end
	end
	for k, l in pairs(visto) do if l then ns.CARNET_UNICO[k] = l end end
end
