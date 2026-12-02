///RPC_DEBUG
function rpc_log(_msg)
{
    if (RPC_DEBUG) show_debug_message(_msg);
}

///Unix time
function rpc_unix_now()
{
    var _tz = date_get_timezone();
    date_set_timezone(timezone_utc);
    var _t = floor(date_second_span(date_create_datetime(1970, 1, 1, 0, 0, 0), date_current_datetime()));
    date_set_timezone(_tz);
    return _t;
}

///Seconds -> M:SS
function rpc_fmt_time(_sec)
{
    _sec = max(0, floor(real(_sec)));
    return string(_sec div 60) + ":" + ((_sec mod 60 < 10) ? "0" : "") + string(_sec mod 60);
}

///Results: find my own row (server types: 0 exe, 1 demon, 2 dead, 3 alive, 4 escaped)
function rpc_results_find_me(_is_exe, _state = 0, _was_dead = false)
{
    var _n = instance_number(obj_results_icon);
    var _c = global.character;
    var _hit  = [noone, noone, noone, noone, noone]; 
    var _last = [noone, noone, noone, noone, noone]; 
    var _cnt  = [0, 0, 0, 0, 0];                   
    
    for (var i = 0; i < _n; i++)
    {
        var _r = instance_find(obj_results_icon, i);
        var _t = _r.type;
        
        //Exe (type 0)
        if (_is_exe)
        {
            if (_t == 0) return _r;
            continue;
        }
        if (_t < 1 || _t > 4) continue;
        
        _cnt[_t]++;
        _last[_t] = _r;
        
        var _frame_ok;
        if (_t == 2)      _frame_ok = (_r.frame >= 6 + _c * 7 && _r.frame < 13 + _c * 7);
        else if (_t == 3) _frame_ok = (_r.frame == 2 + _c);
        else              _frame_ok = (_r.frame == _c);
        
        if (_frame_ok && _hit[_t] == noone) _hit[_t] = _r;
    }
    
    if (_is_exe) return noone;
    
    var _g1 = _was_dead ? 1 : 3;
    var _g2 = _was_dead ? 2 : 4;
    
    if (_cnt[_g1] + _cnt[_g2] == 1) return (_cnt[_g1] == 1) ? _last[_g1] : _last[_g2];
    var _order = _was_dead ? ((_state == 2) ? [1, 2, 3, 4] : [2, 1, 3, 4]) : [3, 4, 2, 1];
    for (var k = 0; k < 4; k++)
    {
        if (_hit[_order[k]] != noone) return _hit[_order[k]];
    }
    
    //Never take somebody else's row
    return noone;
}

function rpc_my_character()
{
    if (global.character == CHARACTER_EXE)
    {
        switch (global.exeCharacter)
        {
            case EXE_ORIGINAL: return { image: "exe",       name: "Sonic.exe" };
            case EXE_CHAOS:    return { image: "napochaos", name: "Chaos" };
            case EXE_EXETIOR:  return { image: "exetior",   name: "Exetior" };
            case EXE_EXELLER:  return { image: "exeller",   name: "Exeller" };
            default:           return { image: "hander",    name: "Hander" };
        }
    }
    
    switch (global.character)
    {
        case CHARACTER_TAILS:  return { image: "tails", name: "Tails" };
        case CHARACTER_KNUX:   return { image: "knux",  name: "Knuckles" };
        case CHARACTER_EGGMAN: return { image: "egg",   name: "Eggman" };
        case CHARACTER_AMY:    return { image: "amy",   name: "Amy" };
        case CHARACTER_CREAM:  return { image: "cream", name: "Cream" };
        case CHARACTER_SALLY:  return { image: "sally", name: "Sally" };
        default:               return { image: "unknow", name: "Unknown" };
    }
}

///Character in lobby
function rpc_select_character(_idx, _is_exe)
{
    var _img  = _is_exe ? ["unknow", "exe", "napochaos", "exetior", "exeller"] : ["unknow", "tails", "knux", "egg", "amy", "cream", "sally"]; 
    var _name = _is_exe ? ["Unknown", "Sonic.exe", "Chaos", "Exetior", "Exeller"] : ["Unknown", "Tails", "Knuckles", "Eggman", "Amy", "Cream", "Sally"];
    
    if (_idx < 1 || _idx >= array_length(_img)) _idx = 0;
    return { image: _img[_idx], name: _name[_idx] };
}

function rpc_state_icon(_base, _state)
{
    if (_state < 1 || _state > 3) return _base;
    if (!array_contains(["tails", "knux", "egg", "amy", "cream", "sally"], _base)) return _base;
    
    var _suffix = ["dead", "demon", "esc"];
    return _base + _suffix[_state - 1];
}

function rpc_state_label(_state)
{
    var _labels = ["", " (Dead)", " (Demon)", " (Escaped)"];
    return (_state >= 0 && _state <= 3) ? _labels[_state] : "";
}

function rpc_my_round_state()
{
    if (!instance_exists(global.player)) return 0;
    
    var _p = global.player;
    
    // Demon
    if (_p.revivalTimes >= 2) return 2;
    
    //Alive
    if (!_p.isDead) return 0;
    
    // Dead
    if (_p.deadTimer <= 0) return 1;
    
    return 0;
}

///Maps (name, image)
function rpc_level_info(_group)
{
    static _maps = {
        HideAndSeek2:     ["Hide and Seek Act 2", "hs2"],
        RavineMist:       ["Ravine Mist",         "rm"],
        DotDotDot:        ["...",                 "dot"],
        DesertTown:       ["Desert Town",         "desert"],
        YouCantRun:       ["You Can't Run",       "ycr"],
        LimpCity:         ["Limp City",           "limpcity"],
        NotPerfect:       ["Not Perfect",         "np"],
        KindaFair:        ["Kind and Fair",       "knf"],
        Act9:             ["Act 9",               "act9"],
        NastyParadise:    ["Nasty Paradise",      "nap"],
        PricelessFreedom: ["Priceless Freedom",   "pf"],
        VolcanoValley:    ["Volcano Valley",      "vv"],
        Hill:             ["Hill",                "ghz"],
        MajinForest:      ["Majin Forest",        "majinforest"],
        HideAndSeek:      ["Hide and Seek",       "hs"],
        TortureCave:      ["Torture Cave",        "tc"],
        DarkTower:        ["Dark Tower",          "dkt"],
        HauntDream:       ["Haunting Dream",      "hd"],
        WoodDream:        ["Mystic Wood",         "wd"],
        Marijuna:         ["Echidna Ruins",       "mj"],
        Fart:             ["Testing Place",       "fartzone"]
    };
    
    var _m = _maps[$ _group];
    if (is_undefined(_m)) return { name: _group, image: "" };
    return { name: _m[0], image: _m[1] };
}

///Map names in waiting
function rpc_wait_map_name(_inst)
{
    if (!variable_instance_exists(_inst, "finalStr") || !is_string(_inst.finalStr)) return "";
    
    var _s = string_lower(_inst.finalStr);
    var _p = string_pos("map:", _s);
    if (_p <= 0) return "";
    _s = string_delete(_s, 1, _p + 3);
    
    var _marks = ["~", chr(10), chr(13)];
    for (var i = 0; i < 3; i++)
    {
        var _e = string_pos(_marks[i], _s);
        if (_e > 0) _s = string_copy(_s, 1, _e - 1);
    }
    
    var _best = "";
    for (var k = 0; k < array_length(global.levels); k++)
    {
        var _nm = rpc_level_info(global.levels[k].group).name;
        if (string_length(_nm) > string_length(_best) && string_pos(string_lower(_nm), _s) > 0) _best = _nm;
    }
    if (_best != "") return _best;
    
    _s = string_replace_all(string_replace_all(_s, "@", ""), "\\", "");
    while (string_char_at(_s, 1) == " ") _s = string_delete(_s, 1, 1);
    while (string_char_at(_s, string_length(_s)) == " ") _s = string_delete(_s, string_length(_s), 1);
    
    var _out = "";
    var _up = true;
    for (var j = 1; j <= string_length(_s); j++)
    {
        var _c = string_char_at(_s, j);
        _out += _up ? string_upper(_c) : _c;
        _up = (_c == " ");
    }
    return _out;
}

///Waiting room data
function rpc_waiting_info(_want_map)
{
    var _info = { left: -1, players: 0, map: "" };
    if (!instance_exists(obj_menu_waiting)) return _info;
    
    var _w = obj_menu_waiting.id;
    
    if (_w.draw_clock && is_real(_w.time_minutes) && is_real(_w.time_seconds))
        _info.left = _w.time_minutes * 60 + _w.time_seconds;
    
    if (_want_map) _info.map = rpc_wait_map_name(_w);
    
    //Number of players
    try
    {
        var _pm = _w.players;
        if (ds_exists(_pm, ds_type_map))
        {
            _info.players = ds_map_size(_pm);
            
            //Consider ourselves
            if (instance_exists(obj_netclient) && !ds_map_exists(_pm, obj_netclient.nid))
                _info.players++;
        }
    }
    catch (_e)
    {
        _info.players = 0;
    }
    
    return _info;
}

///Stats
function rpc_results_text(_me)
{
    var _s;
    
    //Exe (0) and demon (1) use the Exe columns
    if (_me.type <= 1)
    {
        _s = "Kills: " + string(_me.kills) + " | Damage: " + string(_me.damage) + " | Rings Destroyed: " + string(_me.rings) + " | Stunned: " + string(_me.stun_time) + "s";
        if (_me.type == 1) _s += " | Life " + rpc_fmt_time(_me.surv_time);
        return _s;
    }
    
    //Dead (2), alive (3), escaped (4) use the survivor columns
    _s = "Life " + rpc_fmt_time(_me.surv_time) + " | Danger " + rpc_fmt_time(_me.danger_time) + " | Rings " + string(_me.rings);
    if (_me.hp_restored > 0)  _s += " | Healed " + string(_me.hp_restored);
    if (_me.damage_taken > 0) _s += " | Dmg Taken " + string(_me.damage_taken);
    return _s + " | Stuns " + string(_me.stuns);
}

///Tags (Sudden Death / Chase)
function rpc_decorate(_s, _tags, _ach)
{
    if (_tags != "") _s = (_s == "") ? _tags : (_s + " - " + _tags);
    if (_ach)        _s = string_trim(_s + " (Achievement Unlocked)");
    return _s;
}

function scr_discord_rpc()
{
    static _last_err = "";
    
    try
    {
        rpc_update();
        _last_err = "";
    }
    catch (_e)
    {
        var _msg = string(_e.message);
        if (_msg != _last_err)
        {
            _last_err = _msg;
            rpc_log("RPC error: " + _msg + " | " + string(_e.script));
        }
    }
}

///Main Rich Presence update
function rpc_update()
{
    static _res_enter_ms = -1; //time when the results room was entered
    static _last_round_state = 0; //0 alive, 1 dead, 2 demon
    static _last_was_dead = false; //death timer
    static _played_round = false; //round room (not just waiting)
    static _last_row_log = "";
    
    if (!global.discord_initialized) exit;
    
    //Settings
    var CHECK_INTERVAL_MS = 200;
    var MINOR_INTERVAL_MS = 20000;
    var DRIFT_LIMIT = 4;
    var VOTE_SECONDS = 30;
    var CHAR_SECONDS = 30;
    var CHAR_RESTART_ON_STATE_CHANGE = true;
    var COUNTER_AS_PARTY = false;
    var PLAYERS_LIMIT = 7;           
    var WAIT_MAP_ENABLED = true; //map name in waiting
    var RESULTS_STATS_ENABLED = true;
    
    if (current_time < global.rpc_next_check_ms) exit;
    global.rpc_next_check_ms = current_time + CHECK_INTERVAL_MS;
    
    var _ms = current_time;
    var _now = rpc_unix_now();
    if (room != room_results) _res_enter_ms = -1;
    
    rpc_run_pending_join();
    
    var state_text = "";
    var state_suffix = "";
    var details_text = "";
    var details_counter = "";
    var large_image = "td2dr-exe";
    var large_text = "";
    var small_image = "";
    var small_text = "";
    
    var has_timer = false;
    var timer_left = 0;
    var timer_kind = 0;
    var phase_key = -1;
    var expect_timer = false; //a countdown is expected here, so never fall back to the "elapsed" timer
    
    var party_size = 0;
    var party_max = 0;
    var players_count = 0;
    var show_players = false; //fill players_count / party from total_players
    
    //Character side
    var _mc = rpc_my_character();
    var is_exe = (global.character == CHARACTER_EXE);
    var _chase = (instance_exists(obj_level) && obj_level.state == 1);
    
    //Players
    var _connected = (instance_exists(obj_netclient) && obj_netclient.isConnected);
    if (!_connected) global.rpc_players_cache = 1; // not on a server = forget the old count
    
    var total_players = 1;
    if (instance_exists(obj_netclient))
    {
        total_players = ds_map_size(obj_netclient.players);
        if (obj_netclient.nid != -1) total_players += 1;
        if (total_players <= 0) total_players = 1;
    }
    
    var _wait = { left: -1, players: 0, map: "" };
    if (room == room_waiting) _wait = rpc_waiting_info(WAIT_MAP_ENABLED);
    
    //Player count
    if (room == room_waiting && _wait.players > 0)
    {
        total_players = _wait.players;
        global.rpc_players_cache = total_players;
    }
    else if (room == room_results || room == room_waiting)
    {
        if (total_players > 1) global.rpc_players_cache = max(global.rpc_players_cache, total_players);
        else total_players = max(1, global.rpc_players_cache);
    }
    else
    {
        global.rpc_players_cache = total_players;
    }
    
    rpc_probe_housekeeping(_connected);
    
    var in_minigame = (instance_exists(obj_minigame) && obj_minigame.ingame);
    
    if (in_minigame)
    {
        large_image = "doomsdayzone";
        details_counter = "Score: " + string(obj_minigame.cscore) + " | Best: " + string(obj_minigame.hiscore);
        state_text = obj_minigame.boss ? "Boss Fight!" : "Playing Minigame";
        large_text = obj_minigame.boss ? "Boss Fight" : "Minigame";
        show_players = _connected;
    }
    else
    {
        var is_level = false;
        
        //Running round
        for (var i = 0; i < array_length(global.levels); i++)
        {
            if (room != global.levels[i].rid) continue;
            is_level = true;
            _played_round = true;
            
            //Round timer
            if (!(instance_exists(obj_netclient) && obj_netclient.gameEnds))
            {
                expect_timer = true;
                
                var _round_left = global.timeMinutes * 60 + global.timeSeconds;
                if (_round_left > 0)
                {
                    has_timer = true;
                    timer_kind = 1;
                    timer_left = _round_left;
                }
            }
            
            var _lv = rpc_level_info(global.levels[i].group);
            var level_name = _lv.name;
            var level_image = _lv.image;
            
            //dead/demon icons (results)
            var character_image = _mc.image;
            var character_name = _mc.name;
            _last_round_state = 0;
            if (!is_exe)
            {
                _last_round_state = rpc_my_round_state();
                if (instance_exists(global.player)) _last_was_dead = (global.player.isDead || _last_round_state != 0);
                character_image = rpc_state_icon(character_image, _last_round_state);
                character_name += rpc_state_label(_last_round_state);
            }
            
            //Puppets accurate player count
            var _pup = instance_number(obj_player_puppet) + 1;
            if (instance_exists(obj_netclient) && _pup > total_players)
            {
                total_players = _pup;
                global.rpc_players_cache = total_players;
            }
            
            players_count = total_players;
            party_size = clamp(total_players, 1, PLAYERS_LIMIT);
            party_max = PLAYERS_LIMIT;
            
            //Map specifics
            var _note = "";
            var _cnt_name = "";
            var _cnt_val = 0;
            var _cnt_max = 0;
            
            switch (level_name)
            {
                case "Ravine Mist":
                    _cnt_name = "Shards";
                    _cnt_max = 6;
                    if (instance_exists(obj_ravinemist_controller))
                        _cnt_val = clamp(obj_ravinemist_controller.shardCount, 0, 6);
                    break;
                
                case "...":
                    if (instance_exists(obj_dotdotdot_i))
                    {
                        if (obj_dotdotdot_i.bgnew == background_dotdotdot2)
                        {
                            _note = " (Castle Eggman Floor 0)";
                            level_image = "dot2";
                        }
                        else if (obj_dotdotdot_i.bgnew == background_dotdotdot3)
                        {
                            _note = " (Castle Eggman Floor -1)";
                            level_image = "dot3";
                        }
                        else
                        {
                            _note = " (Castle Eggman Floor 1)";
                        }
                    }
                    break;
                
                case "Limp City":
                    var _using_eye = false;
                    with (obj_limpcity_eyeA)
                    {
                        if (used && useID == obj_netclient.nid)
                        {
                            _using_eye = true;
                            break;
                        }
                    }
                    if (_using_eye)
                    {
                        _note = " (Using Eye)";
                        level_image = "lceye";
                    }
                    break;
                
                case "Not Perfect":
                    if (instance_exists(obj_np_background) && obj_np_background.bigrig) level_image = "npchase";
                    break;
                
                case "Volcano Valley":
                    var _vases_left = 0;
                    with (obj_vv_vase)
                    {
                        if (visible) _vases_left++;
                    }
                    _cnt_name = "Vases";
                    _cnt_max = 14;
                    _cnt_val = clamp(14 - _vases_left, 0, 14);
                    break;
                
                case "Torture Cave":
                    if (_chase) level_image = "tcooh";
                    break;
                
                case "Mystic Wood":
                    if (instance_exists(obj_weed) && (obj_weed.weed_anim >= 0 || obj_weed.weed_progress > 0))
                    {
                        level_image = "wdarms";
                        _note = " (In Darkness)";
                    }
                    break;
                
                case "Echidna Ruins":
                    var _crystal = (instance_exists(obj_marijuna_crystalcontroller) && obj_marijuna_crystalcontroller.size > 0);
                    if (_crystal) _note = " (Crystal Effect)";
                    
                    if (_crystal && _chase) level_image = "mjstaticeffect";
                    else if (_crystal)      level_image = "mjceffect";
                    else if (_chase)        level_image = "mjstatic";
                    break;
            }
            
            //Counter (shards / vases)
            if (_cnt_max > 0)
            {
                if (COUNTER_AS_PARTY && _cnt_val > 0)
                {
                    party_size = _cnt_val;
                    party_max = _cnt_max;
                    state_suffix = " - " + _cnt_name;
                }
                else
                {
                    details_counter = " (" + _cnt_name + ": " + string(_cnt_val) + "/" + string(_cnt_max) + ")";
                }
            }
            
            details_text = "On Map: " + level_name + _note;
            var _role = is_exe ? "Murdering" : "Surviving";
			if (!is_exe)
			{
			    if (_last_round_state == 2)      _role = "Hunting As Demon";
			    else if (_last_round_state == 1) _role = "Spectating";
			}
			state_text = _role + state_suffix;
            large_image = level_image;
            large_text = "Map: " + level_name;
            small_image = character_image;
            small_text = "Playing As " + character_name;
            break;
        }
        
        //Lobby phases and other rooms
        if (!is_level)
        {
            //Forget the previous round
            if (room != room_results)
            {
                _last_round_state = 0;
                _last_was_dead = false;
                _played_round = false;
            }
            
            var _lobby_state = instance_exists(obj_lobby) ? obj_lobby.state : -1;
            
            if (_lobby_state == 1)
            {
                phase_key = 1;
                show_players = true;
                state_text = "Voting For Map";
                large_image = "mapvotes";
                large_text = "Map Voting";
                details_text = "Choosing a map...";
                
                if (obj_lobby.mapChose)
                {
                    var _maps = [obj_lobby.map1, obj_lobby.map2, obj_lobby.map3];
                    var _cm = obj_lobby.mapChosen;
                    var _chosen = "Unknown";
                    if (_cm >= 0 && _cm <= 2 && _maps[_cm] >= 0 && _maps[_cm] < array_length(global.levels))
                        _chosen = global.levels[_maps[_cm]].group;
                    details_text = "Voted: " + _chosen;
                }
            }
            else if (_lobby_state == 2 || _lobby_state == 3)
            {
                phase_key = CHAR_RESTART_ON_STATE_CHANGE ? _lobby_state : 2;
                show_players = true;
                state_text = "Character Select";
                large_image = "charselect";
                large_text = "Character Select";
                
                var _sel = -1;
                with (obj_lobby_icon)
                {
                    if (master_id == obj_netclient.nid && isSelected) _sel = selected;
                }
                
                var _pick = rpc_select_character(_sel, obj_netclient.exeId == obj_netclient.nid);
                details_text = "Selected: " + _pick.name;
                small_image = _pick.image;
                small_text = _pick.name;
            }
            else
            {
                switch (room)
                {
                    case room_waiting:
                        show_players = true;
                        large_image = "waiting";
                        large_text = "Waiting";
                        if (_wait.map != "")
                        {
                            details_text = "Waiting For Round To End...";
                            state_text = "Map: " + _wait.map;
                        }
                        else
                        {
                            state_text = "Waiting For Round To End...";
                        }
                        break;
                    
                    case room_results:
                        if (_res_enter_ms < 0) _res_enter_ms = _ms;
                        var _res_age = _ms - _res_enter_ms;
                        
                        show_players = true;
                        state_text = "End Of Round";
                        large_image = "handerprime";
                        large_text = "Results";
                        
                        switch (instance_exists(obj_results) ? obj_results.result : -1)
                        {
                            case 0: state_text = "Exe Killed Everyone"; details_text = "Victory for Exe"; large_image = "resultsexe"; large_text = "Exe Wins"; break;
                            case 1: state_text = "Survivors Escaped"; details_text = "Victory for Survivors"; large_image = "resultssurvs"; large_text = "Survivors Win"; break;
                            case 2: state_text = "Time Over"; details_text = "Nobody escaped"; large_image = "resultstimeov"; large_text = "Time Over"; break;
                        }
                        
                        if (RESULTS_STATS_ENABLED && (_played_round || _last_round_state != 0 || _last_was_dead))
                        {
                            var _me = rpc_results_find_me(is_exe, _last_round_state, _last_was_dead);
                            
                            if (_res_age < 1500 || (_res_age < 4000 && !instance_exists(_me))) exit;
                            
                            var _won_surv = (instance_exists(obj_results) && obj_results.result == 1);
                            var _rs = is_exe ? 0 : _last_round_state;
                            
                            if (!is_exe && instance_exists(_me))
                            {
                                switch (_me.type)
                                {
                                    case 1: _rs = 2; break;
                                    case 2: _rs = 1; break;
                                    case 4: _rs = 3; break;
                                    case 3: _rs = _won_surv ? 3 : 0; break;
                                }
                            }
                            
                            small_image = rpc_state_icon(_mc.image, _rs);
                            small_text = "Played As " + _mc.name + rpc_state_label(_rs);
                            
                            if (instance_exists(_me)) details_text = rpc_results_text(_me);
                            
                            //Debug
                            var _row_log = string(_res_enter_ms)
                                + "|" + (instance_exists(_me) ? (string(_me.type) + "/" + string(_me.frame)) : "none");
                            if (_row_log != _last_row_log)
                            {
                                _last_row_log = _row_log;
                                
                                var _all = "";
                                for (var q = 0; q < instance_number(obj_results_icon); q++)
                                {
                                    var _ri = instance_find(obj_results_icon, q);
                                    _all += " " + string(_ri.type) + "/" + string(_ri.frame);
                                }
                                
                                rpc_log("RESULT | result=" + string(instance_exists(obj_results) ? obj_results.result : -1) + " | char=" + string(global.character) + " | was_dead=" + string(_last_was_dead) + " | rows:" + _all + " | picked=" + (instance_exists(_me) ? (string(_me.type) + "/" + string(_me.frame)) : "none") + " | icon_state=" + string(_rs));
                            }
                        }
                        else if (details_text == "")
                        {
                            // Joined from waiting = no personal stats
                            details_text = "Results";
                        }
                        break;
                    
                    case room_message:
                        state_text = "Error...";
                        large_image = "failedtoconnect";
                        large_text = "Error";
                        break;
                    
                    case room_connecting:
                        state_text = "Connecting To The Server...";
                        large_image = "connecting";
                        large_text = "Connecting";
                        break;
                    
                    case room_lobby:
                        show_players = true;
                        state_text = "In Lobby";
                        details_text = (total_players == 1) ? "Waiting For Players..." : "Players in Lobby";
                        large_image = "lobby";
                        large_text = "Lobby";
                        break;
                    
                    case room_menu:
                        state_text = "In Menu";
                        large_image = "menu";
                        large_text = "Main Menu";
                        break;
                    
                    case room_logo:
                        state_text = "In Logo";
                        large_image = "logo";
                        large_text = "Logo";
                        break;
                }
            }
        }
    }
    
    if (show_players)
    {
        players_count = total_players;
        party_size = clamp(total_players, 1, PLAYERS_LIMIT);
        party_max = PLAYERS_LIMIT;
    }
    
    if (_wait.left > 0)
    {
        has_timer = true;
        timer_kind = 4;
        timer_left = _wait.left;
    }
    if (room == room_waiting) expect_timer = true;
    
    if (players_count > PLAYERS_LIMIT)
    {
        var _unl = "(Unlimited: " + string(players_count) + " players)";
        if (details_text == "" && details_counter == "") details_counter = _unl;
        else details_counter += " " + _unl;
    }
    
    // Vote / character select countdown
    if (phase_key != global.rpc_phase_key)
    {
        global.rpc_phase_key = phase_key;
        
        if (phase_key == 1)      global.rpc_phase_end_ts = _now + VOTE_SECONDS;
        else if (phase_key >= 2) global.rpc_phase_end_ts = _now + CHAR_SECONDS;
        else                     global.rpc_phase_end_ts = 0;
    }
    
    if (phase_key != -1)
    {
        expect_timer = true;
        
        var _phase_left = global.rpc_phase_end_ts - _now;
        if (_phase_left > 0)
        {
            has_timer = true;
            timer_kind = (phase_key == 1) ? 2 : 3;
            timer_left = _phase_left;
        }
    }
    
    var tags = instance_exists(obj_suddendeath) ? "Sudden Death" : "";
    if (_chase) tags = (tags == "") ? "Chase" : (tags + " - Chase");
    
    var has_ach = (instance_exists(obj_achivements) && array_length(obj_achivements.changed) > 0 && obj_achivements.alarm[2] > 0);
    
    var details_major = rpc_decorate(details_text, tags, has_ach);
    details_text = rpc_decorate(details_text + details_counter, tags, has_ach);
    
    //Discord limits
    state_text = string_copy(state_text, 1, 128);
    details_text = string_copy(details_text, 1, 128);
    if (string_length(small_text) == 1) small_text = "Unknown";
    if (string_length(large_text) == 1) large_text = "Unknown";
    
    //Join secret and party id
    var _join = rpc_make_join(_connected, party_size);
    var join_secret = _join.secret;
    var party_id = _join.party;
    
    var _end_ts = has_timer ? (_now + timer_left) : 0;
    var major_sig = details_major + "|" + state_text + "|" + large_image + "|" + large_text + "|" + small_image + "|" + small_text + "|" + string(timer_kind) + (expect_timer ? "e" : "n") + "|" + string(party_size) + "|" + join_secret;
    var minor_sig = details_text + "|" + string(party_max);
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
        
        rpc_log("RPC | " + room_get_name(room) + " | players=" + string(party_size) + " | timer=" + (has_timer ? string(timer_left) : (expect_timer ? "wait" : "-")) + " | " + large_image + " / " + small_image + " | '" + small_text + "'" + " | secret='" + join_secret + "'");
        
        if (has_timer)         np_setpresence_timestamps(_now, _end_ts, true); //"XX:XX left"
        else if (expect_timer) np_setpresence_timestamps(0, 0, false); //countdown expected but not known yet
        else                   np_setpresence_timestamps(global.session_start_time, 0, false); //"XX:XX elapsed"
        
        if (party_size > 0 && party_max > 0) np_setpresence_partyparams(party_size, party_max, party_id, 1);
        else                                 np_setpresence_partyparams(0, 0, "", 0);
        np_setpresence_secrets("", "", join_secret);
        
        //The button and the join secret are incompatible (error 5005)
        var _no_join = (join_secret == "");
        np_setpresence_buttons(0, _no_join ? BUTTON_LABEL : "", _no_join ? BUTTON_URL : "");
        np_setpresence_buttons(1, "", "");
        
        np_setpresence(state_text, details_text, large_image, small_image);
        np_setpresence_more(small_text, large_text, 0);
    }
}