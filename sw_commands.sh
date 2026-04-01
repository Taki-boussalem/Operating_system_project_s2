#!/bin/sh


# For this, I am going to rely a lot on some command called "hostnamectl" 
# This command is going to give me most of the needed information for this 

# kernel and os

os=$(uname -no)

kernel=$(uname -s)

# kernel version

kernel_version=$(uname -r)

# uptime 

uptime=$(uptime -p)

# system architecture

sys_arch=$(lscpu | grep Architecture | awk '{print $2}')

# numbers system packages
mapfile -t packages < <(rpm -qa)
num_packages=${#packages[@]}

# logged in users

mapfile -t users < <(who | awk '{print $1}' | uniq)

# open ports 
mapfile -t open_tcp_ports < <(ss -tuln | awk 'NR>1 {split($5,a,":"); print $1, a[length(a)]}' | grep tcp)

mapfile -t open_udp_ports < <(ss -tuln | awk 'NR>1 {split($5,a,":"); print $1, a[length(a)]}' | grep udp)

# ── Convert to JSON ───────────────────────────────────────────────────────────

# Build users array as JSON
users_json="["
for i in "${!users[@]}"; do
  users_json+="\"${users[$i]}\""
  [ $i -lt $((${#users[@]} - 1)) ] && users_json+=","
done
users_json+="]"

tcp_ports_json="["
for i in "${!open_tcp_ports[@]}"; do
  tcp_ports_json+="\"${open_tcp_ports[$i]}\""
  [ $i -lt $((${#open_tcp_ports[@]} - 1)) ] && tcp_ports_json+=","
done
tcp_ports_json+="]"

udp_ports_json="["
for i in "${!open_udp_ports[@]}"; do
  udp_ports_json+="\"${open_udp_ports[$i]}\""
  [ $i -lt $((${#open_udp_ports[@]} - 1)) ] && udp_ports_json+=","
done
udp_ports_json+="]"

# Write all variables into one JSON file

cat > sw_commands.json <<EOF
{
  "os": "$os",
  "kernel": "$kernel",
  "kernel_version": "$kernel_version",
  "uptime": "$uptime",
  "sys_arch": "$sys_arch",
  "num_packages": $num_packages,
  "users": $users_json, 
  "tcp_port_count": ${#open_tcp_ports[@]},
  "tcp_ports": $tcp_ports_json,
  "udp_port_count": ${#open_udp_ports[@]},
  "udp_ports": $udp_ports_json
}
EOF

echo "Done — sw_commands.json written."

