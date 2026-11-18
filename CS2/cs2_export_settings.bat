@(set "0=%~f0" ') & powershell -nop -c .([scriptblock]::create((type $env:0 -raw))) & pause & exit /b ')

$APPID      = 730
$APPNAME    = "cs2"
$INSTALLDIR = "Counter-Strike Global Offensive"
$MOD        = "csgo"
$GAMEBIN    = "bin\win64"
$USER_VCFG  = "${APPNAME}_user_convars_0_slot0.vcfg"
$KEYS_VCFG  = "${APPNAME}_user_keys_0_slot0.vcfg"
$MACH_VCFG  = "${APPNAME}_machine_convars.vcfg"
$VIDEO_TXT  = "${APPNAME}_video.txt"

#:: detect STEAM and specific APP
$STEAM = resolve-path (gpv "HKCU:\SOFTWARE\Valve\Steam" SteamPath)
gc "$STEAM\steamapps\libraryfolders.vdf" |foreach  {$_ -split '"',5} |where {$_ -like '*:\\*'} |foreach {
  $l = resolve-path $_; $i = "$l\steamapps\common\$INSTALLDIR"; if (test-path "$i\game\$MOD\steam.inf") {
  $STEAMAPPS = "$l\steamapps"; $GAMEROOT = "$i\game"; $GAME = "$i\game\$MOD"
}}

#:: detect per-user data path
pushd "$STEAM\userdata"
$USRCLOUD = split-path (dir "localconfig.vdf" -File -Recurse | sort LastWriteTime -Descending | Select -First 1).DirectoryName
$USRLOCAL = "$USRCLOUD\$APPID\local"
popd

# detect roaming profile path
if ($env:USRLOCALCSGO -and (test-path "$env:USRLOCALCSGO\cfg\$MACH_VCFG")) { $USRLOCAL = "$env:USRLOCALCSGO" }

#:: use freshest config across supported locations
mkdir "$env:temp\cs2" -force -ea 0 >''
robocopy "$GAMEDIR\cfg/" "$env:temp\cs2/" $USER_VCFG $KEYS_VCFG $MACH_VCFG $VIDEO_TXT /XO >''
robocopy "$USRLOCAL\cfg/" "$env:temp\cs2/" $USER_VCFG $KEYS_VCFG $MACH_VCFG $VIDEO_TXT /XO >''

#:: export steam userdata configs to autoexec.cfg
$autoexec = "$([Environment]::GetFolderPath('Desktop'))\autoexec.cfg"
set-content "$autoexec" "// AveYo: $APPNAME settings from $VIDEO_TXT - must recreate manually" -force -ea 0
$video_txt = "$env:temp\cs2\$VIDEO_TXT"; $cfg = new-object System.Text.StringBuilder(10000)
if (test-path $video_txt) {
  gc $video_txt |foreach {if ($_ -match 'cmaa_enable"\s+"1"') {$cmaa = 1}} ; $k = ,''*16; $v = ,''*16
  gc $video_txt |foreach { $l = $_ -split '"'; $i = ($l[3])
    if ($l[1] -match 'defaultres$') {$k[0] = 'Resolution'; $v[0] = $i}; if ($l[1] -match 'defaultresheight') {$v[0] += " x $i"}
    if ($l[1] -match 'fullscreen') {$k[1] = 'Mode'; $v[1] = ('Windowed','Fullscreen')[$i]}
    if ($l[1] -match 'vsync') {$k[2] = 'V-Sync'; $v[2] = ('Disabled','Enabled')[$i]}
    if ($l[1] -match 'r_low') {$k[3] = 'Reflex'; $v[3] = ('Disabled','Enabled','Enabled+Boost')[$i]}
    $k[4]=''; $v[4]=''
    if ($l[1] -match 'msaa') {$k[5] = "Multisampling Anti-Aliasing Mode"; $v[5] = ("${i}X MSAA","CMAA2")[$cmaa -eq 1]; if ($i -eq 0 -and $cmaa -ne 1) {$v[5] = 'None'}}
    if ($l[1] -match 'shadow_') {$k[6] = "Global Shadow Quality"; $v[6] = ('Low','Medium','High','Very High')[$i]}
    if ($l[1] -match 'dynamic') {$k[7] = "Dynamic Shadows"; $v[7] = ('Sun Only','All')[$i]}
    if ($l[1] -match 'texture_d') {$k[8] = "Model / Texture Detail"; $v[8] = ('Low','Medium','High')[$i]}
    if ($l[1] -match 'filteringq') {$k[9] = "Texture Filtering Mode"; $v[9] = ('Bilinear','Trilinear','Aniso 2X','Aniso 4X','Aniso 8X','Aniso 16X')[$i]}
    if ($l[1] -match 'shaderq') {$k[10] = "Shader Detail"; $v[10] = ('Low','High')[$i]}
    if ($l[1] -match 'particle') {$k[11] = "Particle Detail"; $v[11] = ('Low','Medium','High','Very High')[$i]}
    if ($l[1] -match 'ao_detail') {$k[12] = "Ambient Occlusion"; $v[12] = ('Disabled','?','Medium','High')[$i]}
    if ($l[1] -match 'parallax') {$k[13] = "Parallax Occlusion Mapping"; $v[13] = ('Disabled','Enabled')[$i]}
    if ($l[1] -match 'hdr_d') {$k[14] = "High Dynamic Range"; $v[14] = ('Performance','Quality')[$i -eq -1]}
    if ($l[1] -match 'fsr_d') {$k[15] = "FidelityFX Super Resolution"; $v[15] = ('Disabled','Ultra','Quality','Balanced','Performance')[$i]}
  }
  0..15 |foreach {[void]$cfg.AppendLine("// $($k[$_]): $($v[$_])")}
  if ($cfg.length -gt 0) { ac -Literal "$autoexec" -Value $cfg.ToString() }
}
ac "$autoexec" "// AveYo: $APPNAME settings from $KEYS_VCFG" -force -ea 0
$keys_vcfg = "$env:temp\cs2\$KEYS_VCFG"; $cfg = new-object System.Text.StringBuilder(10000)
if (test-path $keys_vcfg) {
  gc $keys_vcfg |foreach { $l = $_ -split '"'; if ($l.count -eq 5) {
    if ($l[3] -eq '<unbound>') { $k = 'unbind ' + $l[1] + ';' } else {$k = 'bind ' + $l[1] + ' "' + $l[3] + '";'}
    [void]$cfg.AppendLine($k) } }
  if ($cfg.length -gt 0) { ac -Literal "$autoexec" -Value $cfg.ToString() }
}
ac "$autoexec" "// AveYo: $APPNAME settings from $USER_VCFG" -force -ea 0
$user_vcfg = "$env:temp\cs2\$USER_VCFG"; $cfg = new-object System.Text.StringBuilder(10000)
if (test-path $user_vcfg) {
  gc $user_vcfg |foreach { $l = $_ -split '"'; if ($l.count -eq 5) {
    [void]$cfg.AppendLine('' + $l[1] + ' "' + $l[3] + '";') } }
  if ($cfg.length -gt 0) { ac -Literal "$autoexec" -Value $cfg.ToString() }
}
ac "$autoexec" "// $APPNAME settings from $MACH_VCFG" -force -ea 0
$machine_vcfg = "$env:temp\cs2\$MACH_VCFG"; $cfg = new-object System.Text.StringBuilder(10000)
if (test-path $machine_vcfg) {
  gc $machine_vcfg |foreach { $l = $_ -split '"'; if ($l.count -eq 5) {
    [void]$cfg.AppendLine('' + $l[1].Split('$')[0] + ' "' + $l[3] + '";') } }
  if ($cfg.length -gt 0) { ac -Literal "$autoexec" -Value $cfg.ToString() }
}

write-host " ROAMING DATA = $USRLOCAL `n STEAM DATA   = $USRCLOUD `n GAME DATA    = $GAME\cfg " -fore cyan
write-host " CS2 autoexec.cfg generated on Desktop " -fore green
$_PRESS_ENTER