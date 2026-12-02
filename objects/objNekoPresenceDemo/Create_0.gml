#macro DISCORD_APP_ID "1518957649729687664" // change later to your discord application id!
#macro BUTTON_LABEL   "Download The Game"
#macro BUTTON_URL     "https://gamejolt.com/games/disaster2dr/780541"
#macro RPC_DEBUG      false

global.rpc_players_cache = 1;
global.rpc_major_sig = "";
global.rpc_minor_sig = "";
global.rpc_end_ts = 0;
global.rpc_last_send_ms = -100000;
global.rpc_next_check_ms = 0;
global.rpc_phase_key = -1; //lobby states
global.rpc_phase_end_ts = 0; //unix
global.rpc_pending_join = "";
global.rpc_discord_ready = false; //true only between DiscordReady and DiscordDisconnected

//Radmin-Probe
global.rpc_radmin_ip = "";
global.rpc_radmin_probe_state = 0; // 0 = haven't started; 1 = wait; 2 = end;
global.rpc_radmin_probe_sock = -1;
global.rpc_radmin_probe_token = "";
global.rpc_radmin_probe_ms = 0;
global.rpc_radmin_probe_tries = 0;

ready = false;
global.discord_initialized = false;
if (!variable_global_exists("session_start_time"))
    global.session_start_time = date_current_datetime();

if (os_type == os_windows || os_type == os_macosx || os_type == os_linux)
{
    //registration of the launch for join during a cold start (not from the IDE)
    if (os_type == os_windows && parameter_string(1) != "-game")
    {
        rpc_log("registergame: " + parameter_string(0));
        var _reg = np_registergame(DISCORD_APP_ID, "\"" + parameter_string(0) + "\"");
        rpc_log("registergame result: " + string(_reg));
    }
    else
    {
        rpc_log("registergame skipped (IDE run), param1 = '" + parameter_string(1) + "'");
    }

    //second argument = false: NekoPresence must not auto-register the game itself
    if (!np_initdiscord(DISCORD_APP_ID, false, np_steam_app_id_empty))
    {
        rpc_log("NekoPresence init fail");
        ready = false;
    }
    else
    {
        ready = true;
        global.discord_initialized = true;
    }
}

//Radmin / Join
#macro RADMIN_PROBE_PORT 48765

// Settings
rpc_join_enabled = true;
rpc_join_private_allowed = false; //192.168.x, 10.x, localhost etc
rpc_join_radmin_allowed = true; //Radmin VPN (26.x)
rpc_radmin_host_ip_manual = "";  //optional: hardcode your Radmin address

rpc_is_radmin_ip = function(_ip)
{
    return (string_copy(string(_ip), 1, 3) == "26.");
};

// 26.x.x.x, each octet 0-255
rpc_valid_radmin_ip = function(_ip)
{
    _ip = string(_ip);
    if (string_copy(_ip, 1, 3) != "26.") return false;
    if (string_length(_ip) < 7 || string_length(_ip) > 15) return false;
    if (string_count(".", _ip) != 3) return false;

    var _s = _ip;
    for (var i = 0; i < 4; i++)
    {
        var _p = string_pos(".", _s);
        var _seg = (i < 3) ? string_copy(_s, 1, _p - 1) : _s;

        if (_seg == "" || string_length(_seg) > 3) return false;
        if (string_digits(_seg) != _seg) return false;
        if (real(_seg) > 255) return false;

        if (i < 3) _s = string_delete(_s, 1, _p);
    }
    return true;
};

rpc_is_loopback_ip = function(_ip)
{
    _ip = string(_ip);
    return (_ip == "localhost" || _ip == "0.0.0.0" || string_copy(_ip, 1, 4) == "127.");
};

rpc_is_private_ip = function(_ip)
{
    _ip = string(_ip);

    if (_ip == "localhost") return true;
    if (string_copy(_ip, 1, 3) == "26.") return true; //Radmin VPN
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
};

rpc_radmin_close_probe = function()
{
    if (global.rpc_radmin_probe_sock >= 0)
    {
        network_destroy(global.rpc_radmin_probe_sock);
        global.rpc_radmin_probe_sock = -1;
    }
};

rpc_radmin_send_probe = function()
{
    if (global.rpc_radmin_probe_sock < 0) return;

    var _b = buffer_create(64, buffer_grow, 1);
    buffer_write(_b, buffer_string, global.rpc_radmin_probe_token);
    network_send_udp_raw(global.rpc_radmin_probe_sock, "26.255.255.255", RADMIN_PROBE_PORT, _b, buffer_tell(_b));
    buffer_delete(_b);
};

//Called from Async - Networking
rpc_radmin_handle_packet = function()
{
    if (global.rpc_radmin_probe_sock < 0) return;
    if (async_load[? "id"] != global.rpc_radmin_probe_sock) return;

    var _from = string(async_load[? "ip"]);
    var _buf = async_load[? "buffer"];

    buffer_seek(_buf, buffer_seek_start, 0);
    var _txt = buffer_read(_buf, buffer_string);

    //Ignore foreign packets
    if (_txt != global.rpc_radmin_probe_token) return;

    if (rpc_valid_radmin_ip(_from))
    {
        global.rpc_radmin_ip = _from;
        global.rpc_radmin_probe_state = 2;
        rpc_radmin_close_probe();

        //Resend the status with the join secret
        global.rpc_major_sig = "";
        global.rpc_next_check_ms = 0;
        rpc_log("Radmin probe: found " + _from);
    }
};

//Own Radmin address: cache, otherwise UDP probe (only while Discord is connected)
rpc_get_radmin_host_ip = function()
{
    if (global.rpc_radmin_ip != "")
    {
        if (rpc_valid_radmin_ip(global.rpc_radmin_ip)) return global.rpc_radmin_ip;
        global.rpc_radmin_ip = "";
    }

    if (!global.rpc_discord_ready) return "";
    if (global.rpc_radmin_probe_state == 2) return "";

    // Start the probe
    if (global.rpc_radmin_probe_state == 0)
    {
        var _sock = network_create_server_raw(network_socket_udp, RADMIN_PROBE_PORT, 1);
        if (_sock < 0)
        {
            rpc_log("Radmin probe: cannot open UDP port " + string(RADMIN_PROBE_PORT));
            global.rpc_radmin_probe_state = 2;
            return "";
        }

        global.rpc_radmin_probe_sock = _sock;
        global.rpc_radmin_probe_token = "td2dr_" + md5_string_utf8(string(get_timer()) + "_" + string(current_time) + "_" + string(irandom(2147483646)));
        global.rpc_radmin_probe_state = 1;
        global.rpc_radmin_probe_ms = current_time;
        global.rpc_radmin_probe_tries = 1;
        rpc_radmin_send_probe();
        return "";
    }

    //Wait for the answer (4 tries, 6 s total)
    if (global.rpc_radmin_probe_state == 1)
    {
        var _waited = current_time - global.rpc_radmin_probe_ms;

        if (_waited > 6000)
        {
            global.rpc_radmin_probe_state = 2;
            rpc_radmin_close_probe();
            rpc_log("Radmin probe: not found");
        }
        else if (global.rpc_radmin_probe_tries < 4 && _waited >= global.rpc_radmin_probe_tries * 1500)
        {
            global.rpc_radmin_probe_tries++;
            rpc_radmin_send_probe();
        }
    }
    return "";
};

//Left the server or lost Discord = close the probe so it can start again later
rpc_probe_housekeeping = function(_connected)
{
    if (_connected && global.rpc_discord_ready) return;

    if (global.rpc_radmin_probe_state == 1)
    {
        rpc_radmin_close_probe();
        global.rpc_radmin_probe_state = 0;
    }
    else if (global.rpc_radmin_probe_state == 2 && global.rpc_radmin_ip == "")
    {
        global.rpc_radmin_probe_state = 0;
    }
};

//Returns secret, party for the current server
rpc_make_join = function(_connected, _party_size)
{
    var _res = { secret: "", party: "td2dr-party" };
    if (!rpc_join_enabled || _party_size <= 0 || !_connected) return _res;

    var _jip   = string(obj_netclient.ip);
    var _jport = obj_netclient.port;

    //Hosting on localhost
    if (rpc_is_loopback_ip(_jip))
    {
        var _rip = (rpc_radmin_host_ip_manual != "") ? rpc_radmin_host_ip_manual : rpc_get_radmin_host_ip();
        if (_rip != "") _jip = _rip;
    }

    _res.party = "td2dr-" + string_copy(md5_string_utf8(_jip + ":" + string(_jport)), 1, 12);

    if (rpc_join_private_allowed || !rpc_is_private_ip(_jip) || (rpc_join_radmin_allowed && rpc_is_radmin_ip(_jip)))
        _res.secret = _jip + "|" + string(_jport);

    return _res;
};

//Join by secret "ip|port"
rpc_try_join = function(_secret)
{
    var _p = string_pos("|", _secret);
    if (_p <= 1)
    {
        rpc_log("Join rejected: bad secret '" + _secret + "'");
        return false;
    }

    var _ip = string_copy(_secret, 1, _p - 1);
    var _port_str = string_delete(_secret, 1, _p);
    if (_port_str == "" || string_digits(_port_str) != _port_str || string_length(_ip) > 64)
    {
        rpc_log("Join rejected: bad ip/port in '" + _secret + "'");
        return false;
    }

    if (!instance_exists(obj_netclient)) return false;
    if (room == room_logo || room == room_connecting) return false; // not ready, will wait

    var _port = real(_port_str);
    var _lobby = (_port == 8606) ? -1 : _port;

    if (obj_netclient.isConnected)
    {
        if (string(obj_netclient.ip) == _ip && obj_netclient.port == _port) return true; // already here

        with (obj_netclient)
        {
            isConnected = false;
            disnet_reset();
        }
    }

    rpc_log("Join: " + _ip + ":" + string(_port) + " from " + room_get_name(room));
    net_join(_ip, _lobby);
    return true;
};

//Deferred join
rpc_run_pending_join = function()
{
    if (global.rpc_pending_join == "") return;
    if (room == room_logo || room == room_connecting || !instance_exists(obj_netclient)) return;

    var _pj = global.rpc_pending_join;
    global.rpc_pending_join = "";
    rpc_try_join(_pj);
};