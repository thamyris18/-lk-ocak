# taslar.sh "<diller>" : her dilin sekiz taş başlığı -> /tmp/olc/vit/t_<dil>/<n>.png (çizilmiş olan atlanır; yenilemek için png silinir; YM: yazı tipleri klasörü, SADE="1 4" yalnız bunlar)
export K=/home/user/-lk-ocak YM=${YM:-/tmp/olc/yazi_m} PYTHONDONTWRITEBYTECODE=1
t() { d=$1 n=$2; V=/tmp/olc/vit/t_$d; [ $d = tr ] && V=/tmp/olc/vit/t; [ -s $V/$n.png ] && return; mkdir -p $V/$n; cd $K/tools/magaza
 export LOGO=$(python3 -c "import diller;print(diller.B['$d'][0][$n-1])"); y=$(python3 -c "import diller;print(diller.YAZI.get('$d',''))")
 if [ -n "$y" ]; then a=40; k=.8; [ $d = ar ] && a=0 && k=1; [ $d = zh ] && a=80 && export LOGO_INCE=.012; [ $d = ru ] && a=50 && k=1; case $d in ja|ko) export LOGO_INCE=.028;; esac; python3 tas_yazi.py $YM/$y "$LOGO" $V/$n/y.ttf $a; export LOGO=A LOGO_YAZI=$V/$n/y.ttf LOGO_KABART=$k; fi
 export LOGO_EN=1500; case $d in tr|en) LOGO_EN=1100;; esac; cd ../blender; nice -n 19 python3 yapilar.py $V/$n logo 48 > $V/$n.txt 2>&1; nice -n 19 python3 ../logo.py $V/$n $V/$n.png; echo "$d $n $?"; }
export -f t; for d in $1; do for n in ${SADE:-1 2 3 4 5 6 7 8}; do echo "$d $n"; done; done | xargs -P${P:-2} -L1 bash -c 't $0 $1'
