[CmdletBinding()]
param(
    # Resolved below rather than in the default value: $PSScriptRoot is still
    # empty while a param block is evaluated under Windows PowerShell.
    [string]$Root
)

if (-not $Root) {
    $Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$issues = [System.Collections.Generic.List[string]]::new()

# The settings manifests are hand-maintained lists beside code that already
# knows the answer: kBackedUpPrefs names the keys a backup carries and the kind
# each side speaks, and kSettingsProviders names the controllers a window
# rebuilds when values change underneath it. Both drift the moment a surface
# adds a pref. This gate re-derives the truth from the call sites and fails on
# the difference, so a new setting is only finished once both manifests know
# it.
$appLib = Join-Path $Root "apps/pure_live/lib"
$packagesRoot = Join-Path $Root "packages"
$backupFile = Join-Path $appLib "features/backup/document/backup_settings.dart"
$refreshFile = Join-Path $appLib "app/providers/settings/refresh/settings_refresh.dart"

foreach ($required in @($appLib, $backupFile, $refreshFile)) {
    if (-not (Test-Path $required)) {
        throw "Required path not found: $required"
    }
}

# StoragePrefs is the app layer's facade; a package that reads it directly
# owns keys no settings page can be held accountable for, so the packages are
# scanned too and any call site there is reported.
$dartFiles = @(Get-ChildItem -Path $appLib -Recurse -File -Filter "*.dart" |
    Where-Object { -not $_.Name.EndsWith(".g.dart") })
if (Test-Path $packagesRoot) {
    $dartFiles += @(Get-ChildItem -Path $packagesRoot -Recurse -File -Filter "*.dart" |
        Where-Object { -not $_.Name.EndsWith(".g.dart") -and $_.FullName -notmatch "\\live_storage\\" })
}

# riverpod_generator writes the provider itself into the library's `.g.dart`
# part and leaves the `@Riverpod` annotation and the controller in the
# hand-written file. The key scan stays on the hand-written files (generated
# code reads no pref); the provider scans below read the parts, so a generated
# provider is neither stale nor unprobed.
$generatedFiles = @(Get-ChildItem -Path $appLib -Recurse -File -Filter "*.g.dart")
if (Test-Path $packagesRoot) {
    $generatedFiles += @(Get-ChildItem -Path $packagesRoot -Recurse -File -Filter "*.g.dart" |
        Where-Object { $_.FullName -notmatch "\\live_storage\\" })
}

$kindOf = {
    param($method)
    switch ($method) {
        "getString" { "string" }
        "setString" { "string" }
        "getBool" { "boolean" }
        "setBool" { "boolean" }
        "getInt" { "integer" }
        "setInt" { "integer" }
        "getDouble" { "floating" }
        "setDouble" { "floating" }
        "getStringList" { "stringList" }
        "setStringList" { "stringList" }
        default { "any" }
    }
}

# The body of a controller class: from its declaration — `final class`,
# `base class` or the bare `class`, each at a line's start and matched to the
# whole name — to the next top-level declaration or the end of the text.
$classBodyOf = {
    param($text, $class)
    $start = -1
    foreach ($anchor in @("final class $class", "base class $class", "sealed class $class", "class $class")) {
        $at = $text.IndexOf("`n$anchor")
        if ($at -lt 0) {
            continue
        }
        $after = $at + 1 + $anchor.Length
        if ($after -lt $text.Length -and $text[$after] -match '\w') {
            continue
        }
        $start = $at + 1
        break
    }
    if ($start -lt 0) {
        return $null
    }
    $end = $text.Length
    foreach ($marker in @("`nfinal class ", "`nbase class ", "`nsealed class ", "`nabstract class ", "`nclass ", "`nenum ", "`nmixin ", "`ntypedef ")) {
        $next = $text.IndexOf($marker, $start + 1)
        if ($next -ge 0 -and $next -lt $end) {
            $end = $next
        }
    }
    return $text.Substring($start, $end - $start)
}

$methodNames = "getString|setString|getBool|setBool|getInt|setInt|getDouble|setDouble|getStringList|setStringList|getAnyPref|setAnyPref|remove|containsKey"
$callRe = "\bStoragePrefs\s*\.\s*($methodNames)\s*\(\s*('[^']+'|[A-Za-z_]\w*|[^,\r\n)]+)"
$constRe = "\b(?:static\s+)?const\s+(?:String\s+)?(\w+)\s*=\s*'([a-zA-Z0-9_.]+)'"
# A file-local helper that takes the key as a parameter (`String?
# _storedString(String key)`) hides its keys from the direct scan; the values
# handed to it are collected instead, under the kind its own body speaks.
$helperRe = "(?m)^\s*(?:[\w<>?,\s]+\s+)?(_?\w+)\s*\(\s*String\s+(key|pref|prefsName)\b"

# A constant imported from another file resolves through the global map, and
# only while its name is unambiguous there. Provider names come from the same
# whole-tree pass, so a listed controller that was renamed reads as stale.
$providerFiles = @{}
$constValues = @{}
foreach ($file in $dartFiles) {
    $text = Get-Content -Raw $file.FullName
    foreach ($match in [regex]::Matches($text, $constRe)) {
        $name = $match.Groups[1].Value
        if (-not $constValues.ContainsKey($name)) {
            $constValues[$name] = [System.Collections.Generic.HashSet[string]]::new()
        }
        [void]$constValues[$name].Add($match.Groups[2].Value)
    }
    foreach ($match in [regex]::Matches($text, "final\s+(\w+Provider)\s*=")) {
        $providerFiles[$match.Groups[1].Value] = $file.FullName.Substring($Root.Length + 1).Replace("\", "/")
    }
    # The typed family shape puts the name on its own line between the type
    # and the assignment; the `final`-anchored scan above reads only the type
    # and the provider drops out of the map, surfacing as a stale entry.
    foreach ($match in [regex]::Matches($text, "(?m)^\s*(\w+Provider)\s*=\s*$")) {
        $providerFiles[$match.Groups[1].Value] = $file.FullName.Substring($Root.Length + 1).Replace("\", "/")
    }
}

# The generated providers, one part per annotated library: `final fooProvider
# = FooProvider._();` is the declaration the stale check looks for.
foreach ($file in $generatedFiles) {
    $text = Get-Content -Raw $file.FullName
    $relative = $file.FullName.Substring($Root.Length + 1).Replace("\", "/")
    foreach ($match in [regex]::Matches($text, "final\s+(\w+Provider)\s*=")) {
        $providerFiles[$match.Groups[1].Value] = $relative
    }
}
$globalConsts = @{}
foreach ($entry in $constValues.GetEnumerator()) {
    if (@($entry.Value).Count -eq 1) {
        $globalConsts[$entry.Key] = @($entry.Value)[0]
    }
}

# A helper that takes the key as a parameter and speaks to the facade may
# live in a file of its own (the music settings' shared read/write plumbing).
# Its call sites still name the keys, so the helpers are collected across the
# tree first. Only a helper whose name is unique in the tree, whose body has
# one prefix and kind, and whose call site imports its file is followed: a
# terse name such as `_int` means something else in the next package, and a
# call to that one must not be read as a pref read.
$helperDefs = @{}
foreach ($file in $dartFiles) {
    $text = Get-Content -Raw $file.FullName
    if ($text -notmatch "StoragePrefs") {
        continue
    }
    $relative = $file.FullName.Substring($Root.Length + 1).Replace("\", "/")
    foreach ($helperMatch in [regex]::Matches($text, $helperRe)) {
        $name = $helperMatch.Groups[1].Value
        $param = $helperMatch.Groups[2].Value
        $body = $text.Substring($helperMatch.Index, [Math]::Min(900, $text.Length - $helperMatch.Index))
        $bodyEnd = $body.IndexOf("`n}")
        if ($bodyEnd -ge 0) {
            $body = $body.Substring(0, $bodyEnd)
        }
        if ($body -notmatch "StoragePrefs\s*\.\s*($methodNames)\s*\(\s*[^)\r\n]*\b$param\b") {
            continue
        }
        $prefix = ""
        $prefixMatch = [regex]::Match($body, "'([a-zA-Z0-9_.]*)\`$")
        if ($prefixMatch.Success) {
            $prefix = $prefixMatch.Groups[1].Value
        }
        if (-not $helperDefs.ContainsKey($name)) {
            $helperDefs[$name] = @{
                Files = [System.Collections.Generic.HashSet[string]]::new()
                Defs = [System.Collections.Generic.HashSet[string]]::new()
                Path = $relative
            }
        }
        [void]$helperDefs[$name].Files.Add($file.FullName)
        [void]$helperDefs[$name].Defs.Add("$prefix|$(& $kindOf $Matches[1])")
        $helperDefs[$name].Path = $relative
    }
}
$globalHelpers = @{}
foreach ($entry in $helperDefs.GetEnumerator()) {
    if ($entry.Value.Files.Count -eq 1 -and $entry.Value.Defs.Count -eq 1) {
        $prefix, $kind = @($entry.Value.Defs)[0] -split '\|', 2
        $import = $entry.Value.Path -replace '^.*?/lib/', ''
        $globalHelpers[$entry.Key] = @{ Prefix = $prefix; Kind = $kind; Import = $import }
    }
}

$observedKinds = @{}
$observedSites = @{}
$dynamicSites = [System.Collections.Generic.List[string]]::new()
$packagePrefSites = [System.Collections.Generic.List[string]]::new()
$prefsProviders = @{}
# The key templates a call site interpolates (`'playback.${module.name}…'`),
# collected so a registered template can be held to the tree.
$interpolatedKeys = [System.Collections.Generic.HashSet[string]]::new()

function Add-Observation {
    param($key, $kind, $site)
    if (-not $script:observedKinds.ContainsKey($key)) {
        $script:observedKinds[$key] = [System.Collections.Generic.HashSet[string]]::new()
        $script:observedSites[$key] = [System.Collections.Generic.List[string]]::new()
    }
    [void]$script:observedKinds[$key].Add($kind)
    $script:observedSites[$key].Add($site)
}

foreach ($file in $dartFiles) {
    $text = Get-Content -Raw $file.FullName
    foreach ($match in [regex]::Matches($text, '\x27([a-zA-Z0-9_.]*\$\{[A-Za-z_][\w.]*\}[a-zA-Z0-9_.]*)\x27')) {
        [void]$interpolatedKeys.Add($match.Groups[1].Value)
    }
    $callsHelper = $false
    foreach ($entry in $globalHelpers.GetEnumerator()) {
        if ($text -match [regex]::Escape($entry.Value.Import) -and $text -match "\b$([regex]::Escape($entry.Key))\s*\(") {
            $callsHelper = $true
            break
        }
    }
    if ($text -notmatch "StoragePrefs" -and -not $callsHelper) {
        continue
    }
    $relative = $file.FullName.Substring($Root.Length + 1).Replace("\", "/")

    # Constants in declaration order: a file reuses a name such as `prefsKey`
    # for several classes, and a call site takes the value declared above it.
    $helperParams = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($helperMatch in [regex]::Matches($text, $helperRe)) {
        [void]$helperParams.Add($helperMatch.Groups[2].Value)
    }
    $fileConsts = [System.Collections.Generic.List[System.Object]]::new()
    foreach ($match in [regex]::Matches($text, $constRe)) {
        $fileConsts.Add(@{ Pos = $match.Index; Name = $match.Groups[1].Value; Value = $match.Groups[2].Value })
    }


    foreach ($match in [regex]::Matches($text, $callRe)) {
        $method = $match.Groups[1].Value
        $argument = $match.Groups[2].Value.Trim()
        $key = $null
        if ($argument.StartsWith("'")) {
            $key = $argument.Trim("'")
        } elseif ($argument -match "^[A-Za-z_]\w*$") {
            $resolved = $null
            foreach ($candidate in $fileConsts) {
                if ($candidate.Name -eq $argument -and $candidate.Pos -le $match.Index) {
                    $resolved = $candidate
                }
            }
            if ($resolved) {
                $key = $resolved.Value
            } elseif ($helperParams.Contains($argument)) {
                # This file's own helper takes the key as a parameter; its call
                # sites are collected by the helper pass below. Another file's
                # const of the same name must not answer for it.
            } elseif ($argument -notmatch '^(?i:key|pref|prefsName)$' -and $argument -match '(?i)(key|pref)$' -and $globalConsts.ContainsKey($argument)) {
                # Only a name that says it is a key (Key/Pref) may borrow another file's
                # constant; a loop variable called `key` must not.
                $key = $globalConsts[$argument]
            }
        }
        if (-not $key) {
            # A computed key: a per-document name, or a key that arrives from
            # further away than a constant. Those must be listed in the
            # manifest by hand, so they are printed for review, not failed on.
            $dynamicSites.Add("$relative : StoragePrefs.$method($argument)")
            continue
        }
        if ($key -match '\$') {
            # A key a helper composes from a prefix ('danmaku.style.$key'):
            # the helper pass below names the family's real keys; this literal
            # is only its tail.
            continue
        }
        if ($relative.StartsWith("packages/")) {
            $packagePrefSites.Add("$relative uses the key '$key'")
        }
        Add-Observation $key (& $kindOf $method) "$relative`:$method"
    }

    # A helper that takes the key as a parameter hides it from the direct
    # scan: the values handed to it are collected instead, under the kind the
    # helper's own body speaks to the facade.
    foreach ($match in [regex]::Matches($text, $helperRe)) {
        $helper = $match.Groups[1].Value
        $param = $match.Groups[2].Value
        $body = $text.Substring($match.Index, [Math]::Min(700, $text.Length - $match.Index))
        $bodyEnd = $body.IndexOf("`n}")
        if ($bodyEnd -ge 0) {
            $body = $body.Substring(0, $bodyEnd)
        }
        $bodyKind = "any"
        # Only a call that hands the parameter to the facade makes this
        # helper's arguments pref keys; a helper reading a JSON field of that
        # name ('value(String key) => json[key]') takes a field, not a pref.
        if ($body -match "StoragePrefs\s*\.\s*($methodNames)\s*\(\s*[^)\r\n]*\b$param\b") {
            $bodyKind = & $kindOf $Matches[1]
        }
        # A helper whose body never speaks to the facade takes plain strings
        # (a JSON field name, a cache slot): its arguments are not prefs.
        if ($bodyKind -eq "any") {
            continue
        }
        # A helper may build its key from a literal prefix and the parameter
        # ('danmaku.style.$key'): the family's real keys are that prefix plus
        # each argument, so one helper can own a whole block of the manifest.
        $prefix = ""
        $prefixMatch = [regex]::Match($body, "'([a-zA-Z0-9_.]*)\`$")
        if ($prefixMatch.Success) {
            $prefix = $prefixMatch.Groups[1].Value
        }
        foreach ($call in [regex]::Matches($text, "\b$helper\s*\(\s*('[^']+'|[A-Za-z_]\w*)")) {
            $key = $null
            $argument = $call.Groups[1].Value
            if ($argument.StartsWith("'")) {
                $key = $argument.Trim("'")
            } elseif ($argument -notmatch '^(?i:key|pref|prefsName)$' -and $argument -match '(?i)(key|pref)$' -and $globalConsts.ContainsKey($argument)) {
                $key = $globalConsts[$argument]
            } else {
                foreach ($candidate in $fileConsts) {
                    if ($candidate.Name -eq $argument -and $candidate.Pos -le $call.Index) {
                        $key = $candidate.Value
                    }
                }
            }
            if ($key) {
                Add-Observation ($prefix + $key) $bodyKind "$relative`:$helper"
            }
        }
    }

    # Helpers defined in another file hide their keys the same way; the
    # arguments handed to them here are what names the prefs, and only a file
    # that imports the helper's file is speaking about that helper.
    $localHelpers = [System.Collections.Generic.HashSet[string]]::new()
    foreach ($helperMatch in [regex]::Matches($text, $helperRe)) {
        [void]$localHelpers.Add($helperMatch.Groups[1].Value)
    }
    foreach ($name in $globalHelpers.Keys) {
        if ($localHelpers.Contains($name)) {
            continue
        }
        $helper = $globalHelpers[$name]
        if ($text -notmatch [regex]::Escape($helper.Import)) {
            continue
        }
        foreach ($call in [regex]::Matches($text, "\b$([regex]::Escape($name))\s*\(\s*('[^']+'|[A-Za-z_]\w*)")) {
            $argument = $call.Groups[1].Value
            $key = $null
            if ($argument.StartsWith("'")) {
                $key = $argument.Trim("'")
            } elseif ($globalConsts.ContainsKey($argument)) {
                $key = $globalConsts[$argument]
            } else {
                foreach ($candidate in $fileConsts) {
                    if ($candidate.Name -eq $argument -and $candidate.Pos -le $call.Index) {
                        $key = $candidate.Value
                    }
                }
            }
            if ($key) {
                Add-Observation ($helper.Prefix + $key) $helper.Kind "$relative`:$name"
            }
        }
    }

    # A controller body that names StoragePrefs owns settings, whatever else it
    # caches, so a change underneath it has to rebuild it.
    foreach ($match in [regex]::Matches($text, "final\s+(\w+Provider)\s*=\s*(?:Async)?NotifierProvider\s*<\s*(\w+)\s*,")) {
        $class = $match.Groups[2].Value
        # A controller body may be sealed (`final class`) or open (`base class`);
        # missing either half leaves that controller's reads unprobed.
        $start = $text.IndexOf("final class $class")
        if ($start -lt 0) {
            $start = $text.IndexOf("base class $class")
        }
        if ($start -lt 0) {
            continue
        }
        $finalNext = $text.IndexOf("`nfinal class ", $start + 1)
        $baseNext = $text.IndexOf("`nbase class ", $start + 1)
        $next = switch ($true) {
            ($finalNext -lt 0) { $baseNext; break }
            ($baseNext -lt 0) { $finalNext; break }
            default { [Math]::Min($finalNext, $baseNext) }
        }
        $length = $(if ($next -lt 0) { $text.Length - $start } else { $next - $start })
        $bodyText = $text.Substring($start, $length)
        $readsPrefs = $bodyText -match "StoragePrefs"
        if (-not $readsPrefs) {
            foreach ($name in $globalHelpers.Keys) {
                if ($text -match [regex]::Escape($globalHelpers[$name].Import) -and $bodyText -match "\b$([regex]::Escape($name))\s*\(") {
                    $readsPrefs = $true
                    break
                }
            }
        }
        if ($readsPrefs) {
            $prefsProviders[$match.Groups[1].Value] = $relative
        }
    }
}

# A generated provider's controller is the class the part names between the
# angle brackets (`extends $NotifierProvider<FooController, State>`); its body
# is in the part's own library (foo.g.dart is a part of foo.dart), and a body
# that names StoragePrefs owns settings like any hand-written controller's.
# The segment read for one declaration runs to the next, so a functional
# provider's part — no NotifierProvider in its segment — is skipped.
foreach ($file in $generatedFiles) {
    $text = Get-Content -Raw $file.FullName
    $declarations = [regex]::Matches($text, "final\s+(\w+Provider)\s*=")
    if ($declarations.Count -eq 0) {
        continue
    }
    $sourcePath = $file.FullName -replace '\.g\.dart$', '.dart'
    if (-not (Test-Path $sourcePath)) {
        continue
    }
    $source = Get-Content -Raw $sourcePath
    $relative = $sourcePath.Substring($Root.Length + 1).Replace("\", "/")
    for ($d = 0; $d -lt $declarations.Count; $d++) {
        $end = $(if ($d + 1 -lt $declarations.Count) { $declarations[$d + 1].Index } else { $text.Length })
        $segment = $text.Substring($declarations[$d].Index, $end - $declarations[$d].Index)
        $notifier = [regex]::Match($segment, 'extends\s+\$(?:Async)?NotifierProvider\s*<\s*(\w+)\s*,')
        if (-not $notifier.Success) {
            continue
        }
        $bodyText = & $classBodyOf $source $notifier.Groups[1].Value
        if (-not $bodyText) {
            continue
        }
        $readsPrefs = $bodyText -match "StoragePrefs"
        if (-not $readsPrefs) {
            foreach ($name in $globalHelpers.Keys) {
                if ($source -match [regex]::Escape($globalHelpers[$name].Import) -and $bodyText -match "\b$([regex]::Escape($name))\s*\(") {
                    $readsPrefs = $true
                    break
                }
            }
        }
        if ($readsPrefs) {
            $prefsProviders[$declarations[$d].Groups[1].Value] = $relative
        }
    }
}

# The backup manifest: key plus the kind capture and restore speak.
$backupKinds = @{}
foreach ($match in [regex]::Matches((Get-Content -Raw $backupFile), "\('([a-zA-Z0-9_.]+)',\s*BackupPrefKind\.(\w+)\)")) {
    $backupKinds[$match.Groups[1].Value] = $match.Groups[2].Value
}

# Keys that stay out of the document on purpose, each with the reason the gate
# would otherwise print. A new entry here needs a sentence, not just a name.
$unbackedAllowed = @{
    "recorder.saveDir" = "a legacy value recorder.dir was upgraded from, read only as a fallback and never written; the live choice travels as recorder.dir."
    "background.glass" = "an older build's single on/off glass bool, read once when no background.glassMode is stored and never written; the live choice travels as background.glassMode."
    "background.glassFill" = "an older build's name for the glass surface fill, read once when background.glassSurface is absent and never written; the live value travels as background.glassSurface."
    "background.stills" = "the clip-to-still map points at pictures this machine rendered; another machine has neither the clips nor the stills."
    "music.lyrics.cache" = "a fetched-lyric cache: another machine asks the source again instead of carrying this one's answers."
    "music.playback.positions" = "where each song was paused — run-time progress, not a preference; the queue itself travels as music.queue."
    "music.downloads" = "the download queue's tasks point at files that exist on this machine only."
    "vod.downloads" = "the video download queue's tasks point at files that exist on this machine only."
    "hongguo.downloads" = "the station's download queue tasks point at files that exist on this machine only."
    "wallpaper.downloads" = "the wallpaper download queue's tasks point at files that exist on this machine only."
    "fonts.google.downloaded" = "the cloud fonts this machine fetched; another machine downloads the ones its own theme asks for."
    "hongguo.account.credentials" = "a sign-in cookie stored in the prefs store; a backup document must not carry it. Moving it into the secret vault is a separate change."
    "hongguo.device.identity" = "the official client's device fingerprint; restoring it would clone another device's identity."
    "music.sync.authCode" = "the client half of the sync pair's shared secret; the two machines exchange it when they pair."
    "music.sync.server.authCode" = "the server half of the same secret, kept out for the same reason."
    "music.sync.keyInfo" = "key material for the sync cipher; a backup of it would be a backup of the pair's secrets."
    "music.sync.server.devices" = "the paired machines' keys, which only they may hold."
    "backup.webdav.auto.lastSuccess" = "the scheduled WebDAV backup's own run record of this device — when it last uploaded; another machine's schedule starts fresh."
    "backup.webdav.auto.lastAttempt" = "the run record's last attempt, the backoff's anchor; device-local like lastSuccess."
    "backup.webdav.auto.failures" = "the run record's consecutive failures; device-local like lastSuccess."
    "backup.webdav.auto.lastTarget" = "the run record's target fingerprint of the last success; device-local like lastSuccess."
    "vod.app.accessKey" = "the bilibili app sign-in's token; a backup document must not carry it, like the hongguo sign-in cookie."
    "vod.app.deviceId" = "the app client's device id; restoring it would clone another device's identity."
    "vod.app.mid" = "the signed-in account's id, which means nothing without the token kept out above."
    "m.player.backend" = "a pre-sandbox scoped copy the player backend retires on its next write; the live, backed-up value travels as the bare player.backend key."
    "huya.downloads" = "the download queue's tasks point at files that exist on this machine only."
    "bilimusic.downloads.v1" = "the download queue's tasks point at files that exist on this machine only."
    "danmaku.chatAvatars" = "a retired key the boot sweep deletes from older installs; nothing reads it any more."
    "danmaku.giftValueInYuan" = "a retired key the boot sweep deletes from older installs; nothing reads it any more."
    "room.orientation" = "a retired key the boot sweep deletes from older installs; nothing reads it any more."
}

foreach ($key in ($observedKinds.Keys | Sort-Object)) {
    if (-not $backupKinds.ContainsKey($key)) {
        if ($unbackedAllowed.ContainsKey($key)) {
            continue
        }
        $sites = ($observedSites[$key] | Select-Object -First 2) -join ", "
        $issues.Add("Unbacked pref '$key' (call sites: $sites) is missing from kBackedUpPrefs, so a backup loses it and a restore cannot bring it back.")
        continue
    }
    $declared = $backupKinds[$key]
    $seen = @($observedKinds[$key] | Where-Object { $_ -ne "any" })
    if ($seen.Count -gt 0 -and -not ($seen -contains $declared)) {
        $issues.Add("Wrong backup kind for '$key': kBackedUpPrefs declares BackupPrefKind.$declared while the call sites speak $(($seen | Sort-Object) -join '/'); capture finds no value and the key never restores.")
    }
}

# Keys a call site composes from a template the text scan cannot follow — a
# getter's interpolation, `'playback.${module.name}.controlsAutoHide'` — are
# listed in kBackedUpPrefs by hand, one entry per value the template's
# variable takes. A template names its literal frame with its variable as a
# `*`, and carries the reason the gate would otherwise print as a stale
# entry; it holds only while some call site still spells it.
$computedTemplates = @{
    "playback.*.controlsAutoHide" = "module_playback_settings.dart spells it from the PlayerModule it is built with; the six modules' keys are listed by hand."
    "playback.*.volume" = "the same controller's volume key, the same spelling."
}

$computedTemplateOf = {
    param($key)
    foreach ($template in $computedTemplates.Keys) {
        $pattern = '^' + (($template.Split([char]'*') | ForEach-Object { [regex]::Escape($_) }) -join '[^.]+') + '$'
        if ($key -match $pattern) {
            return $template
        }
    }
    return $null
}

foreach ($template in ($computedTemplates.Keys | Sort-Object)) {
    $pattern = '^' + (($template.Split([char]'*') | ForEach-Object { [regex]::Escape($_) }) -join '\$\{[\w.]+\}') + '$'
    $spelled = $false
    foreach ($literal in $interpolatedKeys) {
        if ($literal -match $pattern) {
            $spelled = $true
            break
        }
    }
    if (-not $spelled) {
        $issues.Add("Computed template '$template' matches no interpolated key in the tree; drop it or point it at the call site that spells the keys now.")
    }
}

foreach ($key in ($backupKinds.Keys | Sort-Object)) {
    if ($observedKinds.ContainsKey($key)) {
        continue
    }
    if (& $computedTemplateOf $key) {
        continue
    }
    $issues.Add("Stale backup entry '$key': no StoragePrefs call site uses it any more; drop it from kBackedUpPrefs.")
}

foreach ($site in ($packagePrefSites | Sort-Object -Unique)) {
    $issues.Add("Package-layer pref ownership: $site. Keys belong to the app and the package takes the value as an argument; see docs/settings-center-restructure.md.")
}

$listed = [System.Collections.Generic.HashSet[string]]::new()
foreach ($match in [regex]::Matches((Get-Content -Raw $refreshFile), "(?m)^\s{2}(\w+),")) {
    [void]$listed.Add($match.Groups[1].Value)
}

# Absent on purpose: a window keeps its own navigation and its own live window
# size to itself, so those controllers never take another window's choice or a
# restored document's value.
$refreshAllowed = @{
    "musicPlayerProvider"    = "the player controller owns the live queue and the kernel; rebuilding it would throw both away. It listens to the prefs it can apply mid-song (quality, rate, volume, pitch, lyric offset, the desktop overlay) and reads the rest when it is next built."
    "selectedModuleProvider" = "which module a window shows is that window's own navigation state."
    "selectedSiteIdProvider" = "the site a window is browsing is that window's own navigation state."
    "popularSiteProvider"    = "the popular page's picked site is navigation state, not a synced setting."
    "areasSiteProvider"      = "the areas page's picked site is navigation state, not a synced setting."
    "searchSiteIdProvider"   = "the search page's picked site is navigation state, not a synced setting."
    "windowSizeProvider"     = "the controller is the window's own size tracker, armed once at boot; a restored size lands on the next start."
    "musicDownloadsProvider" = "the queue owns live transfers, so an invalidate here cuts running downloads mid-transfer; its own key stays out of the document because the tasks point at files this machine holds, and it hears its settings through its own ref.listen."
    "vodDownloadsProvider"   = "the queue owns live transfers, so an invalidate here cuts running downloads mid-transfer; its own key has no writer but the queue, and it hears its settings through its own ref.listen — the music queue's own exemption."
    "huyaDownloadsProvider"  = "the queue owns live transfers and its own key has no writer but the queue; it reads no settings, so a restore has nothing to hand it."
    "hongguoDownloadsProvider" = "the queue owns live transfers and its own key has no writer but the queue; it hears its settings through its own ref.listen."
    "wallpaperDownloadsProvider" = "the queue owns live transfers and its own key is device-local with no writer but the queue; a restore never changes what it reads."
    "biliMusicPlaybackProvider" = "the player controller owns the live queue and the kernel; rebuilding it would throw both away (the music player's own exemption). It hears the settings it can apply mid-song — the EQ sources and the audio quality — through its own ref.listen, and reads the play mode and the restored queue when it is next built."
    "biliMusicDownloadsProvider" = "the queue owns live transfers and its own key is device-local with no writer but the queue; it hears its settings through its own ref.listen and re-reads the rest at each download."
}

foreach ($provider in ($prefsProviders.Keys | Sort-Object)) {
    if ($listed.Contains($provider) -or $refreshAllowed.ContainsKey($provider)) {
        continue
    }
    $issues.Add("Missing invalidation: $provider ($($prefsProviders[$provider])) reads StoragePrefs but is not in kSettingsProviders, so a restored backup or another window's write leaves it on its old values.")
}

foreach ($provider in ($listed | Sort-Object)) {
    if (-not $providerFiles.ContainsKey($provider)) {
        $issues.Add("Stale invalidation entry: $provider is named in kSettingsProviders but no such provider exists any more; drop it or point at the controller that took over.")
    }
}

if ($issues.Count -gt 0) {
    Write-Host "Prefs manifest checks failed:" -ForegroundColor Red
    foreach ($issue in $issues) {
        Write-Host " - $issue" -ForegroundColor Red
    }
    exit 1
}

Write-Host "Prefs manifest checks passed: $($observedKinds.Count) prefs keys, $($backupKinds.Count) backup entries, $($listed.Count) invalidations." -ForegroundColor Green
if ($dynamicSites.Count -gt 0) {
    # The computed-key families a backup family entry carries
    # (backup_settings.darts kBackedUpPrefFamilies): keys under these
    # prefixes travel in the document, so their call sites are covered.
    $familyPrefixes = @("vod.progress.", "vod.season.progress.", "vod.skip.", "player.preset.")
    Write-Host "Computed-key call sites, for review rather than failure:" -ForegroundColor DarkGray
    foreach ($site in ($dynamicSites | Sort-Object -Unique | Where-Object {
            $covered = $false
            foreach ($prefix in $familyPrefixes) {
                if ($_.Contains($prefix)) { $covered = $true; break }
            }
            -not $covered
        })) {
        Write-Host " - $site" -ForegroundColor DarkGray
    }
}
