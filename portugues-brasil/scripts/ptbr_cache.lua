-- Alguns módulos do jogo (mapas, regras de mundo, ações...) copiam textos de STRINGS
-- antes de os mods carregarem. Essas cópias não são alcançadas por
-- TranslateStringTable, então são trocadas aqui.

local _G = GLOBAL
local STRINGS = _G.STRINGS
local getupvalue = _G.debug.getupvalue

-- Só campos de exibição: nunca mexer em ids ou valores internos.
local CAMPOS =
{
    text = true, name = true, desc = true, description = true, label = true,
    str = true, title = true, hover = true, hover_text = true, tooltip = true,
    prompt = true, filter_text = true,
    settings_name = true, settings_desc = true,
    worldgen_name = true, worldgen_desc = true,
}

-- Em caso de textos ingleses repetidos, vence a primeira seção da lista.
local SECOES =
{
    "UI.SANDBOXMENU", "UI.CUSTOMIZATIONSCREEN", "UI", "ACTIONS", "NAMES", "TABS",
    "SIGNS", "BEEFALONAMING",
}

local MODULOS =
{
    "map/customize", "map/levels", "map/startlocations", "map/tasksets", "map/tasks",
    "map/locations", "map/settings", "gamemodes", "custompresets",
    "writeables",
}

local function MontarMapa(traducao)
    local mapa = {}
    local function visitar(tabela, id)
        for k, v in pairs(tabela) do
            local caminho = id.."."..tostring(k)
            if type(v) == "table" then
                visitar(v, caminho)
            elseif type(v) == "string" and mapa[v] == nil then
                mapa[v] = traducao(caminho)
            end
        end
    end
    for _, secao in ipairs(SECOES) do
        local tabela = STRINGS
        for parte in secao:gmatch("[^%.]+") do
            tabela = tabela ~= nil and tabela[parte] or nil
        end
        if tabela ~= nil then
            visitar(tabela, "STRINGS."..secao)
        end
    end
    return mapa
end

function AtualizarTextosCopiados(traducao)
    local mapa = MontarMapa(traducao)
    local vistos = { [_G] = true, [STRINGS] = true, [_G.package.loaded] = true, [_G.TUNING] = true }

    local visitar
    local function visitarFuncao(fn)
        if vistos[fn] then return end
        vistos[fn] = true
        for i = 1, 255 do
            local nome, valor = getupvalue(fn, i)
            if nome == nil then break end
            if type(valor) == "table" or type(valor) == "function" then
                visitar(valor)
            end
        end
    end

    visitar = function(alvo)
        if type(alvo) == "function" then
            return visitarFuncao(alvo)
        elseif type(alvo) ~= "table" or vistos[alvo] then
            return
        end
        vistos[alvo] = true
        for k, v in _G.next, alvo do
            if type(v) == "string" then
                if CAMPOS[k] and mapa[v] ~= nil then
                    alvo[k] = mapa[v] -- trocar um valor existente durante next() é seguro
                end
            elseif type(v) == "table" or type(v) == "function" then
                visitar(v)
            end
        end
    end

    for _, modulo in ipairs(MODULOS) do
        visitar(_G.package.loaded[modulo])
    end
    visitar(_G.rawget(_G, "GAME_MODES"))
    visitar(_G.rawget(_G, "AXISALIGNMENT_VALUES"))
    visitar(_G.rawget(_G, "PROTOTYPER_DEFS"))

    for id, acao in pairs(_G.ACTIONS) do
        local texto = traducao("STRINGS.ACTIONS."..id)
        if texto ~= nil then
            acao.str = texto
        end
    end
end
