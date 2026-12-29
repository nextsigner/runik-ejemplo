.pragma library
// Dónde se marca con una esfera roja, por técnica y fase: donde hay que tocar, apoyar, empujar o hacer palanca.
// Cada contacto es "parte:fuerza" o "parte~otras partes:fuerza" (ver contacto(), en esqueleto.js). La fuerza 3 es el punto de palanca:
// la esfera más grande y más intensa. La 2 es un apoyo o un agarre importante, y la 1 acompaña. Las partes, en PARTES, en esqueleto.js.
var CADERA = "t.pelvis~u.pelvis,u.vientre,u.musloD,u.musloI:", ESPALDA = "t.pecho,t.hombros~u.pecho,u.vientre:"
var TIRA = "t.manoI:", LEVANTA = "t.manoD:", MANOS = [TIRA + 2, LEVANTA + 2], CUELLO_D = "t.antebrazoD,t.manoD~u.cuello:", CUELLO_I = "t.antebrazoI,t.manoI~u.cuello:"
function cadera(derecha) { return [MANOS, [CADERA + 3, derecha, TIRA + 1], [CADERA + 3, TIRA + 2, derecha.slice(0, -1) + 1]] }
function pierna(cual, donde, tsukuri, kake) { var c = cual + "~" + donde + ":3"; return [MANOS, [c].concat(tsukuri || [TIRA + 1]), [c].concat(kake || [TIRA + 2, LEVANTA + 1])] }
function controla(L) { return [L.slice(1), L, L] }
var PECHO = "t.pecho,t.hombros,t.vientre~u.pecho,u.vientre:", CODO_D = ["u.codoD:3"]

var K = {
// Saludos, posturas y caídas
ritsurei: [[], [], []], seiza: [[], [], []], zarei: [[], ["t.manoD:1", "t.manoI:1", "u.manoD:1", "u.manoI:1"], []],
shizentai: [["t.pieD:1", "t.pieI:1"], ["t.pieD:2", "t.pieI:1"], ["t.pieI:2", "t.pieD:1"]], jigotai: [["t.pieD:1", "t.pieI:1"], ["t.pieD:2", "t.pieI:2"], ["t.pieD:2", "t.pieI:2"]],
kumikata: [[], [LEVANTA + 3], [TIRA + 3, LEVANTA + 2]], shintai: [["t.pieD:1", "t.pieI:1"], ["t.pieD:1", "t.pieI:1"], ["t.pieD:1", "t.pieI:1"]], taisabaki: [[], ["t.pieD:3"], ["t.pieD:2", "t.pieI:2"]],
ushiroukemi: [[], ["t.pelvis:2"], ["t.manoD:3", "t.manoI:3"]], yokoukemi: [[], ["t.pelvis:2"], ["t.manoD:3"]], maeukemi: [[], [], ["t.antebrazoD:3", "t.antebrazoI:3"]], zempokaiten: [["t.manoD:2", "t.manoI:1"], ["t.brazoD:3"], ["t.manoI:3"]],
// De cadera
ogoshi: cadera(LEVANTA + 2), ukigoshi: cadera(LEVANTA + 2), koshiguruma: cadera(LEVANTA + 2), tsurigoshi: cadera(LEVANTA + 2), sodetsurikomi: cadera(LEVANTA + 2),
tsurikomigoshi: [[LEVANTA + 2, TIRA + 2], [CADERA + 3, "t.codoD~u.pecho,u.brazoI:2", LEVANTA + 1, TIRA + 1], [CADERA + 3, TIRA + 2, LEVANTA + 1]],
haraigoshi: [MANOS, [CADERA + 3, "t.musloD~u.musloD:2", TIRA + 1], ["t.musloD,t.piernaD~u.musloD,u.piernaD:3", CADERA + 2, TIRA + 2]],
hanegoshi: [MANOS, [CADERA + 3, "t.piernaD~u.piernaD,u.musloD:2", TIRA + 1], [CADERA + 3, "t.piernaD~u.piernaD,u.musloD,u.musloI:3", TIRA + 2]],
hanemakikomi: [MANOS, [CADERA + 2, "t.piernaD~u.piernaD,u.musloD:2", "t.brazoD~u.brazoD,u.antebrazoD:3"], [CADERA + 3, "t.brazoD~u.brazoD,u.antebrazoD:2"]],
sotomakikomi: [MANOS, ["t.brazoD~u.brazoD,u.antebrazoD:3", CADERA + 2, TIRA + 1], [CADERA + 3, "t.brazoD~u.brazoD,u.antebrazoD:2"]],
utsurigoshi: [["t.pelvis~u.pelvis,u.musloD,u.musloI:3", "t.manoD:2", "t.manoI:2"], ["t.pelvis,t.vientre~u.pelvis:3", "t.manoD:2", "t.manoI:2"], [CADERA + 3, "t.manoD:2"]],
ushirogoshi: [["t.pelvis~u.pelvis,u.musloD,u.musloI:3", "t.manoD:2", "t.manoI:2"], ["t.pelvis,t.vientre~u.pelvis:3", "t.manoD:2", "t.manoI:2"], ["t.manoD:2", "t.manoI:2"]],
// De mano
moroteseoi: [MANOS, ["t.codoD~u.hombros,u.brazoD:3", ESPALDA + 2, TIRA + 1], [ESPALDA + 3, "t.codoD~u.hombros,u.brazoD:2", TIRA + 2]],
ipponseoi: [MANOS, ["t.codoD,t.brazoD~u.brazoD:3", ESPALDA + 2, TIRA + 1], [ESPALDA + 3, "t.codoD,t.brazoD~u.brazoD:2", TIRA + 2]],
seoiotoshi: [MANOS, ["t.piernaD~u.piernaD,u.pieD:3", "t.codoD~u.hombros,u.brazoD:2", TIRA + 1], [ESPALDA + 3, "t.piernaD~u.piernaD,u.pieD:2", TIRA + 2]],
taiotoshi: [MANOS, ["t.piernaD~u.piernaD,u.pieD:3", "t.antebrazoD~u.pecho,u.hombros:2", TIRA + 2], ["t.piernaD~u.piernaD,u.pieD:3", TIRA + 3, LEVANTA + 2]],
yamaarashi: pierna("t.piernaD", "u.piernaD,u.pieD", [LEVANTA + 2, TIRA + 1], [LEVANTA + 2, TIRA + 2]),
ukiotoshi: [MANOS, [TIRA + 3, LEVANTA + 2], [TIRA + 3, LEVANTA + 2]], sumiotoshi: [MANOS, [TIRA + 3, LEVANTA + 3], [TIRA + 3, LEVANTA + 3]],
sukuinage: [MANOS, [LEVANTA + 3, TIRA + 3], [LEVANTA + 3, TIRA + 3, "t.musloI~u.pelvis,u.musloD:2"]],
kataguruma: [MANOS, ["t.cuello,t.hombros~u.pelvis,u.vientre,u.pecho:3", LEVANTA + 2, TIRA + 2], ["t.cuello,t.hombros~u.pelvis,u.vientre,u.pecho:3", LEVANTA + 2, TIRA + 2]],
uchimatasukashi: [["u.musloD~t.musloD,t.musloI:2"], ["t.piernaD~u.musloD:1", TIRA + 2], [TIRA + 3, LEVANTA + 3]],
// De pierna
osotogari: pierna("t.musloD,t.piernaD", "u.musloD,u.piernaD", ["t.pecho,t.hombros~u.pecho,u.hombros:2", TIRA + 1]), osotoguruma: pierna("t.musloD,t.piernaD", "u.musloD,u.musloI", ["t.pecho,t.hombros~u.pecho,u.hombros:2", TIRA + 1]),
osotootoshi: pierna("t.musloD,t.piernaD", "u.musloD,u.piernaD", ["t.pecho,t.hombros~u.pecho,u.hombros:2", TIRA + 1]), ouchigari: pierna("t.piernaD", "u.piernaI,u.musloI", ["t.pecho~u.pecho:2", TIRA + 1]),
kouchigari: pierna("t.pieD", "u.pieD,u.piernaD"), kosotogari: pierna("t.pieI", "u.pieD,u.piernaD"), kosotogake: pierna("t.piernaI,t.pieI", "u.piernaD", ["t.pecho~u.pecho:2", TIRA + 1]),
hizaguruma: pierna("t.pieI", "u.piernaD,u.musloD"), sasae: pierna("t.pieI", "u.piernaD,u.pieD"), haraitsurikomi: pierna("t.pieI", "u.piernaD,u.pieD"), deashibarai: pierna("t.pieI", "u.pieD,u.piernaD"), okuriashi: pierna("t.pieD", "u.pieI,u.piernaI"),
uchimata: pierna("t.musloD", "u.musloI,u.pelvis", [CADERA + 2, TIRA + 1], [CADERA + 2, TIRA + 2]), ashiguruma: pierna("t.piernaD", "u.piernaD,u.musloD"), oguruma: pierna("t.musloD,t.piernaD", "u.musloD,u.musloI"),
tsubamegaeshi: [["u.pieI~t.pieD,t.piernaD:2"], ["t.pieI:1"], ["t.pieD~u.pieI,u.piernaI:3", TIRA + 2]],
// Sacrificios
tomoenage: pierna("t.pieD", "u.pelvis,u.vientre", [TIRA + 2, LEVANTA + 2], [TIRA + 2, LEVANTA + 2]), sumigaeshi: pierna("t.pieD,t.piernaD", "u.musloI", [LEVANTA + 2], [LEVANTA + 2]), obitorigaeshi: pierna("t.pieD,t.piernaD", "u.musloI", [LEVANTA + 2], [LEVANTA + 2]),
yokootoshi: pierna("t.piernaI", "u.piernaD,u.pieD", [TIRA + 2], [TIRA + 2]), ukiwaza: pierna("t.piernaI", "u.piernaD,u.pieD", [TIRA + 2], [TIRA + 2]), yokowakare: pierna("t.piernaD,t.piernaI", "u.piernaD,u.piernaI,u.pieD,u.pieI", [TIRA + 2], [TIRA + 2]),
yokogake: pierna("t.pieI", "u.pieD,u.piernaD", [TIRA + 2], [TIRA + 2]), yokoguruma: [["t.manoD:2", "t.manoI:2"], ["t.musloD,t.piernaD~u.musloD,u.musloI:3", "t.manoD:2", "t.manoI:2"], ["t.musloD,t.piernaD~u.musloD,u.musloI:3", "t.manoD:2", "t.manoI:2"]],
uranage: [["t.pelvis~u.pelvis,u.musloD,u.musloI:3", "t.manoD:2", "t.manoI:2"], ["t.pelvis,t.vientre~u.pelvis:3", "t.manoD:2", "t.manoI:2"], ["t.pecho,t.vientre~u.pelvis,u.vientre:3", "t.manoD:2", "t.manoI:2"]],
taniotoshi: pierna("t.musloI,t.piernaI", "u.piernaD,u.piernaI,u.pieD", [TIRA + 2, LEVANTA + 1]), kouchimakikomi: pierna("t.piernaD,t.pieD", "u.piernaD,u.pieD", ["t.hombros~u.vientre,u.pelvis:2", LEVANTA + 2], ["t.hombros~u.vientre,u.pelvis,u.pecho:2"]),
// Inmovilizaciones: el peso va al pecho
kesagatame: controla([PECHO + 3, LEVANTA + 2, TIRA + 2]), kuzurekesa: controla([PECHO + 3, LEVANTA + 2, TIRA + 2]), yokoshiho: controla([PECHO + 3, LEVANTA + 2, TIRA + 2]), kamishiho: controla([PECHO + 3, LEVANTA + 2, TIRA + 2]),
tateshiho: controla([PECHO + 3, LEVANTA + 2, TIRA + 2, "t.piernaI~u.pelvis,u.musloD:1"]), katagatame: controla(["t.cabeza,t.cuello,t.hombros~u.brazoD,u.antebrazoD:3", PECHO + 2, LEVANTA + 2]), kuzurekami: controla([PECHO + 3, LEVANTA + 2, TIRA + 2]),
ushirokesa: controla([PECHO + 3, LEVANTA + 2, TIRA + 2]), ukigatame: controla(["t.piernaD,t.musloD~u.vientre,u.pecho:3", LEVANTA + 2, TIRA + 2]), uragatame: controla([PECHO + 3, LEVANTA + 2, TIRA + 2]),
// Estrangulaciones: los dos costados del cuello
namijuji: controla([CUELLO_D + 3, CUELLO_I + 3]), gyakujuji: controla([CUELLO_D + 3, CUELLO_I + 3]), katajuji: controla([CUELLO_D + 3, CUELLO_I + 3]), ryotejime: controla([CUELLO_D + 3, CUELLO_I + 3]), sodeguruma: controla([CUELLO_D + 3, CUELLO_I + 3]),
hadakajime: controla([CUELLO_D + 3, TIRA + 2, "t.pecho~u.hombros,u.pecho:1"]), okurieri: controla([CUELLO_D + 3, TIRA + 2, "t.pecho~u.hombros,u.pecho:1"]), katahajime: controla([CUELLO_D + 3, TIRA + 2]),
katatejime: controla([CUELLO_D + 3, TIRA + 2]), tsukkomijime: controla([CUELLO_D + 3, TIRA + 2]), sankakujime: controla(["t.piernaD,t.musloD~u.cuello,u.hombros:3", "t.musloI~u.brazoD,u.hombros:2", LEVANTA + 1]),
// Palancas: el codo es el punto de palanca
udegarami: controla(["u.codoI:3", TIRA + 2, LEVANTA + 2]), jujigatame: controla(["u.codoD:3", TIRA + 2, "t.pelvis~u.brazoD,u.antebrazoD:2"]), udegatame: controla(["u.codoD:3", LEVANTA + 2, TIRA + 2]), hizagatame: controla(["u.codoD:3", "t.pieD~u.pelvis,u.musloD,u.musloI:2", TIRA + 2]),
wakigatame: controla(["u.codoD:3", LEVANTA + 2, TIRA + 1]), haragatame: controla(["u.codoI:3", TIRA + 2, LEVANTA + 2]), ashigatame: controla(["u.codoD:3", "t.piernaI~u.antebrazoD,u.manoD:2", TIRA + 1]), tegatame: controla(["u.codoD:3", TIRA + 2]),
sankakugatame: controla(["u.codoD:3", "t.piernaD,t.musloD~u.cuello,u.hombros:2", TIRA + 2])
}
