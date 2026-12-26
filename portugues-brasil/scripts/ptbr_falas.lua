-- Em servidores que rodam em inglês, falas e anúncios de morte chegam prontos do
-- servidor. Aqui o texto inglês é reconhecido e trocado pelo equivalente em português.
-- Conversas digitadas por jogadores usam outro caminho (Networking_Say) e não são tocadas.

local _G = GLOBAL
local STRINGS = _G.STRINGS

local function Escapar(s)
    return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1"))
end

-- "Peso: {weight}" / "Olá, %s!" -> padrão Lua + ordem dos campos
local function CompilarModelo(ingles, portugues)
    local padrao, campos, literal, pos = "^", {}, 0, 1
    while true do
        local i1, f1 = ingles:find("%%s", pos)
        local i2, f2, nome = ingles:find("{([%w_]+)}", pos)
        local i, f = i1, f1
        if i == nil or (i2 ~= nil and i2 < i) then
            i, f = i2, f2
        else
            nome = nil
        end
        local trecho = ingles:sub(pos, i ~= nil and i - 1 or nil)
        literal = literal + #trecho:gsub("[^%a]", "")
        padrao = padrao..Escapar(trecho)
        if i == nil then break end
        padrao = padrao.."(.-)"
        table.insert(campos, nome or false)
        pos = f + 1
    end
    -- Modelos quase vazios ("%s?") casariam com qualquer coisa.
    if #campos == 0 or literal < 4 then return nil end
    return { padrao = padrao.."$", campos = campos, literal = literal, portugues = portugues }
end

local function AplicarModelo(modelo, valores)
    local por_nome, sem_nome = {}, {}
    for i, nome in ipairs(modelo.campos) do
        if nome then por_nome[nome] = valores[i] else table.insert(sem_nome, valores[i]) end
    end
    local n = 0
    local texto = modelo.portugues:gsub("%%s", function()
        n = n + 1
        return sem_nome[n] or ""
    end)
    return (texto:gsub("{([%w_]+)}", function(nome) return por_nome[nome] end))
end

local function MontarIndice(tabela, id, traducao)
    local indice = { exatos = {}, modelos = {} }
    local function visitar(t, caminho_base)
        for k, v in pairs(t) do
            local caminho = caminho_base.."."..tostring(k)
            if type(v) == "table" then
                visitar(v, caminho)
            elseif type(v) == "string" then
                local pt = traducao(caminho)
                if pt ~= nil then
                    if v:find("%%s") or v:find("{[%w_]+}") then
                        local modelo = CompilarModelo(v, pt)
                        if modelo ~= nil then table.insert(indice.modelos, modelo) end
                    elseif indice.exatos[v] == nil then
                        indice.exatos[v] = pt
                    end
                end
            end
        end
    end
    visitar(tabela, id)
    -- Mais específico primeiro.
    table.sort(indice.modelos, function(a, b) return a.literal > b.literal end)
    return indice
end

local function Buscar(indice, texto)
    if indice == nil then return nil end
    local exato = indice.exatos[texto]
    if exato ~= nil then return exato end
    for _, modelo in ipairs(indice.modelos) do
        local valores = { texto:match(modelo.padrao) }
        if valores[1] ~= nil then
            return AplicarModelo(modelo, valores)
        end
    end
end

function TraduzirFalasDoServidor(traducao)
    local personagens = {}
    for nome, falas in pairs(STRINGS.CHARACTERS) do
        if type(falas) == "table" then
            personagens[nome] = MontarIndice(falas, "STRINGS.CHARACTERS."..nome, traducao)
        end
    end

    local function TraduzirTrecho(texto, personagem)
        return Buscar(personagens[personagem], texto) or Buscar(personagens.GENERIC, texto)
    end

    local function TraduzirFala(texto, personagem)
        local inteiro = TraduzirTrecho(texto, personagem)
        if inteiro ~= nil or not texto:find("\n", 1, true) then
            return inteiro or texto
        end
        -- O servidor emenda frases extras ("\nDá para consertar.") no fim da descrição.
        local partes, primeira = {}, true
        for linha in (texto.."\n"):gmatch("(.-)\n") do
            local pt
            if primeira then
                pt = TraduzirTrecho(linha, personagem) or linha
            else
                pt = TraduzirTrecho("\n"..linha, personagem)
                pt = pt or "\n"..(TraduzirTrecho(linha, personagem) or linha)
            end
            table.insert(partes, pt)
            primeira = false
        end
        return table.concat(partes)
    end

    if _G.rawget(_G, "Networking_Talk") ~= nil then
        local original = _G.Networking_Talk
        _G.Networking_Talk = function(guid, message, ...)
            if type(message) == "string" then
                local entidade = _G.Ents[guid]
                local prefab = entidade ~= nil and entidade.prefab or nil
                message = TraduzirFala(message, prefab ~= nil and prefab:upper() or "GENERIC")
            end
            return original(guid, message, ...)
        end
    end

    -- Anúncios: "<nome> was killed by <causa>. He became a spooky ghost!"
    local HUD = STRINGS.UI.HUD
    local nomes = {}
    for id, nome in pairs(STRINGS.NAMES) do
        if type(nome) == "string" and nomes[nome] == nil then
            nomes[nome] = traducao("STRINGS.NAMES."..id)
        end
    end

    local function Par(chave)
        return { en = HUD[chave], pt = traducao("STRINGS.UI.HUD."..chave) or HUD[chave] }
    end
    local morto_por = Par("DEATH_ANNOUNCEMENT_1")
    local revivido_por = Par("REZ_ANNOUNCEMENT")
    local finais, fantasmas = {}, {}
    for _, genero in ipairs({ "MALE", "FEMALE", "ROBOT", "DEFAULT" }) do
        table.insert(finais, Par("DEATH_ANNOUNCEMENT_2_"..genero))
        table.insert(fantasmas, Par("GHOST_DEATH_ANNOUNCEMENT_"..genero))
    end
    table.insert(finais, { en = ".", pt = "." })

    local function TerminaCom(texto, fim)
        return #texto >= #fim and texto:sub(-#fim) == fim
    end

    local function TraduzirEvento(message, conector)
        local i, f = message:find(" "..conector.en.." ", 1, true)
        if i == nil then return nil end
        for _, final in ipairs(finais) do
            if TerminaCom(message, final.en) then
                local causa = message:sub(f + 1, -#final.en - 1)
                return message:sub(1, i - 1).." "..conector.pt.." "..(nomes[causa] or causa)..final.pt
            end
        end
    end

    local function Envolver(funcao, traduzir)
        local original = _G.rawget(_G, funcao)
        if original ~= nil then
            _G[funcao] = function(message, ...)
                if type(message) == "string" then
                    message = traduzir(message) or message
                end
                return original(message, ...)
            end
        end
    end

    Envolver("Networking_DeathAnnouncement", function(message)
        for _, fantasma in ipairs(fantasmas) do
            if TerminaCom(message, " "..fantasma.en) then
                return message:sub(1, -#fantasma.en - 1)..fantasma.pt
            end
        end
        return TraduzirEvento(message, morto_por)
    end)
    Envolver("Networking_ResurrectAnnouncement", function(message)
        return TraduzirEvento(message, revivido_por)
    end)
end
