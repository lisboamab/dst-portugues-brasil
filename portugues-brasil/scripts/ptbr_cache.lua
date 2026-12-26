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
    prompt = true, filter_text = true, oneat_desc = true, wet_prefix = true,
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

-- Na varredura geral "name" e "str" ficam de fora: em muitos módulos são ids.
local CAMPOS_GERAIS = {}
for campo in pairs(CAMPOS) do
    CAMPOS_GERAIS[campo] = campo ~= "name" and campo ~= "str" or nil
end

local function MontarMapa(traducao, secoes)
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
    for _, secao in ipairs(secoes) do
        local tabela = STRINGS
        for parte in secao:gmatch("[^%.]+") do
            tabela = tabela ~= nil and tabela[parte] or nil
        end
        if type(tabela) == "table" then
            visitar(tabela, "STRINGS."..secao)
        end
    end
    return mapa
end

local function NovoVisitante(mapa, campos)
    -- STRINGS fica de fora: quem traduz é o próprio jogo.
    local vistos = { [_G] = true, [STRINGS] = true, [_G.package.loaded] = true, [_G.TUNING] = true }
    local function marcar(tabela)
        for _, v in pairs(tabela) do
            if type(v) == "table" and not vistos[v] then
                vistos[v] = true
                marcar(v)
            end
        end
    end
    marcar(STRINGS)

    local function visitar(inicio)
        local pilha = { inicio }
        while #pilha > 0 do
            local alvo = table.remove(pilha)
            if not vistos[alvo] then
                vistos[alvo] = true
                if type(alvo) == "function" then
                    for i = 1, 255 do
                        local nome, valor = getupvalue(alvo, i)
                        if nome == nil then break end
                        if type(valor) == "table" or type(valor) == "function" then
                            pilha[#pilha + 1] = valor
                        end
                    end
                else
                    for k, v in _G.next, alvo do
                        if type(v) == "string" then
                            if campos[k] and mapa[v] ~= nil then
                                alvo[k] = mapa[v] -- trocar um valor existente durante next() é seguro
                            end
                        elseif type(v) == "table" or type(v) == "function" then
                            pilha[#pilha + 1] = v
                        end
                    end
                end
            end
        end
    end
    return function(alvo)
        if type(alvo) == "table" or type(alvo) == "function" then
            visitar(alvo)
        end
    end
end

function AtualizarTextosCopiados(traducao)
    local visitar = NovoVisitante(MontarMapa(traducao, SECOES), CAMPOS)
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

-- Outros mods (o Combined Status, por exemplo) carregam telas e a árvore de habilidades antes
-- de o jogo traduzir STRINGS, e os textos ficam guardados em inglês. O main.lua chama
-- TranslateStringTable logo depois de carregar todos os mods: é a hora de corrigir.
function AtualizarTextosDeOutrosMods(traducao)
    -- Os mapas são montados agora, enquanto STRINGS ainda está em inglês.
    local secoes = {}
    for _, secao in ipairs(SECOES) do
        secoes[#secoes + 1] = secao
    end
    for secao in pairs(STRINGS) do
        if type(secao) == "string" and secao ~= "CHARACTERS" then
            secoes[#secoes + 1] = secao
        end
    end
    local mapa_geral = MontarMapa(traducao, secoes)

    -- Um mapa por personagem, pois o mesmo inglês pode ter traduções diferentes.
    local mapas_habilidades = {}
    for personagem in pairs(STRINGS.SKILLTREE) do
        mapas_habilidades[personagem] = MontarMapa(traducao, { "SKILLTREE."..tostring(personagem), "SKILLTREE" })
    end

    local TraduzirOriginal = _G.TranslateStringTable
    _G.TranslateStringTable = function(tabela, ...)
        if tabela == STRINGS then
            _G.TranslateStringTable = TraduzirOriginal

            local arvores = _G.package.loaded["prefabs/skilltree_defs"]
            for personagem, habilidades in pairs(type(arvores) == "table" and arvores.SKILLTREE_DEFS or {}) do
                local mapa = mapas_habilidades[tostring(personagem):upper()]
                for _, habilidade in pairs(mapa ~= nil and habilidades or {}) do
                    habilidade.title = mapa[habilidade.title] or habilidade.title
                    habilidade.desc = mapa[habilidade.desc] or habilidade.desc
                end
            end

            -- Os nomes das mãos do minijogo de cartas ficam numa lista simples (1 a n).
            local cartas = _G.package.loaded["widgets/redux/balatrowidget"]
            if type(cartas) == "table" and type(cartas.ReceiveDeal) == "function" then
                for i = 1, 255 do
                    local nome, valor = getupvalue(cartas.ReceiveDeal, i)
                    if nome == nil then break end
                    if nome == "hands" and type(valor) == "table" then
                        for k, v in ipairs(valor) do
                            valor[k] = mapa_geral[v] or v
                        end
                    end
                end
            end

            local visitar = NovoVisitante(mapa_geral, CAMPOS_GERAIS)
            for _, modulo in pairs(_G.package.loaded) do
                visitar(modulo)
            end
        end
        return TraduzirOriginal(tabela, ...)
    end
end
