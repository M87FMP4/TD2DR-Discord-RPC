/// @description Discord Event
var _ev_type = async_load[? "event_type"];
show_debug_message("Discord event: " + string(_ev_type) + " | " + json_encode(async_load));

switch (_ev_type)
{
    case "DiscordReady":
        global.discord_initialized = true;
        ready = true;

        global.rpc_major_sig = "";
        global.rpc_minor_sig = "";
        global.rpc_end_ts = 0;
        global.rpc_last_send_ms = -100000;
        global.rpc_next_check_ms = 0;
    break;

    case "DiscordDisconnected":
        global.discord_initialized = false;
        ready = false;
    break;

    case "DiscordError":
        show_debug_message("Discord error: " + json_encode(async_load));
    break;

    case "DiscordJoinRequest":
    {
        var _uid = "";
        if (ds_map_exists(async_load, "user_id")) _uid = string(async_load[? "user_id"]);
        else if (ds_map_exists(async_load, "userId")) _uid = string(async_load[? "userId"]);
        else if (ds_map_exists(async_load, "userid")) _uid = string(async_load[? "userid"]);

        if (_uid != "")
        {
            var _res = np_respond(_uid, 1);
            show_debug_message("Discord: join request accepted for " + _uid + ", np_respond returned " + string(_res));
        }
        else
        {
            show_debug_message("Discord: join request without user id");
        }
    }
    break;

    case "DiscordJoinGame":
    {
        var _secret = "";

        if (ds_map_exists(async_load, "secret")) _secret = string(async_load[? "secret"]);
        else if (ds_map_exists(async_load, "joinSecret")) _secret = string(async_load[? "joinSecret"]);
        else if (ds_map_exists(async_load, "join_secret")) _secret = string(async_load[? "join_secret"]);

        if (_secret == "")
        {
            var _k = ds_map_find_first(async_load);
            while (!is_undefined(_k))
            {
                var _v = async_load[? _k];
                if (is_string(_v) && string_pos("|", _v) > 1)
                {
                    _secret = _v;
                    show_debug_message("Discord: join secret found in key '" + string(_k) + "'");
                    break;
                }
                _k = ds_map_find_next(async_load, _k);
            }
        }

        show_debug_message("Discord: JoinGame, secret = '" + _secret + "', room = " + room_get_name(room));

        if (_secret == "")
        {
            show_debug_message("Discord: JoinGame without secret, nothing to do");
        }
        else if (room == room_menu || room == room_lobby)
        {
            if (!rpc_try_join(_secret))
            {
                global.rpc_pending_join = _secret;
            }
        }
        else if (room == room_logo)
        {
            global.rpc_pending_join = _secret;
        }
        else
        {
            show_debug_message("Discord: join ignored (room: " + room_get_name(room) + ")");
        }
    }
    break;

    default:
        show_debug_message("Discord unknown event: " + string(_ev_type));
    break;
}
