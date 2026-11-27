/// @description Initialize Discord

#macro DISCORD_APP_ID "1518957649729687664" // change later to your discord application id!

global.rpc_players_cache = 1;     
global.rpc_major_sig = ""; 
global.rpc_minor_sig = "";   
global.rpc_end_ts = 0;     
global.rpc_last_send_ms = -100000;
global.rpc_next_check_ms = 0;     
global.rpc_phase_key = -1; //lobby states
global.rpc_phase_end_ts = 0;  //unix
global.rpc_pending_join = "";
global.rpc_btn_mode = -1;

ready = false;
global.discord_initialized = false;
global.current_room = "";

if (!variable_global_exists("session_start_time"))
    global.session_start_time = date_current_datetime();

if (os_type == os_windows || os_type == os_macosx || os_type == os_linux)
{
    if (!np_initdiscord(DISCORD_APP_ID, true, np_steam_app_id_empty))
    {
		np_registergame(DISCORD_APP_ID, parameter_string(0));
        show_debug_message("NekoPresence init fail");
        ready = false;
        global.discord_initialized = false;
    }
    else
    {
        ready = true;
        global.discord_initialized = true;
    }
}
