```Powershell
Invoke-WebRequest -Uri https://raw.githubusercontent.com/ansible/ansible-documentation/devel/examples/scripts/ConfigureRemotingForAnsible.ps1 -OutFile ConfigureRemotingForAnsible.ps1; .\ConfigureRemotingForAnsible.ps1
```

```bash
sudo apt update
sudo apt install -y xfce4 lightdm xserver-xorg-video-qxl
sudo systemctl start lightdm

sudo apt install spice-client-gtk spice-vdagent

sudo pacman -S edk2-ovmf

```

ou have to use "Spice" instead of "VNC" :

No more need to install spice-gtk: virt-manager has now a spice-gtk client built-in. But you need to install python-spice-client-gtk (spice-client-gtk on debian) on the VM host
If you use virt-manager on another machine to connect to the VM host remotely through ssh, you must also install python-spice-client-gtk on that machine
Start virt-manager
Select you virtual machine
Power on the virtual machine
Connect to your guest with ssh ; in the guest, install spice-vdagent and verify that spice-vdagentd is launched (ps -lef|grep spice-vdagentd will return you the process if its running)
Show virtual hardware details
Select Display VNC, change VNC to Spice and accept to add the Channel
Change the Video model from Cirrus (the default) to QXL
Restart virt-manager and power on the virtual machine
You are using Spice.

Another solution, without X, but assuming that you are able to ssh to your host from your machine, and to your VM from your host :

mymachine:~$ssh user@host
host:~$ssh user@guest

Using virt-manager (on host) change the Windows VM configuration:
Set the 'Display' to 'Spice'.
Add a 'spicevmc' Channel (via 'Add Hardware'); The XML data will be:
channel type="spicevmc"
target type="virtio"
name="com.redhat.spice.0"
alias name="channel0"
address type="virtio-serial" controller="0" bus="0" port="2"

In Linux host, enable spice-vdagentd.service; eg.

# systemctl enable spice-vdagentd.service`

Restart Linux.

```bash
chsh -s /bin/bash

sudo vim /etc/default/useradd
```

```
SHELL=/bin/bash

```
