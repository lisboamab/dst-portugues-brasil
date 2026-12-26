-- O Mod Uploader estraga acentos: ele recebe a versão sem acentos.
-- O jogo define "locale" e recebe a versão correta, logo abaixo.
name = "Portugues do Brasil (PT-BR) - Traducao Completa"
version = "1.0.2"
author = "lisboamab"

description = [[
Deixa o Don't Starve Together inteiro em portugues do Brasil.

- Ativa a traducao oficial da Klei, que ja vem no jogo mas nao aparece no menu da Steam
- Completa os textos que ainda estavam em ingles
- Corrige erros da traducao oficial
- Traduz as falas dos personagens em servidores em ingles

Mod de cliente: so voce precisa dele.
]]

if locale ~= nil then
    name = "Português do Brasil (PT-BR) - Tradução Completa"
    description = [[
Deixa o Don't Starve Together inteiro em português do Brasil.

- Ativa a tradução oficial da Klei, que já vem no jogo mas não aparece no menu da Steam
- Completa os textos que ainda estavam em inglês
- Corrige erros da tradução oficial
- Traduz as falas dos personagens em servidores em inglês

Mod de cliente: só você precisa dele.
]]
end

forumthread = ""
api_version = 10

dst_compatible = true
dont_starve_compatible = false
reign_of_giants_compatible = false
shipwrecked_compatible = false

client_only_mod = true
all_clients_require_mod = false

-- Carrega antes dos outros mods, para que eles já enxerguem o idioma "pt".
priority = 1000

icon_atlas = "modicon.xml"
icon = "modicon.tex"

server_filter_tags = {}

local sim_nao =
{
    { description = "Sim", data = true },
    { description = "Não", data = false },
}

configuration_options =
{
    {
        name = "falas_servidor",
        label = "Traduzir falas do servidor",
        hover = "Traduz falas e anúncios de morte enviados em inglês pelo servidor.",
        options = sim_nao,
        default = true,
    },
    {
        name = "idioma_servidor",
        label = "Criar servidores em português",
        hover = "Mundos que você criar usam português. Desligue se joga com amigos de outros países.",
        options = sim_nao,
        default = true,
    },
}
