#!/bin/bash
# Converte SFX dos pacotes enviados (Spell & Steel Lite — Rasterloom; Covenant Free Sampler) para WAV mono 16 bit 44,1 kHz
# (formato lido por Game/Core/GameAudio.gd). Uso: import_char_sfx.sh <pasta SS> <pasta COV> <destino>
SS=$1; COV=$2; OUT=$3
W=$SS/wav
conv() { # <arquivo> <nome> <dB> <duração máx>
  ffmpeg -y -loglevel error -i "$1" -t ${4:-1.6} -ac 1 -ar 44100 -af "volume=${3:-0}dB,afade=t=out:st=$(python3 -c "print(max(0.05,${4:-1.6}-0.12))"):d=0.12" -c:a pcm_s16le -map_metadata -1 -bitexact -fflags +bitexact -flags:a +bitexact "$OUT/$2.wav"
}
conv $W/Magic/Fire/Projectile/SS_Magic_Fire_ProjectileLaunch_01.wav mar_orb 0 1.0
conv $W/Magic/Fire/Impact/SS_Magic_Fire_ImpactSmall_01.wav mar_orb_hit -2 0.9
conv $W/Magic/Fire/Sustain/SS_Magic_Fire_BeamStart_01.wav mar_beam -2 1.4
conv $W/Status/Debuff/SS_Status_Debuff_Weaken_01.wav mar_mist -3 1.2
conv $W/Melee/Swing/Sword/SS_Melee_Sword_SwingLight_01.wav mar_swing -3 0.6
conv $W/Melee/Hit/Blade/SS_Melee_Blade_HitFlesh_01.wav mar_hit -1 0.6
conv $W/Magic/Fire/Charge/SS_Magic_Fire_ChargeStart_01.wav mar_ult_charge -2 1.8
conv $W/Magic/Fire/Impact/SS_Magic_Fire_ImpactLarge_01.wav mar_ult_hit -1 1.4
conv $W/Magic/Fire/Cast/SS_Magic_Fire_CastUltimate_01.wav mar_ult_boom 0 2.4
conv $W/Magic/Lightning/Projectile/SS_Magic_Lightning_ProjectileLaunch_01.wav len_beam -2 1.0
conv $W/Magic/Lightning/Cast/SS_Magic_Lightning_CastMinor_01.wav len_cast -4 0.8
conv $W/Status/Buff/SS_Status_Buff_Apply_01.wav len_chi -2 1.2
conv $W/Status/Heal/SS_Status_Heal_Tick_01.wav len_vines -2 1.0
conv $W/Magic/Lightning/Impact/SS_Magic_Lightning_ImpactSmall_01.wav len_hit -2 0.8
conv $W/Magic/Lightning/Charge/SS_Magic_Lightning_ChargeStart_01.wav len_ult_charge -2 1.8
conv $W/Magic/Lightning/Impact/SS_Magic_Lightning_ImpactLarge_01.wav len_ult_hit -1 1.4
conv $W/Magic/Lightning/Cast/SS_Magic_Lightning_CastUltimate_01.wav len_ult_boom 0 2.4
conv $W/Melee/Swing/Sword/SS_Melee_Sword_SwingHeavy_01.wav het_swing_h -2 0.8
conv $W/Melee/Swing/Sword/SS_Melee_Sword_SwingLight_02.wav het_swing -3 0.6
conv $W/Melee/Hit/Blade/SS_Melee_Blade_HitPlate_01.wav het_hit -1 0.6
conv $W/Melee/Clash/SS_Melee_Clash_SwordSword_01.wav het_clash -1 1.0
conv $COV/wav/sword/sword-parry-01.wav het_parry -1 0.9
conv $W/Status/Buff/SS_Status_Buff_Apply_01.wav het_rune -3 1.2
conv $W/Magic/Fire/Charge/SS_Magic_Fire_ChargeStart_01.wav het_ult_charge -4 1.8
conv $W/Melee/Clash/SS_Melee_Clash_SwordSword_01.wav het_ult_hit 0 1.0
conv $W/Magic/Fire/Impact/SS_Magic_Fire_ImpactLarge_02.wav het_ult_boom -2 1.4
