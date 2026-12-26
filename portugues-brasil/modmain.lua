-- Português do Brasil para Don't Starve Together
--
-- A tradução oficial da Klei NÃO é redistribuída aqui: ela é lida da própria
-- instalação do jogo. Este mod só leva o complemento (languages/ptbr_complemento.po)
-- com os textos que faltam e as correções, aplicado por cima.

local _G = GLOBAL
local LOC = _G.LOC
local STRINGS = _G.STRINGS
local Translator = _G.LanguageTranslator

local COMPLEMENTO = "languages/ptbr_complemento.po"

local locale = LOC.GetLocale(_G.LANGUAGE.PORTUGUESE_BR)
local codigo = locale ~= nil and locale.code or "pt"

local function CarregarPO(caminho, lang)
    if caminho == nil or _G.resolvefilepath_soft(caminho) == nil then
        print("[PT-BR] Arquivo não encontrado: "..tostring(caminho))
        return {}
    end
    Translator:LoadPOFile(caminho, lang)
    return Translator.languages[lang] or {}
end

local complemento = CarregarPO(COMPLEMENTO, codigo.."_complemento")
local textos = CarregarPO(LOC.GetStringFile(_G.LANGUAGE.PORTUGUESE_BR), codigo)

for id, texto in pairs(complemento) do
    textos[id] = texto
end

-- O main.lua chama TranslateStringTable(STRINGS) logo depois de carregar os mods,
-- usando o idioma definido aqui.
Translator.languages[codigo.."_complemento"] = nil
Translator.languages[codigo] = textos
Translator.defaultlang = codigo

if locale ~= nil and GetModConfigData("idioma_servidor") then
    LOC.SetCurrentLocale(locale)
end

-- Nesta altura STRINGS ainda está em inglês; os dois scripts abaixo dependem disso.
local function Traducao(id)
    return textos[id] ~= nil and Translator:GetTranslatedString(id, codigo) or nil
end

modimport("scripts/ptbr_cache.lua")
AtualizarTextosCopiados(Traducao)
AtualizarTextosDeOutrosMods(Traducao)

if GetModConfigData("falas_servidor") then
    modimport("scripts/ptbr_falas.lua")
    TraduzirFalasDoServidor(Traducao)
end
