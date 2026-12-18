-- Targino FightCade Overlay - script do OBS
-- Adicione em Ferramentas > Scripts. Ele liga o servidor da overlay
-- junto com o OBS e cria a fonte de navegador na cena atual.

obs = obslua

local pasta_overlay = "D:\\TarginoFightcadeOverlay"
local porta = 8765
local nome_fonte = "Targino FightCade Overlay"

function script_description()
    return "Liga o servidor da Targino FightCade Overlay junto com o OBS " ..
           "e cria a fonte de navegador (1920x220) na cena atual.\n\n" ..
           "A overlay aparece sozinha quando uma partida do FightCade abre " ..
           "e some quando a partida fecha."
end

function script_defaults(settings)
    obs.obs_data_set_default_string(settings, "pasta_overlay", pasta_overlay)
    obs.obs_data_set_default_int(settings, "porta", porta)
end

function script_properties()
    local props = obs.obs_properties_create()
    obs.obs_properties_add_path(props, "pasta_overlay", "Pasta da overlay",
        obs.OBS_PATH_DIRECTORY, nil, nil)
    obs.obs_properties_add_int(props, "porta", "Porta do servidor", 1024, 65535, 1)
    obs.obs_properties_add_button(props, "botao_fonte",
        "Criar fonte na cena atual", criar_fonte)
    obs.obs_properties_add_button(props, "botao_servidor",
        "Ligar servidor agora", function() ligar_servidor() return true end)
    return props
end

function script_update(settings)
    pasta_overlay = obs.obs_data_get_string(settings, "pasta_overlay")
    porta = obs.obs_data_get_int(settings, "porta")
    if pasta_overlay == nil or pasta_overlay == "" then
        pasta_overlay = "D:\\TarginoFightcadeOverlay"
    end
    if porta == nil or porta == 0 then porta = 8765 end
end

function script_load(settings)
    script_update(settings)
    ligar_servidor()
end

function ligar_servidor()
    -- So liga se a porta estiver livre (evita duplicar o servidor).
    local comando = 'start "" /min powershell -NoProfile -WindowStyle Hidden ' ..
        '-ExecutionPolicy Bypass -Command "' ..
        'if (-not (Get-NetTCPConnection -LocalPort ' .. porta ..
        ' -State Listen -ErrorAction SilentlyContinue)) { ' ..
        'Set-Location \'' .. pasta_overlay .. '\'; ' ..
        '& .\\servidor.ps1 }"'
    os.execute(comando)
    obs.script_log(obs.LOG_INFO,
        "Targino FightCade Overlay: servidor ligado (porta " .. porta .. ")")
end

function criar_fonte(props, prop)
    ligar_servidor()

    local cena_fonte = obs.obs_frontend_get_current_scene()
    if cena_fonte == nil then return true end
    local cena = obs.obs_scene_from_source(cena_fonte)

    local existente = obs.obs_scene_find_source(cena, nome_fonte)
    if existente ~= nil then
        obs.obs_source_release(cena_fonte)
        obs.script_log(obs.LOG_INFO,
            "Targino FightCade Overlay: fonte ja existe nesta cena")
        return true
    end

    local settings = obs.obs_data_create()
    obs.obs_data_set_string(settings, "url", "http://localhost:" .. porta .. "/")
    obs.obs_data_set_int(settings, "width", 1920)
    obs.obs_data_set_int(settings, "height", 220)
    obs.obs_data_set_bool(settings, "shutdown", false)
    obs.obs_data_set_bool(settings, "restart_when_active", false)

    local fonte = obs.obs_source_create("browser_source", nome_fonte, settings, nil)
    obs.obs_data_release(settings)

    if fonte ~= nil then
        local item = obs.obs_scene_add(cena, fonte)
        local pos = obs.vec2()
        pos.x = 0
        pos.y = 0
        obs.obs_sceneitem_set_pos(item, pos)
        obs.obs_source_release(fonte)
        obs.script_log(obs.LOG_INFO,
            "Targino FightCade Overlay: fonte criada na cena atual")
    end

    obs.obs_source_release(cena_fonte)
    return true
end
