#!/bin/bash

# Script de instalacion de archlinux para una
# laptop Lenovo Thinkpad T14 G1 con intel core i5 10310u

###########################################################

# Particionado del disco
# Ajusta el nombre según tu disco, /dev/sda, NVMe
DISK="/dev/sda"



echo "Iniciando particionado en $DISK..."

# 1. Crear tabla de particiones GPT
echo "Creando tabla de particion GPT"
parted -s "$DISK" mklabel gpt

# 2. Crear Partición EFI (Boot) - 512MB
# Necesaria para que la BIOS UEFI encuentre el cargador de arranque
echo "Creando particion EFI"
parted -s "$DISK" mkpart "EFI" fat32 1MiB 513MiB
parted -s "$DISK" set 1 esp on

# 3. Crear Partición Swap - 4GB
# (Ajusta según tu RAM, 4G es un estándar seguro)
echo "Creando particion swap"
parted -s "$DISK" mkpart "swap" linux-swap 513MiB 4.5GiB

# 4. Crear Partición Raíz (Root /) - 30GB a 50GB
# Aquí va el sistema operativo y programas. Con 40GB vas sobrado para Arch.
echo "Creando particion root"
parted -s "$DISK" mkpart "root" ext4 4.5GiB 44.5GiB

# 5. Crear Partición Home - Resto del disco
# Aquí vivirán tus archivos personales
# Usamos el espacio sobrante
echo "Creando particion home"
parted -s "$DISK" mkpart "home" ext4 44.5GiB 100%

echo "--- Particiones creadas ---"

# --- FORMATEO ---
# Usamos las rutas dinámicas para evitar errores
echo "Formateando particiones..."
mkfs.vfat -F 32 "${DISK}1"
mkswap "${DISK}2"
mkfs.ext4 "${DISK}3"
mkfs.ext4 "${DISK}4"

echo "--- Formateo de particiones listo ---"

# --- MONTAJE ---
# El orden es CRITICO: primero la raíz, luego el resto
echo "Montando discos..."
echo "Montando raiz /mnt..."
mount "${DISK}3" /mnt

echo "Montando /mnt/boot..."
mkdir -p /mnt/boot
mount "${DISK}1" /mnt/boot

echo "Montando /mnt/home"
mkdir -p /mnt/home
mount "${DISK}4" /mnt/home

echo "Activando swap..."
swapon "${DISK}2"

echo "--- El disco está particionado, formateado y montado en /mnt ---"

################################################################################

# --- Instalamos el sistema base ---
# Instalación de paquetes esenciales
# base: El núcleo del sistema
# linux: El kernel (puedes usar linux-lts si prefieres estabilidad)
# linux-firmware: Drivers necesarios para hardware (como el Wi-Fi de tu T14)
# base-devel: Herramientas para compilar (necesario para usar AUR después)
# networkmanager: Para tener internet al reiniciar
# nano: Para editar archivos
echo "--- Instalando el sistema base..."
pacstrap -K /mnt \
base \
linux \
linux-firmware \
base-devel \
networkmanager \
nano \
htop \
less

echo "Listo."

# Generar el archivo de tabla de sistemas de archivos
echo "Generando fstab..."
genfstab -U /mnt >> /mnt/etc/fstab

###############################################################################

# --- Entrando al sistema ---
echo "Configurando el sistema..."
arch-chroot /mnt /bin/bash <<EOF
# Configurar zona horaria (ejemplo México)
echo "Configurando zona horaria..."
ln -sf /usr/share/zoneinfo/America/Mexico_City /etc/localtime
hwclock --systohc

# Configurar idioma (descomenta el que necesites)
echo "Configurando zona horaria..."
echo "es_MX.UTF-8 UTF-8" >> /etc/locale.gen
locale-gen
echo "LANG=es_MX.UTF-8" > /etc/locale.conf

# Nombre del equipo (Hostname)
echo "LenovoT14" > /etc/hostname

# Configurar contraseña de Root
echo "root:1234" | chpasswd

# Actualizandoel sistema
pacman -Syu --noconfirm

# Instalación del Bootloader (GRUB) para UEFI
echo "Instalando grub..."
pacman -S --noconfirm grub efibootmgr
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg

# Habilitar servicios básicos
systemctl enable NetworkManager
# EOF para indicar el final
EOF

echo "Listo"

##############################################################################
# Instalamos pipewire

# Drivers de audio para la laptop
#pacman -S sof-firmware alsa-ucm-conf

# Configuramos el archivo en
# /etc/modprobe.d/audio-fix.conf
# options snd-intel-dspcfg dsp_driver=3
