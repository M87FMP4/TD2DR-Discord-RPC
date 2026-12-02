/// @description Radmin: receive UDP probe packet
if (async_load[? "type"] == network_type_data)
{
    rpc_radmin_handle_packet();
}