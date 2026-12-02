/// @description Discord events (Ready, Join, errors)
var _ev_type = async_load[? "event_type"];
if (RPC_DEBUG) rpc_log("Discord event: " + string(_ev_type) + " | " + json_encode(async_load));
switch (_ev_type)
{
    case "DiscordReady":
        global.discord_initialized = true;
        global.rpc_discord_ready = true;
        ready = true;

        //Reset signatures for status
        global.rpc_major_sig    = "";
        global.rpc_minor_sig    = "";
        global.rpc_end_ts       = 0;
        global.rpc_last_send_ms = -100000;
        global.rpc_next_check_ms = 0;

        //Default button (secret cleared, otherwise error 5005).
        //The script removes the button itself when a join secret appears.
        np_setpresence_secrets("", "", "");
        np_setpresence_buttons(0, BUTTON_LABEL, BUTTON_URL);
        np_setpresence_buttons(1, "", "");
        break;

    case "DiscordDisconnected":
        global.discord_initialized = false;
        global.rpc_discord_ready = false;
        ready = false;

        //Discord is gone: close the probe socket, it will restart after reconnect
        rpc_radmin_close_probe();
        if (global.rpc_radmin_probe_state == 1) global.rpc_radmin_probe_state = 0;
        break;

    case "DiscordError":
        if (RPC_DEBUG) rpc_log("Discord error: " + json_encode(async_load));
        break;

    case "DiscordJoinRequest":
        var _uid = "";
        if (ds_map_exists(async_load, "user_id")) _uid = string(async_load[? "user_id"]);
        else if (ds_map_exists(async_load, "userId")) _uid = string(async_load[? "userId"]);
        else if (ds_map_exists(async_load, "userid")) _uid = string(async_load[? "userid"]);

        if (_uid != "")
        {
            var _resp = np_respond(_uid, 1);
            rpc_log("Discord: JoinRequest from " + _uid + ", respond = " + string(_resp));
        }
        break;

    case "DiscordJoinGame":
        var _secret = "";
        if (ds_map_exists(async_load, "join_secret")) _secret = string(async_load[? "join_secret"]);
        else if (ds_map_exists(async_load, "secret")) _secret = string(async_load[? "secret"]);
        else if (ds_map_exists(async_load, "joinSecret")) _secret = string(async_load[? "joinSecret"]);
        else
        {
            var _key = ds_map_find_first(async_load);
            while (!is_undefined(_key))
            {
                var _val = async_load[? _key];
                if (is_string(_val) && string_pos("|", _val) > 0)
                {
                    _secret = _val;
                    break;
                }
                _key = ds_map_find_next(async_load, _key);
            }
        }

        rpc_log("Discord: JoinGame, secret = '" + _secret + "', room = " + room_get_name(room));

        if (_secret == "") break;

        if (room == room_logo || room == room_connecting)
        {
            //is not ready yet: apply when we leave these rooms
            global.rpc_pending_join = _secret;
        }
        else if (!rpc_try_join(_secret))
        {
            global.rpc_pending_join = _secret;
        }
        break;

    default:
        rpc_log("Discord: unknown event " + string(_ev_type));
        break;
}