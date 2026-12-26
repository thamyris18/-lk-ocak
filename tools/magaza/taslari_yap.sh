cd /home/user/-lk-ocak/tools/blender; export PYTHONDONTWRITEBYTECODE=1
m() { python3 /tmp/olc/vit/m.py $1 > /tmp/olc/vit/m_$1.txt 2>&1; echo "m $1 $?"; }
t() { mkdir -p /tmp/olc/vit/t/$1; LOGO="$2" python3 yapilar.py /tmp/olc/vit/t/$1 logo 48 > /tmp/olc/vit/t/$1.txt 2>&1; python3 ../logo.py /tmp/olc/vit/t/$1 /tmp/olc/vit/t/$1.png; echo "t $1 $?"; }
export -f m t
printf '%s\n' "m gun" "t 1 'Köyünü Kur'" "m kis" "t 2 'Kabileni Büyüt'" "t 3 'Avlan ve Doy'" "t 4 'Kışı Atlat'" "t 5 'Taştan Tunca'" "t 6 'Köyünü Savun'" "t 7 'Kararı Sen Ver'" "t 8 'Ocağını Yaşat'" | xargs -P2 -d '\n' -I{} bash -c '{}'
echo bitti
