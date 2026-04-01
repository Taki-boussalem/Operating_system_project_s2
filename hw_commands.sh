#!/bin/sh

# cpu infomation
model_name=$(lscpu | grep "Model name" | cut -d: -f2)
model_name=$(echo $model_name | sed 's/^[[:space:]]//')
architecture=$(lscpu | grep Architecture | cut -d: -f2)
architecture=$(echo $architecture | sed 's/^[[:space:]]//')
cores=$(lscpu | grep "Core(s)" | cut -d: -f2)
cores=$(echo $cores | sed 's/^[[:space:]]//')
threads=$(lscpu | grep Thread | cut -d: -f2)
threads=$(echo $threads | sed 's/^[[:space:]]//')

# gpu infomation

mapfile -t gpus < <(sudo lshw -C display | grep product | cut -d"[" -f2 | sed "s/]//")

# ram details 

mapfile -d" " -t ram_details < <(free -h | grep Mem | awk '{print $2, $3, $7}')

total_ram="${ram_details[0]}"
used_ram="${ram_details[1]}"
available_ram="${ram_details[2]}"

echo $total_ram
# disk information

mapfile -t disk_info < <(df -h | grep "/dev/dm-0" | awk '{print $2, $3, $4}' | tr -s ' ' '\n')

disk_size=${disk_info[0]}
disk_used=${disk_info[1]}
disk_available=${disk_info[2]}

# network interfaces 

mapfile -t network_inter < <(ip link | grep "^[0-9]" | awk '{print $2}' | sed 's/://')

# ip and MAC 

# MAC  
mapfile -t mac_addr< <(ip addr | grep "link/" | awk '{print $2}')

# ip 

ip_addr=()

for i in $(seq 0 $((${#network_inter[@]}-1))); do 
  ip=$(ip -o addr show "${network_inter[$i]}" 2>/dev/null | grep -v "inet6" | awk '{print $4}')
  ip_addr+=("$ip")
done

# motherboard information 

mb_manufacturer=$(sudo dmidecode -t baseboard | grep "Manufacturer" | cut -d: -f2 | sed 's/^ *//')
mb_product=$(sudo dmidecode -t baseboard | grep "Product" | cut -d: -f2 | sed 's/^ *//')
mb_version=$(sudo dmidecode -t baseboard | grep "Version" | cut -d: -f2 | sed 's/^ *//')


# Get all USB device names
mapfile -t usb_devices < <(lsusb | awk '{$1=$2=$3=$4=$5=$6=""; print $0}' | sed 's/^ *//')

# hardware version

hardware_version=$(hostnamectl | grep "Hardware Version" | cut -d: -f2)
echo $hardware_version
# convert to JSON

# build gpu array
# GPU array
gpu_json="["
for gpu in "${gpus[@]}"; do
  gpu_escaped=$(printf '%s' "$gpu" | sed 's/"/\\"/g')
  gpu_json+="\"$gpu_escaped\","
done
gpu_json="${gpu_json%,}]"  # remove trailing comma and close

# Network array
network_json="["
for i in $(seq 0 $((${#network_inter[@]}-1))); do
  iface="${network_inter[$i]}"
  ip="${ip_addr[$i]}"
  mac="${mac_addr[$i]}"
  network_json+="{\"interface\":\"$iface\",\"ip\":\"$ip\",\"mac\":\"$mac\"},"
done
network_json="${network_json%,}]"  # remove trailing comma and close
# build usb devices array
usb_json="[]"
for usb in "${usb_devices[@]}"; do
  usb_escaped=$(echo "$usb" | sed 's/"/\\"/g')
  usb_json=$(echo "$usb_json" | sed "s/]$/,\"$usb_escaped\"]/" | sed 's/\[,/[/')
done

# assemble final JSON
cat << EOF > hardware_info.json
{
  "cpu": {
    "model":        "$model_name",
    "architecture": "$architecture",
    "cores":        "$cores",
    "threads":      "$threads"
  },
  "gpu": $gpu_json,
  "ram": {
    "total":     "$total_ram",
    "used":      "$used_ram",
    "available": "$available_ram"
  },
  "disk": {
    "size":      "$disk_size",
    "used":      "$disk_used",
    "available": "$disk_available"
  },
  "network": $network_json,
  "motherboard": {
    "manufacturer": "$mb_manufacturer",
    "product":      "$mb_product",
    "version":      "$mb_version"
  },
  "usb_devices": $usb_json
}
EOF



