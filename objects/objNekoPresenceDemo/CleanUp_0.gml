/// @description Socket Clean Up
if (global.rpc_radmin_probe_sock >= 0)
{
    network_destroy(global.rpc_radmin_probe_sock);
    global.rpc_radmin_probe_sock = -1;
}
global.rpc_radmin_probe_state = 0;