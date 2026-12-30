# regia.sh nome : S/tr/nome.json -> S/tr/nome.avi
S=/c/Users/vincinefra/AppData/Local/Temp/claude/s/474812457731/scratchpad; W=C:/Users/vincinefra/AppData/Local/Temp/claude/s/474812457731/scratchpad
cd /c/Users/vincinefra/Documents/game
timeout ${2:-280} "/c/Users/vincinefra/AppData/Local/Programs/Godot_4.8-stable/Godot_v4.8-stable_win64_console.exe" --path godot --audio-driver Dummy --fixed-fps 30 --resolution 1920x1080 --position 0,0 --write-movie $W/tr/$1.avi -- ${3:---promoregia}=$W/tr/$1.json --dove=$W/tr/$1 > $S/tr/$1.txt 2>&1
echo "$1 exit $?"; grep -aE "REGIA|PROMOFOTO.*(FINE|nessun)|SCRIPT ERROR|Parse|promo_regia" $S/tr/$1.txt | head -30
