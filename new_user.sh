# 在 root 下运行
USER_NAME=lizuojun

adduser $USER_NAME
adduser $USER_NAME sudo

echo "$USER_NAME ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

BASE=/mnt/project_rlinf_hs/$USER_NAME
chown -R $USER_NAME:$USER_NAME $BASE
