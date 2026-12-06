#!/bin/bash

# This Script Demotes a Head-node to a Worker-node 
# - - - - - - - - - - - - - - - - - - - - - - - - - - 

if [ "$EUID" -ne 0 ]
then 
    echo "Please run as sudo worker-node"
    exit 1
fi

# Removing export of /s1-cluster from /etc/exports
echo "RECONFIGURING /etc/exports"
sed -i 's+/s1-cluster 172.27.1.0/24(rw,sync,no_subtree_check)++g' /etc/exports

# # Stopping export of /s1-cluster
# ## Exporting manually like this doesn't require a restart of the NFS server
# ##  and doesn't modify any other exports like running `exportfs -ua` would
echo "STOPPING /s1-cluster EXPORT"
exportfs -uo rw,sync,no_subtree_check 172.27.1.0/24:/s1-cluster

# Removing head-node static IP
echo "REMOVING STATIC IP ADDRESS"
nmcli connection modify Wired-Cluster \
    ipv4.addresses "" \
    ipv4.method auto

# Applying NetworkManager changes
echo "RELOADING ETH1 CONFIG"

if nmcli device show eth1 > /dev/null
then
    nmcli device reapply eth1
fi

# Remove known_hosts so that this node can become a head node for a different
#  cluster in the future without host key identification warnings
rm -f /s1-cluster/.ssh/known_hosts

# Removing eth1 dhcp server config
echo "REMOVING ETH1 DHCP SERVER CONFIGURATION"
sed -i '/./{H;$!d} ; x ; /# BEGIN ETH1 BLOCK/,//d' /etc/dhcp/dhcpd.conf

# Removing interface eth1 from dhcp server
echo "REMOVING ETH1 INTERFACE FROM DHCP SERVER" 
sed -i 's/INTERFACESv4="eth0 eth1"/INTERFACESv4="eth0"/g' /etc/default/isc-dhcp-server

# Restarting dhcp server 
echo "RESTARTING DHCP SERVER"
systemctl restart isc-dhcp-server
