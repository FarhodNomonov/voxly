# Voxly'ni HAQIQIY Windows'da tekshiradi (CI: .github/workflows/ci.yml).
#
#   powershell -File win/tests/windows-sinov.ps1 -Zip <zip> -Vositalar <papka> -Natija <papka>
#
# Arxiv kirillcha nomli papkaga ochiladi: dvigatel shunday yo'lda ham modelni
# topishi kerak. Tekshiriladi: birlik testlari, nutqni tanish (Windows'ning o'z
# ovozi aytgan jumla), ilovaning ochilishi. Ekran rasmi - Natija papkasida.
param(
    [Parameter(Mandatory)][string]$Zip,
    [Parameter(Mandatory)][string]$Vositalar,
    [Parameter(Mandatory)][string]$Natija
)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force $Natija | Out-Null
$Natija = (Resolve-Path $Natija).Path

function Tekshir($nom, $shart) {
    if (-not $shart) { throw "XATO: $nom" }
    Write-Host "OK: $nom"
}

$kirill = -join [char[]](0x410, 0x431, 0x440, 0x43E, 0x440)
$uy = Join-Path $env:TEMP $kirill
Expand-Archive -LiteralPath $Zip -DestinationPath $uy -Force
$ilova = (Get-ChildItem -LiteralPath $uy -Directory | Select-Object -First 1).FullName
Copy-Item (Join-Path $Vositalar '*.exe') $ilova
Set-Location -LiteralPath $ilova

& .\voxly-testlar.exe
Tekshir 'birlik testlari' ($LASTEXITCODE -eq 0)

Add-Type -AssemblyName System.Speech
$format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(16000, 'Sixteen', 'Mono')
$ovoz = New-Object System.Speech.Synthesis.SpeechSynthesizer
$wav = Join-Path $Natija 'nutq.wav'
$ovoz.SetOutputToWaveFile($wav, $format)
$ovoz.Speak('Please open the window and write a short letter to my teacher.')
$ovoz.Dispose()

foreach ($bayroq in @(@(), @('--segmentlar'))) {
    $matn = (& .\rubai-cli.exe $wav --til en @bayroq) -join "`n"
    Write-Host $matn
    Tekshir "nutq tanildi $bayroq" ($LASTEXITCODE -eq 0 -and $matn -match 'window' -and $matn -match 'letter')
}
# O'zbek modeli ham yuklanadi (ovoz inglizcha - matn muhim emas).
$matn = (& .\rubai-cli.exe $wav --til uz) -join "`n"
Tekshir "o'zbek modeli" ($LASTEXITCODE -eq 0 -and $matn -match 'uz\.tzf')

$p = Start-Process .\Voxly.exe -PassThru
Start-Sleep 8
Tekshir 'ilova ochildi' (-not $p.HasExited)
Start-Process .\Voxly.exe   # ikkinchi nusxa birinchisining oynasini ochadi
Start-Sleep 4
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$ekran = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$rasm = New-Object System.Drawing.Bitmap $ekran.Width, $ekran.Height
[System.Drawing.Graphics]::FromImage($rasm).CopyFromScreen($ekran.Location, [System.Drawing.Point]::Empty, $ekran.Size)
$rasm.Save((Join-Path $Natija 'ekran.png'))
$log = Join-Path $env:LOCALAPPDATA 'Voxly\dictation.log'
Copy-Item $log $Natija
Tekshir 'ilova modelni yukladi' ((Get-Content $log -Raw -Encoding UTF8) -match 'en-ru-uk\.tzf')
Tekshir 'ilova yiqilmadi' (-not $p.HasExited)
Stop-Process $p
