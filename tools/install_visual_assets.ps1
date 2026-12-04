$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$CharacterRoot = Join-Path $ProjectRoot "assets/characters"
$EnvironmentRoot = Join-Path $ProjectRoot "assets/environment"
New-Item -ItemType Directory -Force -Path $CharacterRoot, $EnvironmentRoot | Out-Null

function Get-RawUrl([string]$Path) {
    $escaped = ($Path -split "/" | ForEach-Object { [uri]::EscapeDataString($_) }) -join "/"
    return "https://raw.githubusercontent.com/NafisRayan/Animate-Rigged-Humanoid-No-Blender/main/$escaped"
}
function Save-RemoteFile([string]$Url, [string]$Destination) {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Destination) | Out-Null
    if (-not (Test-Path $Destination)) {
        Write-Host "Downloading $Destination"
        Invoke-WebRequest -Uri $Url -OutFile $Destination
    }
}
function Install-Character([string]$Gender, [string[]]$Names) {
    $sourceRoot = "Universal Base Characters[Standard]/Universal Base Characters[Standard]/Base Characters/Godot - UE"
    $destinationRoot = Join-Path $CharacterRoot $Gender
    foreach ($name in $Names) {
        $sourceName = $name.Replace("_png.png", ".png")
        $source = "$sourceRoot/$sourceName"
        $destination = Join-Path $destinationRoot $name
        Save-RemoteFile (Get-RawUrl $source) $destination
    }
    $licensePath = "Universal Base Characters[Standard]/Universal Base Characters[Standard]/License_Standard.txt"
    Save-RemoteFile (Get-RawUrl $licensePath) (Join-Path $CharacterRoot "QUATERNIUS-LICENSE.txt")
}
Install-Character "player" @(
    "Superhero_Male_FullBody.gltf", "Superhero_Male_FullBody.bin",
    "T_Hair_1_Normal_png.png", "T_Hair_1_BaseColor.png",
    "T_Eye_Normal_png.png", "T_Eye_Brown.png",
    "T_Superhero_Male_Normal.png", "T_Superhero_Male_Dark.png",
    "T_Superhero_Male_Roughness.png"
)
Install-Character "amina" @(
    "Superhero_Female_FullBody.gltf", "Superhero_Female_FullBody.bin",
    "T_Hair_2_Normal.png", "T_Hair_2_BaseColor.png",
    "T_Eye_Normal_png.png", "T_Eye_Brown.png",
    "T_Superhero_Female_Normal.png", "T_Superhero_Female_Dark_BaseColor.png",
    "T_Superhero_Female_Roughness.png"
)

function Install-PolyHavenModel([string]$AssetId) {
    $destinationRoot = Join-Path $EnvironmentRoot $AssetId
    $finalModel = Join-Path $destinationRoot "$AssetId.gltf"
    if (Test-Path $finalModel) { return }
    Write-Host "Resolving Poly Haven asset: $AssetId"
    $files = Invoke-RestMethod "https://api.polyhaven.com/files/$AssetId"
    $gltf = $files.gltf
    $download = $gltf.'2k'
    if ($null -eq $download) { $download = $gltf.'1k' }
    if ($null -eq $download -or [string]::IsNullOrWhiteSpace($download.url)) {
        throw "No downloadable glTF package found for $AssetId"
    }
    $zipPath = Join-Path $env:TEMP "$AssetId-assets.zip"
    $extractPath = Join-Path $env:TEMP "$AssetId-assets"
    Invoke-WebRequest -Uri $download.url -OutFile $zipPath
    if (Test-Path $extractPath) { Remove-Item $extractPath -Recurse -Force }
    Expand-Archive -Path $zipPath -DestinationPath $extractPath -Force
    $model = Get-ChildItem $extractPath -Recurse -File -Filter "*.gltf" | Select-Object -First 1
    if ($null -eq $model) { throw "The Poly Haven archive for $AssetId did not contain a glTF model" }
    New-Item -ItemType Directory -Force -Path $destinationRoot | Out-Null
    Copy-Item -Path (Join-Path $model.DirectoryName "*") -Destination $destinationRoot -Recurse -Force
    $copiedModel = Join-Path $destinationRoot $model.Name
    if ($copiedModel -ne $finalModel) { Move-Item -Path $copiedModel -Destination $finalModel -Force }
    Remove-Item $zipPath -Force
    Remove-Item $extractPath -Recurse -Force
}
Install-PolyHavenModel "tree_small_02"
Install-PolyHavenModel "boulder_01"

Write-Host ""
Write-Host "Visual assets installed. Open the project in Godot and allow the import scan to finish."
