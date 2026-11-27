///Unix
function rpc_unix_now()
{
    var _tz = date_get_timezone();
    date_set_timezone(timezone_utc);
    var _t = floor(date_second_span(date_create_datetime(1970, 1, 1, 0, 0, 0), date_current_datetime()));
    date_set_timezone(_tz);
    return _t;
}

///Radmin VPN 26
function rpc_is_private_ip(_ip)
{
    _ip = string(_ip);
    
    if (_ip == "localhost") return true;
    if (string_copy(_ip, 1, 3) == "26.") return true;     // Radmin VPN
    if (string_copy(_ip, 1, 3) == "10.") return true;
    if (string_copy(_ip, 1, 4) == "127.") return true;
    if (string_copy(_ip, 1, 8) == "192.168.") return true;
    
    if (string_copy(_ip, 1, 4) == "172.")
    {
        var _rest = string_delete(_ip, 1, 4);
        var _p = string_pos(".", _rest);
        if (_p > 1)
        {
            var _seg = string_copy(_rest, 1, _p - 1);
            if (string_digits(_seg) == _seg)
            {
                var _o = real(_seg);
                if (_o >= 16 && _o <= 31) return true;
            }
        }
    }
    return false;
}

function rpc_try_join(_secret)
{
    var _p = string_pos("|", _secret);
    if (_p <= 1)
    {
        show_debug_message("Discord join: bad secret format '" + _secret + "'");
        return false;
    }
    
    var _ip = string_copy(_secret, 1, _p - 1);
    var _port_str = string_delete(_secret, 1, _p);
    if (_port_str == "" || string_digits(_port_str) != _port_str)
    {
        show_debug_message("Discord join: bad port '" + _port_str + "'");
        return false;
    }
    if (string_length(_ip) > 64)
    {
        show_debug_message("Discord join: ip too long");
        return false;
    }
    
    var _port = real(_port_str);
    if (!instance_exists(obj_netclient))
    {
        show_debug_message("Discord join: obj_netclient does not exist yet");
        return false;
    }
    
    var _lobby = (_port == 8606) ? -1 : _port;  
    
    if (room == room_menu)
    {
        show_debug_message("Discord join: net_join(" + _ip + ", " + string(_lobby) + ") from menu");
        net_join(_ip, _lobby);
        return true;
    }
    
    if (room == room_lobby)
    {
        
        if (obj_netclient.isConnected && string(obj_netclient.ip) == _ip && obj_netclient.port == _port)
        {
            show_debug_message("Discord join: already on this server");
            return true;
        }
        
        show_debug_message("Discord join: switching server from lobby to " + _ip + ":" + string(_port));
        
      
        with (obj_netclient)
        {
            isConnected = false;
            disnet_reset();
        }
        net_join(_ip, _lobby);
        return true;
    }
    
    show_debug_message("Discord join: wrong room " + room_get_name(room));
    return false;
}

function scr_discord_rpc()
{
    if (!global.discord_initialized) exit;
    
    var CHECK_INTERVAL_MS = 200;     
    var MINOR_INTERVAL_MS = 20000;   
    var DRIFT_LIMIT       = 4;       
    var VOTE_SECONDS      = 20;      
    var CHAR_SECONDS      = 30;      
    var CHAR_RESTART_ON_STATE_CHANGE = true; 
    var COUNTER_AS_PARTY  = false;   
    var PLAYERS_LIMIT     = 7;       
    var JOIN_ENABLED         = true;  
    var JOIN_PRIVATE_ALLOWED = false; 
    var BUTTON_LABEL = "Download The Game";
    var BUTTON_URL   = "https://gamejolt.com/games/disaster2dr/780541";
    
    if (current_time < global.rpc_next_check_ms) exit;
    global.rpc_next_check_ms = current_time + CHECK_INTERVAL_MS;
    
    var _ms  = current_time;
    var _now = rpc_unix_now();
    
    if (global.rpc_pending_join != "" && room == room_menu && instance_exists(obj_netclient))
    {
        var _pj = global.rpc_pending_join;
        global.rpc_pending_join = "";
        rpc_try_join(_pj);
    }
    
    var state_text = "";
    var state_suffix = "";       
    var details_text = "";       
    var details_counter = "";    
    var large_image = "td2dr-exe";
    var large_text = "";
    var small_image = "";
    var small_text = "";
    var in_minigame = false;
    var in_round = false;
    
    var has_timer = false;
    var timer_left = 0;
    var timer_kind = 0;          
    var phase_key = -1;         
    
    var party_size = 0;
    var party_max  = 0;
    
    var players_count = 0;     
    var players_label = "players";
    
    var total_players = 1;
    if (instance_exists(obj_netclient))
    {
        total_players = ds_map_size(obj_netclient.players);
        if (obj_netclient.nid != -1) total_players += 1;
        if (total_players <= 0) total_players = 1;
    }
    if (total_players > 1) global.rpc_players_cache = total_players;
    
    if (instance_exists(obj_minigame))
    {
        if (obj_minigame.ingame) in_minigame = true;
    }
    if (in_minigame)
    {
        details_text = "";
        details_counter = "Score: " + string(obj_minigame.cscore) + " | Best: " + string(obj_minigame.hiscore);
        large_image = "doomsdayzone";
        small_image = "";
        small_text = "";
        
        if (obj_minigame.boss)
        {
            state_text = "Boss Fight!";
            large_text = "Boss Fight";
        }
        else
        {
            state_text = "Playing Minigame";
            large_text = "Minigame";
        }
    }
    else
    {
        var current_room_name = room_get_name(room);
        var is_level = false;
        
        for (var i = 0; i < array_length(global.levels); i++)
        {
            if (room == global.levels[i].rid)
            {
                is_level = true;
                in_round = true;
                
                if (!(instance_exists(obj_netclient) && obj_netclient.gameEnds))
                {
                    var _round_left = global.timeMinutes * 60 + global.timeSeconds;
                    if (_round_left > 0)
                    {
                        has_timer = true;
                        timer_kind = 1;
                        timer_left = _round_left;
                    }
                }
                
                var level_name = global.levels[i].group;
                var level_image = "";
                
                switch(level_name)
                {
                    case "HideAndSeek2": level_name = "Hide and Seek Act 2"; level_image = "hs2"; break;
                    case "RavineMist": level_name = "Ravine Mist"; level_image = "rm"; break;
                    case "DotDotDot": level_name = "..."; level_image = "dot"; break;
                    case "DesertTown": level_name = "Desert Town"; level_image = "desert"; break;
                    case "YouCantRun": level_name = "You Can't Run"; level_image = "ycr"; break;
                    case "LimpCity": level_name = "Limp City"; level_image = "limpcity"; break;
                    case "NotPerfect": level_name = "Not Perfect"; level_image = "np"; break;
                    case "KindaFair": level_name = "Kind and Fair"; level_image = "knf"; break;
                    case "Act9": level_name = "Act 9"; level_image = "act9"; break;
                    case "NastyParadise": level_name = "Nasty Paradise"; level_image = "nap"; break;
                    case "PricelessFreedom": level_name = "Priceless Freedom"; level_image = "pf"; break;
                    case "VolcanoValley": level_name = "Volcano Valley"; level_image = "vv"; break;
                    case "Hill": level_name = "Hill"; level_image = "ghz"; break;
                    case "MajinForest": level_name = "Majin Forest"; level_image = "majinforest"; break;
                    case "HideAndSeek": level_name = "Hide and Seek"; level_image = "hs"; break;
                    case "TortureCave": level_name = "Torture Cave"; level_image = "tc"; break;
                    case "DarkTower": level_name = "Dark Tower"; level_image = "dkt"; break;
                    case "HauntDream": level_name = "Haunting Dream"; level_image = "hd"; break;
                    case "WoodDream": level_name = "Mystic Wood"; level_image = "wd"; break;
                    case "Marijuna": level_name = "Echidna Ruins"; level_image = "mj"; break;
                    case "Fart": level_name = "Testing Place"; level_image = "fartzone"; break;
                }
                
                var is_exe = (global.character == CHARACTER_EXE);
                var character_image = "td2dr-exe";
                var character_name = "Unknown";
                
                if (is_exe)
                {
                    switch(global.exeCharacter)
                    {
                        case EXE_ORIGINAL: character_image = "exe"; character_name = "Sonic.exe"; break;
                        case EXE_CHAOS: character_image = "napochaos"; character_name = "Chaos"; break;
                        case EXE_EXETIOR: character_image = "exetior"; character_name = "Exetior"; break;
                        case EXE_EXELLER: character_image = "exeller"; character_name = "Exeller"; break;
                        default: character_image = "hander"; character_name = "Hander"; break;
                    }
                }
                else
                {
                    switch(global.character)
                    {
                        case CHARACTER_TAILS: character_image = "tails"; character_name = "Tails"; break;
                        case CHARACTER_KNUX: character_image = "knux"; character_name = "Knuckles"; break;
                        case CHARACTER_EGGMAN: character_image = "egg"; character_name = "Eggman"; break;
                        case CHARACTER_AMY: character_image = "amy"; character_name = "Amy"; break;
                        case CHARACTER_CREAM: character_image = "cream"; character_name = "Cream"; break;
                        case CHARACTER_SALLY: character_image = "sally"; character_name = "Sally"; break;
                        default: character_image = "unknow"; character_name = "Unknown"; break;
                    }
                }
                
                var alive_players = 0;
                
                if (instance_exists(obj_netclient))
                {
                    with (obj_player_puppet)
                    {
                        if (character != CHARACTER_EXE && !isDemonized && hp > 0)
                            alive_players++;
                    }
                    
                    if (!is_exe && instance_exists(global.player) && global.player.revivalTimes < 2 && !global.player.isDead && global.player.hp > 0)
                        alive_players++;
                        
                    if (!is_exe && instance_exists(global.player) && !global.player.isDead && alive_players == 0)
                        alive_players = 1;
                        
                    if (is_exe)
                        alive_players += 1;
                }
                
                players_count = alive_players;
                players_label = "alive";
                party_size = clamp(alive_players, 1, 7);
                party_max  = 7;
                
                //Ravine Mist
                if (level_name == "Ravine Mist")
                {
                    var shards_count = 0;
                    if (instance_exists(obj_ravinemist_controller))
                        shards_count = obj_ravinemist_controller.shardCount;
                    
                    if (shards_count > 6) shards_count = 6;
                    if (shards_count < 0) shards_count = 0;
                    
                    details_text = "On Map: " + level_name;
                    
                    if (COUNTER_AS_PARTY && shards_count > 0)
                    {
                        party_size = shards_count;
                        party_max  = 6;
                        state_suffix = " - Shards";
                    }
                    else
                    {
                        details_counter = " (Shards: " + string(shards_count) + "/6)";
                    }
                }
                
                //DotDotDot
                else if (level_name == "..." && instance_exists(obj_dotdotdot_i))
                {
                    if (obj_dotdotdot_i.bgnew == background_dotdotdot2)
                    {
                        details_text = "On Map: " + level_name + " (Castle Eggman Floor 0)";
                        level_image = "dot2";
                    }
                    else if (obj_dotdotdot_i.bgnew == background_dotdotdot3)
                    {
                        details_text = "On Map: " + level_name + " (Castle Eggman Floor -1)";
                        level_image = "dot3";
                    }
                    else
                    {
                        details_text = "On Map: " + level_name + " (Castle Eggman Floor 1)";
                        level_image = "dot";
                    }
                }
                
                //Limp City
                else if (level_name == "Limp City")
                {
                    var using_eye = false;
                    if (instance_exists(obj_limpcity_eyeA))
                    {
                        with (obj_limpcity_eyeA)
                        {
                            if (used && useID == obj_netclient.nid)
                            {
                                using_eye = true;
                                break;
                            }
                        }
                    }
                    
                    if (using_eye)
                    {
                        details_text = "On Map: " + level_name + " (Using Eye)";
                        level_image = "lceye";
                    }
                    else
                    {
                        details_text = "On Map: " + level_name;
                    }
                }
                
                //Not Perfect
                else if (level_name == "Not Perfect" && instance_exists(obj_np_background))
                {
                    if (obj_np_background.bigrig)
                    {
                        level_image = "npchase";
                    }
                    details_text = "On Map: " + level_name;
                }
                
                //Volcano Valley
                else if (level_name == "Volcano Valley")
                {
                    var vases_left = 0;
                    if (instance_exists(obj_vv_vase))
                    {
                        with (obj_vv_vase)
                        {
                            if (visible)
                                vases_left++;
                        }
                    }
                    
                    var vases_broken = 14 - vases_left;
                    if (vases_broken < 0) vases_broken = 0;
                    if (vases_broken > 14) vases_broken = 14;
                    
                    details_text = "On Map: " + level_name;
                    
                    if (COUNTER_AS_PARTY && vases_broken > 0)
                    {
                        party_size = vases_broken;
                        party_max  = 14;
                        state_suffix = " - Vases";
                    }
                    else
                    {
                        details_counter = " (Vases: " + string(vases_broken) + "/14)";
                    }
                }
                
                //Torture Cave
                else if (level_name == "Torture Cave")
                {
                    if (instance_exists(obj_level) && obj_level.state == 1)
                    {
                        level_image = "tcooh";
                    }
                    details_text = "On Map: " + level_name;
                }
                
                //Mystic Wood (Weed Zone)
                else if (level_name == "Mystic Wood")
                {
                    var in_darkness = false;
                    
                    if (instance_exists(obj_weed))
                    {
                        if (obj_weed.weed_anim >= 0 || obj_weed.weed_progress > 0)
                        {
                            in_darkness = true;
                        }
                    }
                    
                    if (in_darkness)
                    {
                        level_image = "wdarms";
                        details_text = "On Map: " + level_name + " (In Darkness)";
                    }
                    else
                    {
                        details_text = "On Map: " + level_name;
                    }
                }
                
                //Echidna Ruins (Marijuna)
                else if (level_name == "Echidna Ruins")
                {
                    var crystal_effect = false;
                    
                    if (instance_exists(obj_marijuna_crystalcontroller))
                    {
                        if (obj_marijuna_crystalcontroller.size > 0)
                        {
                            crystal_effect = true;
                        }
                    }
                    
                    var is_chase = false;
                    if (instance_exists(obj_level) && obj_level.state == 1)
                    {
                        is_chase = true;
                    }
                    
                    if (crystal_effect)
                    {
                        level_image = "mjceffect";
                        details_text = "On Map: " + level_name + " (Crystal Effect)";
                    }
                    else if (is_chase)
                    {
                        level_image = "mjstatic";
                        details_text = "On Map: " + level_name;
                    }
                    else
                    {
                        details_text = "On Map: " + level_name;
                    }
                }
                else
                {
                    details_text = "On Map: " + level_name;
                }
                
                if (is_exe)
                    state_text = "Murdering";
                else
                    state_text = "Surviving";
                
                state_text += state_suffix;
                
                large_image = level_image;
                large_text = "Map: " + level_name;
                small_image = character_image;
                small_text = "Playing As " + character_name;
                break;
            }
        }
        
        if (!is_level)
        {
            if (instance_exists(obj_lobby) && obj_lobby.state == 1)
            {
                phase_key = 1;
                
                state_text = "Voting For Map";
                if (obj_lobby.mapChose)
                {
                    var chosen_map_id = -1;
                    switch(obj_lobby.mapChosen)
                    {
                        case 0: chosen_map_id = obj_lobby.map1; break;
                        case 1: chosen_map_id = obj_lobby.map2; break;
                        case 2: chosen_map_id = obj_lobby.map3; break;
                    }
                    var chosen_name = "Unknown";
                    if (chosen_map_id >= 0 && chosen_map_id < array_length(global.levels))
                        chosen_name = global.levels[chosen_map_id].group;
                        
                    details_text = "Voted: " + chosen_name;
                }
                else details_text = "Choosing a map...";
                
                large_image = "mapvotes";
                large_text = "Map Voting";
                small_image = "";
                small_text = "";
                
                players_count = total_players;
                party_size = clamp(total_players, 1, 7);
                party_max  = 7;
            }
            else if (instance_exists(obj_lobby) && (obj_lobby.state == 2 || obj_lobby.state == 3))
            {
                phase_key = CHAR_RESTART_ON_STATE_CHANGE ? obj_lobby.state : 2;
                
                state_text = "Character Select";
                var confirmed = false;
                var selected_idx = -1;
                var is_exe_player = (obj_netclient.exeId == obj_netclient.nid);
                var char_icon = "unknow";  
                var char_name = "Unknown";       
                
                if (instance_exists(obj_lobby_icon))
                {
                    with (obj_lobby_icon)
                    {
                        if (master_id == obj_netclient.nid && isSelected)
                        {
                            confirmed = true;
                            selected_idx = selected;
                        }
                    }
                }
                
                if (confirmed)
                {
                    if (is_exe_player)
                    {
                        switch(selected_idx)
                        {
                            case 1: char_icon = "exe"; char_name = "Sonic.exe"; break;
                            case 2: char_icon = "napochaos"; char_name = "Chaos"; break;
                            case 3: char_icon = "exetior"; char_name = "Exetior"; break;
                            case 4: char_icon = "exeller"; char_name = "Exeller"; break;
                            default: char_icon = "unknow"; char_name = "Unknown"; break;
                        }
                    }
                    else
                    {
                        switch(selected_idx)
                        {
                            case 1: char_icon = "tails"; char_name = "Tails"; break;
                            case 2: char_icon = "knux"; char_name = "Knuckles"; break;
                            case 3: char_icon = "egg"; char_name = "Eggman"; break;
                            case 4: char_icon = "amy"; char_name = "Amy"; break;
                            case 5: char_icon = "cream"; char_name = "Cream"; break;
                            case 6: char_icon = "sally"; char_name = "Sally"; break;
                            default: char_icon = "unknow"; char_name = "Unknown"; break;
                        }
                    }
                }
                details_text = "Selected: " + char_name;
                small_image = char_icon;
                small_text = char_name;
                large_image = "charselect";
                large_text = "Character Select";
                
                players_count = total_players;
                party_size = clamp(total_players, 1, 7);
                party_max  = 7;
            }
            else
            {
                switch(room)
                {
                    case room_waiting:
                        state_text = "Waiting For Round To End...";
                        details_text = "";
                        large_image = "waiting";
                        large_text = "Waiting";
                        small_image = "";
                        small_text = "";
                        
                        players_count = total_players;
                        party_size = clamp(total_players, 1, 7);
                        party_max  = 7;
                        break;
                        
                    case room_results:
                        state_text = "End Of Round";
                        details_text = "";
                        large_image = "results";
                        large_text = "Results";
                        small_image = "";
                        small_text = "";
                        
                        if (instance_exists(obj_results))
                        {
                            switch(obj_results.result)
                            {
                                case 0: state_text = "Exe Killed Everyone"; details_text = "Victory for Exe"; large_image = "exewin"; large_text = "Exe Wins"; break;
                                case 1: state_text = "Survivors Escaped"; details_text = "Victory for Survivors"; large_image = "survwin"; large_text = "Survivors Win"; break;
                                case 2: state_text = "Time Over"; details_text = "Nobody escaped"; large_image = "timeover"; large_text = "Time Over"; break;
                                default: state_text = "End Of Round"; details_text = ""; large_image = "results"; large_text = "Results"; break;
                            }
                        }
                        
                        var res_players = (total_players <= 1) ? global.rpc_players_cache : total_players;
                        players_count = res_players;
                        party_size = clamp(res_players, 1, 7);
                        party_max  = 7;
                        break;
                        
                    case room_message:
                        state_text = "Error...";
                        details_text = "";
                        large_image = "failedtoconnect";
                        large_text = "Error";
                        small_image = "";
                        small_text = "";
                        break;
                        
                    case room_connecting:
                        state_text = "Connecting To The Server...";
                        details_text = "";
                        large_image = "connecting";
                        large_text = "Connecting";
                        small_image = "";
                        small_text = "";
                        break;
                        
                    case room_lobby:
                        state_text = "In Lobby";
                        
                        if (total_players == 1)
                            details_text = "Waiting For Players...";
                        else
                            details_text = "Players in Lobby";
                        
                        global.rpc_players_cache = total_players;
                        
                        players_count = total_players;
                        party_size = clamp(total_players, 1, 7);
                        party_max  = 7;
                        
                        large_image = "lobby";
                        large_text = "Lobby";
                        small_image = "";
                        small_text = "";
                        break;
                        
                    case room_menu:
                        state_text = "In Menu";
                        details_text = "";
                        large_image = "menu";
                        large_text = "Main Menu";
                        small_image = "";
                        small_text = "";
                        global.rpc_players_cache = 1;
                        break;
                        
                    case room_logo:
                        state_text = "In Logo";
                        details_text = "";
                        large_image = "logo";
                        large_text = "Logo";
                        small_image = "";
                        small_text = "";
                        break;
                        
                    default:
                        state_text = "";
                        details_text = "";
                        large_image = "td2dr-exe";
                        large_text = "";
                        small_image = "";
                        small_text = "";
                        break;
                }
            }
        }
    }
    
    if (players_count > PLAYERS_LIMIT)
    {
        var _unl = "(Unlimited: " + string(players_count) + " " + players_label + ")";
        if (details_text == "" && details_counter == "")
            details_counter = _unl;
        else
            details_counter += " " + _unl;
    }
    
    if (phase_key != global.rpc_phase_key)
    {
        global.rpc_phase_key = phase_key;
        
        if (phase_key == 1)      global.rpc_phase_end_ts = _now + VOTE_SECONDS;
        else if (phase_key >= 2) global.rpc_phase_end_ts = _now + CHAR_SECONDS;
        else                     global.rpc_phase_end_ts = 0;
    }
    
    if (phase_key != -1)
    {
        var _phase_left = global.rpc_phase_end_ts - _now;
        if (_phase_left > 0)
        {
            has_timer  = true;
            timer_kind = (phase_key == 1) ? 2 : 3;
            timer_left = _phase_left;
        }
    }
    
    var tags = "";
    if (instance_exists(obj_suddendeath)) tags = "Sudden Death";
    if (instance_exists(obj_level) && obj_level.state == 1)
        tags = (tags == "") ? "Chase" : (tags + " - Chase");
    
    var has_ach = false;
    if (instance_exists(obj_achivements) && array_length(obj_achivements.changed) > 0)
    {
        if (obj_achivements.alarm[2] > 0) has_ach = true;
    }
    
    var _d = [details_text, details_text + details_counter];
    for (var k = 0; k < 2; k++)
    {
        var _s = _d[k];
        if (tags != "")
            _s = (_s == "") ? tags : (_s + " - " + tags);
        if (has_ach)
            _s = (_s == "") ? "(Achievement Unlocked)" : (_s + " (Achievement Unlocked)");
        _d[k] = _s;
    }
    var details_major = _d[0];
    details_text      = _d[1];
    
    if (string_length(small_text) == 1) small_text = "Unknown";
    if (string_length(large_text) == 1) large_text = "Unknown";
    
    var join_secret = "";
    var party_id = "td2dr-party";
    if (JOIN_ENABLED && party_size > 0 && instance_exists(obj_netclient) && obj_netclient.isConnected)
    {
        var _jip   = string(obj_netclient.ip);
        var _jport = obj_netclient.port;
        
        party_id = "td2dr-" + string_copy(md5_string_utf8(_jip + ":" + string(_jport)), 1, 12);
        
        if (JOIN_PRIVATE_ALLOWED || !rpc_is_private_ip(_jip))
            join_secret = _jip + "|" + string(_jport);
    }
    
    var _end_ts = has_timer ? (_now + timer_left) : 0;
    var major_sig = details_major + "|" + state_text + "|" + large_image + "|" + small_image
                  + "|" + string(timer_kind) + "|" + string(in_round ? 0 : party_size)
                  + "|" + join_secret;
    
    var minor_sig = details_text + "|" + small_text + "|"
                  + string(party_size) + "|" + string(party_max);
    
    var _drift = has_timer && (abs(_end_ts - global.rpc_end_ts) >= DRIFT_LIMIT);
    
    var _major_changed = (global.rpc_major_sig != major_sig);
    var _minor_changed = (global.rpc_minor_sig != minor_sig) || _drift;
    var _minor_ready   = ((_ms - global.rpc_last_send_ms) >= MINOR_INTERVAL_MS);
    
    if (_major_changed || (_minor_changed && _minor_ready))
    {
        global.rpc_major_sig    = major_sig;
        global.rpc_minor_sig    = minor_sig;
        global.rpc_end_ts       = _end_ts;
        global.rpc_last_send_ms = _ms;
        
        if (has_timer)
            np_setpresence_timestamps(_now, _end_ts, true);                       // "XX:XX left"
        else
            np_setpresence_timestamps(global.session_start_time, 0, false);       // "XX:XX elapsed"
        
        if (party_size > 0 && party_max > 0)
            np_setpresence_partyparams(party_size, party_max, party_id, 1);
        else
            np_setpresence_partyparams(0, 0, "", 0);
        
        np_setpresence_secrets("", "", join_secret); 
        
        if (join_secret != "")
        {
            np_setpresence_buttons(0, "", "");
            np_setpresence_buttons(1, "", "");
        }
        else
        {
            np_setpresence_buttons(0, BUTTON_LABEL, BUTTON_URL);
            np_setpresence_buttons(1, "", "");
        }
        
        np_setpresence(state_text, details_text, large_image, small_image);
        np_setpresence_more(small_text, large_text, 0);
    }
}
