# Original Wayfarer narration, rendered offline with installed Windows voices.
# No voice model, engine or third-party recording is redistributed.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Speech
$taskRoot=Split-Path -Parent $PSScriptRoot
$taskData=Get-Content -LiteralPath (Join-Path $taskRoot 'data/opening.json') -Raw | ConvertFrom-Json -AsHashtable
foreach ($locale in @('en','zh_CN')) {
 $taskMessages=Get-Content -LiteralPath (Join-Path $taskRoot "data/locales/$locale.json") -Raw | ConvertFrom-Json -AsHashtable
 foreach ($cue in $taskData.cues) {
  $synth=New-Object System.Speech.Synthesis.SpeechSynthesizer
  $synth.SelectVoice($(if ($locale -eq 'en') { 'Microsoft Zira Desktop' } else { 'Microsoft Huihui Desktop' }))
  $synth.Rate=$(if ($cue.id -eq 'whisper' -or $cue.id -eq 'queen') { -2 } else { 0 })
  if ($cue.id -eq 'night' -and $locale -eq 'zh_CN') { $synth.Rate=2 }
  $synth.Volume=$(if ($cue.id -eq 'whisper') { 65 } else { 100 })
  $synth.SetOutputToWaveFile((Join-Path $taskRoot "assets/audio/cinematic/$($cue.id)-$locale.wav"))
  $synth.Speak([string]$taskMessages[$cue.key])
  $synth.Dispose()
 }
}
Write-Host 'Rendered EN/zh original narration with installed offline speech voices.'


