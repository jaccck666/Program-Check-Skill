# program-global-checker 自适应安装脚本 (Windows PowerShell)
# 自动解析目标 agent 的 skills 目录并安装。解析优先级（对任意版本自适应）：
#   1) 显式覆盖：-TargetDir 或环境变量 CODEX_SKILLS_DIR / DSH_SKILLS_DIR / CLAUDE_SKILLS_DIR
#   2) 配置文件声明：Codex=config.toml 的 skills 路径；DSH=config.json 的 customSkillDirs
#   3) 探测已存在的候选目录（用户级 + 项目级）：已存在的目录即证明「这个版本正在读它」
#   4) 约定默认值
param(
  [ValidateSet('all','codex','dsh','claude')] [string]$Agent = 'all',
  [string]$TargetDir = '',
  [switch]$Link,
  [switch]$Force,
  [switch]$List
)

$ErrorActionPreference = 'Stop'
$SkillName = 'program-global-checker'
$SrcDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$UserHome = $env:USERPROFILE

function Info { param($m) Write-Host "[info] $m" -ForegroundColor Cyan }
function Ok   { param($m) Write-Host "[ ok ] $m" -ForegroundColor Green }
function Warn { param($m) Write-Host "[warn] $m" -ForegroundColor Yellow }

function First-Existing {
  param([string[]]$Paths)
  foreach ($d in $Paths) { if ($d -and (Test-Path -PathType Container $d)) { return $d } }
  return $null
}

function Get-ProjectRoot {
  $d = (Get-Location).Path
  while ($d) {
    if (Test-Path -PathType Container (Join-Path $d '.git')) { return $d }
    $parent = Split-Path -Parent $d
    if (-not $parent -or $parent -eq $d) { break }
    $d = $parent
  }
  return $null
}

function Cfg-SkillsPath {
  param([string[]]$Files)
  foreach ($f in $Files) {
    if (Test-Path -PathType Leaf $f) {
      $line = Select-String -Path $f -Pattern 'skills.*(path|dir)\s*=' | Select-Object -First 1
      if ($line) {
        $eq = $line.Line.IndexOf('=')
        if ($eq -ge 0) {
          $rhs = $line.Line.Substring($eq + 1)
          $hash = $rhs.IndexOf('#')
          if ($hash -ge 0) { $rhs = $rhs.Substring(0, $hash) }
          $p = $rhs.Trim().Trim([char]34, [char]39)
          if ($p) { return $p.Replace('~/', "$UserHome/") }
        }
      }
    }
  }
  return $null
}

function Dsh-CustomDirs {
  $dshHome = if ($env:DSH_HOME) { $env:DSH_HOME } else { "$UserHome\.dsh" }
  $cfg = Join-Path $dshHome 'config.json'
  if (Test-Path -PathType Leaf $cfg) {
    try {
      $j = Get-Content -Raw $cfg | ConvertFrom-Json
      if ($j.customSkillDirs) {
        foreach ($d in @($j.customSkillDirs)) { if ($d) { return $d } }
      }
    } catch { }
  }
  return $null
}

function Codex-Dir {
  if ($env:CODEX_SKILLS_DIR) { return $env:CODEX_SKILLS_DIR }
  $p = Cfg-SkillsPath "$UserHome\.codex\config.toml", "$env:APPDATA\codex\config.toml"
  if ($p) { return $p }
  $pr = Get-ProjectRoot
  $cands = @("$UserHome\.codex\skills", "$env:APPDATA\codex\skills", "$env:LOCALAPPDATA\codex\skills", "$UserHome\.agents\skills")
  if ($pr) { $cands += "$pr\.codex\skills" }
  $p = First-Existing $cands
  if ($p) { return $p }
  return "$UserHome\.codex\skills"
}
function Dsh-Dir {
  if ($env:DSH_SKILLS_DIR) { return $env:DSH_SKILLS_DIR }
  $dshHome = if ($env:DSH_HOME) { $env:DSH_HOME } else { "$UserHome\.dsh" }
  $p = Dsh-CustomDirs
  if ($p) { return $p }
  $pr = Get-ProjectRoot
  $cands = @("$dshHome\skills", "$UserHome\.dsh\skills", "$UserHome\.agents\skills")
  if ($pr) { $cands += "$pr\.agents\skills"; $cands += "$pr\.dsh\skills" }
  $p = First-Existing $cands
  if ($p) { return $p }
  return "$UserHome\.agents\skills"
}
function Claude-Dir {
  if ($env:CLAUDE_SKILLS_DIR) { return $env:CLAUDE_SKILLS_DIR }
  $pr = Get-ProjectRoot
  $cands = @("$UserHome\.claude\skills")
  if ($pr) { $cands += "$pr\.claude\skills" }
  $p = First-Existing $cands
  if ($p) { return $p }
  return "$UserHome\.claude\skills"
}

function Codex-Present  { (Get-Command codex -ErrorAction SilentlyContinue) -or (Test-Path "$UserHome\.codex") }
function Dsh-Present     { (Get-Command dsh -ErrorAction SilentlyContinue) -or (Test-Path "$UserHome\.agents") -or (Test-Path "$UserHome\.dsh") -or [bool]$env:DSH_HOME }
function Claude-Present  { (Get-Command claude -ErrorAction SilentlyContinue) -or (Test-Path "$UserHome\.claude") }

function Codex-Version { $c = Get-Command codex -ErrorAction SilentlyContinue; if ($c) { & codex --version 2>$null } }

function Install-To {
  param([string]$Root)
  $dest = Join-Path $Root $SkillName
  if ((Test-Path $dest) -and -not $Force) { Warn "已存在，跳过（-Force 覆盖）: $dest"; return }
  if (Test-Path $dest) { Remove-Item -Recurse -Force $dest }
  if ($Link) {
    try {
      New-Item -ItemType SymbolicLink -Path $dest -Target $SrcDir | Out-Null
      Ok "已链接: $dest -> $SrcDir"
    } catch {
      Warn "符号链接失败（可能需要开发者模式/管理员权限），回退为复制。"
      Copy-Bundle $dest
    }
  } else {
    Copy-Bundle $dest
  }
}

function Copy-Bundle {
  param([string]$dest)
  New-Item -ItemType Directory -Path $dest -Force | Out-Null
  foreach ($item in @('SKILL.md','references','templates','examples','LICENSE','README.md')) {
    Copy-Item -Recurse -Force (Join-Path $SrcDir $item) $dest
  }
  Ok "已复制: $dest"
}

$targets = @()
if ($TargetDir) { $targets = @($TargetDir) }
else {
  switch ($Agent) {
    'all' {
      if (Codex-Present)  { $targets += Codex-Dir }
      if (Dsh-Present)    { $targets += Dsh-Dir }
      if (Claude-Present) { $targets += Claude-Dir }
    }
    'codex'  { $targets = @(Codex-Dir) }
    'dsh'    { $targets = @(Dsh-Dir) }
    'claude' { $targets = @(Claude-Dir) }
  }
}

if ($targets.Count -eq 0) {
  Warn '未检测到任何 agent（codex / dsh / claude）。可用 -TargetDir <path> 手动指定，或用环境变量 CODEX_SKILLS_DIR 等覆盖。'
  exit 1
}

if ($List) {
  Info '探测结果（不安装）：'
  foreach ($t in $targets) { Write-Host "  - $t" }
  $v = Codex-Version
  if ($v) { Info "codex 版本: $v" }
  exit 0
}

foreach ($t in $targets) { Install-To $t }
$v = Codex-Version
if ($v) { Info "已检测到 codex: $v" }
Info '完成。若某平台未识别该 skill，请确认其实际 skills 目录并用 -TargetDir 重装。'
